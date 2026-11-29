-- Khujand Digital: места, ивенты и проверка жителями.
-- Выполнить один раз: Supabase → SQL Editor → New query → Run.
-- Также включить: Authentication → Sign In / Providers → Anonymous sign-ins.

create table public.app_settings (
  key text primary key,
  value int not null check (value > 0)
);
-- Сколько людей (кроме автора) должны одобрить или отклонить.
insert into public.app_settings values
  ('approvals_needed', 3), ('rejections_needed', 3);

create table public.places (
  id uuid primary key default gen_random_uuid(),
  author uuid not null default auth.uid(),
  created_at timestamptz not null default now(),
  published_at timestamptz,
  status text not null default 'pending'
    check (status in ('pending', 'published', 'rejected')),
  name text not null check (char_length(btrim(name)) between 2 and 80),
  category text not null
    check (category in ('food', 'coffee', 'friends', 'shop', 'service')),
  address text check (char_length(address) <= 200),
  lat double precision,
  lng double precision,
  phone text check (char_length(phone) <= 30),
  instagram text check (instagram ~ '^@?[A-Za-z0-9._]{1,30}$'),
  description text check (char_length(description) <= 500),
  check ((lat is not null and lng is not null)
         or char_length(btrim(coalesce(address, ''))) >= 5),
  check ((lat is null) = (lng is null)),
  check (lat is null or (lat between 40.18 and 40.40 and lng between 69.50 and 69.80))
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  author uuid not null default auth.uid(),
  created_at timestamptz not null default now(),
  published_at timestamptz,
  status text not null default 'pending'
    check (status in ('pending', 'published', 'rejected')),
  title text not null check (char_length(btrim(title)) between 3 and 100),
  starts_at timestamptz not null,
  place_name text not null check (char_length(btrim(place_name)) between 2 and 120),
  lat double precision,
  lng double precision,
  description text check (char_length(description) <= 800),
  check ((lat is null) = (lng is null)),
  check (lat is null or (lat between 40.18 and 40.40 and lng between 69.50 and 69.80))
);
create index events_published on public.events (status, published_at);

create table public.votes (
  kind text not null check (kind in ('place', 'event')),
  item_id uuid not null,
  voter uuid not null,
  approve boolean not null,
  created_at timestamptz not null default now(),
  primary key (kind, item_id, voter)
);

alter table public.app_settings enable row level security;
alter table public.places enable row level security;
alter table public.events enable row level security;
alter table public.votes enable row level security;

-- Всё закрыто, кроме перечисленного ниже. Голоса напрямую не читаются.
revoke all on public.app_settings, public.places, public.events, public.votes
  from anon, authenticated;

grant select on public.places, public.events to anon, authenticated;
grant insert (name, category, address, lat, lng, phone, instagram, description)
  on public.places to authenticated;
grant insert (title, starts_at, place_name, lat, lng, description)
  on public.events to authenticated;

-- Все видят опубликованное; автор видит и свои заявки.
create policy "read places" on public.places for select
  to anon, authenticated using (status = 'published' or author = auth.uid());
create policy "add places" on public.places for insert
  to authenticated with check (author = auth.uid() and status = 'pending');
create policy "read events" on public.events for select
  to anon, authenticated using (status = 'published' or author = auth.uid());
create policy "add events" on public.events for insert
  to authenticated with check (author = auth.uid() and status = 'pending');

-- Защита от потока: 10 заявок в сутки с человека и 100 в час всего.
create function public.guard_new_item()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare mine int; hourly int;
begin
  new.created_at := now();
  new.published_at := null;
  select count(*) into mine from (
    select 1 from public.places where author = new.author and created_at > now() - interval '1 day'
    union all
    select 1 from public.events where author = new.author and created_at > now() - interval '1 day'
  ) t;
  select count(*) into hourly from (
    select 1 from public.places where created_at > now() - interval '1 hour'
    union all
    select 1 from public.events where created_at > now() - interval '1 hour'
  ) t;
  if mine >= 10 or hourly >= 100 then
    raise exception 'too_many';
  end if;
  return new;
end
$$;

create function public.guard_new_event_time()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if new.starts_at < now() - interval '1 hour'
     or new.starts_at > now() + interval '1 year' then
    raise exception 'bad_time';
  end if;
  return new;
end
$$;

create trigger guard_places before insert on public.places
  for each row execute function public.guard_new_item();
create trigger guard_events before insert on public.events
  for each row execute function public.guard_new_item();
create trigger guard_event_time before insert on public.events
  for each row execute function public.guard_new_event_time();

-- Очередь проверки: всё ожидающее, с числом голосов, без личности автора.
create function public.review_queue()
returns jsonb language sql stable security definer set search_path = ''
as $$
  with items as (
    select 'place'::text as kind, p.id, p.author, p.created_at,
           p.name as title,
           to_jsonb(p) - 'author' as data
    from public.places p where p.status = 'pending'
    union all
    select 'event', e.id, e.author, e.created_at, e.title,
           to_jsonb(e) - 'author'
    from public.events e
    where e.status = 'pending' and e.starts_at > now() - interval '1 day'
  )
  select jsonb_build_object(
    'approvals_needed',
      (select value from public.app_settings where key = 'approvals_needed'),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'kind', i.kind, 'id', i.id, 'title', i.title, 'data', i.data,
        'mine', coalesce(i.author = auth.uid(), false),
        'my_vote', (select v.approve from public.votes v
                    where v.kind = i.kind and v.item_id = i.id and v.voter = auth.uid()),
        'approvals', (select count(*) from public.votes v
                      where v.kind = i.kind and v.item_id = i.id and v.approve),
        'rejections', (select count(*) from public.votes v
                       where v.kind = i.kind and v.item_id = i.id and not v.approve)
      ) order by i.created_at desc)
      from (select * from items order by created_at desc limit 100) i
    ), '[]'::jsonb)
  )
$$;

-- Голос. Автор не может голосовать за своё; один человек — один голос.
create function public.cast_vote(p_kind text, p_item uuid, p_approve boolean)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  owner uuid;
  state text;
  yes int;
  no int;
begin
  if me is null then raise exception 'sign_in'; end if;
  if p_kind = 'place' then
    select author, status into owner, state
      from public.places where id = p_item for update;
  elsif p_kind = 'event' then
    select author, status into owner, state
      from public.events where id = p_item for update;
  end if;
  if owner is null then raise exception 'not_found'; end if;
  if owner = me then raise exception 'own_item'; end if;
  if state <> 'pending' then raise exception 'closed'; end if;

  begin
    insert into public.votes (kind, item_id, voter, approve)
      values (p_kind, p_item, me, p_approve);
  exception when unique_violation then
    raise exception 'already_voted';
  end;

  select count(*) filter (where approve), count(*) filter (where not approve)
    into yes, no from public.votes where kind = p_kind and item_id = p_item;

  if yes >= (select value from public.app_settings where key = 'approvals_needed') then
    state := 'published';
  elsif no >= (select value from public.app_settings where key = 'rejections_needed') then
    state := 'rejected';
  end if;

  if state <> 'pending' then
    if p_kind = 'place' then
      update public.places set status = state,
        published_at = case when state = 'published' then now() end
        where id = p_item;
    else
      update public.events set status = state,
        published_at = case when state = 'published' then now() end
        where id = p_item;
    end if;
  end if;

  return jsonb_build_object('status', state, 'approvals', yes, 'rejections', no);
end
$$;

revoke all on function public.review_queue() from public;
revoke all on function public.cast_vote(text, uuid, boolean) from public;
revoke all on function public.guard_new_item() from public;
grant execute on function public.review_queue() to anon, authenticated;
grant execute on function public.cast_vote(text, uuid, boolean) to authenticated;

-- Админу: удалить неподходящее можно в Table Editor.
