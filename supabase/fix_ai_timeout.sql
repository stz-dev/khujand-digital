-- Исправление: у расширения http настройка называется CURLOPT_TIMEOUT_MS.
-- Нужно только тем, кто уже выполнил update_now.sql.
do $fix$
declare d text;
begin
  d := pg_get_functiondef('public.ai_recommend(text, jsonb, text)'::regprocedure);
  d := replace(d,
    'perform extensions.http_set_curlopt(''CURLOPT_TIMEOUT_MSEC'', ''9000'');',
    'perform extensions.http_set_curlopt(''CURLOPT_TIMEOUT_MS'', ''9000'');
  perform extensions.http_set_curlopt(''CURLOPT_CONNECTTIMEOUT'', ''5'');');
  execute d;
end
$fix$;
