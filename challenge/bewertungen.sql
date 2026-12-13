-- Herzensspiele: Herzen & Kommentare (0 bis 5 Herzen und ein Kommentar, für die App und jedes Spiel)
-- Voraussetzung: challenge/supabase-setup.sql und challenge/admin.sql wurden schon ausgeführt.
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.
-- Freigeben und Löschen geht in challenge/admin.html mit demselben Admin-Passwort.
--
-- So funktioniert es:
--  * Jedes Gerät hat einen zufälligen Geräteschlüssel (nur im Browser gespeichert). Der Server speichert
--    davon nur einen Prüfwert (sha256), keine IP-Adresse, keine E-Mail.
--  * Pro Gerät und Spiel gibt es eine Bewertung. Erneutes Absenden ändert sie.
--  * Herzen zählen sofort. Der erste Kommentar eines Geräts wartet auf Freigabe. Nach der Freigabe
--    erscheinen seine Kommentare sofort. Gesperrte Geräte zählen gar nicht mehr.

create table if not exists challenge_private.rating_device (
  dev        text primary key,                 -- sha256 des Geräteschlüssels
  trusted    boolean not null default false,   -- erster Kommentar wurde freigegeben
  blocked    boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists challenge_private.rating (
  id         bigint generated always as identity primary key,
  target     text not null,
  dev        text not null references challenge_private.rating_device(dev) on delete cascade,
  stars      smallint not null check (stars between 0 and 5),
  name       text,
  body       text,
  status     text not null default 'none' check (status in ('none', 'pending', 'ok', 'hidden')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (target, dev)
);
create index if not exists rating_target_idx on challenge_private.rating (target, status, updated_at desc);
create index if not exists rating_status_idx on challenge_private.rating (status, updated_at);

create table if not exists challenge_private.rating_hit (
  dev text not null,
  at  timestamptz not null default now()
);
create index if not exists rating_hit_idx on challenge_private.rating_hit (at);

alter table challenge_private.rating_device enable row level security;
alter table challenge_private.rating enable row level security;
alter table challenge_private.rating_hit enable row level security;
revoke all on challenge_private.rating_device, challenge_private.rating, challenge_private.rating_hit from public, anon, authenticated;

-- Erlaubte Ziele: app = die App allgemein, sonst die Spiele.
create or replace function challenge_private.rating_target_ok(p text) returns boolean
language sql immutable set search_path = '' as $$
  select p in ('app', 'hearts', 'domino', 'pfeilwerk', 'leitwerk', 'gleisweichen', 'kletterwerk', 'community')
$$;

create or replace function challenge_private.rating_dev(p_device text) returns text
language sql immutable set search_path = '' as $$
  select case when p_device ~ '^[0-9a-f]{32,64}$' then encode(sha256(convert_to('hs-rate:' || p_device, 'UTF8')), 'hex') end
$$;

-- Öffentlich: Bewertung abgeben oder ändern.
-- Antwort {ok: true, status: none|pending|ok} oder {ok: false, error: target|device|stars|name|body|blocked|slow|busy}
create or replace function public.rating_submit(p_device text, p_target text, p_stars int, p_name text default '', p_body text default '')
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare d text := challenge_private.rating_dev(p_device); dv challenge_private.rating_device; old challenge_private.rating;
  nm text := btrim(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', ' ', 'g'));
  bd text := btrim(regexp_replace(coalesce(p_body, ''), E'[\\x01-\\x09\\x0b-\\x1f\\x7f]', ' ', 'g'));
  st text;
begin
  if not challenge_private.rating_target_ok(p_target) then return jsonb_build_object('ok', false, 'error', 'target'); end if;
  if d is null then return jsonb_build_object('ok', false, 'error', 'device'); end if;
  if p_stars is null or p_stars < 0 or p_stars > 5 then return jsonb_build_object('ok', false, 'error', 'stars'); end if;
  bd := regexp_replace(bd, E'\n{3,}', E'\n\n', 'g');
  if char_length(nm) > 40 then return jsonb_build_object('ok', false, 'error', 'name'); end if;
  if char_length(bd) > 500 then return jsonb_build_object('ok', false, 'error', 'body'); end if;
  if bd <> '' and char_length(nm) < 1 then return jsonb_build_object('ok', false, 'error', 'name'); end if;

  -- Bremse: pro Gerät 20 Abgaben pro Stunde, insgesamt 600 pro Stunde.
  delete from challenge_private.rating_hit where at < now() - interval '1 hour';
  if (select count(*) from challenge_private.rating_hit where dev = d) >= 20 then return jsonb_build_object('ok', false, 'error', 'slow'); end if;
  if (select count(*) from challenge_private.rating_hit) >= 600 then return jsonb_build_object('ok', false, 'error', 'busy'); end if;
  insert into challenge_private.rating_hit (dev) values (d);

  insert into challenge_private.rating_device (dev) values (d) on conflict (dev) do nothing;
  select * into dv from challenge_private.rating_device where dev = d;
  if dv.blocked then return jsonb_build_object('ok', false, 'error', 'blocked'); end if;
  select * into old from challenge_private.rating where target = p_target and dev = d;

  if bd = '' then st := 'none';
  elsif dv.trusted then st := 'ok';
  elsif old.id is not null and old.status = 'pending' then st := 'pending';
  else
    if (select count(*) from challenge_private.rating where status = 'pending') >= 500 then
      return jsonb_build_object('ok', false, 'error', 'busy');
    end if;
    st := 'pending';
  end if;

  insert into challenge_private.rating (target, dev, stars, name, body, status)
  values (p_target, d, p_stars, nullif(nm, ''), nullif(bd, ''), st)
  on conflict (target, dev) do update set stars = excluded.stars, name = excluded.name, body = excluded.body,
    status = excluded.status, updated_at = now();
  return jsonb_build_object('ok', true, 'status', st);
end $$;

-- Öffentlich: Schnitt und Anzahl für alle Ziele (für die Startseite). Gesperrte Geräte zählen nicht.
create or replace function public.rating_info() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(target, jsonb_build_object('avg', avg_s, 'n', n, 'c', c)), '{}'::jsonb) from (
    select r.target, round(avg(r.stars)::numeric, 2) as avg_s, count(*) as n, count(*) filter (where r.status = 'ok') as c
    from challenge_private.rating r join challenge_private.rating_device v on v.dev = r.dev
    where not v.blocked group by r.target) s
$$;

-- Öffentlich: ein Ziel im Detail: Schnitt, Verteilung, freigegebene Kommentare (neueste zuerst, 30 pro Seite)
-- und die eigene Bewertung dieses Geräts (mit Status, damit man „wartet auf Freigabe“ sieht).
create or replace function public.rating_list(p_target text, p_device text default '', p_offset int default 0) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare d text := challenge_private.rating_dev(p_device); mine jsonb; o int := greatest(0, least(coalesce(p_offset, 0), 10000));
begin
  if not challenge_private.rating_target_ok(p_target) then return jsonb_build_object('ok', false, 'error', 'target'); end if;
  if d is not null then
    select jsonb_build_object('stars', r.stars, 'name', r.name, 'body', r.body, 'status', r.status, 'updated_at', r.updated_at)
      into mine from challenge_private.rating r where r.target = p_target and r.dev = d;
  end if;
  return jsonb_build_object('ok', true, 'mine', mine,
    'sum', (select jsonb_build_object('avg', round(avg(r.stars)::numeric, 2), 'n', count(*),
              'dist', jsonb_build_array(count(*) filter (where r.stars = 0), count(*) filter (where r.stars = 1),
                count(*) filter (where r.stars = 2), count(*) filter (where r.stars = 3),
                count(*) filter (where r.stars = 4), count(*) filter (where r.stars = 5)))
            from challenge_private.rating r join challenge_private.rating_device v on v.dev = r.dev
            where r.target = p_target and not v.blocked),
    'comments', coalesce((select jsonb_agg(jsonb_build_object('name', x.name, 'stars', x.stars, 'body', x.body,
              'at', x.updated_at, 'edited', x.updated_at > x.created_at + interval '1 minute') order by x.updated_at desc)
            from (select r.* from challenge_private.rating r join challenge_private.rating_device v on v.dev = r.dev
                  where r.target = p_target and r.status = 'ok' and not v.blocked
                  order by r.updated_at desc offset o limit 30) x), '[]'::jsonb));
end $$;

-- Admin (gleiches Passwort wie die Challenge). Antwort immer {ok: true, ...} oder {ok: false, error: '...'}.
--   list    : {} wartende Kommentare + die letzten 50 freigegebenen
--   approve : {id} Kommentar freigeben, Gerät gilt danach als bekannt (auch seine anderen wartenden Kommentare)
--   hide    : {id} Kommentar ausblenden (Herzen zählen weiter)
--   delete  : {id} Bewertung ganz löschen
--   block   : {id} Gerät sperren: alle seine Bewertungen zählen nicht mehr, neue werden abgelehnt
--   unblock : {id} Sperre aufheben
create or replace function public.rating_admin(p_token text, p_action text, p_data jsonb default '{}'::jsonb) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare chk text; d jsonb := coalesce(p_data, '{}'::jsonb); rid bigint; rr challenge_private.rating;
begin
  chk := challenge_private.admin_check(p_token);
  if chk <> 'ok' then return jsonb_build_object('ok', false, 'error', chk); end if;

  if p_action = 'list' then
    return jsonb_build_object('ok', true,
      'pending', coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'target', r.target, 'stars', r.stars, 'name', r.name,
          'body', r.body, 'at', r.updated_at) order by r.updated_at)
        from challenge_private.rating r join challenge_private.rating_device v on v.dev = r.dev
        where r.status = 'pending' and not v.blocked), '[]'::jsonb),
      'recent', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'target', x.target, 'stars', x.stars, 'name', x.name,
          'body', x.body, 'at', x.updated_at, 'status', x.status, 'blocked', x.blocked) order by x.updated_at desc)
        from (select r.*, v.blocked from challenge_private.rating r join challenge_private.rating_device v on v.dev = r.dev
              where r.status in ('ok', 'hidden') or v.blocked order by r.updated_at desc limit 50) x), '[]'::jsonb),
      'info', public.rating_info());
  end if;

  begin rid := (d->>'id')::bigint; exception when others then rid := null; end;
  select * into rr from challenge_private.rating where id = rid;
  if rr.id is null then return jsonb_build_object('ok', false, 'error', 'rating'); end if;

  if p_action = 'approve' then
    update challenge_private.rating_device set trusted = true where dev = rr.dev;
    update challenge_private.rating set status = 'ok' where dev = rr.dev and status = 'pending';
    update challenge_private.rating set status = 'ok' where id = rr.id and body is not null;
    return jsonb_build_object('ok', true);
  end if;
  if p_action = 'hide' then
    update challenge_private.rating set status = 'hidden' where id = rr.id and body is not null;
    return jsonb_build_object('ok', true);
  end if;
  if p_action = 'delete' then
    delete from challenge_private.rating where id = rr.id;
    return jsonb_build_object('ok', true);
  end if;
  if p_action = 'block' then
    update challenge_private.rating_device set blocked = true, trusted = false where dev = rr.dev;
    update challenge_private.rating set status = 'hidden' where dev = rr.dev and status in ('ok', 'pending');
    return jsonb_build_object('ok', true);
  end if;
  if p_action = 'unblock' then
    update challenge_private.rating_device set blocked = false where dev = rr.dev;
    return jsonb_build_object('ok', true);
  end if;
  return jsonb_build_object('ok', false, 'error', 'action');
end $$;

revoke all on function public.rating_submit(text, text, int, text, text) from public;
revoke all on function public.rating_info() from public;
revoke all on function public.rating_list(text, text, int) from public;
revoke all on function public.rating_admin(text, text, jsonb) from public;
grant execute on function public.rating_submit(text, text, int, text, text) to anon, authenticated;
grant execute on function public.rating_info() to anon, authenticated;
grant execute on function public.rating_list(text, text, int) to anon, authenticated;
grant execute on function public.rating_admin(text, text, jsonb) to anon, authenticated;
revoke all on function challenge_private.rating_target_ok(text) from public;
revoke all on function challenge_private.rating_dev(text) from public;
