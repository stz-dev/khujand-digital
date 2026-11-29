# Khujand Digital

Локальный помощник для жителей Худжанда: напишите, чего хотите, и получите подходящие места города.

**Сайт:** https://stz-dev.github.io/khujand-digital/

**Статус:** прототип. Места из OpenStreetMap настоящие, но редакцией не проверены; записи с пометкой «Демо-пример» вымышлены.

## Что есть

- Главная с блоками категорий и картой Худжанда
- Поиск с фильтрами; разбор запроса нейросетью Gemini при локальной сборке с ключом
- Карта, «Где я», маршрут в приложении карт
- Добавление места в три шага и «Мои заявки»
- Светлая и тёмная темы; Flutter: веб и Android

Подробнее о планах — в [PLAN.md](PLAN.md).

## Запуск

Нужен Flutter 3.50.1.

```
flutter pub get
flutter run -d chrome
flutter test
```

## Нейросеть (только на своём компьютере)

1. Скопируйте `secrets.example.json` в `secrets.json` (он не попадает в git).
2. Впишите ключ из [Google AI Studio](https://aistudio.google.com/apikey) в `GEMINI_API_KEY`.
3. Запустите `.\run_local.ps1`.

Ключ вшивается в локальную сборку: не отправляйте её и такой APK другим людям.
Без ключа, в том числе на публичном сайте, работает поиск по словарю.

## Заявки (Supabase)

1. Создайте проект на [supabase.com](https://supabase.com).
2. SQL Editor → вставьте [supabase/schema.sql](supabase/schema.sql) → Run.
3. Возьмите Project URL и публичный ключ (anon / publishable). **Ключ `service_role` / secret не использовать нигде.**
4. GitHub → Settings → Secrets and variables → Actions → Variables: `SUPABASE_URL`, `SUPABASE_ANON_KEY`. Те же значения впишите в `secrets.json`.
5. Запустите сборку заново (Actions → build → Run workflow).

Модерация: Table Editor → `submissions` → изменить `status`.

## Обновить заведения

```
python tools/fetch_osm.py
```

Данные © участники OpenStreetMap, лицензия [ODbL](https://opendatacommons.org/licenses/odbl/). Google Карты не парсятся: это запрещено их условиями.

## Где что менять

| Что | Файл |
|---|---|
| Демо-примеры и подборки | `lib/data/demo_places.dart` |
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
