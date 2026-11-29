# Khujand Digital

Локальный помощник для жителей Худжанда: напишите, чего хотите, и получите подходящие места города.

**Сайт:** https://stz-dev.github.io/khujand-digital/

**Статус:** макет на демо-данных. Все места, цены и отзывы вымышлены, формы ничего не отправляют.

## Что есть

- Главная, поиск с фильтрами и карточка места
- Светлая и тёмная темы, телефон, планшет и ПК
- Flutter: веб-версия и Android-приложение

Подробнее о планах — в [PLAN.md](PLAN.md).

## Запуск

Нужен Flutter 3.50.1.

```
flutter pub get
flutter run -d chrome
flutter test
```

## Где что менять

| Что | Файл |
|---|---|
| Места и подборки | `lib/data/demo_places.dart` |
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
