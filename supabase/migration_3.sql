-- Khujand Digital, обновление 3: добавлять и голосовать могут только
-- зарегистрированные люди. Выполнить после migration_2.sql.
-- Дополнительно в панели: Authentication → Sign In / Providers →
--   Confirm email: ВЫКЛЮЧИТЬ (у логинов нет настоящей почты),
--   Allow anonymous sign-ins: ВЫКЛЮЧИТЬ.

create function public.is_member()
returns boolean language sql stable set search_path = ''
as $$
  select auth.uid() is not null
     and coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false
$$;
grant execute on function public.is_member() to anon, authenticated;

-- Проверка на любое изменение от посетителя, в том числе через функции.
-- Администратор в панели (без auth.uid) не ограничивается.
create function public.require_member()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if auth.uid() is not null and not public.is_member() then
    raise exception 'login';
  end if;
  return new;
end
$$;

-- Имена начинаются с «a», чтобы срабатывать раньше остальных триггеров.
create trigger a_members_places before insert or update on public.places
  for each row execute function public.require_member();
create trigger a_members_events before insert or update on public.events
  for each row execute function public.require_member();
create trigger a_members_votes before insert on public.votes
  for each row execute function public.require_member();

create policy "members upload photos" on storage.objects
  as restrictive for insert to authenticated
  with check (bucket_id <> 'photos' or public.is_member());

-- Телефон: только цифры и знаки номера (старые записи не проверяются).
alter table public.places add constraint places_phone_format
  check (phone ~ '^\+?[0-9 ()-]{5,25}$') not valid;
