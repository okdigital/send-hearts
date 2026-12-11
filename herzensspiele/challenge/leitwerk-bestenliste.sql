-- Leitwerk: Online-Bestenliste
-- Einmal im Supabase SQL Editor ausführen (Project > SQL Editor > New query > Run). Kann gefahrlos mehrmals laufen.
-- Gespeichert wird nur, was die Spielerin oder der Spieler ausdrücklich hochlädt: Spitzname, Level, Zeit, Drehungen.
-- Keine E-Mail, kein Konto. Die Tabelle liegt im Schema leitwerk_private und ist über die API NICHT erreichbar.
-- Die App ruft nur die Funktionen leitwerk_submit und leitwerk_top im Schema public auf.

create schema if not exists leitwerk_private;
revoke all on schema leitwerk_private from public;

create table if not exists leitwerk_private.score (
  id          bigint generated always as identity primary key,
  level       int  not null check (level between 0 and 99),
  name        text not null check (char_length(name) between 1 and 16),
  ms          int  not null check (ms between 2000 and 21600000),
  rot         int  not null check (rot between 0 and 100000),
  created_at  timestamptz not null default now()
);
create index if not exists score_rank on leitwerk_private.score (level, ms, rot, created_at);
alter table leitwerk_private.score enable row level security;
revoke all on all tables in schema leitwerk_private from public, anon, authenticated;

-- Ergebnis hochladen. Gibt den Platz in der Liste dieses Levels zurück.
create or replace function public.leitwerk_submit(p_level int, p_name text, p_ms int, p_rot int)
returns int language plpgsql volatile security definer set search_path = '' as $$
declare
  n text := btrim(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'));
  recent int;
begin
  if char_length(n) < 1 or char_length(n) > 16 then raise exception 'name'; end if;
  -- Bremse gegen Massen-Einträge: höchstens 30 neue Einträge pro Minute insgesamt.
  select count(*) into recent from leitwerk_private.score where created_at > now() - interval '1 minute';
  if recent >= 30 then raise exception 'busy'; end if;
  insert into leitwerk_private.score(level, name, ms, rot) values (p_level, n, p_ms, p_rot);
  return (select count(*) + 1 from leitwerk_private.score s
          where s.level = p_level and (s.ms < p_ms or (s.ms = p_ms and s.rot < p_rot)));
end $$;

-- Die besten 20 eines Levels.
create or replace function public.leitwerk_top(p_level int)
returns table(name text, ms int, rot int, created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select s.name, s.ms, s.rot, s.created_at from leitwerk_private.score s
  where s.level = p_level
  order by s.ms, s.rot, s.created_at
  limit 20
$$;

revoke all on function public.leitwerk_submit(int, text, int, int), public.leitwerk_top(int) from public;
grant execute on function public.leitwerk_submit(int, text, int, int), public.leitwerk_top(int) to anon, authenticated;

-- Nützlich für dich (nicht für die App):
-- Einen Eintrag löschen:      delete from leitwerk_private.score where name = 'Spitzname' and level = 0;
-- Ein Level leeren:           delete from leitwerk_private.score where level = 0;
-- Alles ansehen:              select * from leitwerk_private.score order by level, ms;
