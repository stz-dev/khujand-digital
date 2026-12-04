-- Раз в минуту база вызывает функцию отправки push.
-- Выполнить после migration_7.sql и развёртывания функции push.
-- Повторный запуск безопасен: расписание с тем же именем заменяется.

create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule('khujand-push', '* * * * *', $$
  select net.http_post(
    url := 'https://vdwcszrjwgxucjpxlfiu.supabase.co/functions/v1/push',
    headers := jsonb_build_object('content-type', 'application/json', 'x-push-secret', public.push_secret()),
    body := '{}'::jsonb)
$$);
