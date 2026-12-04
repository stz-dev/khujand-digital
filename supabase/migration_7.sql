-- Khujand Digital, обновление 7: вход по почте, жалобы и блокировка,
-- удаление аккаунта, push-уведомления. Выполнить после migration_6.sql.
-- Выполняется один раз: Supabase → SQL Editor → New query → Run.

-- ---------- Профили ----------
-- Логин хранится здесь, а не берётся из почты: почта теперь настоящая.
-- user_metadata человек может менять сам, поэтому ей после регистрации не верим.
create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9_]{3,30}$')
);
alter table public.profiles enable row level security;
revoke all on public.profiles from anon, authenticated;

create function public.make_profile(p_id uuid, p_email text, p_wanted text)
returns void language plpgsql security definer set search_path = ''
as $$
declare base text; name text; n int := 0;
begin
  base := lower(coalesce(
    case when p_email like '%@users.stz-dev.github.io' then split_part(p_email, '@', 1) end,
    p_wanted, split_part(p_email, '@', 1), 'user'));
  base := left(regexp_replace(base, '[^a-z0-9_]', '', 'g'), 20);
  if char_length(base) < 3 then base := 'user'; end if;
  name := base;
  while exists (select 1 from public.profiles where username = name) loop
    n := n + 1;
    name := base || '_' || n;
  end loop;
  insert into public.profiles values (p_id, name) on conflict (user_id) do nothing;
end
$$;
revoke all on function public.make_profile(uuid, text, text) from public, anon, authenticated;

-- Сначала служебные аккаунты: их логин уже виден людям и не должен измениться.
do $$
declare u record;
begin
  for u in select id, email, to_jsonb(x) -> 'raw_user_meta_data' ->> 'username' as wanted
           from auth.users x
           order by (email not like '%@users.stz-dev.github.io'), email
  loop
    perform public.make_profile(u.id, u.email, u.wanted);
  end loop;
end $$;

create function public.on_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  perform public.make_profile(new.id, new.email, to_jsonb(new) -> 'raw_user_meta_data' ->> 'username');
  return new;
end
$$;
create trigger khujand_profile after insert on auth.users
  for each row execute function public.on_new_user();

create function public.username_free(p_name text)
returns boolean language sql stable security definer set search_path = ''
as $$ select not exists (select 1 from public.profiles where username = lower(btrim(p_name))) $$;

-- ---------- Блокировка нарушителей ----------
create table public.blocked_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.blocked_users enable row level security;
revoke all on public.blocked_users from anon, authenticated;

create function public.is_blocked()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.blocked_users where user_id = auth.uid()) $$;
grant execute on function public.is_blocked() to anon, authenticated;

create function public.require_active()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if public.is_blocked() then raise exception 'blocked'; end if;
  return new;
end
$$;

create trigger b_active_places before insert or update on public.places
  for each row execute function public.require_active();
create trigger b_active_events before insert or update on public.events
  for each row execute function public.require_active();
create trigger b_active_votes before insert on public.votes
  for each row execute function public.require_active();
create trigger b_active_reviews before insert or update on public.reviews
  for each row execute function public.require_active();
create trigger b_active_photos before insert on public.place_photos
  for each row execute function public.require_active();
create trigger b_active_photo_votes before insert on public.photo_votes
  for each row execute function public.require_active();
create trigger b_active_members before insert on public.event_members
  for each row execute function public.require_active();
create trigger b_active_invites before insert on public.event_invites
  for each row execute function public.require_active();

create policy "active users upload" on storage.objects
  as restrictive for insert to authenticated
  with check (bucket_id <> 'photos' or not public.is_blocked());
-- Свои файлы можно найти и удалить: это нужно при удалении аккаунта.
create policy "list own photos" on storage.objects for select to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "delete own photos" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- Кто я: логин и не заблокирован ли.
create function public.my_profile()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'username', (select username from public.profiles where user_id = auth.uid()),
    'blocked', public.is_blocked())
$$;

-- ---------- Логины берутся из профиля ----------
create or replace function public.event_access(p_id uuid)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare invite text;
begin
  perform public.my_event(p_id);
  insert into public.event_codes (event_id) values (p_id) on conflict do nothing;
  select code into invite from public.event_codes where event_id = p_id;
  return jsonb_build_object('code', invite, 'logins', coalesce((
    select jsonb_agg(p.username order by p.username)
    from public.event_invites i join public.profiles p on p.user_id = i.user_id
    where i.event_id = p_id), '[]'::jsonb));
end
$$;

create or replace function public.set_event_invites(p_id uuid, p_logins text[])
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare wanted text[]; found_ids uuid[]; unknown text[]; removed int;
begin
  perform public.my_event(p_id);
  select coalesce(array_agg(distinct x), '{}') into wanted from (
    select ltrim(lower(btrim(l)), '@') as x from unnest(p_logins) l
  ) t where x <> '';
  if cardinality(wanted) > 100 then raise exception 'too_many'; end if;

  select coalesce(array_agg(user_id), '{}') into found_ids from public.profiles
    where username = any (wanted);
  select coalesce(array_agg(w), '{}') into unknown from unnest(wanted) w
    where not exists (select 1 from public.profiles where username = w);

  delete from public.event_invites where event_id = p_id and not (user_id = any (found_ids));
  get diagnostics removed = row_count;
  if removed > 0 then delete from public.event_codes where event_id = p_id; end if;
  insert into public.event_invites (event_id, user_id)
    select p_id, x from unnest(found_ids) x
    where x is distinct from (select author from public.events where id = p_id)
    on conflict do nothing;
  return jsonb_build_object('unknown', to_jsonb(unknown)) || public.event_access(p_id);
end
$$;

-- ---------- Жалобы ----------
alter table public.reviews add column hidden boolean not null default false;

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('card', 'event', 'review', 'photo')),
  item_id text not null check (item_id ~ '^[A-Za-z0-9-]{1,64}$'),
  reporter uuid not null references auth.users (id) on delete cascade,
  reason text not null check (reason in ('spam', 'abuse', 'wrong', 'other')),
  note text check (char_length(note) <= 300),
  resolved boolean not null default false,
  created_at timestamptz not null default now(),
  unique (kind, item_id, reporter)
);
alter table public.reports enable row level security;
revoke all on public.reports from anon, authenticated;
create trigger b_active_reports before insert or update on public.reports
  for each row execute function public.require_active();

insert into public.app_settings values ('reports_to_hide', 3) on conflict do nothing;

-- Автор того, на что жалуются (для карточек каталога автора нет).
create function public.item_author(p_kind text, p_item text)
returns uuid language plpgsql stable security definer set search_path = ''
as $$
declare who uuid;
begin
  if p_kind = 'review' then
    select author into who from public.reviews where id::text = p_item;
  elsif p_kind = 'photo' then
    select author into who from public.place_photos where id::text = p_item;
  elsif p_kind = 'event' then
    select author into who from public.events where id::text = p_item;
  elsif p_item like 'user-%' then
    select author into who from public.places where id::text = substr(p_item, 6);
  end if;
  return who;
end
$$;
revoke all on function public.item_author(text, text) from public, anon, authenticated;

create function public.report_item(p_kind text, p_item text, p_reason text, p_note text default null)
returns void language plpgsql security definer set search_path = ''
as $$
declare total int;
begin
  if not public.is_member() then raise exception 'login'; end if;
  if (p_kind = 'review' and not exists (select 1 from public.reviews where id::text = p_item))
     or (p_kind = 'photo' and not exists (select 1 from public.place_photos where id::text = p_item))
     or (p_kind = 'event' and not exists (select 1 from public.events e
           where e.id::text = p_item and public.can_see_event(e.id, e.visibility, e.author))) then
    raise exception 'not_found';
  end if;
  if public.item_author(p_kind, p_item) = auth.uid() then raise exception 'own_item'; end if;
  if (select count(*) from public.reports
      where reporter = auth.uid() and created_at > now() - interval '1 day') >= 20 then
    raise exception 'too_many';
  end if;
  begin
    insert into public.reports (kind, item_id, reporter, reason, note)
      values (p_kind, p_item, auth.uid(), p_reason, nullif(left(btrim(p_note), 300), ''));
  exception when unique_violation then
    raise exception 'already_reported';
  end;
  -- Несколько разных людей: отзыв или фото скрываются до решения модератора.
  select count(*) into total from public.reports
    where kind = p_kind and item_id = p_item and not resolved;
  if total >= (select value from public.app_settings where key = 'reports_to_hide') then
    if p_kind = 'review' then
      update public.reviews set hidden = true where id::text = p_item;
    elsif p_kind = 'photo' then
      update public.place_photos set status = 'pending', flagged = true where id::text = p_item;
    end if;
  end if;
end
$$;

-- Скрытые жалобами отзывы не показываются и не входят в оценку.
create or replace function public.place_extra(p_card text)
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'reviews', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', r.id, 'login', p.username, 'stars', r.stars,
        'text', r.body, 'date', r.created_at,
        'mine', coalesce(r.author = auth.uid(), false)) order by r.created_at desc)
      from (select * from public.reviews
            where card_id = p_card and (not hidden or author = auth.uid())
            order by created_at desc limit 100) r
      join public.profiles p on p.user_id = r.author), '[]'::jsonb),
    'photos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', f.id, 'path', f.path, 'status', f.status,
        'mine', coalesce(f.author = auth.uid(), false)) order by f.created_at desc)
      from (select * from public.place_photos
            where card_id = p_card
              and (status = 'published' or (author = auth.uid() and status = 'pending'))
            order by created_at desc limit 40) f), '[]'::jsonb))
$$;

create or replace function public.ratings()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_object_agg(card_id, jsonb_build_array(average, total)), '{}'::jsonb)
  from (select card_id, round(avg(stars), 1) as average, count(*) as total
        from public.reviews where not hidden
        group by card_id order by count(*) desc limit 2000) t
$$;

-- Непроверенные фото видят только вошедшие: гостю отдаётся лишь их число.
create or replace function public.photo_queue()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'approvals_needed', (select value from public.app_settings where key = 'approvals_needed'),
    'rejections_needed', (select value from public.app_settings where key = 'rejections_needed'),
    'waiting', (select count(*) from public.place_photos where status = 'pending' and not flagged),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', f.id, 'card', f.card_id, 'path', f.path,
        'mine', coalesce(f.author = auth.uid(), false),
        'my_vote', (select v.approve from public.photo_votes v
                    where v.photo_id = f.id and v.voter = auth.uid()),
        'approvals', (select count(*) from public.photo_votes v where v.photo_id = f.id and v.approve),
        'rejections', (select count(*) from public.photo_votes v where v.photo_id = f.id and not v.approve)
      ) order by f.created_at desc)
      from (select * from public.place_photos
            where status = 'pending' and not flagged and public.is_member()
            order by created_at desc limit 100) f), '[]'::jsonb))
$$;

-- ---------- Модератор ----------
create function public.admin_reports()
returns jsonb language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_admin() then raise exception 'not_admin'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'kind', g.kind, 'item', g.item_id, 'count', g.total,
      'reasons', g.reasons, 'notes', g.notes,
      'author', (select username from public.profiles
                 where user_id = public.item_author(g.kind, g.item_id)),
      'text', case g.kind
        when 'review' then (select coalesce(body, stars || '★') from public.reviews where id::text = g.item_id)
        when 'event' then (select title from public.events where id::text = g.item_id)
        when 'card' then (select name from public.places where 'user-' || id::text = g.item_id)
      end,
      'path', case when g.kind = 'photo'
        then (select path from public.place_photos where id::text = g.item_id) end,
      'card', case g.kind
        when 'card' then g.item_id
        when 'review' then (select card_id from public.reviews where id::text = g.item_id)
        when 'photo' then (select card_id from public.place_photos where id::text = g.item_id)
      end
    ) order by g.last desc)
    from (select kind, item_id, count(*) as total, max(created_at) as last,
                 jsonb_agg(distinct reason) as reasons,
                 coalesce(jsonb_agg(note) filter (where note is not null), '[]'::jsonb) as notes
          from public.reports where not resolved
          group by kind, item_id order by max(created_at) desc limit 100) g), '[]'::jsonb);
end
$$;

create function public.block_author(p_user uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if p_user is null then raise exception 'not_found'; end if;
  if exists (select 1 from public.admins where user_id = p_user) then
    raise exception 'is_admin';
  end if;
  insert into public.blocked_users (user_id) values (p_user) on conflict do nothing;
  -- Всё написанное нарушителем скрывается.
  update public.reviews set hidden = true where author = p_user;
  update public.place_photos set status = 'rejected' where author = p_user;
  update public.events set status = 'rejected' where author = p_user;
  update public.places set status = 'rejected' where author = p_user and status = 'pending';
  delete from public.device_tokens where user_id = p_user;
end
$$;
revoke all on function public.block_author(uuid) from public, anon, authenticated;

-- p_action: dismiss (всё в порядке), delete (убрать), block (убрать и заблокировать автора).
create function public.admin_resolve(p_kind text, p_item text, p_action text)
returns void language plpgsql security definer set search_path = ''
as $$
declare who uuid;
begin
  if not public.is_admin() then raise exception 'not_admin'; end if;
  who := public.item_author(p_kind, p_item);
  if p_action = 'dismiss' then
    if p_kind = 'review' then
      update public.reviews set hidden = false where id::text = p_item;
    elsif p_kind = 'photo' then
      update public.place_photos set status = 'published', flagged = false
        where id::text = p_item and flagged;
    end if;
  elsif p_action in ('delete', 'block') then
    if p_kind = 'review' then
      delete from public.reviews where id::text = p_item;
    elsif p_kind = 'photo' then
      update public.place_photos set status = 'rejected', flagged = false where id::text = p_item;
    elsif p_kind = 'event' then
      update public.events set status = 'rejected' where id::text = p_item;
    else
      update public.places set status = 'rejected' where 'user-' || id::text = p_item;
      insert into public.hidden_cards (card_id) values (p_item) on conflict do nothing;
    end if;
    if p_action = 'block' then perform public.block_author(who); end if;
  else
    raise exception 'bad_action';
  end if;
  update public.reports set resolved = true where kind = p_kind and item_id = p_item;
end
$$;

create function public.admin_blocked()
returns jsonb language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_admin() then raise exception 'not_admin'; end if;
  return coalesce((select jsonb_agg(p.username order by b.created_at desc)
    from public.blocked_users b join public.profiles p on p.user_id = b.user_id), '[]'::jsonb);
end
$$;

create function public.admin_block(p_login text, p_blocked boolean)
returns void language plpgsql security definer set search_path = ''
as $$
declare who uuid;
begin
  if not public.is_admin() then raise exception 'not_admin'; end if;
  select user_id into who from public.profiles
    where username = ltrim(lower(btrim(p_login)), '@');
  if who is null then raise exception 'not_found'; end if;
  if p_blocked then
    perform public.block_author(who);
  else
    delete from public.blocked_users where user_id = who;
  end if;
end
$$;

-- ---------- Удаление аккаунта ----------
-- Свои файлы приложение удаляет до вызова. Опубликованные места остаются в
-- каталоге без связи с человеком; всё остальное удаляется.
create function public.delete_my_account()
returns void language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid(); nobody uuid := '00000000-0000-0000-0000-000000000000';
begin
  if not public.is_member() then raise exception 'login'; end if;
  if public.is_admin() and (select count(*) from public.admins) = 1 then
    raise exception 'last_admin';
  end if;
  -- Служебное изменение: проверки «кто меняет» здесь не нужны.
  perform set_config('khujand.deleting', 'on', true);
  delete from public.votes where voter = me;
  delete from public.photo_votes where voter = me;
  delete from public.events where author = me;
  delete from public.places where author = me and status <> 'published';
  update public.places set author = nobody,
         photo = case when photo like me::text || '/%' then null else photo end
    where author = me;
  delete from auth.users where id = me;
end
$$;

-- Заблокированный тоже вправе удалить свой аккаунт.
create or replace function public.require_active()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if public.is_blocked() and coalesce(current_setting('khujand.deleting', true), '') <> 'on' then
    raise exception 'blocked';
  end if;
  return new;
end
$$;

-- ---------- Push-уведомления ----------
create table public.device_tokens (
  token text primary key check (char_length(token) between 20 and 4096),
  user_id uuid references auth.users (id) on delete cascade,
  lang text not null default 'ru' check (lang in ('ru', 'tg', 'en')),
  news boolean not null default false, -- сообщать о новых ивентах
  updated_at timestamptz not null default now()
);
create table public.push_outbox (
  id bigint generated always as identity primary key,
  key text not null unique, -- один и тот же повод не отправляется дважды
  kind text not null check (kind in ('new', 'invite', 'day', 'hour')),
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid references auth.users (id) on delete cascade, -- null: всем подписчикам
  created_at timestamptz not null default now(),
  sent_at timestamptz
);
alter table public.device_tokens enable row level security;
alter table public.push_outbox enable row level security;
revoke all on public.device_tokens, public.push_outbox from anon, authenticated;

create function public.save_device(p_token text, p_lang text, p_news boolean)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.device_tokens where token = p_token)
     and (select count(*) from public.device_tokens
          where updated_at > now() - interval '1 hour') >= 500 then
    raise exception 'too_many';
  end if;
  insert into public.device_tokens (token, user_id, lang, news)
    values (p_token, auth.uid(), p_lang, p_news)
    on conflict (token) do update
    set user_id = excluded.user_id, lang = excluded.lang, news = excluded.news, updated_at = now();
end
$$;

create function public.delete_device(p_token text)
returns void language sql security definer set search_path = ''
as $$ delete from public.device_tokens where token = p_token $$;

create function public.push_new_event()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    -- Правка уже опубликованного ивента — не новость.
    if old.status = 'published' and old.visibility = 'public' then return new; end if;
  end if;
  if new.status = 'published' and new.visibility = 'public' and new.starts_at > now() then
    insert into public.push_outbox (key, kind, event_id)
      values ('new:' || new.id, 'new', new.id) on conflict (key) do nothing;
  end if;
  return new;
end
$$;
create trigger khujand_push_event after insert or update on public.events
  for each row execute function public.push_new_event();

create function public.push_invite()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  -- Кто сам открыл ссылку, того извещать незачем.
  if new.user_id is distinct from auth.uid() then
    insert into public.push_outbox (key, kind, event_id, user_id)
      values ('invite:' || new.event_id || ':' || new.user_id, 'invite', new.event_id, new.user_id)
      on conflict (key) do nothing;
  end if;
  return new;
end
$$;
create trigger khujand_push_invite after insert on public.event_invites
  for each row execute function public.push_invite();

-- Напоминания тем, кто нажал «Участвовать»: за сутки и за два часа.
create function public.enqueue_reminders()
returns void language sql security definer set search_path = ''
as $$
  insert into public.push_outbox (key, kind, event_id, user_id)
  select w.kind || ':' || e.id || ':' || m.user_id || ':' || extract(epoch from e.starts_at)::bigint,
         w.kind, e.id, m.user_id
  from public.events e
  join public.event_members m on m.event_id = e.id
  cross join lateral (select case
    when e.starts_at <= now() + interval '2 hours' then 'hour' else 'day' end as kind) w
  where e.status = 'published' and e.starts_at > now()
    and e.starts_at <= now() + interval '24 hours'
    and (e.visibility = 'public' or e.author = m.user_id
         or exists (select 1 from public.event_invites i
                    where i.event_id = e.id and i.user_id = m.user_id))
  on conflict (key) do nothing
$$;

-- Забирает очередную порцию сообщений. Вызывает только функция отправки.
create function public.take_push()
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare result jsonb;
begin
  perform public.enqueue_reminders();
  with batch as (
    update public.push_outbox set sent_at = now()
    where id in (select id from public.push_outbox where sent_at is null
                 order by id limit 20 for update skip locked)
    returning *
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'kind', b.kind, 'event', e.id, 'title', e.title, 'place', e.place_name,
      'starts', e.starts_at, 'token', d.token, 'lang', d.lang)), '[]'::jsonb)
    into result
  from batch b
  join public.events e on e.id = b.event_id and e.status = 'published' and e.starts_at > now()
  join public.device_tokens d on case
    when b.user_id is null then d.news and d.user_id is distinct from e.author
    else d.user_id = b.user_id end
  where b.created_at > now() - interval '2 days';
  delete from public.push_outbox where sent_at < now() - interval '30 days';
  return result;
end
$$;

-- Пароль, по которому расписание вызывает функцию отправки. Создаётся сам.
insert into public.secrets (key, value)
  values ('push_secret', replace(gen_random_uuid()::text, '-', ''))
  on conflict (key) do nothing;

create function public.push_secret()
returns text language sql stable security definer set search_path = ''
as $$ select value from public.secrets where key = 'push_secret' $$;

-- ---------- Права на функции ----------
do $$
declare f text;
begin
  foreach f in array array[
    'my_profile()', 'report_item(text, text, text, text)', 'admin_reports()',
    'admin_resolve(text, text, text)', 'admin_blocked()', 'admin_block(text, boolean)',
    'delete_my_account()']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
  foreach f in array array['username_free(text)', 'save_device(text, text, boolean)', 'delete_device(text)']
  loop
    execute format('revoke all on function public.%s from public', f);
    execute format('grant execute on function public.%s to anon, authenticated', f);
  end loop;
  foreach f in array array['take_push()', 'push_secret()', 'enqueue_reminders()']
  loop
    execute format('revoke all on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;

notify pgrst, 'reload schema';
