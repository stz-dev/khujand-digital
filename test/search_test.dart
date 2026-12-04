import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khujand_digital/filters.dart';
import 'package:khujand_digital/data/demo_places.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/hours.dart';
import 'package:khujand_digital/search.dart';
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

  test('метки объединяются издалека и расходятся вблизи', () {
    final far = clusterPlaces(demoPlaces, 10);
    final near = clusterPlaces(demoPlaces, 17);
    expect(far.length, lessThan(demoPlaces.length));
    expect(near.length, demoPlaces.length);
    expect(far.fold(0, (sum, c) => sum + c.places.length), demoPlaces.length);
  });

  test('шесть карточек: поиск и никаких выдуманных полей', () {
    final data = jsonDecode(
      File('assets/data/places_curated.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final curated = [
      for (final p in data['places'] as List)
        Place.fromCurated(p as Map<String, dynamic>),
    ];
    expect(curated.length, 6);
    List<String> find(String q) => search(
      curated,
      parseQuery(q).conditions,
      now: now,
    ).map((p) => p.id).toList();
    expect(
      find('кофе'),
      unorderedEquals(['org-coffee-moose', 'org-tcell-cafe']),
    );
    expect(
      find('коворкинг'),
      unorderedEquals(['org-samo-coworking', 'org-tut-coworking']),
    );
    expect(find('Coffee Moose'), ['org-coffee-moose']);
    for (final p in curated) {
      expect(p.instagram, isNotEmpty);
      expect([p.avgPrice, p.lat, p.hours, p.photo], everyElement(isNull));
      expect(p.menu, isEmpty);
      expect(p.reviews, isEmpty);
      expect(File('assets/art/${p.art}.svg').existsSync(), isTrue);
    }

    const edit = Place(
      id: 'user-1',
      name: 'SAMO',
      category: Category.space,
      kind: PlaceKind.service,
      typeLabel: 'Учёба и коворкинги',
      address: 'новый адрес',
      status: SourceStatus.user,
      rowId: '1',
      replaces: 'org-samo-coworking',
    );
    final merged = mergePlaces(curated, [edit]);
    expect(merged.length, 6);
    final changed = merged.firstWhere((p) => p.id == 'org-samo-coworking');
    expect(changed.address, 'новый адрес');
    expect(changed.instagram, 'samo.coworking');
  });

  test('исправления поиска на настоящих данных', () {
    List<Place> load(String f, Place Function(Map<String, dynamic>) parse) => [
      for (final p
          in (jsonDecode(File('assets/data/$f').readAsStringSync())
                  as Map<String, dynamic>)['places']
              as List)
        parse(p as Map<String, dynamic>),
    ];
    final real = [
      ...load('places_curated.json', Place.fromCurated),
      ...load('places_osm.json', Place.fromOsm),
    ];
    int count(String q) => search(
      real,
      usable(real, parseQuery(q).conditions),
      now: DateTime.utc(2026, 11, 30, 7),
    ).length;
    expect(count('кафе'), inExclusiveRange(5, real.length ~/ 3));
    expect(count('открыто сейчас'), greaterThan(30));
    expect(count('кӯчаи'), greaterThan(0));
    expect(count('кофе до 30 сомони'), greaterThan(0));
    for (final q in ['Самсунг', 'чайхана', 'банкетный']) {
      expect(parseQuery(q).conditions.single, isA<HasWord>(), reason: q);
    }
    expect(parseQuery('samsa').conditions, {const HasTag('самса')});
    expect(similarName('Мир', 'Амири'), isFalse);
    expect(similarName('Сад', 'Садбарг'), isFalse);
    expect(similarName('Coffee Moose', 'Coffee Moose Khujand'), isTrue);
    expect(openAt('Mo-Sa 09:00-12:00, 13:00-18:00', 0, 750), isFalse);
    expect(openAt('Su-Sa 9:00 AM-7:00 PM', 2, 18 * 60), isTrue);
    expect(openAt('PH,Mo-Su 08:00', 0, 600), isNull);
  });

  test('фильтры меток: типы складываются, остальные условия вместе', () {
    Place place(
      String id,
      String type, {
      String? phone,
      String? hours,
      SourceStatus status = SourceStatus.osm,
      String name = 'x',
      bool verified = true,
    }) => Place(
      id: id,
      name: name,
      category: Category.service,
      kind: PlaceKind.service,
      typeLabel: type,
      phone: phone,
      openingHours: hours,
      status: status,
      verified: verified,
      lat: id == 'a' ? 40.28 : 40.4,
      lng: 69.62,
    );
    final all = [
      place('a', 'Банк', phone: '1'),
      place('b', 'Аптека', hours: '24/7'),
      place(
        'c',
        'Добавлено жителем',
        status: SourceStatus.user,
        name: 'Аптека у дома',
        verified: false,
      ),
    ];
    const marks = Marks(photos: {'b'}, news: {'a'}, scores: {'a': (4.5, 3)});
    List<String> found(Set<String> filters) => [
      for (final p in all)
        if (passes(
          p,
          filters,
          marks: marks,
          from: const GeoPoint(40.28, 69.62),
          now: DateTime.now(),
        ))
          p.id,
    ];
    expect(found({}), ['a', 'b', 'c']);
    expect(found({'k:bank', 'k:pharmacy'}), ['a', 'b', 'c']);
    expect(found({'k:pharmacy', 'verified'}), ['b']);
    expect(found({'d:1'}), ['a']);
    expect(found({'rating'}), ['a']);
    expect(found({'photo'}), ['b']);
    expect(found({'phone'}), ['a']);
    expect(found({'hours', 'open'}), ['b']);
    expect(found({'news'}), ['a']);
    final chosen = {'d:1', 'phone'};
    flip(chosen, 'd:5');
    expect(chosen, {'phone', 'd:5'});
  });
}
