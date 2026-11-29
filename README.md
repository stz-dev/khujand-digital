# Khujand Digital

Локальный помощник для жителей Худжанда: напишите, чего хотите, и получите подходящие места города.

**Сайт:** https://stz-dev.github.io/khujand-digital/

**Статус:** прототип. Места из OpenStreetMap настоящие, но редакцией не проверены; записи с пометкой «Демо-пример» вымышлены.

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

## Нейросеть (только на своём компьютере)

Скопируйте `secrets.example.json` в `secrets.json` и впишите `GEMINI_API_KEY`. Сайт подхватит его при `npm run dev`, приложение — через `.\run_local.ps1`. Не отправляйте такую сборку другим: ключ из неё можно достать. Без ключа работает поиск по словарю.

## Сервер (Supabase)

1. Создайте проект, выполните [supabase/schema.sql](supabase/schema.sql) в SQL Editor.
2. Включите Authentication → Sign In / Providers → Anonymous sign-ins.
3. Впишите Project URL и публичный (publishable / anon) ключ в `config/public.json`. **Ключ secret / service_role не использовать нигде.**

Число голосов меняется в таблице `app_settings`. Анонимный вход можно обойти новым браузером: для настоящего запуска понадобится вход по телефону или почте и ручной контроль.

## Обновление APK поверх старого

Один раз выполните на своём компьютере:

```
.\tools\setup_signing.ps1
```

Скрипт создаст постоянный ключ в `~/.khujand-signing` и сохранит его в секретах GitHub. Сделайте копию этой папки. Старое приложение придётся удалить один последний раз, дальше обновления ставятся поверх.

## База данных

Сначала `supabase/schema.sql`, затем `supabase/migration_2.sql` (правки, фото, ивенты без проверки).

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

GitHub Actions при каждой отправке в `main` проверяет код, публикует сайт и собирает APK (страница запуска → Artifacts).

## Инструменты для Claude Code

| Скилл | Источник | Лицензия |
|---|---|---|
| `frontend-design` | [anthropics/skills](https://github.com/anthropics/skills) | `.claude/skills/frontend-design/LICENSE.txt` |
| `ui-ux-pro-max` (без тестов) | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | `.claude/skills/ui-ux-pro-max/LICENSE` |

Для `ui-ux-pro-max` нужен Python 3. Хуки graphify включаются командой `graphify claude install`.
