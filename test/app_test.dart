import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/services/ai.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

class _Broken extends PlaceRepository {
  const _Broken();
  @override
  Future<List<Place>> load() async => throw Exception('нет сети');
}

void _size(WidgetTester tester, double width, [double height = 740]) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Прокручивает страницу до конца, чтобы построить и проверить все блоки.
Future<void> _scrollThrough(WidgetTester tester) async {
  // На экране карты общей прокрутки нет.
  if (find.byType(ListView).evaluate().isEmpty) return;
  final list = find.byType(ListView).first;
  for (var i = 0; i < 40; i++) {
    await tester.drag(list, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  KhujandMap.tilesEnabled = false;

  const routes = [
    '/',
    '/search?q=%D0%A1%D0%B0%D0%BC%D1%81%D0%B0',
    '/search?q=zzz',
    '/search?view=map',
    '/place/demo-1',
    '/place/demo-5',
    '/place/none',
    '/add',
    '/events',
    '/events/add',
    '/add?replace=demo-1',
    '/review',
    '/settings',
    '/profile',
    '/account',
    '/admin',
    '/route?to=40.28,69.62&name=A',
    '/route',
  ];

  for (final width in [360.0, 768.0, 1280.0]) {
    for (final dark in [false, true]) {
      for (final route in routes) {
        testWidgets('$route без переполнений: $width, тёмная: $dark', (
          t,
        ) async {
          _size(t, width);
          await t.pumpWidget(
            KhujandApp(
              repository: const DemoRepository(),
              initialRoute: route,
              initialDark: dark,
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          await _scrollThrough(t);
        });
      }
    }
  }

  testWidgets('на телефоне поиск виден без прокрутки', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(const KhujandApp(repository: DemoRepository()));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(TextField)).bottom, lessThan(640 - 80));
  });

  testWidgets('чип на главной открывает результаты и карточку', (t) async {
    _size(t, 360);
    await t.pumpWidget(const KhujandApp(repository: DemoRepository()));
    await t.pumpAndSettle();
    await t.tap(find.text('Кофе').first);
    await t.pumpAndSettle();
    expect(find.text(S.found(1)), findsOneWidget);
    await t.ensureVisible(find.text('Демо-кофейня 1'));
    await t.pumpAndSettle();
    await t.tap(find.text('Демо-кофейня 1'));
    await t.pumpAndSettle();
    expect(find.text(S.about), findsOneWidget);
  });

  testWidgets('чип условия убирается', (t) async {
    _size(t, 1280, 900);
    await t.pumpWidget(
      const KhujandApp(
        repository: DemoRepository(),
        initialRoute: '/search?q=zzz',
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(S.emptyTitle), findsOneWidget);
    await t.tap(find.text('«zzz»'));
    await t.pumpAndSettle();
    expect(find.text(S.found(8)), findsOneWidget);
  });

  testWidgets('фильтры на телефоне открываются листом', (t) async {
    _size(t, 360);
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), initialRoute: '/search'),
    );
    await t.pumpAndSettle();
    await t.tap(find.text(S.filters));
    await t.pumpAndSettle();
    await t.tap(find.text(Category.service.label));
    await t.pumpAndSettle();
    await t.tap(find.text(S.apply));
    await t.pumpAndSettle();
    expect(find.text(S.found(1)), findsOneWidget);
  });

  testWidgets('форма отзыва требует оценку и сервер', (t) async {
    _size(t, 1280, 4000);
    await t.pumpWidget(
      const KhujandApp(
        repository: DemoRepository(),
        initialRoute: '/place/demo-5',
      ),
    );
    await t.pumpAndSettle();
    final send = find.widgetWithText(FilledButton, S.leaveReview);
    await t.tap(send);
    await t.pumpAndSettle();
    expect(find.text(S.needRating), findsOneWidget);
    await t.tap(find.byTooltip(S.stars(4)));
    await t.tap(send);
    await t.pumpAndSettle();
    expect(find.text(S.serverOff), findsOneWidget);
  });

  testWidgets('ошибка загрузки показывает повтор', (t) async {
    _size(t, 360);
    await t.pumpWidget(const KhujandApp(repository: _Broken()));
    await t.pumpAndSettle();
    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(S.retry), findsOneWidget);
  });

  testWidgets('нейросеть поднимает лучшее, а при сбое остаётся поиск', (
    t,
  ) async {
    _size(t, 1280, 900);
    for (final status in [200, 500]) {
      final ai = AiSearch(
        service: SubmissionService(
          url: 'https://server',
          key: 'public',
          client: MockClient((request) async {
            if (request.url.path.endsWith('gemini_status')) {
              return http.Response('{"enabled": true}', 200);
            }
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'picks': [
                    {'id': 'demo-1', 'reason': 'подходит'},
                    {'id': 'invented', 'reason': 'выдумка'},
                  ],
                }),
              ),
              status,
            );
          }),
        ),
      );
      await t.pumpWidget(
        KhujandApp(
          key: ValueKey(status),
          repository: const DemoRepository(),
          ai: ai,
          // Свой запрос на каждый случай: ответы нейросети кэшируются.
          initialRoute: '/search?q=${status == 200 ? 'zzz' : 'qqq'}',
        ),
      );
      await t.pumpAndSettle();
      if (status == 200) {
        expect(find.textContaining(S.aiDone), findsOneWidget);
        expect(find.text(S.found(1)), findsOneWidget);
        expect(find.textContaining('выдумка'), findsNothing);
      } else {
        expect(find.text(S.aiFailed), findsOneWidget);
        expect(find.text(S.emptyTitle), findsOneWidget);
      }
    }
  });

  testWidgets('заявка: проверка полей, дубликат и сервер не подключён', (
    t,
  ) async {
    _size(t, 800, 2000);
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), initialRoute: '/add'),
    );
    await t.pumpAndSettle();
    await t.tap(find.text(S.next));
    await t.pumpAndSettle();
    expect(find.text(S.needName), findsOneWidget);
    expect(find.text(S.needCategory), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Демо-кафе 1');
    await t.tap(find.text(Category.food.label));
    await t.tap(find.text(S.next));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'рядом с парком');
    await t.tap(find.text(S.next));
    await t.pumpAndSettle();
    expect(find.text(S.duplicateTitle), findsOneWidget);
    await t.tap(find.text(S.duplicateOther));
    await t.pumpAndSettle();
    await t.tap(find.text(S.sendRequest));
    await t.pumpAndSettle();
    expect(find.text(S.serverOff), findsOneWidget);
    expect(find.text(S.sentTitle), findsNothing);
  });

  testWidgets('проверка: своё не одобрить, чужое можно', (t) async {
    _size(t, 1280, 900);
    var votes = 0;
    Map<String, Object?> item(String id, bool mine) => {
      'kind': 'place',
      'id': id,
      'title': 'Заявка $id',
      'data': {'category': 'food', 'address': 'у парка'},
      'mine': mine,
      'my_vote': null,
      'approvals': 1,
      'rejections': 0,
    };
    SharedPreferences.setMockInitialValues({
      'account': jsonEncode({
        'access_token': 'a',
        'refresh_token': 'r',
        'expires_at': 4000000000,
        'user_id': 'me',
        'username': 'tester',
      }),
    });
    SubmissionService.instance = SubmissionService(
      url: 'https://example.test',
      key: 'public',
      client: MockClient((request) async {
        final Object body = switch (request.url.path) {
          '/auth/v1/signup' => {
            'access_token': 'a',
            'refresh_token': 'r',
            'expires_in': 3600,
          },
          '/rest/v1/rpc/review_queue' => {
            'approvals_needed': 3,
            'items': [item('mine', true), item('other', false)],
          },
          '/rest/v1/rpc/photo_queue' => {'approvals_needed': 3, 'items': []},
          '/rest/v1/rpc/history_queue' => {'items': []},
          _ => {'status': 'pending', 'approvals': ++votes, 'rejections': 0},
        };
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
      }),
    );
    addTearDown(() => SubmissionService.instance = SubmissionService());
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), initialRoute: '/review'),
    );
    await t.pumpAndSettle();
    expect(find.text(S.yourItem), findsOneWidget);
    expect(find.text(S.approve), findsOneWidget);
    await t.tap(find.text(S.approve));
    await t.pumpAndSettle();
    for (var n = 0; n < 5; n++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(votes, 1);
    expect(find.text(S.voteAccepted), findsOneWidget);
  });

  testWidgets('аккаунт: проверка полей, вход и выход', (t) async {
    _size(t, 800, 1400);
    final sent = <String>[];
    SubmissionService.instance = SubmissionService(
      url: 'https://example.test',
      key: 'public',
      client: MockClient((request) async {
        sent.add(request.body);
        final ok = request.body.contains('right');
        return http.Response(
          jsonEncode(
            ok
                ? {
                    'access_token': 'a',
                    'refresh_token': 'r',
                    'expires_in': 3600,
                    'user': {
                      'id': 'u1',
                      'user_metadata': {'username': 'tester'},
                    },
                  }
                : {'error_code': 'invalid_credentials'},
          ),
          ok ? 200 : 400,
        );
      }),
    );
    addTearDown(() => SubmissionService.instance = SubmissionService());
    await t.pumpWidget(
      const KhujandApp(repository: DemoRepository(), initialRoute: '/account'),
    );
    await t.pumpAndSettle();
    Future<void> submit(String login, String password) async {
      await t.enterText(find.byType(TextField).first, login);
      await t.enterText(find.byType(TextField).last, password);
      await t.tap(find.widgetWithText(FilledButton, S.signIn));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await submit('Я', 'x');
    expect(find.text(S.needLoginOrEmail), findsOneWidget);
    expect(sent, isEmpty);
    await submit('tester', 'wrong');
    expect(find.text(S.badLogin), findsOneWidget);
    await submit('Tester', 'right-password');
    expect(find.text(S.signedInAs('tester')), findsOneWidget);
    expect(sent.join(), contains('tester@users.stz-dev.github.io'));
    await t.ensureVisible(find.text(S.signOut));
    await t.tap(find.text(S.signOut));
    await t.pumpAndSettle();
    expect(find.text(S.signedInAs('tester')), findsNothing);
  });
}
