-- Khujand Digital: заявки на новые места.
-- Выполнить один раз: Supabase → SQL Editor → New query → Run.

create table public.submissions (
  id uuid primary key,
  created_at timestamptz not null default now(),
  published_at timestamptz,
  name text not null check (char_length(btrim(name)) between 2 and 80),
  category text not null
    check (category in ('food', 'coffee', 'friends', 'shop', 'service')),
  address text check (char_length(address) <= 200),
  lat double precision,
  lng double precision,
  phone text check (char_length(phone) <= 30),
  instagram text check (instagram ~ '^@?[A-Za-z0-9._]{1,30}$'),
  description text check (char_length(description) <= 500),
  status text not null default 'pending'
    check (status in ('pending', 'needs_info', 'published', 'rejected', 'duplicate')),
  moderator_note text,
  -- Нужна точка или адрес.
  check ((lat is not null and lng is not null)
         or char_length(btrim(coalesce(address, ''))) >= 5),
  -- Точка должна быть в районе Худжанда.
  check (lat is null or (lat between 40.18 and 40.40 and lng between 69.50 and 69.80))
);

alter table public.submissions enable row level security;

-- Посетитель может только отправить заявку и читать опубликованные.
revoke all on public.submissions from anon, authenticated;
grant insert (id, name, category, address, lat, lng, phone, instagram, description)
  on public.submissions to anon;
grant select (id, name, category, address, lat, lng, phone, instagram,
              description, status, published_at)
  on public.submissions to anon;

create policy "anon adds pending" on public.submissions
  for insert to anon with check (status = 'pending' and moderator_note is null);

create policy "anon reads published" on public.submissions
  for select to anon using (status = 'published');

-- Статус своей заявки по её случайному номеру.
create function public.submission_status(submission_id uuid)
returns table (status text, moderator_note text)
language sql stable security definer set search_path = ''
as $$
  select s.status, s.moderator_note
  from public.submissions s
  where s.id = submission_id
$$;
revoke all on function public.submission_status(uuid) from public;
grant execute on function public.submission_status(uuid) to anon;

-- Простая защита от потока заявок и дата публикации.
create function public.guard_submissions()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.created_at := now();
    new.published_at := null;
    if (select count(*) from public.submissions
        where created_at > now() - interval '1 hour') >= 30 then
      raise exception 'too many submissions, try later';
    end if;
  elsif new.status = 'published' and old.status <> 'published' then
    new.published_at := now();
  end if;
  return new;
end
$$;

create trigger guard_submissions
  before insert or update on public.submissions
  for each row execute function public.guard_submissions();

-- Модерация: Supabase → Table Editor → submissions.
-- Поменяйте status на published, rejected, needs_info или duplicate,
-- при отказе напишите причину в moderator_note.
