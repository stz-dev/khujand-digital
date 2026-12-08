import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _code = '0123456789abcdef0123456789abcdef';

/// Поддельный сервер: запоминает вызовы и отвечает заготовками.
SubmissionService _server(List<(String, String)> calls) => SubmissionService(
  url: 'https://server',
  key: 'public',
  client: MockClient((request) async {
    final path = request.url.path;
    calls.add((path, request.body));
    final Object? body = switch (path.split('/').last) {
      'events' when request.method == 'GET' => [
        {
          'id': 'e1',
          'title': 'Пикник',
          'starts_at': DateTime.now()
              .add(const Duration(days: 2))
              .toUtc()
              .toIso8601String(),
          'place_name': 'Парк',
          'lat': 40.28,
          'lng': 69.62,
          'visibility': 'private',
          'contact': '+992 900',
          'author': 'me',
        },
      ],
      'events' => [
        {'id': 'e2'},
      ],
      'event_stats' => [
        {'id': 'e1', 'count': 4, 'going': false},
      ],
      'join_event' => {'count': 5, 'going': true},
      'join_by_code' => 'e1',
      'set_event_invites' => {
        'code': _code,
        'logins': ['ali'],
        'unknown': ['nobody'],
      },
      'place_extra' => {
        'reviews': [
          {
            'id': 'r1',
            'login': 'madina',
            'stars': 4,
            'text': 'Вкусно',
            'date': '2026-12-01T10:00:00Z',
            'mine': false,
          },
        ],
        'photos': <Object>[],
      },
      'ratings' => {
        'org-x': [4.5, 2],
      },
      'places' || 'hidden_cards' => <Object>[],
      'is_admin' => false,
      _ => null,
    };
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  }),
);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester t, String route) async {
  await t.pumpWidget(
    KhujandApp(repository: const DemoRepository(), initialRoute: route),
  );
  await _settle(t);
}

void main() {
  KhujandMap.tilesEnabled = false;
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'account': jsonEncode({
        'access_token': 'a',
        'refresh_token': 'r',
        'expires_at': 4000000000,
        'user_id': 'me',
        'username': 'tester',
      }),
    }),
  );
  tearDown(() => SubmissionService.instance = SubmissionService());

  test('приглашение и логины разбираются из текста', () {
    expect(inviteCode('https://x/events/?invite=$_code'), _code);
    expect(inviteCode(' $_code '), _code);
    expect(inviteCode('привет'), isNull);
    expect(parseLogins('ali, @madina;  u3\nu4'), [
      'ali',
      '@madina',
      'u3',
      'u4',
    ]);
  });

  test('закрытое событие уходит с пометкой, открытое без неё', () async {
    final calls = <(String, String)>[];
    final service = _server(calls);
    Future<Map<String, dynamic>> send(bool closed) async {
      calls.clear();
      final id = await service.saveEvent(
        title: 'Пикник',
        startsAt: DateTime.utc(2027),
        placeName: 'Парк',
        closed: closed,
      );
      expect(id, 'e2');
      return jsonDecode(calls.single.$2) as Map<String, dynamic>;
    }

    expect((await send(true))['visibility'], 'private');
    expect((await send(false)).containsKey('visibility'), isFalse);
    final access = await service.setInvites('e2', ['ali', 'nobody']);
    expect(access.unknown, ['nobody']);
    expect(access.link, endsWith('events/?invite=$_code'));
  });

  test('при правке пустые контакты стираются, прочее не трогается', () async {
    final calls = <(String, String)>[];
    await _server(calls).updatePlace('1', Draft(name: 'Кафе'));
    final p = (jsonDecode(calls.single.$2) as Map)['p'] as Map;
    expect(p.containsKey('telegram'), isTrue);
    expect(p['telegram'], isNull);
    expect(p.containsKey('phone'), isFalse);
  });

  testWidgets('событие: закрытое, контакт, участие и счётчик', (t) async {
    _size(t, 360, 1600);
    final calls = <(String, String)>[];
    SubmissionService.instance = _server(calls);
    await _open(t, '/events');
    expect(find.text('🔒 ${S.friendsOnly}'), findsOneWidget);
    expect(find.text(S.contactIs('+992 900')), findsOneWidget);
    expect(find.text(S.going(4)), findsOneWidget);
    await t.tap(find.text(S.joinEvent));
    await _settle(t);
    expect(find.text(S.going(5)), findsOneWidget);
    expect(find.text(S.youGoing), findsOneWidget);
    expect(find.text(S.cancelGoing), findsOneWidget);
    calls.clear();
    await t.tap(find.text(S.cancelGoing));
    await _settle(t);
    expect(
      calls.any(
        (c) => c.$1.endsWith('join_event') && c.$2.contains('"p_going":false'),
      ),
      isTrue,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('приглашение вставляется в приложении', (t) async {
    _size(t, 360, 1600);
    final calls = <(String, String)>[];
    SubmissionService.instance = _server(calls);
    await _open(t, '/events');
    await t.tap(find.text(S.enterInvite));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'https://x/?invite=$_code');
    await t.tap(find.text(S.joinInvite));
    await _settle(t);
    expect(
      calls.any((c) => c.$1.endsWith('join_by_code') && c.$2.contains(_code)),
      isTrue,
    );
    expect(find.text(S.inviteAccepted), findsOneWidget);
  });

  testWidgets('на странице места видны отзывы жителей', (t) async {
    _size(t, 360, 4000);
    SubmissionService.instance = _server([]);
    await _open(t, '/place/demo-1');
    expect(find.text('madina'), findsOneWidget);
    expect(find.text('Вкусно'), findsOneWidget);
    expect(find.text(S.addPhotos), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('фильтры меток на карте прячутся своей кнопкой', (t) async {
    _size(t, 360, 800);
    SubmissionService.instance = _server([]);
    await _open(t, '/search?view=map');
    expect(find.text(S.mapMarkers), findsNothing);
    await t.tap(find.text(S.filters));
    await _settle(t);
    expect(find.text(S.mapMarkers), findsOneWidget);
    expect(find.text(S.verifiedOnly), findsOneWidget);
    await t.tap(find.text(S.hideFilters));
    await _settle(t);
    expect(find.text(S.mapMarkers), findsNothing);
    expect(t.takeException(), isNull);
  });
}
