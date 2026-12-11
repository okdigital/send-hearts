-- Send Hearts: Admin-Zugang für "Challenge accepted"
-- Damit kannst du in der App (challenge/admin.html) neue Runden anlegen, ändern und beenden.
-- Voraussetzung: challenge/supabase-setup.sql wurde schon ausgeführt.
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.
-- Danach EINMAL dein Admin-Passwort setzen (ganz unten, eigene Abfrage).
--
-- Sicherheit:
-- - Das Passwort steht nirgends in der App und nicht auf GitHub. In der Datenbank liegt nur ein
--   gesalzener SHA-256-Wert, nicht das Passwort selbst.
-- - Jeder falsche Versuch wartet 1 Sekunde. Nach 10 falschen Versuchen in 15 Minuten ist der
--   Admin-Zugang für alle 15 Minuten gesperrt (auch für dich). Bei mindestens 16 Zeichen ist Raten aussichtslos.

-- Preis pro Runde (leer = Preis aus challenge-config.js)
alter table challenge_private.challenge_round add column if not exists prize text;

create table if not exists challenge_private.admin_key (
  id    int primary key default 1 check (id = 1),
  salt  text not null,
  hash  text not null,
  set_at timestamptz not null default now()
);
create table if not exists challenge_private.admin_fail (
  at timestamptz not null default now()
);
alter table challenge_private.admin_key enable row level security;
alter table challenge_private.admin_fail enable row level security;
revoke all on all tables in schema challenge_private from public, anon, authenticated;

-- Passwort setzen oder ändern. Nur im SQL Editor aufrufbar, nicht aus der App.
create or replace function challenge_private.set_admin_token(p_token text) returns text
language plpgsql volatile set search_path = '' as $$
declare s text := replace(gen_random_uuid()::text, '-', '');
begin
  if p_token is null or char_length(p_token) < 16 then
    raise exception 'Das Admin-Passwort braucht mindestens 16 Zeichen.';
  end if;
  insert into challenge_private.admin_key (id, salt, hash)
  values (1, s, encode(sha256(convert_to(s || p_token, 'UTF8')), 'hex'))
  on conflict (id) do update set salt = excluded.salt, hash = excluded.hash, set_at = now();
  delete from challenge_private.admin_fail;
  return 'Admin-Passwort gesetzt.';
end $$;

-- Prüft das Passwort. Gibt 'ok', 'wrong', 'locked' oder 'unset' zurück.
-- Wirft absichtlich keinen Fehler, damit der Fehlversuch gespeichert bleibt.
create or replace function challenge_private.admin_check(p_token text) returns text
language plpgsql volatile set search_path = '' as $$
declare k challenge_private.admin_key;
begin
  delete from challenge_private.admin_fail where at < now() - interval '1 day';
  if (select count(*) from challenge_private.admin_fail where at > now() - interval '15 minutes') >= 10 then
    return 'locked';
  end if;
  select * into k from challenge_private.admin_key where id = 1;
  if k.id is null then return 'unset'; end if;
  if p_token is not null and char_length(p_token) <= 200
     and encode(sha256(convert_to(k.salt || p_token, 'UTF8')), 'hex') = k.hash then
    return 'ok';
  end if;
  insert into challenge_private.admin_fail default values;
  perform pg_sleep(1);
  return 'wrong';
end $$;

-- Eine Funktion für alle Admin-Aktionen. Antwort immer {ok: true, ...} oder {ok: false, error: '...'}.
--   list : alle Runden mit Anzahl Teilnehmender
--   new  : {title, ends_at, prize, fleets} neue Runde ab sofort, die vorige wird beendet
--   edit : {id, title, ends_at, prize} Runde ändern (z. B. verlängern)
--   end  : {id} Runde sofort beenden
create or replace function public.challenge_admin(p_token text, p_action text, p_data jsonb default '{}'::jsonb) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare chk text; d jsonb := coalesce(p_data, '{}'::jsonb); t text; pz text; e timestamptz; n int; fl jsonb := '[]'; rid int;
begin
  chk := challenge_private.admin_check(p_token);
  if chk <> 'ok' then return jsonb_build_object('ok', false, 'error', chk); end if;

  if p_action = 'list' then
    return jsonb_build_object('ok', true, 'rounds', coalesce((
      select jsonb_agg(jsonb_build_object('id', r.id, 'title', r.title, 'prize', r.prize,
        'starts_at', r.starts_at, 'ends_at', r.ends_at, 'active', r.active and r.ends_at > now(),
        'fleets', jsonb_array_length(r.fleets),
        'players', (select count(*) from challenge_private.challenge_entry x where x.round_id = r.id),
        'finished', (select count(*) from challenge_private.challenge_entry x where x.round_id = r.id and x.finished_at is not null))
        order by r.id desc)
      from challenge_private.challenge_round r), '[]'::jsonb));
  end if;

  if p_action in ('new', 'edit') then
    t := btrim(coalesce(d->>'title', ''));
    pz := nullif(btrim(coalesce(d->>'prize', '')), '');
    if char_length(t) < 1 or char_length(t) > 80 then return jsonb_build_object('ok', false, 'error', 'title'); end if;
    if char_length(coalesce(pz, '')) > 120 then return jsonb_build_object('ok', false, 'error', 'prize'); end if;
    begin e := (d->>'ends_at')::timestamptz; exception when others then e := null; end;
    if e is null or e <= now() + interval '5 minutes' or e > now() + interval '2 years' then
      return jsonb_build_object('ok', false, 'error', 'ends_at');
    end if;
  end if;

  if p_action = 'new' then
    n := coalesce((d->>'fleets')::int, 1);
    if n < 1 or n > 50 then return jsonb_build_object('ok', false, 'error', 'fleets'); end if;
    for i in 1 .. n loop fl := fl || jsonb_build_array(challenge_private.random_fleet()); end loop;
    update challenge_private.challenge_round set active = false where active;
    insert into challenge_private.challenge_round (title, ends_at, fleets, prize) values (t, e, fl, pz) returning id into rid;
    return jsonb_build_object('ok', true, 'id', rid);
  end if;

  if p_action = 'edit' then
    update challenge_private.challenge_round set title = t, ends_at = e, prize = pz
    where id = (d->>'id')::int returning id into rid;
    if rid is null then return jsonb_build_object('ok', false, 'error', 'round'); end if;
    return jsonb_build_object('ok', true, 'id', rid);
  end if;

  if p_action = 'end' then
    update challenge_private.challenge_round set ends_at = least(ends_at, now()), active = false
    where id = (d->>'id')::int returning id into rid;
    if rid is null then return jsonb_build_object('ok', false, 'error', 'round'); end if;
    return jsonb_build_object('ok', true, 'id', rid);
  end if;

  return jsonb_build_object('ok', false, 'error', 'action');
end $$;

-- challenge_info liefert jetzt auch den Preis der Runde
create or replace function public.challenge_info() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r challenge_private.challenge_round;
begin
  r := challenge_private.current_round();
  if r.id is null then return jsonb_build_object('active', false); end if;
  return jsonb_build_object('active', r.ends_at > now(), 'round', r.id, 'title', r.title, 'prize', r.prize,
    'starts_at', r.starts_at, 'ends_at', r.ends_at,
    'players', (select count(*) from challenge_private.challenge_entry e where e.round_id = r.id and e.finished_at is not null));
end $$;

revoke all on function public.challenge_admin(text, text, jsonb) from public;
grant execute on function public.challenge_admin(text, text, jsonb) to anon, authenticated;
revoke all on function public.challenge_info() from public;
grant execute on function public.challenge_info() to anon, authenticated;
revoke all on all functions in schema challenge_private from public;

-- ===== Admin-Passwort setzen =====
-- In einer EIGENEN neuen Abfrage ausführen (nicht hier mit speichern), mindestens 16 Zeichen:
--   select challenge_private.set_admin_token('dein-langes-geheimes-passwort');
-- Danach die Abfrage im SQL Editor löschen, damit das Passwort dort nicht stehen bleibt.
