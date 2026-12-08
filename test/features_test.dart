import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/lang.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/l10n/words.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/services/route.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:khujand_digital/widgets/splash.dart';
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

  test('метки ближайшего события по времени Худжанда', () {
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

  test('история места: запись уходит на сервер и проверяется', () async {
    SharedPreferences.setMockInitialValues({
      'account':
          '{"access_token":"a","refresh_token":"r","expires_at":9999999999,'
          '"user_id":"u","username":"u"}',
    });
    final calls = <String>[];
    final service = SubmissionService(
      url: 'https://server',
      key: 'public',
      client: MockClient((request) async {
        final name = request.url.pathSegments.last;
        calls.add(name);
        return http.Response(switch (name) {
          'add_history' => '"h1"',
          'ai_check_history' => '{"hidden":true}',
          _ =>
            '{"approvals_needed":2,"items":[{"id":"h1","card":"c","text":"t",'
                '"date":"2026-12-01T10:00:00Z","my_vote":false}]}',
        }, 200);
      }),
    );
    expect(await service.addHistory('c', 'Новое меню'), isTrue);
    expect(calls, ['add_history', 'ai_check_history']);
    final list = await service.historyList('c');
    expect((list.needed, list.against), (2, 3));
    expect(list.items.single.verified, isFalse);
    expect(list.items.single.myVote, isFalse);
  });

  test('новое место: нейросеть решает, а сбой не теряет заявку', () async {
    SharedPreferences.setMockInitialValues({
      'account':
          '{"access_token":"a","refresh_token":"r","expires_at":9999999999,'
          '"user_id":"u","username":"u"}',
    });
    for (final (body, status, expected) in [
      ('{"status":"published","ai":"ok"}', 200, Checked.published),
      ('{"status":"pending","ai":"rejected"}', 200, Checked.flagged),
      ('{"status":"pending","ai":"unavailable"}', 200, Checked.pending),
      ('{"message":"x"}', 500, Checked.pending),
    ]) {
      final service = SubmissionService(
        url: 'https://server',
        key: 'public',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/places')) {
            expect(request.headers['Prefer'], 'return=representation');
            return http.Response('[{"id":"1"}]', 201);
          }
          return http.Response(body, status);
        }),
      );
      expect(
        await service.submit(Draft(name: 'Кафе', category: Category.food)),
        expected,
      );
    }
  });

  test('непроверенное место отмечено, прежние одобренные — нет', () async {
    final service = SubmissionService(
      url: 'https://server',
      key: 'public',
      client: MockClient(
        (_) async => http.Response(
          '[{"id":"1","name":"A","category":"food","verified":false},'
          '{"id":"2","name":"B","category":"food"}]',
          200,
        ),
      ),
    );
    final places = await service.published();
    expect(places.map((p) => p.badge(DateTime.now())), [
      TrustBadge.fresh,
      TrustBadge.user,
    ]);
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
      '/profile',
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

  testWidgets('заставка показывается при запуске и уходит', (t) async {
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), splash: true),
    );
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SplashGate), findsOneWidget);
    expect(t.takeException(), isNull);
    final splashText = find.descendant(
      of: find.byType(ExcludeSemantics),
      matching: find.text(S.appName),
    );
    expect(splashText, findsWidgets);
    await t.pump(SplashGate.shown);
    await t.pump(SplashGate.fade);
    await t.pumpAndSettle();
    expect(splashText, findsNothing);
    expect(t.takeException(), isNull);
  });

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
