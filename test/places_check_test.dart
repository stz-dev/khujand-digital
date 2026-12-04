import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/filters.dart';
import 'package:khujand_digital/l10n/lang.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/theme.dart';
import 'package:khujand_digital/widgets/check_places.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Place _place(int i) => Place.fromOsm({
  'id': 'osm-n$i',
  'name': 'Место $i',
  'category': 'shop',
  'kind': 'goods',
  'typeLabel': 'Аптека',
  'address': 'Рядом: улица Фирдоуси',
  'description': 'Описание $i',
  'lat': 40.28,
  'lng': 69.62,
});

void main() {
  tearDown(() => appLang = Lang.ru);

  test('пометка «Рядом» переводится, остальной адрес нет', () {
    expect(localAddress('Рядом: улица Фирдоуси'), 'Рядом: улица Фирдоуси');
    appLang = Lang.en;
    expect(localAddress('Рядом: улица Фирдоуси'), 'Near: улица Фирдоуси');
    expect(localAddress('Рядом: Гагарина, дом 5'), 'Near: Гагарина, house 5');
    expect(localAddress('улица Фирдоуси'), 'улица Фирдоуси');
    appLang = Lang.tg;
    expect(localAddress('Рядом: Фирдавсӣ'), 'Наздик: Фирдавсӣ');
  });

  test('описание из OpenStreetMap попадает в карточку', () {
    expect(_place(1).description, 'Описание 1');
  });

  test('каждый тип формы существует и подходит под свой фильтр', () {
    for (final category in Category.values) {
      for (final id in categoryKinds[category]!) {
        final label = kindById(id)!.typeName;
        expect(kindOf(category, label), isNotNull, reason: '$category $id');
      }
    }
  });

  test('без обновления базы заявка уходит без типа места', () async {
    SharedPreferences.setMockInitialValues({
      'account': jsonEncode({
        'access_token': 'a',
        'refresh_token': 'r',
        'expires_at': 4000000000,
        'user_id': 'me',
        'username': 'tester',
      }),
    });
    final sent = <Map<String, dynamic>>[];
    final service = SubmissionService(
      url: 'https://server',
      key: 'public',
      client: MockClient((request) async {
        if (!request.url.path.endsWith('/places')) {
          return http.Response('{}', 200);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        sent.add(body);
        return body.containsKey('place_type')
            ? http.Response('{"code":"PGRST204"}', 400)
            : http.Response('[{"id":"1"}]', 201);
      }),
    );
    await service.submit(
      Draft(name: 'Аптека 7', category: Category.shop, placeType: 'pharmacy'),
    );
    expect(sent.map((b) => b['place_type']), ['pharmacy', null]);
  });

  testWidgets('три места для проверки и кнопка «показать другие»', (t) async {
    t.view.physicalSize = const Size(360, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: CheckPlaces([for (var i = 0; i < 50; i++) _place(i)]),
          ),
        ),
      ),
    );
    Set<String> names() => {
      for (final w in t.widgetList<Text>(find.textContaining('Место ')))
        w.data!,
    };
    final first = names();
    expect(first.length, 3);
    await t.tap(find.text(S.verifyMore));
    await t.pump();
    expect(names().length, 3);
    expect(names(), isNot(first));
    expect(t.takeException(), isNull);
  });
}
