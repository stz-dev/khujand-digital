-- Khujand Digital, обновление 6: закрытые ивенты для друзей, участие в ивентах,
-- отзывы со звёздами, фото мест с проверкой жителями и новые контакты.
-- Выполнить один раз после migration_5.sql: SQL Editor → вставить → Run.

-- ---------- Контакты ----------
alter table public.places
  add column telegram text check (telegram ~ '^@?[A-Za-z0-9_]{4,32}$'),
  add column whatsapp text check (whatsapp ~ '^\+?[0-9 ()-]{5,25}$'),
  add column website text check (website ~ '^https?://[^[:space:]<>"]{3,150}$');
grant insert (telegram, whatsapp, website) on public.places to authenticated;

alter table public.events
  add column contact text check (char_length(contact) <= 100),
  add column visibility text not null default 'public' check (visibility in ('public', 'private'));
grant insert (contact, visibility) on public.events to authenticated;

-- ---------- Закрытые ивенты ----------
-- Кого автор пригласил по логину или кто пришёл по ссылке.
create table public.event_invites (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  primary key (event_id, user_id)
);
-- Код ссылки-приглашения читается только через функцию и только автором.
create table public.event_codes (
  event_id uuid primary key references public.events (id) on delete cascade,
  code text not null unique default replace(gen_random_uuid()::text, '-', '')
);
create table public.event_members (
  event_id uuid not null references public.events (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);
alter table public.event_invites enable row level security;
alter table public.event_codes enable row level security;
alter table public.event_members enable row level security;
revoke all on public.event_invites, public.event_codes, public.event_members from anon, authenticated;

create function public.can_see_event(p_id uuid, p_visibility text, p_author uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select p_visibility = 'public'
      or coalesce(p_author = auth.uid(), false)
      or exists (select 1 from public.event_invites i where i.event_id = p_id and i.user_id = auth.uid())
      or public.is_admin()
$$;
grant execute on function public.can_see_event(uuid, text, uuid) to anon, authenticated;

drop policy "read events" on public.events;
create policy "read events" on public.events for select to anon, authenticated
  using (author = auth.uid()
         or (status = 'published' and public.can_see_event(id, visibility, author)));

create function public.my_event(p_id uuid)
returns void language plpgsql stable security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.events
                 where id = p_id and (author = auth.uid() or public.is_admin())) then
    raise exception 'not_yours';
  end if;
end
$$;

-- Ссылка и список приглашённых: только автору.
create function public.event_access(p_id uuid)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare invite text;
begin
  perform public.my_event(p_id);
  insert into public.event_codes (event_id) values (p_id) on conflict do nothing;
  select code into invite from public.event_codes where event_id = p_id;
  return jsonb_build_object('code', invite, 'logins', coalesce((
    select jsonb_agg(split_part(u.email, '@', 1) order by u.email)
    from public.event_invites i join auth.users u on u.id = i.user_id
    where i.event_id = p_id), '[]'::jsonb));
end
$$;

-- Автор задаёт список логинов. Если кого-то убрали, старая ссылка перестаёт работать.
create function public.set_event_invites(p_id uuid, p_logins text[])
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare wanted text[]; found_ids uuid[]; unknown text[]; removed int;
begin
  perform public.my_event(p_id);
  select coalesce(array_agg(distinct x), '{}') into wanted from (
    select ltrim(lower(btrim(l)), '@') as x from unnest(p_logins) l
  ) t where x <> '';
  if cardinality(wanted) > 100 then raise exception 'too_many'; end if;

  select coalesce(array_agg(u.id), '{}') into found_ids from auth.users u
    where u.email = any (select w || '@users.stz-dev.github.io' from unnest(wanted) w);
  select coalesce(array_agg(w), '{}') into unknown from unnest(wanted) w
    where not exists (select 1 from auth.users u where u.email = w || '@users.stz-dev.github.io');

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

-- Вход по ссылке-приглашению.
create function public.join_by_code(p_code text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare target uuid;
begin
  if not public.is_member() then raise exception 'login'; end if;
  select event_id into target from public.event_codes where code = p_code;
  if target is null then raise exception 'bad_invite'; end if;
  insert into public.event_invites (event_id, user_id)
    select target, auth.uid() from public.events
    where id = target and author is distinct from auth.uid()
    on conflict do nothing;
  return target;
end
$$;

-- ---------- Участие ----------
create function public.join_event(p_id uuid, p_going boolean)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare item public.events;
begin
  if not public.is_member() then raise exception 'login'; end if;
  select * into item from public.events where id = p_id and status = 'published';
  if item.id is null or not public.can_see_event(item.id, item.visibility, item.author) then
    raise exception 'not_found';
  end if;
  if item.starts_at < now() - interval '6 hours' then raise exception 'event_over'; end if;
  if p_going then
    insert into public.event_members (event_id, user_id) values (p_id, auth.uid())
      on conflict do nothing;
  else
    delete from public.event_members where event_id = p_id and user_id = auth.uid();
  end if;
  return jsonb_build_object('going', p_going,
    'count', (select count(*) from public.event_members where event_id = p_id));
end
$$;

-- Сколько участвует. Только по ивентам, которые человеку видны.
create function public.event_stats(p_ids uuid[])
returns jsonb language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', e.id,
    'count', (select count(*) from public.event_members m where m.event_id = e.id),
    'going', exists (select 1 from public.event_members m
                     where m.event_id = e.id and m.user_id = auth.uid()))), '[]'::jsonb)
  from public.events e
  where e.id = any (p_ids[1:300]) and public.can_see_event(e.id, e.visibility, e.author)
$$;

-- ---------- Отзывы ----------
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  card_id text not null check (card_id ~ '^[A-Za-z0-9-]{1,64}$'),
  author uuid not null references auth.users (id) on delete cascade,
  stars smallint not null check (stars between 1 and 5),
  body text check (char_length(body) <= 500),
  created_at timestamptz not null default now(),
  unique (card_id, author)
);
-- ---------- Фото мест ----------
create table public.place_photos (
  id uuid primary key default gen_random_uuid(),
  card_id text not null check (card_id ~ '^[A-Za-z0-9-]{1,64}$'),
  author uuid not null references auth.users (id) on delete cascade,
  path text not null unique check (path ~ '^[0-9a-f-]{36}/[0-9a-z-]{1,64}\.(jpg|png|webp)$'),
  status text not null default 'pending' check (status in ('pending', 'published', 'rejected')),
  flagged boolean not null default false, -- ждёт решения модератора
  created_at timestamptz not null default now()
);
create index place_photos_card on public.place_photos (card_id, status);
create table public.photo_votes (
  photo_id uuid not null references public.place_photos (id) on delete cascade,
  voter uuid not null,
  approve boolean not null,
  primary key (photo_id, voter)
);
alter table public.reviews enable row level security;
alter table public.place_photos enable row level security;
alter table public.photo_votes enable row level security;
revoke all on public.reviews, public.place_photos, public.photo_votes from anon, authenticated;

create function public.save_review(p_card text, p_stars int, p_text text default null)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_member() then raise exception 'login'; end if;
  if not public.is_admin()
     and not exists (select 1 from public.reviews where card_id = p_card and author = auth.uid())
     and (select count(*) from public.reviews
          where author = auth.uid() and created_at > now() - interval '1 day') >= 20 then
    raise exception 'too_many';
  end if;
  insert into public.reviews (card_id, author, stars, body)
    values (p_card, auth.uid(), p_stars, nullif(btrim(p_text), ''))
    on conflict (card_id, author)
    do update set stars = excluded.stars, body = excluded.body, created_at = now();
end
$$;

create function public.delete_review(p_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.reviews where id = p_id and (author = auth.uid() or public.is_admin());
  if not found then raise exception 'not_yours'; end if;
end
$$;

-- Всё дополнительное о карточке одним запросом. Номера аккаунтов не отдаются.
create function public.place_extra(p_card text)
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'reviews', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', r.id, 'login', split_part(u.email, '@', 1), 'stars', r.stars,
        'text', r.body, 'date', r.created_at,
        'mine', coalesce(r.author = auth.uid(), false)) order by r.created_at desc)
      from (select * from public.reviews where card_id = p_card
            order by created_at desc limit 100) r
      join auth.users u on u.id = r.author), '[]'::jsonb),
    'photos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', f.id, 'path', f.path, 'status', f.status,
        'mine', coalesce(f.author = auth.uid(), false)) order by f.created_at desc)
      from (select * from public.place_photos
            where card_id = p_card
              and (status = 'published' or (author = auth.uid() and status = 'pending'))
            order by created_at desc limit 40) f), '[]'::jsonb))
$$;

-- Средняя оценка и число отзывов по карточкам.
create function public.ratings()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_object_agg(card_id, jsonb_build_array(average, total)), '{}'::jsonb)
  from (select card_id, round(avg(stars), 1) as average, count(*) as total
        from public.reviews group by card_id order by count(*) desc limit 2000) t
$$;

create function public.add_place_photo(p_card text, p_path text)
returns text language plpgsql security definer set search_path = ''
as $$
declare state text := 'pending';
begin
  if not public.is_member() then raise exception 'login'; end if;
  if split_part(p_path, '/', 1) <> auth.uid()::text then raise exception 'not_yours'; end if;
  if public.is_admin() then
    state := 'published';
  elsif (select count(*) from public.place_photos
         where author = auth.uid() and created_at > now() - interval '1 day') >= 20
     or (select count(*) from public.place_photos
         where author = auth.uid() and card_id = p_card and status <> 'rejected') >= 8 then
    raise exception 'too_many';
  end if;
  insert into public.place_photos (card_id, author, path, status)
    values (p_card, auth.uid(), p_path, state);
  return state;
end
$$;

create function public.delete_place_photo(p_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.place_photos where id = p_id and (author = auth.uid() or public.is_admin());
  if not found then raise exception 'not_yours'; end if;
end
$$;

create function public.photo_queue()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'approvals_needed', (select value from public.app_settings where key = 'approvals_needed'),
    'rejections_needed', (select value from public.app_settings where key = 'rejections_needed'),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', f.id, 'card', f.card_id, 'path', f.path,
        'mine', coalesce(f.author = auth.uid(), false),
        'my_vote', (select v.approve from public.photo_votes v
                    where v.photo_id = f.id and v.voter = auth.uid()),
        'approvals', (select count(*) from public.photo_votes v where v.photo_id = f.id and v.approve),
        'rejections', (select count(*) from public.photo_votes v where v.photo_id = f.id and not v.approve)
      ) order by f.created_at desc)
      from (select * from public.place_photos where status = 'pending' and not flagged
            order by created_at desc limit 100) f), '[]'::jsonb))
$$;

-- Правила те же, что для новых мест: нужное число «да» публикует,
-- голосов «нет» больше порога — решает модератор.
create function public.vote_photo(p_id uuid, p_approve boolean)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare item public.place_photos; yes int; no int; result text := 'pending';
begin
  if not public.is_member() then raise exception 'login'; end if;
  select * into item from public.place_photos where id = p_id for update;
  if item.id is null then raise exception 'not_found'; end if;
  if item.author = auth.uid() then raise exception 'own_item'; end if;
  if item.status <> 'pending' or item.flagged then raise exception 'closed'; end if;
  begin
    insert into public.photo_votes values (p_id, auth.uid(), p_approve);
  exception when unique_violation then
    raise exception 'already_voted';
  end;
  select count(*) filter (where approve), count(*) filter (where not approve)
    into yes, no from public.photo_votes where photo_id = p_id;
  if yes >= (select value from public.app_settings where key = 'approvals_needed') then
    update public.place_photos set status = 'published' where id = p_id;
    result := 'published';
  elsif no > (select value from public.app_settings where key = 'rejections_needed') then
    update public.place_photos set flagged = true where id = p_id;
    result := 'hidden';
  end if;
  return jsonb_build_object('status', result, 'approvals', yes, 'rejections', no);
end
$$;

create function public.admin_photos()
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
begin
  perform public.require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', f.id, 'card', f.card_id, 'path', f.path, 'flagged', f.flagged,
      'approvals', (select count(*) from public.photo_votes v where v.photo_id = f.id and v.approve),
      'rejections', (select count(*) from public.photo_votes v where v.photo_id = f.id and not v.approve)
    ) order by f.flagged desc, f.created_at desc)
    from (select * from public.place_photos where status = 'pending'
          order by flagged desc, created_at desc limit 200) f), '[]'::jsonb);
end
$$;

create function public.admin_set_photo(p_id uuid, p_status text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  perform public.require_admin();
  update public.place_photos set status = p_status, flagged = false where id = p_id;
  if not found then raise exception 'not_found'; end if;
end
$$;

-- ---------- Правки с новыми полями ----------
-- Поле, которого нет в запросе (старое приложение), остаётся прежним.
create or replace function public.update_place(p_id uuid, p jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if p->>'photo' is not null
     and split_part(p->>'photo', '/', 1) <> auth.uid()::text then
    raise exception 'not_yours';
  end if;
  update public.places set
    name = p->>'name', category = p->>'category', address = p->>'address',
    lat = (p->>'lat')::double precision, lng = (p->>'lng')::double precision,
    phone = p->>'phone', instagram = p->>'instagram',
    telegram = case when p ? 'telegram' then p->>'telegram' else telegram end,
    whatsapp = case when p ? 'whatsapp' then p->>'whatsapp' else whatsapp end,
    website = case when p ? 'website' then p->>'website' else website end,
    description = p->>'description', photo = p->>'photo',
    clear_photo = coalesce((p->>'clear_photo')::boolean, false)
  where id = p_id and author = auth.uid() and status <> 'published';
  if not found then raise exception 'not_yours'; end if;
  update public.places set status = 'pending' where id = p_id;
  delete from public.votes where kind = 'place' and item_id = p_id;
end
$$;

create or replace function public.admin_save_place(p_id uuid, p jsonb)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare target uuid := p_id;
begin
  perform public.require_admin();
  if target is null then
    insert into public.places (name, category, address, lat, lng, replaces)
      values (p->>'name', p->>'category', p->>'address',
              (p->>'lat')::double precision, (p->>'lng')::double precision, p->>'replaces')
      returning id into target;
  end if;
  update public.places set
    name = p->>'name', category = p->>'category', address = p->>'address',
    lat = (p->>'lat')::double precision, lng = (p->>'lng')::double precision,
    phone = p->>'phone', instagram = p->>'instagram',
    telegram = case when p ? 'telegram' then p->>'telegram' else telegram end,
    whatsapp = case when p ? 'whatsapp' then p->>'whatsapp' else whatsapp end,
    website = case when p ? 'website' then p->>'website' else website end,
    description = p->>'description', photo = p->>'photo',
    clear_photo = coalesce((p->>'clear_photo')::boolean, false),
    status = 'published', published_at = now()
  where id = target;
  if not found then raise exception 'not_found'; end if;
  return target;
end
$$;

create or replace function public.update_event(p_id uuid, p jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if (p->>'starts_at')::timestamptz > now() + interval '1 year' then
    raise exception 'bad_time';
  end if;
  if p->>'photo' is not null
     and split_part(p->>'photo', '/', 1) <> auth.uid()::text then
    raise exception 'not_yours';
  end if;
  update public.events set
    title = p->>'title',
    starts_at = (p->>'starts_at')::timestamptz,
    place_name = p->>'place_name',
    description = p->>'description',
    lat = (p->>'lat')::double precision,
    lng = (p->>'lng')::double precision,
    photo = p->>'photo',
    contact = case when p ? 'contact' then p->>'contact' else contact end,
    visibility = coalesce(p->>'visibility', visibility)
  where id = p_id and author = auth.uid();
  if not found then raise exception 'not_yours'; end if;
end
$$;

create or replace function public.admin_save_event(p_id uuid, p jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  perform public.require_admin();
  update public.events set
    title = p->>'title', starts_at = (p->>'starts_at')::timestamptz,
    place_name = p->>'place_name', description = p->>'description',
    lat = (p->>'lat')::double precision, lng = (p->>'lng')::double precision,
    photo = p->>'photo',
    contact = case when p ? 'contact' then p->>'contact' else contact end,
    visibility = coalesce(p->>'visibility', visibility)
  where id = p_id;
  if not found then raise exception 'not_found'; end if;
end
$$;

-- ---------- Права на функции ----------
do $$
declare f text;
begin
  foreach f in array array[
    'my_event(uuid)', 'event_access(uuid)', 'set_event_invites(uuid, text[])', 'join_by_code(text)',
    'join_event(uuid, boolean)', 'save_review(text, int, text)', 'delete_review(uuid)',
    'add_place_photo(text, text)', 'delete_place_photo(uuid)', 'vote_photo(uuid, boolean)',
    'admin_photos()', 'admin_set_photo(uuid, text)']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
  foreach f in array array['event_stats(uuid[])', 'place_extra(text)', 'ratings()', 'photo_queue()']
  loop
    execute format('revoke all on function public.%s from public', f);
    execute format('grant execute on function public.%s to anon, authenticated', f);
  end loop;
end $$;

notify pgrst, 'reload schema';
