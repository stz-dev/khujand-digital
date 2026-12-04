import 'package:flutter_test/flutter_test.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/main.dart';
import 'package:khujand_digital/pages/route_page.dart';
import 'package:khujand_digital/services/geocode.dart';
import 'package:khujand_digital/services/location.dart';
import 'package:khujand_digital/services/submissions.dart';
import 'package:khujand_digital/widgets/khujand_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(WidgetTester t, String route) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    KhujandApp(repository: const DemoRepository(), initialRoute: route),
  );
  await t.pumpAndSettle();
}

void main() {
  test('соцсети и сайт из OpenStreetMap попадают в карточку', () {
    final place = Place.fromOsm({
      'id': 'osm-n1',
      'name': 'Проверка',
      'category': 'food',
      'kind': 'food',
      'typeLabel': 'Кафе',
      'lat': 40.28,
      'lng': 69.62,
      'instagram': 'furqonmobile.tj',
      'website': 'https://tajburger.tj/',
    });
    expect(place.instagram, 'furqonmobile.tj');
    expect(place.website, 'https://tajburger.tj/');
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    RoutePage.locator = locate;
    RoutePage.finder = findLocation;
  });
  KhujandMap.tilesEnabled = false;

  test('соцсети: из ссылки берётся имя страницы', () {
    for (final value in [
      'khujand',
      ' https://www.instagram.com/khujand/ ',
      'tiktok.com/@khujand?lang=ru',
      'https://t.me/khujand',
    ]) {
      expect(socialName(value), 'khujand', reason: value);
    }
    expect(socialName('@khujand'), '@khujand');
    expect(socialName('https://example.com/x'), 'https://example.com/x');
    final json = Draft(tiktok: 'https://www.tiktok.com/@kd.tj').toJson();
    expect(json['tiktok'], 'kd.tj');
  });

  testWidgets('геолокация выключена: окно включения, потом место найдено', (
    t,
  ) async {
    var asked = 0;
    var opened = 0;
    RoutePage.locator = () async {
      asked++;
      return LocationResult.failed(
        S.locationOff,
        openSettings: () async {
          opened++;
          return true;
        },
      );
    };
    await _open(t, '/route?to=40.28,69.62&name=A');
    expect(find.text(S.enableLocation), findsOneWidget);
    await t.tap(find.text(S.turnOn));
    await t.pumpAndSettle();
    expect((asked, opened), (1, 1));
    // Вернулся из настроек: приложение проверяет ещё раз.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(asked, 2);
    await t.tap(find.text(S.cancel));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('место без координат ищется по адресу', (t) async {
    final queries = <String>[];
    RoutePage.finder = (query) async {
      queries.add(query);
      return queries.length < 2
          ? const []
          : const [FoundLocation('A', '', 40.28, 69.62)];
    };
    RoutePage.locator = () async => LocationResult.failed(S.locationError);
    await _open(t, '/route?name=Coffee&q=Tamburi+Street%2C+15');
    expect(queries, ['Tamburi Street, 15', 'Coffee']);
    expect(find.text(S.foundByAddress), findsOneWidget);
    expect(find.text(S.enableLocation), findsOneWidget);
  });

  testWidgets('место не найдено: точку выбирают на карте', (t) async {
    RoutePage.finder = (_) async => const [];
    await _open(t, '/route?name=Coffee');
    expect(find.text(S.pickTarget), findsOneWidget);
    expect(find.byType(KhujandMap), findsOneWidget);
  });

  testWidgets('пустая полоса от застрявшей клавиатуры не остаётся', (t) async {
    await _open(t, '/settings');
    double bottom() => t.getRect(find.byType(ListView).first).bottom;
    final normal = bottom();
    t.view.viewInsets = const FakeViewPadding(bottom: 360);
    await t.pumpAndSettle();
    expect(bottom(), normal);
    // С выбранным полем ввода место под клавиатуру оставляется.
    t.view.resetViewInsets();
    await t.pumpWidget(const SizedBox());
    await _open(t, '/search');
    t.view.viewInsets = const FakeViewPadding(bottom: 360);
    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    expect(
      t.getRect(find.byType(ListView).first).bottom,
      lessThanOrEqualTo(844 - 360),
    );
  });
}
