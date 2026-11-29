-- Khujand Digital, обновление 2: правки карточек, фото, ивенты без проверки.
-- Выполнить один раз после schema.sql: SQL Editor → вставить → Run.

-- Новая категория «Учёба и коворкинги».
alter table public.places drop constraint places_category_check;
alter table public.places add constraint places_category_check
  check (category in ('food', 'coffee', 'friends', 'shop', 'service', 'space'));

-- Фото и правки существующих карточек.
alter table public.places
  add column photo text check (photo ~ '^[0-9a-f-]{36}/[0-9a-z-]{1,64}\.(jpg|png|webp)$'),
  add column replaces text check (replaces ~ '^[A-Za-z0-9-]{1,64}$');
alter table public.events
  add column photo text check (photo ~ '^[0-9a-f-]{36}/[0-9a-z-]{1,64}\.(jpg|png|webp)$');
grant insert (photo, replaces) on public.places to authenticated;
grant insert (photo) on public.events to authenticated;

-- Хранилище фото: до 3 МБ, только картинки, каждый пишет в свою папку.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 3145728, array['image/jpeg', 'image/png', 'image/webp']);
create policy "upload own photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'photos'
              and (storage.foldername(name))[1] = auth.uid()::text);

-- Ивенты публикуются сразу, без проверки.
create function public.publish_event()
returns trigger language plpgsql set search_path = ''
as $$
begin
  new.status := 'published';
  new.published_at := now();
  return new;
end
$$;
-- Имя начинается с «z», чтобы выполняться после защитных триггеров.
create trigger z_publish_event before insert on public.events
  for each row execute function public.publish_event();
-- Политика проверяет строку уже после триггера.
drop policy "add events" on public.events;
create policy "add events" on public.events for insert
  to authenticated with check (author = auth.uid() and status = 'published');
update public.events set status = 'published', published_at = now()
  where status = 'pending';

-- Очередь проверки теперь только для мест.
create or replace function public.review_queue()
returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'approvals_needed',
      (select value from public.app_settings where key = 'approvals_needed'),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'kind', 'place', 'id', p.id, 'title', p.name,
        'data', to_jsonb(p) - 'author',
        'mine', coalesce(p.author = auth.uid(), false),
        'my_vote', (select v.approve from public.votes v
                    where v.kind = 'place' and v.item_id = p.id and v.voter = auth.uid()),
        'approvals', (select count(*) from public.votes v
                      where v.kind = 'place' and v.item_id = p.id and v.approve),
        'rejections', (select count(*) from public.votes v
                       where v.kind = 'place' and v.item_id = p.id and not v.approve)
      ) order by p.created_at desc)
      from (select * from public.places where status = 'pending'
            order by created_at desc limit 100) p
    ), '[]'::jsonb)
  )
$$;

-- Автор меняет свою заявку на место. Она снова идёт на проверку,
-- а прежние голоса сбрасываются, чтобы нельзя было подменить одобренное.
create function public.update_place(p_id uuid, p jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  update public.places set
    name = p->>'name',
    category = p->>'category',
    address = p->>'address',
    lat = (p->>'lat')::double precision,
    lng = (p->>'lng')::double precision,
    phone = p->>'phone',
    instagram = p->>'instagram',
    description = p->>'description',
    photo = p->>'photo',
    status = 'pending',
    published_at = null
  where id = p_id and author = auth.uid();
  if not found then raise exception 'not_yours'; end if;
  if p->>'photo' is not null
     and split_part(p->>'photo', '/', 1) <> auth.uid()::text then
    raise exception 'not_yours';
  end if;
  delete from public.votes where kind = 'place' and item_id = p_id;
end
$$;

-- Автор меняет свой ивент: он остаётся опубликованным.
create function public.update_event(p_id uuid, p jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if (p->>'starts_at')::timestamptz > now() + interval '1 year' then
    raise exception 'bad_time';
  end if;
  update public.events set
    title = p->>'title',
    starts_at = (p->>'starts_at')::timestamptz,
    place_name = p->>'place_name',
    description = p->>'description',
    lat = (p->>'lat')::double precision,
    lng = (p->>'lng')::double precision,
    photo = p->>'photo'
  where id = p_id and author = auth.uid();
  if not found then raise exception 'not_yours'; end if;
  if p->>'photo' is not null
     and split_part(p->>'photo', '/', 1) <> auth.uid()::text then
    raise exception 'not_yours';
  end if;
end
$$;

revoke all on function public.update_place(uuid, jsonb) from public, anon;
revoke all on function public.update_event(uuid, jsonb) from public, anon;
grant execute on function public.update_place(uuid, jsonb) to authenticated;
grant execute on function public.update_event(uuid, jsonb) to authenticated;
