-- Gleisweichen: Online-Bestenliste
-- Einmal im Supabase SQL Editor ausführen (Project > SQL Editor > New query > Run). Kann gefahrlos mehrmals laufen.
-- Gespeichert wird nur, was die Spielerin oder der Spieler ausdrücklich hochlädt: Spitzname, Level, Zeit, Fehler, Weichenstellungen.
-- Keine E-Mail, kein Konto. Die Tabelle liegt im Schema gleisweichen_private und ist über die API NICHT erreichbar.
-- Die App ruft nur die Funktionen gleisweichen_submit und gleisweichen_top im Schema public auf.

create schema if not exists gleisweichen_private;
revoke all on schema gleisweichen_private from public;

create table if not exists gleisweichen_private.score (
  id          bigint generated always as identity primary key,
  level       int  not null check (level between 0 and 99),
  name        text not null check (char_length(name) between 1 and 16),
  ms          int  not null check (ms between 2000 and 21600000),
  miss        int  not null check (miss between 0 and 3),
  sw          int  not null check (sw between 0 and 100000),
  created_at  timestamptz not null default now()
);
create index if not exists score_rank on gleisweichen_private.score (level, miss, ms, sw, created_at);
alter table gleisweichen_private.score enable row level security;
revoke all on all tables in schema gleisweichen_private from public, anon, authenticated;

-- Ergebnis hochladen. Gibt den Platz in der Liste dieses Levels zurück.
-- Reihenfolge: weniger Fehler zuerst, dann schneller, dann weniger Weichenstellungen.
create or replace function public.gleisweichen_submit(p_level int, p_name text, p_ms int, p_miss int, p_sw int)
returns int language plpgsql volatile security definer set search_path = '' as $$
declare
  n text := btrim(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'));
  recent int;
begin
  if char_length(n) < 1 or char_length(n) > 16 then raise exception 'name'; end if;
  -- Bremse gegen Massen-Einträge: höchstens 30 neue Einträge pro Minute insgesamt.
  select count(*) into recent from gleisweichen_private.score where created_at > now() - interval '1 minute';
  if recent >= 30 then raise exception 'busy'; end if;
  insert into gleisweichen_private.score(level, name, ms, miss, sw) values (p_level, n, p_ms, p_miss, p_sw);
  return (select count(*) + 1 from gleisweichen_private.score s
          where s.level = p_level and (s.miss < p_miss
            or (s.miss = p_miss and s.ms < p_ms)
            or (s.miss = p_miss and s.ms = p_ms and s.sw < p_sw)));
end $$;

-- Die besten 20 eines Levels.
create or replace function public.gleisweichen_top(p_level int)
returns table(name text, ms int, miss int, sw int, created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select s.name, s.ms, s.miss, s.sw, s.created_at from gleisweichen_private.score s
  where s.level = p_level
  order by s.miss, s.ms, s.sw, s.created_at
  limit 20
$$;

revoke all on function public.gleisweichen_submit(int, text, int, int, int), public.gleisweichen_top(int) from public;
grant execute on function public.gleisweichen_submit(int, text, int, int, int), public.gleisweichen_top(int) to anon, authenticated;

-- Nützlich für dich (nicht für die App):
-- Einen Eintrag löschen:      delete from gleisweichen_private.score where name = 'Spitzname' and level = 0;
-- Ein Level leeren:           delete from gleisweichen_private.score where level = 0;
-- Alles ansehen:              select * from gleisweichen_private.score order by level, miss, ms;
