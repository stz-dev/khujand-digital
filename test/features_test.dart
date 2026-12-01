import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/lang.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/l10n/words.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/services/route.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => appLang = Lang.ru);
  KhujandMap.tilesEnabled = false;

  test('у каждой строки интерфейса есть перевод', () {
    final source = File('lib/l10n/strings.dart').readAsStringSync();
    final literal = RegExp(r"'((?:[^'\\]|\\.)*)'");
    final missing = [
      for (final call in RegExp(
        r"=> tr\(\s*((?:'(?:[^'\\]|\\.)*'\s*)+),?\s*\);",
      ).allMatches(source))
        if (literal.allMatches(call[1]!).map((m) => m[1]).join() case final key
            when !words.containsKey(key))
          key,
    ];
    expect(missing, isEmpty);
  });

  test('маршрут разбирается и подписывается на трёх языках', () {
    final route = CityRoute.fromJson({
      'code': 'Ok',
      'routes': [
        {
          'distance': 1400,
          'duration': 1140,
          'geometry': {
            'coordinates': [
              [69.62, 40.28],
              [69.63, 40.29],
            ],
          },
          'legs': [
            {
              'steps': [
                {
                  'maneuver': {'type': 'turn', 'modifier': 'left'},
                  'name': 'Шарқ',
                  'distance': 240,
                },
              ],
            },
          ],
        },
      ],
    });
    expect(route.line.first.lat, 40.28);
    expect(route.steps.single.text, 'Поверните налево на Шарқ');
    expect(S.duration(route.duration), '19 мин');
    appLang = Lang.en;
    expect(route.steps.single.text, 'Turn left onto Шарқ');
    appLang = Lang.tg;
    expect(route.steps.single.text, 'Ба чап гардед ба Шарқ');
    expect(
      () => CityRoute.fromJson({'code': 'NoRoute'}),
      throwsFormatException,
    );
  });

  test('адрес страницы маршрута принимает только настоящие точки', () {
    final uri = Uri.parse(routePath(40.28, 69.62, 'Кафе & парк'));
    expect(uri.queryParameters['name'], 'Кафе & парк');
    final point = parsePoint(uri.queryParameters['to'])!;
    expect((point.lat, point.lng), (40.28, 69.62));
    for (final bad in [null, '', '1', 'a,b', '200,10']) {
      expect(parsePoint(bad), isNull);
    }
  });

  test('метки ближайшего ивента по времени Худжанда', () {
    final now = DateTime.utc(2026, 12, 1, 6);
    String? label(Duration d) => CityEvent(
      id: 'e',
      title: 't',
      placeName: 'p',
      startsAt: now.add(d),
    ).soonLabel(now);
    expect(label(const Duration(hours: 2)), S.today);
    expect(label(const Duration(days: 1)), S.tomorrow);
    expect(label(const Duration(days: 3)), S.inDays(3));
    expect(label(const Duration(days: 20)), isNull);
    expect(label(const Duration(hours: -7)), isNull);
  });

  for (final lang in [Lang.tg, Lang.en]) {
    for (final route in [
      '/',
      '/search',
      '/place/demo-1',
      '/add',
      '/events',
      '/events/add',
      '/review',
      '/settings',
      '/account',
      '/route?to=40.28,69.62',
    ]) {
      testWidgets('$route без переполнений: ${lang.name}', (t) async {
        appLang = lang;
        t.view.physicalSize = const Size(360, 740);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          KhujandApp(repository: const DemoRepository(), initialRoute: route),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('смена языка в настройках переводит интерфейс', (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), initialRoute: '/settings'),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('lang'), 'en');
  });
}
