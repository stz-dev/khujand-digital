# Настройка: почта, капча, push

Делается один раз. Пароли и секретные ключи вводите только сами и только в
панелях сервисов: не отправляйте их в чат и не добавляйте в репозиторий.
Названия пунктов меню в панелях со временем могут немного отличаться.

Выполняйте по порядку.

## 1. База данных

Supabase → SQL Editor → New query: вставьте целиком `supabase/migration_7.sql`
и нажмите Run. Копирование в PowerShell:

```powershell
Get-Content -Raw -Encoding UTF8 "D:\Documents\Projects\mlh\khujand_digital\supabase\migration_7.sql" | Set-Clipboard
```

## 2. Почта через Gmail

1. Создайте **отдельный** Gmail для проекта (не личный) и включите в нём
   двухэтапную аутентификацию.
2. Google Аккаунт → Безопасность → Пароли приложений: создайте пароль.
3. Supabase → Authentication → Emails → SMTP Settings → Enable custom SMTP:
   - Host `smtp.gmail.com`, Port `465`
   - Username и Sender email — адрес проекта
   - Password — пароль приложения
   - Sender name — `Khujand Digital`
4. Authentication → Sign In / Providers → Email:
   - **Confirm email** — включить
   - **Secure email change** — выключить (у старых аккаунтов нет настоящей почты)
   - минимальная длина пароля — 8
5. Authentication → Emails → Templates. В трёх шаблонах письмо должно содержать
   код `{{ .Token }}`:
   - Confirm signup: тема `Код подтверждения Khujand Digital`,
     текст `<p>Ваш код: <b>{{ .Token }}</b></p>`
   - Reset password: тема `Новый пароль Khujand Digital`,
     текст `<p>Код для нового пароля: <b>{{ .Token }}</b></p>`
   - Change email address: тема `Подтвердите почту`,
     текст `<p>Ваш код: <b>{{ .Token }}</b></p>`
6. Authentication → URL Configuration → Site URL:
   `https://stz-dev.github.io/khujand-digital/`

Проверка: на сайте зарегистрируйтесь с настоящей почтой и введите код.
Gmail отправляет примерно несколько сотен писем в день; лимит писем в час
меняется в Authentication → Rate Limits.

Адрес для вопросов в политике конфиденциальности: впишите почту проекта в
`CONTACT_EMAIL` в `config/public.json`.

## 3. Капча Cloudflare Turnstile

1. dash.cloudflare.com → Turnstile → Add widget: имя `Khujand Digital`,
   hostname `stz-dev.github.io`, режим Managed.
2. **Site key** (открытый) впишите в `TURNSTILE_SITE_KEY` в
   `config/public.json`, отправьте на GitHub и соберите новый APK.
3. Только после этого: Supabase → Authentication → Attack Protection →
   Enable CAPTCHA protection → Turnstile, вставьте **Secret key**.

После шага 3 старые версии приложения не смогут входить: им нужен новый APK.

## 4. Push-уведомления

1. console.firebase.google.com → Add project (Analytics можно не включать).
2. Add app → Android, package name `tj.khujanddigital.khujand_digital`.
   Скачайте `google-services.json` и положите в `android/app/`. Это не секрет:
   файл добавляется в репозиторий.
3. Project settings → Service accounts → Generate new private key. **Это
   секрет.** Supabase → Edge Functions → Secrets: имя `FCM_SERVICE_ACCOUNT`,
   значение — содержимое скачанного файла целиком. Затем удалите файл.
4. Supabase → Edge Functions → Deploy a new function → Via Editor: имя `push`,
   вставьте `supabase/functions/push/index.ts`, в настройках функции выключите
   **Verify JWT** (доступ защищён собственным паролем из базы).
5. SQL Editor: выполните `supabase/push_cron.sql`.
6. Соберите новый APK: GitHub → Actions → build → Run workflow.

Проверка: на двух телефонах с приложением создайте закрытый ивент и пригласите
второй аккаунт — уведомление придёт в течение пары минут. Напоминания
приходят участникам за сутки и за два часа до начала.

Пока Firebase не подключён, приложение само проверяет новые ивенты не чаще
раза в 15 минут, а приглашения и напоминания не приходят.

## 5. Ссылки открываются в приложении

Уже настроено: файл проверки лежит в репозитории `stz-dev/stz-dev.github.io`.
Ссылки заработают после установки нового APK. Если Android всё равно открывает
браузер: Настройки → Приложения → Khujand Digital → Открывать по умолчанию →
добавить ссылку `stz-dev.github.io`.
