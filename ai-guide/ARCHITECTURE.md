# Устройство проекта

```
Сайт (site/, Astro)  ─┐
                      ├─► Supabase: вход, база, фото ─► Gemini (из базы)
Приложение (lib/)    ─┘                              └► Edge Function push ─► Firebase

Общие данные: assets/data/*.json, assets/art/, config/public.json
Карта, адреса, маршруты: сервисы на основе OpenStreetMap
```

## Папки

| Путь | Что там |
|---|---|
| `lib/` | приложение Flutter 3.50.1 (виджеты из пакета `material_ui`) |
| `android/` | Android-проект, манифест, `google-services.json` |
| `web/` | оболочка веб-сборки приложения |
| `site/` | сайт: Astro + TypeScript + Leaflet |
| `assets/data/` | `places_osm.json` (OpenStreetMap) и `places_curated.json` |
| `assets/art/` | нарисованные иллюстрации (не фотографии мест) |
| `assets/brand/` | значок и логотип |
| `config/public.json` | открытые настройки для обеих частей |
| `supabase/` | SQL-скрипты базы и функция `functions/push/index.ts` |
| `test/`, `site/tests/` | тесты приложения и сайта |
| `tools/` | `fetch_osm.py`, `fetch_open_data.py` (дополнение из Overture Maps и Wikidata), `make_icons.py`, `setup_signing.ps1` |
| `docs/` | настройка внешних сервисов |
| `presentation/` | презентация |
| `graphify-out/` | граф знаний по коду (локальный, не в git) |

`PLAN.md` — первоначальный план на хакатон. Он **устарел**, не опирайся на него.

## Настройки (`config/public.json`)

`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `TURNSTILE_SITE_KEY` (пусто — капча
выключена), `CONTACT_EMAIL`. Сайт читает файл в `site/astro.config.mjs` и
получает значения как `PUBLIC_*`. Приложение получает их через
`--dart-define-from-file=config/public.json` (см. `lib/config.dart`). Без этого
флага приложение работает без сервера.

## Приложение (`lib/`)

| Что | Файл |
|---|---|
| Запуск, маршруты экранов | `main.dart` |
| Ссылки сайта → экраны приложения | `links.dart` |
| Настройки и пороги | `config.dart` |
| Экраны | `pages/*.dart` |
| Общие виджеты, карта, капча, жалобы | `widgets/` |
| Модели и загрузка мест | `data/models.dart`, `data/repository.dart` |
| Поиск и синонимы | `search.dart`, `data/synonyms.dart`, `hours.dart` |
| Сервер: заявки, аккаунты, сообщество, история | `services/submissions.dart` (+ части `account.dart`, `community.dart`, `history.dart`) |
| Фильтры меток и типы мест для формы добавления | `filters.dart` |
| История мест, лента «Сегодня» | `widgets/history.dart`, `widgets/today_feed.dart` |
| Проверка обновлений | `services/update.dart`, `widgets/update_gate.dart` |
| Нейросеть | `services/ai.dart` |
| Уведомления | `services/notifications.dart`, `services/push.dart` |
| Переводы | `l10n/lang.dart`, `l10n/strings.dart`, `l10n/words.dart` |
| Цвета и стили | `theme.dart` |

Запросы к Supabase идут по REST через пакет `http`, без Supabase SDK.

## Сайт (`site/src/`)

| Что | Файл |
|---|---|
| Страницы | `pages/` (главная, search, map, place, route, events, add, profile, review, account, settings, admin, privacy, terms, captcha) |
| Каркас, меню | `layouts/Base.astro` |
| Все запросы к серверу и тексты ошибок | `scripts/api.ts` |
| Поиск | `scripts/search.ts`, `scripts/hours.ts` |
| Объединение каталога с заявками | `scripts/merge.ts` |
| Карта | `scripts/map.ts` |
| Отзывы и фото; ивенты | `scripts/community.ts`, `scripts/events.ts` |
| История мест, лента «Сегодня» | `scripts/history.ts`, `scripts/feed.ts` |
| Фильтры меток и типы мест | `scripts/filters.ts`, `scripts/filter-panel.ts` |
| Капча, жалобы, правовые тексты | `scripts/captcha.ts`, `scripts/report.ts`, `scripts/legal.ts` |
| Переводы | `scripts/i18n.ts`, `scripts/words.ts` |
| Стили | `styles/global.css` |

`site/scripts/prepare.mjs` копирует общие данные и иллюстрации в `site/public/`
перед запуском. Сайт статический, живёт по адресу `/khujand-digital/`:
внутренние ссылки должны учитывать этот префикс (`base`).

Страница `captcha/` нужна приложению: оно открывает её в WebView и получает
токен капчи.

## Переводы

Исходный язык — русский. Названия, описания и адреса мест не переводятся.

- **Приложение:** строка оборачивается в `tr('Русский текст')`, перевод
  `[тоҷикӣ, English]` добавляется в `lib/l10n/words.dart`. Строки с
  подстановками — `pick(ru, tg, en)`. Тест в `test/features_test.dart` следит,
  чтобы у строк из `strings.dart` был перевод.
- **Сайт:** страница пишется по-русски, `i18n.ts` заменяет текст на лету.
  Перевод добавляется в `words.ts`; для строк с числами и именами — шаблон в
  `patterns` в `i18n.ts`. Повторяющиеся ключи ломают `npm run check`.

## База (Supabase)

Скрипты выполняются по порядку и **уже выполнены** на рабочем сервере:
`schema.sql` → `update_now.sql` (это обновления 2–4 одним запуском) →
`migration_5.sql` → `migration_6.sql` → `migration_7.sql` → `push_cron.sql` →
`migration_8.sql` → `migration_9.sql` (TikTok) → `migration_10.sql` (тип места,
колонка `places.place_type`) → `migration_11.sql`. Выполненные скрипты не переписывай: изменения
оформляй новым `migration_N.sql`.

`migration_11.sql` (роли, журнал, проверка командой, кэш нейросети)
выполнен 13.12.2026; все прежние администраторы стали владельцами.

### Роли (migration_11)

- `admins.role`: `owner`, `admin`, `moderator`. Обычный житель — нет строки.
- Права: таблицы `permissions` и `role_permissions`. Владелец имеет все права;
  права с `owner_only` другим ролям не выдаются (триггер).
- Проверка: `require_perm('код')` в начале каждой функции панели. **Новая
  функция `admin_*` обязана вызывать `require_perm`**, иначе её откроет любой
  сотрудник. Старые функции переименованы в `*__core` и закрыты обёртками.
- Свою роль менять нельзя; последнего владельца снять нельзя (`keep_last_owner`);
  администратор управляет модераторами, только если у роли есть `team.moderators`.
- `audit_log` пишут триггеры `z_audit`; изменить или удалить записи нельзя
  (`audit_read_only`). Отказанные действия в журнал не попадают: откат
  транзакции стирает и запись.
- Отметка «Проверено командой» — таблица `card_checks`, снимается при правке.
- Нейросеть: кэш ответов `ai_cache` на 7 дней, лимит 30 запросов в час на
  человека и 300 на всех; клиенты зовут её, только если обычный поиск не понял
  запрос (`needsAi`), и кэшируют ответ на сутки.

Основные таблицы: `places`, `events`, `votes`, `profiles`, `admins`,
`hidden_cards`, `reviews`, `place_photos`, `photo_votes`, `event_members`,
`event_invites`, `event_codes`, `reports`, `blocked_users`, `device_tokens`,
`push_outbox`, `place_history`, `history_votes`, `app_settings`, `secrets`, `ai_calls`.

Правила:

- Права проверяет **сервер**: RLS, `grant` / `revoke` и функции
  `security definer` с `set search_path = ''`. Клиенту не доверяем.
- Прямого доступа к служебным таблицам у клиента нет, всё идёт через RPC.
- Новая таблица с записями пользователей должна учитывать блокировку
  (`require_active`) и удаление аккаунта (`delete_my_account`).
- Пороги голосов и жалоб лежат в `app_settings`: `approvals_needed`,
  `rejections_needed`, `reports_to_hide` (по умолчанию 3) и `min_build`
  (минимальная разрешённая сборка приложения, по умолчанию 1).

## Как работают главные функции

**Вход.** Новые аккаунты — почта и пароль, подтверждение кодом из письма (OTP
`{{ .Token }}`), восстановление пароля тоже кодом. Старые аккаунты входят по
логину: за ним стоит служебный адрес `логин@users.stz-dev.github.io`. Имя
пользователя хранится в `profiles`. Смотреть можно без входа, добавлять и
голосовать — только после входа. Капча Turnstile включена на сервере, поэтому
вход без токена отклоняется.

**Новые места и правки.** Новое место проверяет нейросеть: прошедшее проверку
сразу видно с меткой «Не проверено», затем жители подтверждают его голосами
(автор не голосует). Правки и удаление карточек тоже одобряют голосами. Спорное
уходит модератору.

**Адреса из OpenStreetMap.** `tools/fetch_osm.py` без адреса подставляет
«Рядом: <улица>»; для показа пометку переводят `localAddress` (`l10n/lang.dart`)
и шаблон в `site/src/scripts/i18n.ts`. В данных и поиске адрес остаётся русским.

**Ивенты.** Открытые видны всем и публикуются сразу. Закрытые видят автор,
приглашённые по логину или по ссылке и администратор. Есть кнопка «Участвовать».

**Отзывы и фото.** Отзыв со звёздами виден сразу, один от аккаунта на место.
Новое фото ждёт голосов жителей.

**Жалобы.** Несколько жалоб скрывают отзыв или фото; администратор отклоняет
жалобу, удаляет запись или блокирует автора.

**История места.** Видна сразу с меткой «Не проверено»; нейросеть может
отправить запись модератору, голоса жителей подтверждают или скрывают её.

**Обновления.** При входе приложение сравнивает свою сборку (`APP_BUILD`) с
последним выпуском GitHub и `min_build`. Обязательное окно нельзя закрыть.

**Нейросеть.** Gemini вызывается из базы (функции `ai_recommend`,
`ai_check_place`). Ключ задаётся в админ-панели сайта и клиентам не отдаётся.
Она только выбирает из наших мест и не придумывает новые. Если она не
отвечает, работает обычный поиск.

**Push.** Триггеры кладут сообщения в `push_outbox`; `pg_cron` раз в минуту
вызывает Edge Function `push`, а та шлёт их через Firebase. Напоминания
участникам — за сутки и за два часа. Без Firebase приложение само опрашивает
сервер.

**Ссылки.** `assetlinks.json` в репозитории `stz-dev/stz-dev.github.io`
привязывает ссылки ивентов и мест к приложению. В нём отпечаток ключа подписи:
если ключ сменится, файл надо обновить.
