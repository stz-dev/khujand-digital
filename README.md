# Khujand Digital

Локальный помощник для жителей Худжанда: напишите, чего хотите, и получите подходящие места города.

**Сайт:** https://stz-dev.github.io/khujand-digital/

**Статус:** прототип. Места из OpenStreetMap настоящие, но редакцией не проверены; демо-примеры скрыты.

## Две части

| Часть | Папка | Технологии |
|---|---|---|
| Сайт | `site/` | Astro, TypeScript, Leaflet |
| Android-приложение | `lib/`, `android/` | Flutter 3.50.1 |

Общие данные: `assets/data/places_osm.json`, `config/public.json`, `supabase/schema.sql`.

## Что есть

- Поиск, карта с объединением меток, карточки мест
- Ивенты и добавление ивентов
- Добавление мест
- «На проверке»: жители одобряют чужие заявки на места и правки (3 голоса, автор не голосует); ивенты публикуются сразу
- Изменение своих карточек и предложение правок к любым; фото
- Уведомления о новых ивентах: Android (в фоне не чаще раза в 15 минут), сайт — пока открыт

## Запуск сайта

```
cd site
npm install
npm run dev
```

## Запуск приложения

```
flutter pub get
flutter run --dart-define-from-file=config/public.json
```

## Нейросеть

Сайт: ключ Gemini задаётся в админ-панели (`/admin/` → Настройки) и хранится только в базе; посетители его не получают. Нейросеть выбирает до 5 мест из найденных и поднимает их наверх. Лимит — 300 запросов в час на весь сайт.

Android-приложение пока использует локальный ключ из `secrets.json` (`.\run_local.ps1`).

## Сервер (Supabase)

1. Создайте проект, выполните [supabase/schema.sql](supabase/schema.sql) в SQL Editor.
2. Впишите Project URL и публичный (publishable / anon) ключ в `config/public.json`. **Ключ secret / service_role не использовать нигде.**

Число голосов меняется в таблице `app_settings`.

## Обновление APK поверх старого

Один раз выполните на своём компьютере:

```
.\tools\setup_signing.ps1
```

Скрипт создаст постоянный ключ в `~/.khujand-signing` и сохранит его в секретах GitHub. Сделайте копию этой папки. Старое приложение придётся удалить один последний раз, дальше обновления ставятся поверх.

## База данных

1. `supabase/schema.sql` (уже выполнен).
2. `supabase/update_now.sql` — обновления 2–4 одним запуском: правки и удаление через голосование, фото, аккаунты, админ-панель, ИИ.
3. Authentication → Sign In / Providers: **Confirm email — выключить**, **Allow anonymous sign-ins — выключить**.

## Аккаунты

Вход по логину и паролю. Supabase требует почту, поэтому к логину добавляется служебный адрес `@users.stz-dev.github.io`; писем на него не отправляется, восстановления пароля нет. Смотреть можно без входа, добавлять и голосовать — только после входа. Один человек всё ещё может завести несколько аккаунтов: для настоящего запуска нужна капча или подтверждение телефона.

Демо-примеры скрыты. Показать их в приложении: `--dart-define=SHOW_DEMO=true`.

## Администратор

Зарегистрируйтесь на сайте, затем в SQL Editor:

```sql
insert into public.admins
  select id from auth.users where email = 'ВАШ_ЛОГИН@users.stz-dev.github.io';
```

Админ-панель: `/admin/`.

## Языки

Сайт: русский, таджикский, английский (`site/src/scripts/words.ts`). Таджикский перевод должен проверить носитель языка.

## Каталог

Шесть начальных карточек: `assets/data/places_curated.json`. Иллюстрации в `assets/art/` нарисованы для проекта и не являются фотографиями мест.

## Обновить заведения

```
python tools/fetch_osm.py
```

Данные © участники OpenStreetMap, лицензия [ODbL](https://opendatacommons.org/licenses/odbl/). Google Карты не парсятся: это запрещено их условиями.

## Где что менять

| Что | Файл |
|---|---|
| Демо-примеры приложения | `lib/data/demo_places.dart` |
| Настоящие места | `assets/data/places_osm.json` |
| Слова поиска | `lib/data/synonyms.dart` |
| Тексты | `lib/l10n/strings.dart` |
| Цвета и стили | `lib/theme.dart` |
| Цены и срок устаревания | `lib/config.dart` |

## Сборка

При каждой отправке в `main` GitHub Actions проверяет и публикует только сайт. APK собирается по кнопке: Actions → build → Run workflow (файл — на странице запуска, Artifacts).

## Инструменты для Claude Code

| Скилл | Источник | Лицензия |
|---|---|---|
| `frontend-design` | [anthropics/skills](https://github.com/anthropics/skills) | `.claude/skills/frontend-design/LICENSE.txt` |
| `ui-ux-pro-max` (без тестов) | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | `.claude/skills/ui-ux-pro-max/LICENSE` |

Для `ui-ux-pro-max` нужен Python 3. Хуки graphify включаются командой `graphify claude install`.
