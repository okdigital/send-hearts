-- Pfeilwerk: Online-Bestenliste
-- Einmal im Supabase SQL Editor ausführen (Project > SQL Editor > New query > Run). Kann gefahrlos mehrmals laufen.
-- Gespeichert wird nur, was die Spielerin oder der Spieler ausdrücklich hochlädt: Spitzname, Level, Zeit, Leben, Umparken.
-- Keine E-Mail, kein Konto. Die Tabelle liegt im Schema pfeilwerk_private und ist über die API NICHT erreichbar.
-- Die App ruft nur die Funktionen pfeilwerk_submit und pfeilwerk_top im Schema public auf.

create schema if not exists pfeilwerk_private;
revoke all on schema pfeilwerk_private from public;

create table if not exists pfeilwerk_private.score (
  id          bigint generated always as identity primary key,
  level       int  not null check (level between 0 and 99),
  name        text not null check (char_length(name) between 1 and 16),
  ms          int  not null check (ms between 3000 and 21600000),
  hearts      int  not null check (hearts between 1 and 3),
  parks       int           check (parks between 0 and 100000),
  created_at  timestamptz not null default now()
);
create index if not exists score_rank on pfeilwerk_private.score (level, hearts desc, ms, parks, created_at);
alter table pfeilwerk_private.score enable row level security;
revoke all on all tables in schema pfeilwerk_private from public, anon, authenticated;

-- Ergebnis hochladen. Gibt den Platz in der Liste dieses Levels zurück.
create or replace function public.pfeilwerk_submit(p_level int, p_name text, p_ms int, p_hearts int, p_parks int)
returns int language plpgsql volatile security definer set search_path = '' as $$
declare
  n text := btrim(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]]', '', 'g'));
  recent int;
begin
  if char_length(n) < 1 or char_length(n) > 16 then raise exception 'name'; end if;
  -- Bremse gegen Massen-Einträge: höchstens 30 neue Einträge pro Minute insgesamt.
  select count(*) into recent from pfeilwerk_private.score where created_at > now() - interval '1 minute';
  if recent >= 30 then raise exception 'busy'; end if;
  insert into pfeilwerk_private.score(level, name, ms, hearts, parks) values (p_level, n, p_ms, p_hearts, p_parks);
  return (select count(*) + 1 from pfeilwerk_private.score s
          where s.level = p_level and (s.hearts > p_hearts or (s.hearts = p_hearts and s.ms < p_ms)));
end $$;

-- Die besten 20 eines Levels.
create or replace function public.pfeilwerk_top(p_level int)
returns table(name text, ms int, hearts int, parks int, created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select s.name, s.ms, s.hearts, s.parks, s.created_at from pfeilwerk_private.score s
  where s.level = p_level
  order by s.hearts desc, s.ms, s.parks nulls last, s.created_at
  limit 20
$$;

revoke all on function public.pfeilwerk_submit(int, text, int, int, int), public.pfeilwerk_top(int) from public;
grant execute on function public.pfeilwerk_submit(int, text, int, int, int), public.pfeilwerk_top(int) to anon, authenticated;

-- Nützlich für dich (nicht für die App):
-- Einen Eintrag löschen:      delete from pfeilwerk_private.score where name = 'Spitzname' and level = 0;
-- Ein Level leeren:           delete from pfeilwerk_private.score where level = 0;
-- Alles ansehen:              select * from pfeilwerk_private.score order by level, hearts desc, ms;
