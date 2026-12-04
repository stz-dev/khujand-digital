// Фильтры меток и результатов поиска. Та же логика, что на сайте
// (site/src/scripts/filters.ts).
import 'config.dart';
import 'data/models.dart';
import 'l10n/lang.dart';
import 'search.dart';

class KindFilter {
  const KindFilter(this.id, this.name, this.types, this.words);
  final String id, name, words;
  final List<String> types;
  String get label => tr(name);
  String get token => 'k:$id';

  /// Название типа в карточке места («Аптека»).
  String get typeName => types.first;
}

const kindGroups = <(String, List<KindFilter>)>[
  (
    'Еда и напитки',
    [
      KindFilter('cafe', 'Кафе', ['Кафе', 'Кафе / Кофейня'], 'кафе'),
      KindFilter('restaurant', 'Рестораны', ['Ресторан'], 'ресторан'),
      KindFilter('fastfood', 'Фастфуд', [
        'Быстрое питание',
      ], 'фастфуд|бургер|шаурм|пицц'),
      KindFilter('coffee', 'Кофейни', ['Кофейня', 'Кафе / Кофейня'], 'кофе'),
      KindFilter('sweets', 'Сладости', [
        'Кондитерская',
        'Мороженое',
      ], 'кондитер|морожен|торт'),
    ],
  ),
  (
    'Магазины',
    [
      KindFilter('market', 'Супермаркеты', [
        'Супермаркет',
        'Универмаг',
      ], 'супермаркет|универмаг'),
      KindFilter('grocery', 'Продукты', ['Продуктовый магазин'], 'продукт'),
      KindFilter('clothes', 'Одежда', ['Магазин одежды'], 'одежд|обув'),
      KindFilter('tech', 'Техника и связь', [
        'Электроника',
        'Салон связи',
      ], 'электроник|телефон|техник'),
      KindFilter('furniture', 'Мебель', ['Мебель'], 'мебел'),
      KindFilter('mall', 'Торговые центры', [
        'Торговый центр',
      ], 'торгов(ый|ом) центр'),
      KindFilter('books', 'Книги', ['Книжный магазин'], 'книг|книж'),
      KindFilter('shop', 'Другие магазины', ['Магазин'], 'магазин|лавк'),
    ],
  ),
  (
    'Здоровье и красота',
    [
      KindFilter('pharmacy', 'Аптеки', ['Аптека'], 'аптек'),
      KindFilter('clinic', 'Клиники', ['Клиника'], 'клиник|больниц'),
      KindFilter('dentist', 'Стоматологии', ['Стоматология'], 'стоматолог'),
      KindFilter('beauty', 'Салоны и парикмахерские', [
        'Салон красоты',
        'Парикмахерская',
      ], 'салон красот|парикмахер|барбер'),
    ],
  ),
  (
    'Услуги и учёба',
    [
      KindFilter('bank', 'Банки', ['Банк'], 'банк(?!ет)'),
      KindFilter('fuel', 'Заправки', ['Заправка'], 'заправк|азс'),
      KindFilter('auto', 'Автосервис и мойка', [
        'Автосервис',
        'Автомойка',
      ], 'автосервис|автомой|шиномонт'),
      KindFilter('workshop', 'Мастерские', ['Мастерская'], 'мастерск|ремонт'),
      KindFilter('study', 'Коворкинги и учёба', [
        'Учёба и коворкинг',
        'Образование и молодёжное пространство',
        'Коворкинг и молодёжное пространство',
        'Коворкинг и пространство для работы',
        'Технологии, образование и инновации',
      ], 'коворк|курсы|образован'),
    ],
  ),
];

/// Какие типы предлагать в форме добавления для каждой категории.
const categoryKinds = <Category, List<String>>{
  Category.food: ['cafe', 'restaurant', 'fastfood', 'sweets'],
  Category.coffee: ['coffee', 'cafe', 'sweets'],
  Category.friends: ['cafe', 'restaurant', 'coffee'],
  Category.shop: [
    'market',
    'grocery',
    'clothes',
    'tech',
    'furniture',
    'mall',
    'books',
    'pharmacy',
    'shop',
  ],
  Category.service: [
    'pharmacy',
    'clinic',
    'dentist',
    'beauty',
    'bank',
    'fuel',
    'auto',
    'workshop',
  ],
  Category.space: ['study'],
};

KindFilter? kindById(Object? id) {
  for (final (_, kinds) in kindGroups) {
    for (final k in kinds) {
      if (k.id == id) return k;
    }
  }
  return null;
}

/// Тип уже известной карточки: по нему заполняется форма правки.
String? kindOf(Category category, String typeLabel) {
  for (final id in categoryKinds[category]!) {
    if (kindById(id)!.types.contains(typeLabel)) return id;
  }
  return null;
}

/// Условия сверх типа места: имя фильтра и подпись.
const flagFilters = <(String, String)>[
  ('open', 'Открыто сейчас'),
  ('rating', 'Оценка 4+'),
  ('photo', 'Есть фото'),
  ('phone', 'Есть телефон'),
  ('hours', 'Есть часы работы'),
  ('news', 'Свежая история'),
  ('verified', 'Только проверенные'),
];

/// Какие карточки с фото жителей и со свежей историей.
class Marks {
  const Marks({
    this.photos = const {},
    this.news = const {},
    this.scores = const {},
  });
  final Set<String> photos, news;
  final Map<String, (double, int)> scores;
}

/// Выражение собирается один раз, а не для каждой карточки.
final _patterns = <String, RegExp>{};

bool isKind(Place p, String id) {
  for (final (_, kinds) in kindGroups) {
    for (final k in kinds) {
      if (k.id != id) continue;
      if (k.types.contains(p.typeLabel)) return true;
      // У карточек жителей нет типа: он узнаётся по названию и описанию.
      return p.status == SourceStatus.user &&
          (_patterns[k.words] ??= RegExp(
            k.words,
          )).hasMatch(normalize('${p.name} ${p.description}'));
    }
  }
  return false;
}

bool _has(Place p, String token, Marks marks, GeoPoint? from, DateTime now) {
  if (token.startsWith('d:')) {
    // Пока место человека неизвестно, расстояние никого не прячет.
    return from == null ||
        (distanceTo(p, from) ?? double.infinity) <=
            int.parse(token.substring(2));
  }
  return switch (token) {
    'open' => matches(p, const OpenNow(), now: now),
    'rating' => (marks.scores[p.id]?.$1 ?? p.rating ?? 0) >= 4,
    'photo' => p.photo != null || marks.photos.contains(p.id),
    'phone' => p.phone != null,
    'hours' => p.openingHours != null || p.hours != null,
    'news' => marks.news.contains(p.id),
    'verified' => p.verified,
    _ => true,
  };
}

/// Типы мест складываются («или»), остальные условия должны выполняться все.
bool passes(
  Place p,
  Set<String> filters, {
  Marks marks = const Marks(),
  GeoPoint? from,
  required DateTime now,
}) {
  var wanted = false, found = false;
  for (final token in filters) {
    if (token.startsWith('k:')) {
      wanted = true;
      found = found || isKind(p, token.substring(2));
    } else if (!_has(p, token, marks, from, now)) {
      return false;
    }
  }
  return !wanted || found;
}

/// Включает или выключает фильтр; расстояние выбирается одно.
void flip(Set<String> filters, String token) {
  if (filters.remove(token)) return;
  if (token.startsWith('d:')) filters.removeWhere((t) => t.startsWith('d:'));
  filters.add(token);
}

/// Расстояния фильтра, км.
List<int> get filterDistances => AppConfig.distanceOptionsKm;
