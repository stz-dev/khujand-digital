import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/links.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = {
  'access_token': 'new',
  'refresh_token': 'r',
  'expires_in': 3600,
  'user': {
    'id': 'u9',
    'email': 'ali@example.tj',
    'user_metadata': {'username': 'ali'},
  },
};

SubmissionService _server(List<(String, String)> calls) => SubmissionService(
  url: 'https://server',
  key: 'public',
  client: MockClient((request) async {
    final path = request.url.path;
    calls.add((path, request.body));
    final Object? body = switch (path.split('/').last) {
      'username_free' => true,
      'signup' => {
        'id': 'u9',
        'identities': <Object>[1],
      },
      'verify' => _session,
      'my_profile' => {'username': 'ali_1', 'blocked': false},
      'is_admin' => false,
      'place_extra' => {
        'reviews': [
          {
            'id': 'r1',
            'login': 'madina',
            'stars': 1,
            'text': 'Спам',
            'date': '2026-12-01T10:00:00Z',
            'mine': false,
          },
        ],
        'photos': <Object>[],
      },
      'ratings' => <String, Object>{},
      'places' || 'hidden_cards' => <Object>[],
      _ => null,
    };
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  }),
);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester t, String route, double height) async {
  t.view.physicalSize = Size(360, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    KhujandApp(repository: const DemoRepository(), initialRoute: route),
  );
  await _settle(t);
}

void main() {
  KhujandMap.tilesEnabled = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => SubmissionService.instance = SubmissionService());

  test('ссылки сайта открывают те же экраны приложения', () {
    expect(
      appUri('/khujand-digital/events/?invite=abc').toString(),
      '/events?invite=abc',
    );
    expect(appUri('/khujand-digital/place/?id=osm-n1').path, '/place/osm-n1');
    expect(appUri('/khujand-digital/').path, '/');
    expect(appUri('/search?q=кофе').queryParameters['q'], 'кофе');
    expect(appUri('/place/demo-1').path, '/place/demo-1');
  });

  testWidgets('регистрация по почте: согласие, код и вход', (t) async {
    final calls = <(String, String)>[];
    SubmissionService.instance = _server(calls);
    await _open(t, '/account', 1600);
    await t.tap(find.text(S.signUp));
    await _settle(t);
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'ali');
    await t.enterText(fields.at(1), 'Ali@Example.tj');
    await t.enterText(fields.at(2), 'password-1');
    final create = find.widgetWithText(FilledButton, S.createAccount);
    await t.tap(create);
    await _settle(t);
    expect(find.text(S.needAgree), findsOneWidget);
    expect(calls, isEmpty);
    await t.tap(find.byType(Checkbox));
    await t.tap(create);
    await _settle(t);
    expect(find.text(S.codeIntro), findsOneWidget);
    final signup = calls.firstWhere((c) => c.$1.endsWith('signup')).$2;
    expect(signup, contains('ali@example.tj'));
    await t.enterText(find.byType(TextField), '123456');
    await t.tap(find.widgetWithText(FilledButton, S.confirmCode));
    await _settle(t);
    // Занятый логин получил номер: показывается серверный.
    expect(find.text(S.signedInAs('ali_1')), findsOneWidget);
    expect(find.text('ali@example.tj'), findsOneWidget);
    expect(find.text(S.deleteAccount), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('забытый пароль: код и новый пароль', (t) async {
    final calls = <(String, String)>[];
    SubmissionService.instance = _server(calls);
    await _open(t, '/account', 1600);
    await t.tap(find.text(S.forgotPassword));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'ali@example.tj');
    await t.tap(find.widgetWithText(FilledButton, S.getCode));
    await _settle(t);
    expect(find.text(S.resetIntro), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '654321');
    await t.enterText(find.byType(TextField).last, 'password-2');
    await t.tap(find.widgetWithText(FilledButton, S.changePassword));
    await _settle(t);
    expect(calls.any((c) => c.$1.endsWith('recover')), isTrue);
    expect(
      calls.any((c) => c.$1.endsWith('/user') && c.$2.contains('password-2')),
      isTrue,
    );
    expect(find.text(S.signedInAs('ali_1')), findsOneWidget);
  });

  testWidgets('жалоба на отзыв уходит с причиной', (t) async {
    SharedPreferences.setMockInitialValues({
      'account': jsonEncode({
        'access_token': 'a',
        'refresh_token': 'r',
        'expires_at': 4000000000,
        'user_id': 'me',
        'username': 'tester',
      }),
    });
    final calls = <(String, String)>[];
    SubmissionService.instance = _server(calls);
    await _open(t, '/place/demo-1', 4000);
    await t.tap(find.widgetWithText(TextButton, S.complain));
    await _settle(t);
    await t.tap(find.text(S.reason('abuse')));
    await t.tap(find.widgetWithText(FilledButton, S.sendReport));
    await _settle(t);
    final sent = calls.firstWhere((c) => c.$1.endsWith('report_item')).$2;
    expect(sent, contains('"p_item":"r1"'));
    expect(sent, contains('abuse'));
    expect(find.text(S.reportSent), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
