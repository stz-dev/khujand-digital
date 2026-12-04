import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/services/update.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Подменяет выпуск на GitHub и минимальную версию на сервере.
Updates _updates({required int build, int latest = 30, int? minimum = 1}) {
  SubmissionService.instance = SubmissionService(
    url: 'https://server',
    key: 'public',
    client: MockClient(
      (request) async =>
          request.url.path.endsWith('/app_config') && minimum != null
          ? http.Response(jsonEncode({'min_build': minimum}), 200)
          : http.Response('{}', 500),
    ),
  );
  return Updates(
    build: build,
    web: false,
    client: MockClient(
      (_) async => http.Response(jsonEncode({'tag_name': 'v1.0.$latest'}), 200),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    SubmissionService.instance = SubmissionService();
    Updates.instance = Updates();
  });
  KhujandMap.tilesEnabled = false;

  test('обновление: нет, необязательное и обязательное', () async {
    expect(await _updates(build: 30).check(), isNull);
    final optional = await _updates(build: 25, minimum: 20).check();
    expect((optional!.latest, optional.required), (30, false));
    expect((await _updates(build: 25, minimum: 26).check())!.required, isTrue);
    // Минимальная версия выше выпущенной: заставить обновиться нечем.
    expect((await _updates(build: 25, minimum: 99).check())!.required, isFalse);
    // Без номера сборки проверка выключена.
    expect(await _updates(build: 0).check(), isNull);
  });

  test('обязательное обновление помнится без интернета и снимается', () async {
    await _updates(build: 25, minimum: 28).check();
    final offline = Updates(
      build: 25,
      web: false,
      client: MockClient((_) async => http.Response('', 500)),
    );
    await offline.restore();
    expect(offline.found.value!.required, isTrue);
    await expectLater(offline.check(), throwsA(isA<BackendError>()));
    expect(offline.found.value!.required, isTrue);
    await _updates(build: 25, minimum: 1).check();
    final later = _updates(build: 25);
    await later.restore();
    expect(later.found.value, isNull);
  });

  test('лимит GitHub API: метка берётся со страницы выпусков', () async {
    final updates = Updates(
      build: 25,
      web: false,
      client: MockClient(
        (request) async => request.url.host == 'api.github.com'
            ? http.Response('{}', 403)
            : http.Response(
                '',
                302,
                headers: {
                  'location': 'https://github.com/stz-dev/khujand-digital/releases/tag/v1.0.31',
                },
              ),
      ),
    );
    expect(await updates.latestBuild(), 31);
  });

  for (final required in [false, true]) {
    testWidgets('окно обновления, обязательное: $required', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Updates.instance = _updates(build: 25, minimum: required ? 28 : 1);
      await t.pumpWidget(
        const KhujandApp(
          repository: DemoRepository(),
          initialRoute: '/settings',
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text(S.updateLater),
        required ? findsNothing : findsOneWidget,
      );
      // Касание мимо окна закрывает только необязательное.
      await t.tapAt(const Offset(5, 5));
      await t.pumpAndSettle();
      expect(
        find.byType(AlertDialog),
        required ? findsOneWidget : findsNothing,
      );
      if (required) {
        // Браузер не открылся: ссылка показана, её можно скопировать.
        // Такая же кнопка есть в настройках под окном.
        await t.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(S.updateNow),
          ),
        );
        // Ответ «плагина нет» приходит из движка, а не по часам теста.
        await t.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await t.pumpAndSettle();
        expect(find.text(S.copyLink), findsOneWidget);
        await t.tap(find.text(S.copyLink));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
      if (!required) {
        // Позже обновить можно из настроек.
        await t.scrollUntilVisible(
          find.text(S.updateNow),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(S.versionLine('1.0.25', '1.0.30')), findsOneWidget);
      }
    });
  }
}
