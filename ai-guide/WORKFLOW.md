# Как работать с проектом

Компьютер владельца: Windows, PowerShell. Команды выполняются из корня проекта.

## Начало задачи

Если есть `graphify-out/graph.json`, сначала спроси граф, потом читай файлы:

```powershell
graphify query "как работает вход по почте"
```

После изменения кода обнови граф:

```powershell
graphify update .
```

## Сайт

```powershell
cd site
```

```powershell
npm install
```

```powershell
npm run dev
```

Проверки перед отправкой: `npm test`, `npm run check`, `npm run build`.

## Приложение

Flutter на этом компьютере: `D:\Programs\flutter`, кэш пакетов
`D:\Programs\flutter-pub-cache` (переменная `PUB_CACHE`).

```powershell
$env:PUB_CACHE = 'D:\Programs\flutter-pub-cache'
```

```powershell
D:\Programs\flutter\bin\flutter.bat analyze
```

```powershell
D:\Programs\flutter\bin\flutter.bat test
```

```powershell
D:\Programs\flutter\bin\flutter.bat run -d chrome --dart-define-from-file=config/public.json
```

Android SDK локально не настроен: **APK собирается на GitHub**.

`run_local.ps1` и `secrets.json` остались с того времени, когда ключ Gemini был
в приложении. Сейчас нейросеть работает на сервере, и этот ключ код не читает.

## Проверка базы

Тестов SQL в репозитории нет. Новый скрипт проверяй на локальной базе (например,
PGlite) с заглушками схем `auth` и `storage`, прежде чем отдавать владельцу.
Не проверяй на рабочем сервере то, что меняет данные.

Команда, чтобы владелец скопировал скрипт и вставил в Supabase → SQL Editor
(подставь нужный файл):

```powershell
Get-Content -Raw -Encoding UTF8 "supabase\migration_10.sql" | Set-Clipboard
```

## GitHub и выпуск

`.github/workflows/build.yml`:

- отправка в `main` → проверка и **публикация сайта** на GitHub Pages;
- APK собирается только кнопкой **Actions → build → Run workflow**
  (или `gh workflow run build.yml --ref main`);
- на `main` с постоянным ключом создаётся выпуск `v1.0.<номер запуска>`, на него
  ведёт кнопка «Скачать» на сайте;
- запуск на другой ветке собирает APK без выпуска — так можно проверить сборку.

Новый запуск на той же ветке **отменяет** предыдущий. После отправки в `main`
дождись публикации сайта и только потом запускай сборку APK.

`gh` лежит в `C:\Program Files\GitHub CLI\gh.exe`.

Ключ подписи хранится в `%USERPROFILE%\.khujand-signing` и в секретах GitHub
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`
(создаётся скриптом `tools/setup_signing.ps1`).

## Чек-лист изменения

1. Сделано и на сайте, и в приложении.
2. Тексты переведены на таджикский и английский.
3. Права проверяются в базе, а не только в интерфейсе.
4. Нужен новый SQL — новый файл `supabase/migration_N.sql` и пункт в `README.md`.
5. Прошли тесты и анализ обеих частей.
6. Сайт посмотрен в браузере, в том числе на ширине телефона.
7. `graphify update .`
8. Обновлён [STATUS.md](STATUS.md).
9. Владельцу сказано, что проверено, что нет и что ему сделать в панелях.

## Администратор

Зарегистрироваться на сайте, затем в Supabase → SQL Editor (подставить свою
почту; для старого аккаунта — `логин@users.stz-dev.github.io`):

```sql
insert into public.admins
  select id from auth.users where email = 'ПОЧТА_АККАУНТА';
```

Админ-панель: `/admin/` на сайте и экран администратора в приложении.

## Проверка push

В Supabase → SQL Editor:

```sql
select status_code, left(content, 200) as answer, created
from net._http_response
order by created desc
limit 5;
```

`200` — работает; `503` — нет секрета `FCM_SERVICE_ACCOUNT`; `500` — смотреть
логи функции; `403` — не совпал внутренний пароль; пусто — не выполнен
`push_cron.sql`.
