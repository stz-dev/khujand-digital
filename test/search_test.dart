import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khujand_digital/data/demo_places.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/search.dart';
import 'package:khujand_digital/services/gemini.dart';
import 'package:khujand_digital/widgets/clustering.dart';

void main() {
  final now = DateTime.utc(2026, 11, 29, 7); // 12:00 в Худжанде

  List<String> ids(String query) => search(
    demoPlaces,
    parseQuery(query).conditions,
    now: now,
  ).map((p) => p.id).toList();

  test('«Самса» находит места с самсой', () {
    expect(ids('Самса'), unorderedEquals(['demo-1', 'demo-2', 'demo-5']));
  });

  test('«Недорогой обед» понимается как цена и обед', () {
    expect(parseQuery('Недорогой обед').conditions, {
      const PriceIs(PriceLevel.low),
      const HasTag('обед'),
    });
    expect(ids('Недорогой обед'), unorderedEquals(['demo-1', 'demo-2']));
    expect(ids('дешёвый обед'), ids('Недорогой обед'));
  });

  test('«Кофе с друзьями» даёт кофейню', () {
    expect(ids('Кофе с друзьями'), ['demo-3']);
  });

  test('целые вопросы дают осмысленный результат', () {
    expect(ids('Где вкусно поесть самсу?'), contains('demo-1'));
    expect(ids('Куда пойти с друзьями?'), isNotEmpty);
    expect(ids('Красивый интерьер'), isNotEmpty);
  });

  test('таджикское написание самбуса понимается', () {
    expect(ids('самбӯса'), ids('самса'));
  });

  test('«Рядом со мной» просит местоположение без лишних условий', () {
    final parsed = parseQuery('Рядом со мной');
    expect(parsed.nearby, isTrue);
    expect(parsed.conditions, isEmpty);
  });

  test('неизвестный запрос пуст, но есть похожие', () {
    expect(ids('абракадабра'), isEmpty);
    expect(
      similarPlaces(demoPlaces, parseQuery('абракадабра').conditions, now: now),
      isNotEmpty,
    );
  });

  test('«открыто сейчас» учитывает только подтверждённые часы', () {
    final open = search(demoPlaces, {const OpenNow()}, now: now);
    expect(open, isNotEmpty);
    expect(open.every((p) => p.hours != null), isTrue);
  });

  test('ближайшие идут первыми', () {
    const here = GeoPoint(40.2878, 69.6362);
    expect(search(demoPlaces, {}, from: here, now: now).first.id, 'demo-5');
  });

  test('устаревшая информация помечается по дате', () {
    final old = demoPlaces.firstWhere((p) => p.id == 'demo-4');
    expect(old.badge(now), TrustBadge.stale);
  });

  test('работа после полуночи', () {
    const night = Hours(18 * 60, 2 * 60);
    expect(night.isOpenAt(DateTime(2026, 1, 1, 1)), isTrue);
    expect(night.isOpenAt(DateTime(2026, 1, 1, 12)), isFalse);
  });

  test('все места из OpenStreetMap читаются и лежат в Худжанде', () {
    final data = jsonDecode(
      File('assets/data/places_osm.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final places = [
      for (final p in data['places'] as List)
        Place.fromOsm(p as Map<String, dynamic>),
    ];
    expect(places.length, greaterThan(100));
    expect(places.map((p) => p.id).toSet().length, places.length);
    expect(
      places.every((p) => p.lat! > 40.2 && p.lat! < 40.4 && p.avgPrice == null),
      isTrue,
    );
  });

  test('ответ нейросети: незнакомые значения отбрасываются', () {
    final parsed = GeminiSearch.conditionsFrom({
      'category': 'casino',
      'price': 'low',
      'features': ['wifi', 'pool'],
      'tags': ['самса', 'drop table'],
      'words': <String>[],
      'nearby': true,
      'openNow': false,
    });
    expect(parsed.nearby, isTrue);
    expect(parsed.conditions, {
      const PriceIs(PriceLevel.low),
      const HasFeature(Feature.wifi),
      const HasTag('самса'),
    });
  });

  test('метки объединяются издалека и расходятся вблизи', () {
    final far = clusterPlaces(demoPlaces, 10);
    final near = clusterPlaces(demoPlaces, 17);
    expect(far.length, lessThan(demoPlaces.length));
    expect(near.length, demoPlaces.length);
    expect(far.fold(0, (sum, c) => sum + c.places.length), demoPlaces.length);
  });
}
