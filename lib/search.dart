import 'dart:math';

import 'config.dart';
import 'data/models.dart';
import 'data/synonyms.dart';
import 'hours.dart';
import 'l10n/strings.dart';
import 'l10n/lang.dart';

/// Условие поиска, которое видно чипом и которое можно убрать.
sealed class Condition {
  const Condition();
  String get label;
}

final class CategoryIs extends Condition {
  const CategoryIs(this.value);
  final Category value;
  @override
  String get label => value.label;
  @override
  bool operator ==(Object other) => other is CategoryIs && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class PriceIs extends Condition {
  const PriceIs(this.value);
  final PriceLevel value;
  @override
  String get label => '${S.price}: ${value.label.toLowerCase()}';
  @override
  bool operator ==(Object other) => other is PriceIs && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class HasFeature extends Condition {
  const HasFeature(this.value);
  final Feature value;
  @override
  String get label => value.label;
  @override
  bool operator ==(Object other) => other is HasFeature && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class HasTag extends Condition {
  const HasTag(this.value);
  final String value;
  @override
  String get label => value;
  @override
  bool operator ==(Object other) => other is HasTag && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

/// Обычное слово: ищется в названии, типе, описании и тегах.
final class HasWord extends Condition {
  const HasWord(this.value);
  final String value;
  @override
  String get label => '«$value»';
  @override
  bool operator ==(Object other) => other is HasWord && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class KindIs extends Condition {
  const KindIs(this.value);
  final PlaceKind value;
  @override
  String get label => value.label;
  @override
  bool operator ==(Object other) => other is KindIs && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class DistrictIs extends Condition {
  const DistrictIs(this.value);
  final String value;
  @override
  String get label => value;
  @override
  bool operator ==(Object other) => other is DistrictIs && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class WithinKm extends Condition {
  const WithinKm(this.value);
  final int value;
  @override
  String get label => S.upToKm(value);
  @override
  bool operator ==(Object other) => other is WithinKm && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

final class OpenNow extends Condition {
  const OpenNow();
  @override
  String get label => S.openNow;
  @override
  bool operator ==(Object other) => other is OpenNow;
  @override
  int get hashCode => 1;
}

final class SmallOnly extends Condition {
  const SmallOnly();
  @override
  String get label => S.smallOnly;
  @override
  bool operator ==(Object other) => other is SmallOnly;
  @override
  int get hashCode => 2;
}

String normalize(String text) => text.toLowerCase().replaceAll('ё', 'е');

class ParsedQuery {
  const ParsedQuery(this.conditions, {this.nearby = false});
  final Set<Condition> conditions;
  final bool nearby;
}

T? _byStem<T>(Map<String, T> stems, String word) {
  for (final entry in stems.entries) {
    if (strictStems[entry.key]?.hasMatch(word) ?? word.startsWith(entry.key)) {
      return entry.value;
    }
  }
  return null;
}

ParsedQuery parseQuery(String text) {
  final words = normalize(text)
      .replaceAll('wi-fi', 'wifi')
      .split(RegExp(r'[^a-zа-яғӣқӯҳҷ0-9]+'))
      .where((w) => w.isNotEmpty);

  final conditions = <Condition>{};
  var nearby = false;

  for (final word in words) {
    if (nearbyStems.any(word.startsWith)) {
      nearby = true;
    } else if (stopWords.contains(word) || int.tryParse(word) != null) {
      continue;
    } else if (word.startsWith('открыт')) {
      conditions.add(const OpenNow());
    } else if (word == 'қаҳва' || word == 'кахва') {
      conditions.add(const CategoryIs(Category.coffee));
    } else if (exactTags[word] case final tag?) {
      conditions.add(HasTag(tag));
    } else if (_byStem(priceStems, word) case final price?) {
      conditions.add(PriceIs(price));
    } else if (_byStem(tagStems, word) case final tag?) {
      conditions.add(HasTag(tag));
    } else if (_byStem(categoryStems, word) case final category?) {
      conditions.add(CategoryIs(category));
    } else if (_byStem(featureStems, word) case final feature?) {
      conditions.add(HasFeature(feature));
    } else {
      conditions.add(HasWord(word));
    }
  }
  return ParsedQuery(conditions, nearby: nearby);
}

class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat, lng;
}

double distanceKm(GeoPoint a, double lat, double lng) {
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat - a.lat), dLng = rad(lng - a.lng);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(rad(a.lat)) * cos(rad(lat)) * pow(sin(dLng / 2), 2);
  return 6371 * 2 * asin(sqrt(h));
}

double? distanceTo(Place p, GeoPoint? from) =>
    from == null || p.lat == null || p.lng == null
    ? null
    : distanceKm(from, p.lat!, p.lng!);

DateTime khujandTime(DateTime now) => now.toUtc().add(AppConfig.utcOffset);

bool matches(Place p, Condition c, {GeoPoint? from, required DateTime now}) =>
    switch (c) {
      CategoryIs(:final value) => p.inCategory(value),
      PriceIs(:final value) => p.priceLevel == value,
      HasFeature(:final value) => p.features.contains(value),
      HasTag(:final value) => p.tags.contains(value),
      HasWord(:final value) => normalize(
        [
          p.name,
          p.typeLabel,
          p.address,
          p.description,
          ...p.tags,
          ...p.menu.map((m) => m.name),
        ].join(' '),
      ).contains(value),
      KindIs(:final value) => p.kind == value,
      DistrictIs(:final value) => p.district == value,
      WithinKm(:final value) =>
        (distanceTo(p, from) ?? double.infinity) <= value,
      OpenNow() => _isOpen(p, khujandTime(now)),
      SmallOnly() => p.isSmall,
    };

bool _isOpen(Place p, DateTime local) {
  if (p.hours case final hours?) return hours.isOpenAt(local);
  final spec = p.openingHours;
  if (spec == null) return false;
  return openAt(spec, local.weekday - 1, local.hour * 60 + local.minute) ==
      true;
}

/// Цены пока есть не у всех: без них условие цены не прячет все места.
Set<Condition> usable(List<Place> places, Set<Condition> conditions) =>
    places.any((p) => p.avgPrice != null)
    ? conditions
    : conditions.where((c) => c is! PriceIs).toSet();

/// Слова, которых нет ни в одной карточке («хорошим», «тихое»), не обнуляют
/// поиск: они пропускаются, а остальные условия работают.
({Set<Condition> applied, List<String> ignored}) soften(
  List<Place> places,
  Set<Condition> conditions,
) {
  final now = DateTime.now();
  final ignored = <String>[];
  final applied = <Condition>{};
  for (final c in conditions) {
    if (c is HasWord && !places.any((p) => matches(p, c, now: now))) {
      ignored.add(c.value);
    } else {
      applied.add(c);
    }
  }
  // Если понятных слов не осталось, честно показываем «ничего не нашлось».
  if (applied.isEmpty && ignored.isNotEmpty) {
    return (applied: conditions, ignored: const <String>[]);
  }
  return (applied: applied, ignored: ignored);
}

/// Условия, которые реально применяются к списку мест.
Set<Condition> applicable(List<Place> places, Set<Condition> conditions) =>
    soften(places, usable(places, conditions)).applied;

List<String> _words(String text) =>
    normalize(text)
        .split(RegExp(r'[^a-zа-яғӣқӯҳҷ0-9-]+'))
        .where((w) => w.isNotEmpty)
        .toList();

const _eventStems = [
  'событи',
  'мероприят',
  'ивент',
  'афиш',
  'концерт',
  'чорабин',
  'event',
  'выходн',
  'фестивал',
  'мастер-класс',
  'лекци',
];

/// Человек ищет события, а не места.
bool wantsEvents(String text) =>
    _words(text).any((w) => _eventStems.any(w.startsWith));

/// Нужна ли нейросеть. Она дорогая, поэтому не зовётся, когда обычный поиск
/// понял запрос сам: название места или запрос, где все слова знакомы.
bool needsAi(
  String text,
  List<Place> places,
  Set<Condition> conditions,
  List<String> ignored,
) {
  final words = normalize(text)
      .split(RegExp(r'[^a-zа-яғӣқӯҳҷ0-9]+'))
      .where((w) => w.isNotEmpty && !stopWords.contains(w))
      .toList();
  if (words.isEmpty) return false;
  if (places.any((p) => similarName(p.name, text))) return false;
  final unknown = conditions.whereType<HasWord>().length;
  return unknown > 0 || ignored.isNotEmpty || words.length > 3;
}

/// Похожие названия: совпадают целиком или все слова одного есть в другом.
bool similarName(String a, String b) {
  List<String> words(String s) =>
      normalize(s)
          .split(RegExp(r'[^a-zа-яғӣқӯҳҷ0-9]+'))
          .where((w) => w.isNotEmpty)
          .toList();
  final x = words(a), y = words(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x.join() == y.join()) return true;
  final short = x.length <= y.length ? x : y;
  final long = x.length <= y.length ? y : x;
  return short.join().length >= 4 && short.every(long.contains);
}

/// Сначала проверенные и курируемые карточки, демо-примеры в конце.
int rank(Place p) => p.isDemo
    ? 5
    : switch (p.status) {
        SourceStatus.owner => 0,
        SourceStatus.editor => 1,
        SourceStatus.partial => 2,
        SourceStatus.user || SourceStatus.unverified => 3,
        SourceStatus.osm => 4,
      };

/// Подходящие места. Если известно, где человек, сначала ближайшие.
List<Place> search(
  List<Place> places,
  Set<Condition> conditions, {
  GeoPoint? from,
  required DateTime now,
}) {
  final result = places
      .where(
        (p) => conditions.every((c) => matches(p, c, from: from, now: now)),
      )
      .toList();
  int byFreshness(Place a, Place b) =>
      (b.checkedAt ?? DateTime(0)).compareTo(a.checkedAt ?? DateTime(0));
  int byRank(Place a, Place b) {
    final order = rank(a).compareTo(rank(b));
    if (order != 0) return order;
    final fresh = byFreshness(a, b);
    return fresh != 0 ? fresh : normalize(a.name).compareTo(normalize(b.name));
  }

  result.sort(
    from == null
        ? byRank
        : (a, b) => (distanceTo(a, from) ?? double.infinity).compareTo(
            distanceTo(b, from) ?? double.infinity,
          ),
  );
  return result;
}

/// Места, подходящие хотя бы под часть условий.
List<Place> similarPlaces(
  List<Place> places,
  Set<Condition> conditions, {
  GeoPoint? from,
  required DateTime now,
  int limit = 3,
}) {
  int score(Place p) =>
      conditions.where((c) => matches(p, c, from: from, now: now)).length;
  final scored = places.where((p) => score(p) > 0).toList()
    ..sort((a, b) => score(b).compareTo(score(a)));
  return (scored.isEmpty ? places : scored).take(limit).toList();
}

/// Короткое объяснение, почему место попало в выдачу.
String? reasonFor(Place p, Set<Condition> conditions) {
  final parts = <String>[
    for (final c in conditions)
      if (c is HasTag)
        _tagReason(p, c.value)
      else if (c is PriceIs && p.avgPrice != null)
        pick(
          'около ${p.avgPrice} сомони на человека',
          'тақрибан ${p.avgPrice} сомонӣ барои як нафар',
          'about ${p.avgPrice} somoni per person',
        )
      else if (c is HasFeature)
        c.label.toLowerCase(),
  ];
  return parts.isEmpty ? null : parts.join(', ');
}

String _tagReason(Place p, String tag) {
  for (final item in p.menu) {
    if (normalize(item.name).contains(tag)) {
      return '${item.name.toLowerCase()} — ${item.price} ${S.somoni}';
    }
  }
  return pick('есть «$tag»', '«$tag» ҳаст', 'has “$tag”');
}

List<String> suggestions(List<Place> places, String input, {int limit = 6}) {
  final needle = normalize(input.trim());
  if (needle.isEmpty) return const [];
  final pool = <String>{
    ...S.quickQueries,
    for (final p in places) ...[
      p.name,
      p.typeLabel,
      ...p.menu.map((m) => m.name),
    ],
    ...Category.values.map((c) => c.ru),
  };
  return pool
      .where((s) => normalize(s).contains(needle) && normalize(s) != needle)
      .take(limit)
      .toList();
}
