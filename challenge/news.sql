-- Herzensspiele: Nachricht an alle (Banner auf der Startseite)
-- Voraussetzung: challenge/supabase-setup.sql und challenge/admin.sql wurden schon ausgeführt.
-- Einmal komplett im Supabase SQL Editor ausführen. Mehrfaches Ausführen schadet nicht.
-- Es gilt dasselbe Admin-Passwort wie für die Challenge-Runden (inkl. Sperre nach Fehlversuchen).

create table if not exists challenge_private.news (
  id         int primary key default 1 check (id = 1),
  nid        text not null,
  body       text not null,
  link_url   text,
  link_text  text,
  ends_at    timestamptz,
  active     boolean not null default true,
  created_at timestamptz not null default now()
);
alter table challenge_private.news enable row level security;
revoke all on challenge_private.news from public, anon, authenticated;

-- Admin-Aktionen für die Nachricht. Antwort immer {ok: true, ...} oder {ok: false, error: '...'}.
--   get   : aktuelle Nachricht
--   set   : {body, link_url, link_text, ends_at} neue Nachricht (ersetzt die alte, erscheint bei allen neu)
--   clear : Nachricht zurückziehen
create or replace function public.news_admin(p_token text, p_action text, p_data jsonb default '{}'::jsonb) returns jsonb
language plpgsql volatile security definer set search_path = '' as $$
declare chk text; d jsonb := coalesce(p_data, '{}'::jsonb); b text; u text; lt text; e timestamptz; n challenge_private.news;
begin
  chk := challenge_private.admin_check(p_token);
  if chk <> 'ok' then return jsonb_build_object('ok', false, 'error', chk); end if;

  if p_action = 'get' then
    select * into n from challenge_private.news where id = 1;
    if n.id is null then return jsonb_build_object('ok', true, 'news', null); end if;
    return jsonb_build_object('ok', true, 'news', jsonb_build_object('id', n.nid, 'body', n.body,
      'link_url', n.link_url, 'link_text', n.link_text, 'ends_at', n.ends_at, 'created_at', n.created_at,
      'active', n.active and (n.ends_at is null or n.ends_at > now())));
  end if;

  if p_action = 'set' then
    b := btrim(coalesce(d->>'body', ''));
    u := nullif(btrim(coalesce(d->>'link_url', '')), '');
    lt := nullif(btrim(coalesce(d->>'link_text', '')), '');
    if char_length(b) < 1 or char_length(b) > 280 then return jsonb_build_object('ok', false, 'error', 'body'); end if;
    if u is not null and (u !~ '^https://[^\s<>"]+$' or char_length(u) > 300) then
      return jsonb_build_object('ok', false, 'error', 'link_url');
    end if;
    if char_length(coalesce(lt, '')) > 40 then return jsonb_build_object('ok', false, 'error', 'link_text'); end if;
    e := null;
    if nullif(btrim(coalesce(d->>'ends_at', '')), '') is not null then
      begin e := (d->>'ends_at')::timestamptz; exception when others then e := null; end;
      if e is null or e <= now() or e > now() + interval '1 year' then
        return jsonb_build_object('ok', false, 'error', 'ends_at');
      end if;
    end if;
    insert into challenge_private.news (id, nid, body, link_url, link_text, ends_at, active, created_at)
    values (1, replace(gen_random_uuid()::text, '-', ''), b, u, case when u is null then null else lt end, e, true, now())
    on conflict (id) do update set nid = excluded.nid, body = excluded.body, link_url = excluded.link_url,
      link_text = excluded.link_text, ends_at = excluded.ends_at, active = true, created_at = now();
    return jsonb_build_object('ok', true);
  end if;

  if p_action = 'clear' then
    update challenge_private.news set active = false where id = 1;
    return jsonb_build_object('ok', true);
  end if;

  return jsonb_build_object('ok', false, 'error', 'action');
end $$;

-- Öffentlich: liefert nur die aktive Nachricht (oder {active: false}).
create or replace function public.news_info() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare n challenge_private.news;
begin
  select * into n from challenge_private.news where id = 1;
  if n.id is null or not n.active or (n.ends_at is not null and n.ends_at <= now()) then
    return jsonb_build_object('active', false);
  end if;
  return jsonb_build_object('active', true, 'id', n.nid, 'body', n.body,
    'link_url', n.link_url, 'link_text', n.link_text, 'ends_at', n.ends_at);
end $$;

revoke all on function public.news_admin(text, text, jsonb) from public;
grant execute on function public.news_admin(text, text, jsonb) to anon, authenticated;
revoke all on function public.news_info() from public;
grant execute on function public.news_info() to anon, authenticated;
