-- Send Hearts: "Challenge accepted" (Friedrichstadt)
-- Einmal komplett im Supabase SQL Editor ausführen (Project > SQL Editor > New query > Run).
-- Die Tabellen liegen im Schema challenge_private. Das Schema ist über die API NICHT erreichbar.
-- Die App ruft nur die Funktionen challenge_* im Schema public auf. So sieht niemand die Flotte
-- oder die E-Mail-Adressen der anderen.
-- Danach challenge/admin.sql ausführen (Admin-Zugang und Gewinn pro Runde). Wer diese Datei später
-- noch einmal ausführt, muss admin.sql danach ebenfalls erneut ausführen.

create extension if not exists pgcrypto;

create schema if not exists challenge_private;
revoke all on schema challenge_private from public;

create table if not exists challenge_private.challenge_round (
  id          serial primary key,
  title       text not null,
  starts_at   timestamptz not null default now(),
  ends_at     timestamptz not null,
  -- Liste von Flotten. Jede Flotte ist eine Liste von 21 Booten {l,h,x,y} in der Reihenfolge der App.
  -- Eine Flotte = alle spielen gegen dieselben Boote. Mehrere = jeder bekommt zufällig eine davon.
  fleets      jsonb not null,
  active      boolean not null default true
);

create table if not exists challenge_private.challenge_entry (
  id          uuid primary key default gen_random_uuid(),
  token       uuid not null default gen_random_uuid(),
  round_id    int not null references challenge_private.challenge_round(id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 30),
  email       text not null check (char_length(email) <= 254 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  consent_at  timestamptz not null,
  created_at  timestamptz not null default now(),
  fleet_no    int not null default 0,
  shots       int not null default 0,
  shot_cells  jsonb not null default '[]'::jsonb,
  finished_at timestamptz
);
create unique index if not exists challenge_entry_once on challenge_private.challenge_entry (round_id, lower(email));
create index if not exists challenge_entry_rank on challenge_private.challenge_entry (round_id, shots, finished_at) where finished_at is not null;

alter table challenge_private.challenge_round enable row level security;
alter table challenge_private.challenge_entry enable row level security;
revoke all on all tables in schema challenge_private from public, anon, authenticated;

-- aktuelle Runde: die neueste aktive, die schon begonnen hat
create or replace function challenge_private.current_round() returns challenge_private.challenge_round
language sql stable set search_path = '' as $$
  select r.* from challenge_private.challenge_round r
  where r.active and r.starts_at <= now()
  order by r.starts_at desc, r.id desc limit 1
$$;

-- Felder eines Boots als ["x,y", ...]
create or replace function challenge_private.ship_cells(ship jsonb) returns text[]
language sql immutable set search_path = '' as $$
  select array_agg(case when (ship->>'h')::boolean
                        then ((ship->>'x')::int + i) || ',' || (ship->>'y')::int
                        else (ship->>'x')::int || ',' || ((ship->>'y')::int + i) end order by i)
  from generate_series(0, (ship->>'l')::int - 1) i
$$;

create or replace function challenge_private.rank_of(e challenge_private.challenge_entry) returns int
language sql stable set search_path = '' as $$
  select 1 + count(*)::int from challenge_private.challenge_entry o
  where o.round_id = e.round_id and o.finished_at is not null and o.id <> e.id
    and (o.shots < e.shots or (o.shots = e.shots and o.finished_at < e.finished_at))
$$;

-- Infos zur laufenden Runde
create or replace function public.challenge_info() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r challenge_private.challenge_round;
begin
  r := challenge_private.current_round();
  if r.id is null then return jsonb_build_object('active', false); end if;
  return jsonb_build_object('active', r.ends_at > now(), 'round', r.id, 'title', r.title,
    'starts_at', r.starts_at, 'ends_at', r.ends_at,
    'players', (select count(*) from challenge_private.challenge_entry e where e.round_id = r.id and e.finished_at is not null));
end $$;

-- Anmelden und Spiel beginnen. Gibt entry + token zurück (die App merkt sie sich).
create or replace function public.challenge_start(p_name text, p_email text, p_consent boolean) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare r challenge_private.challenge_round; e challenge_private.challenge_entry; n text := btrim(coalesce(p_name, '')); m text := lower(btrim(coalesce(p_email, '')));
begin
  if p_consent is not true then raise exception 'consent' using errcode = 'P0001'; end if;
  r := challenge_private.current_round();
  if r.id is null or r.ends_at <= now() then raise exception 'closed' using errcode = 'P0001'; end if;
  if char_length(n) < 1 or char_length(n) > 30 then raise exception 'name' using errcode = 'P0001'; end if;
  if char_length(m) > 254 or m !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'email' using errcode = 'P0001'; end if;
  select * into e from challenge_private.challenge_entry x where x.round_id = r.id and lower(x.email) = m;
  if e.id is not null then
    if e.finished_at is not null then raise exception 'done' using errcode = 'P0001'; end if;
    if e.shots > 0 then raise exception 'started' using errcode = 'P0001'; end if;
    -- noch kein Schuss: neu ausstellen (z. B. anderes Handy)
    update challenge_private.challenge_entry x set token = gen_random_uuid(), name = n, consent_at = now() where x.id = e.id returning * into e;
  else
    insert into challenge_private.challenge_entry (round_id, name, email, consent_at, fleet_no)
    values (r.id, n, m, now(), floor(random() * jsonb_array_length(r.fleets))::int) returning * into e;
  end if;
  return jsonb_build_object('entry', e.id, 'token', e.token, 'round', r.id, 'ends_at', r.ends_at);
end $$;

-- Ein Herz schicken. Antwort wie im Spiel: r = miss | hit | sunk, bei sunk die Felder und die Nummer des Boots.
create or replace function public.challenge_shot(p_entry uuid, p_token uuid, p_x int, p_y int) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare e challenge_private.challenge_entry; r challenge_private.challenge_round; fleet jsonb; cell text := p_x || ',' || p_y;
        v_shots text[]; ship jsonb; cells text[]; i int; res text := 'miss'; sunk_cells text[]; sunk_i int; v_total int := 0; v_found int := 0;
begin
  select * into e from challenge_private.challenge_entry x where x.id = p_entry and x.token = p_token for update;
  if e.id is null then raise exception 'unknown' using errcode = 'P0001'; end if;
  if e.finished_at is not null then raise exception 'done' using errcode = 'P0001'; end if;
  select * into r from challenge_private.challenge_round x where x.id = e.round_id;
  if not r.active or r.ends_at <= now() then raise exception 'closed' using errcode = 'P0001'; end if;
  if p_x is null or p_y is null or p_x < 0 or p_x > 17 or p_y < 0 or p_y > 25 then raise exception 'cell' using errcode = 'P0001'; end if;
  select coalesce(array_agg(v), '{}') into v_shots from jsonb_array_elements_text(e.shot_cells) v;
  if cell = any(v_shots) then raise exception 'again' using errcode = 'P0001'; end if;
  v_shots := v_shots || cell;
  fleet := r.fleets -> e.fleet_no;
  for i in 0 .. jsonb_array_length(fleet) - 1 loop
    ship := fleet -> i;
    cells := challenge_private.ship_cells(ship);
    v_total := v_total + array_length(cells, 1);
    v_found := v_found + (select count(*) from unnest(cells) c where c = any(v_shots));
    if cell = any(cells) then
      if cells <@ v_shots then res := 'sunk'; sunk_cells := cells; sunk_i := i; else res := 'hit'; end if;
    end if;
  end loop;
  update challenge_private.challenge_entry x set shots = x.shots + 1, shot_cells = to_jsonb(v_shots),
    finished_at = case when v_found = v_total then now() else null end
  where x.id = e.id returning * into e;
  return jsonb_build_object('r', res, 'x', p_x, 'y', p_y, 'shots', e.shots, 'over', e.finished_at is not null,
    'i', sunk_i,
    'ship', case when sunk_cells is null then null else (select jsonb_agg(jsonb_build_array(split_part(c, ',', 1)::int, split_part(c, ',', 2)::int)) from unnest(sunk_cells) c) end,
    'rank', case when e.finished_at is not null then challenge_private.rank_of(e) end);
end $$;

-- Spielstand wiederherstellen (App neu geöffnet): alle bisherigen Schüsse mit Ergebnis
create or replace function public.challenge_resume(p_entry uuid, p_token uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare e challenge_private.challenge_entry; r challenge_private.challenge_round; fleet jsonb; v_shots text[]; out jsonb := '[]'; s text; ship jsonb; cells text[]; i int; res text; si int; sc text[];
begin
  select * into e from challenge_private.challenge_entry x where x.id = p_entry and x.token = p_token;
  if e.id is null then raise exception 'unknown' using errcode = 'P0001'; end if;
  select * into r from challenge_private.challenge_round x where x.id = e.round_id;
  fleet := r.fleets -> e.fleet_no;
  select coalesce(array_agg(v), '{}') into v_shots from jsonb_array_elements_text(e.shot_cells) v;
  -- Ergebnis jedes Schusses so, wie es damals war: versenkt erst beim letzten Feld eines Boots
  for k in 1 .. coalesce(array_length(v_shots, 1), 0) loop
    s := v_shots[k]; res := 'miss'; si := null; sc := null;
    for i in 0 .. jsonb_array_length(fleet) - 1 loop
      cells := challenge_private.ship_cells(fleet -> i);
      if s = any(cells) then
        if cells <@ v_shots[1:k] then res := 'sunk'; si := i; sc := cells; else res := 'hit'; end if;
      end if;
    end loop;
    out := out || jsonb_build_array(jsonb_build_object('x', split_part(s, ',', 1)::int, 'y', split_part(s, ',', 2)::int, 'r', res, 'i', si,
      'ship', case when sc is null then null else (select jsonb_agg(jsonb_build_array(split_part(c, ',', 1)::int, split_part(c, ',', 2)::int)) from unnest(sc) c) end));
  end loop;
  return jsonb_build_object('name', e.name, 'shots', e.shots, 'over', e.finished_at is not null, 'log', out,
    'closed', not r.active or r.ends_at <= now(),
    'rank', case when e.finished_at is not null then challenge_private.rank_of(e) end);
end $$;

-- Bestenliste: nur Name und Anzahl der Herzen, nie die E-Mail
create or replace function public.challenge_board(p_limit int default 10) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('name', t.name, 'shots', t.shots) order by t.shots, t.finished_at), '[]')
  from (select e.name, e.shots, e.finished_at from challenge_private.challenge_entry e
        where e.round_id = (challenge_private.current_round()).id and e.finished_at is not null
        order by e.shots, e.finished_at limit least(greatest(coalesce(p_limit, 10), 1), 50)) t
$$;

revoke all on function public.challenge_info(), public.challenge_start(text, text, boolean), public.challenge_shot(uuid, uuid, int, int),
  public.challenge_resume(uuid, uuid), public.challenge_board(int) from public;
grant execute on function public.challenge_info(), public.challenge_start(text, text, boolean), public.challenge_shot(uuid, uuid, int, int),
  public.challenge_resume(uuid, uuid), public.challenge_board(int) to anon, authenticated;
revoke all on all functions in schema challenge_private from public;

-- Zufällige Flotte nach denselben Regeln wie in der App, direkt in der Datenbank erzeugt.
-- So steht die Flotte nirgends im Code oder auf GitHub. Wasserplan = FRIED_WATER in hearts/index.html
-- (T = Treene, G = Gracht/Hafen, . = Land). Ändert sich die Karte in der App, muss sich dieser Plan mit ändern.
create or replace function challenge_private.random_fleet() returns jsonb
language plpgsql volatile set search_path = '' as $$
declare
  mask text[] := array[
    'TTTTTTTTTTTTTTTTTT','TTTTTTTTTTTTTTTTTT','TTT...........G...','TTT...........G...','TTT...........G...',
    'TTT...........G...','TTT...........G...','TTT...........G...','TTTGGGGGGGGGGGG...','TTT...........G...',
    'GG.G..........G...','GG.G..........GGG.','GG.G..........G.G.','GG.G..........G.G.','GG.G..........G.G.',
    'GG.GGGGGGGGGGGG.G.','GG............GGG.','GG.............G..','GG.............G..','GGGGGGGG.......G..',
    'GGGGGGGG.......G..','GGGGGGGG.......G..','..GG...........G..','..GG...........G..','..GG...........G..',
    '..................'];
  -- Länge und erlaubtes Wasser, Reihenfolge wie FRIED_BOATS in der App
  boats int[] := array[4,3,3,2,2,2,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1];
  only_t boolean[] := array[true,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false,false];
  w int := 18; hgt int := 26;
  blocked boolean[]; ships jsonb; ok boolean; placed boolean; l int; h boolean; x int; y int; cx int; cy int; c char; good boolean;
begin
  for attempt in 1 .. 200 loop
    blocked := array_fill(false, array[w * hgt]); ships := '[]'; ok := true;
    for b in 1 .. array_length(boats, 1) loop
      l := boats[b]; placed := false;
      for t in 1 .. 400 loop
        h := random() < .5; x := floor(random() * w)::int; y := floor(random() * hgt)::int; good := true;
        for k in 0 .. l - 1 loop
          cx := x + case when h then k else 0 end; cy := y + case when h then 0 else k end;
          if cx >= w or cy >= hgt then good := false; exit; end if;
          c := substr(mask[cy + 1], cx + 1, 1);
          if c = '.' or (only_t[b] and c <> 'T') or blocked[cy * w + cx + 1] then good := false; exit; end if;
        end loop;
        if good then
          ships := ships || jsonb_build_array(jsonb_build_object('l', l, 'h', h, 'x', x, 'y', y));
          for k in 0 .. l - 1 loop
            cx := x + case when h then k else 0 end; cy := y + case when h then 0 else k end;
            for dy in -1 .. 1 loop for dx in -1 .. 1 loop
              if cx + dx between 0 and w - 1 and cy + dy between 0 and hgt - 1 then blocked[(cy + dy) * w + cx + dx + 1] := true; end if;
            end loop; end loop;
          end loop;
          placed := true; exit;
        end if;
      end loop;
      if not placed then ok := false; exit; end if;
    end loop;
    if ok then return ships; end if;
  end loop;
  raise exception 'Keine Flotte gefunden';
end $$;

-- Neue Runde anlegen. Die vorige wird dabei beendet (ihre Ergebnisse bleiben gespeichert).
-- p_fleets = 1: alle spielen gegen dieselbe Flotte. Mehr: jeder bekommt zufällig eine davon.
create or replace function challenge_private.new_round(p_title text, p_ends_at timestamptz, p_fleets int default 1) returns int
language plpgsql volatile set search_path = '' as $$
declare fl jsonb := '[]'; rid int;
begin
  for i in 1 .. greatest(p_fleets, 1) loop fl := fl || jsonb_build_array(challenge_private.random_fleet()); end loop;
  update challenge_private.challenge_round set active = false where active;
  insert into challenge_private.challenge_round (title, ends_at, fleets) values (p_title, p_ends_at, fl) returning id into rid;
  return rid;
end $$;
revoke all on all functions in schema challenge_private from public;

-- ===== Erste Runde =====
-- Läuft bis 1. März 2027, 23:59 Uhr (deutsche Winterzeit = +01).
select challenge_private.new_round('Challenge accepted: Friedrichstadt', '2027-03-01 23:59+01', 1);
