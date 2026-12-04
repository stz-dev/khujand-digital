-- Khujand Digital, обновление 10: тип места (Аптека, Банк, Кафе…).
-- Выполнить один раз после migration_9.sql: SQL Editor → вставить → Run.

alter table public.places
  add column place_type text check (place_type ~ '^[a-z]{2,20}$');
grant insert (place_type) on public.places to authenticated;

-- ---------- Правки с новым полем ----------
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
    place_type = case when p ? 'place_type' then p->>'place_type' else place_type end,
    lat = (p->>'lat')::double precision, lng = (p->>'lng')::double precision,
    phone = p->>'phone', instagram = p->>'instagram',
    telegram = case when p ? 'telegram' then p->>'telegram' else telegram end,
    tiktok = case when p ? 'tiktok' then p->>'tiktok' else tiktok end,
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
    place_type = case when p ? 'place_type' then p->>'place_type' else place_type end,
    lat = (p->>'lat')::double precision, lng = (p->>'lng')::double precision,
    phone = p->>'phone', instagram = p->>'instagram',
    telegram = case when p ? 'telegram' then p->>'telegram' else telegram end,
    tiktok = case when p ? 'tiktok' then p->>'tiktok' else tiktok end,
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
