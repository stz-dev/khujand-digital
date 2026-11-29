import 'package:flutter_test/flutter_test.dart';
import 'package:khujand_digital/data/models.dart';
import 'package:khujand_digital/data/repository.dart';
import 'package:khujand_digital/l10n/strings.dart';
import 'package:khujand_digital/main.dart';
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
  final list = find.byType(ListView).first;
  for (var i = 0; i < 40; i++) {
    await tester.drag(list, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
}

void main() {
  const routes = [
    '/',
    '/search?q=%D0%A1%D0%B0%D0%BC%D1%81%D0%B0',
    '/search?q=zzz',
    '/search?view=map',
    '/place/demo-1',
    '/place/demo-5',
    '/place/none',
  ];

  for (final width in [360.0, 768.0, 1280.0]) {
    for (final dark in [false, true]) {
      for (final route in routes) {
        testWidgets('$route без переполнений: $width, тёмная: $dark', (
          t,
        ) async {
          _size(t, width);
          await t.pumpWidget(
            KhujandApp(initialRoute: route, initialDark: dark),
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
    await t.pumpWidget(const KhujandApp());
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(TextField)).bottom, lessThan(640 - 80));
  });

  testWidgets('чип на главной открывает результаты и карточку', (t) async {
    _size(t, 360);
    await t.pumpWidget(const KhujandApp());
    await t.pumpAndSettle();
    await t.tap(find.text('Кофе с друзьями').first);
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
    await t.pumpWidget(const KhujandApp(initialRoute: '/search?q=zzz'));
    await t.pumpAndSettle();
    expect(find.text(S.emptyTitle), findsOneWidget);
    await t.tap(find.text('«zzz»'));
    await t.pumpAndSettle();
    expect(find.text(S.found(8)), findsOneWidget);
  });

  testWidgets('фильтры на телефоне открываются листом', (t) async {
    _size(t, 360);
    await t.pumpWidget(const KhujandApp(initialRoute: '/search'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.filters));
    await t.pumpAndSettle();
    await t.tap(find.text(Category.service.label));
    await t.pumpAndSettle();
    await t.tap(find.text(S.apply));
    await t.pumpAndSettle();
    expect(find.text(S.found(1)), findsOneWidget);
  });

  testWidgets('форма отзыва проверяет поля и честно говорит о демо', (t) async {
    _size(t, 1280, 3000);
    await t.pumpWidget(const KhujandApp(initialRoute: '/place/demo-5'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.send));
    await t.pumpAndSettle();
    expect(find.text(S.needRating), findsOneWidget);
    await t.tap(find.byTooltip(S.stars(4)));
    await t.enterText(find.byType(TextField), 'Хорошо');
    await t.tap(find.text(S.send));
    await t.pumpAndSettle();
    expect(find.text(S.demoNotSent), findsOneWidget);
  });

  testWidgets('ошибка загрузки показывает повтор', (t) async {
    _size(t, 360);
    await t.pumpWidget(const KhujandApp(repository: _Broken()));
    await t.pumpAndSettle();
    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(S.retry), findsOneWidget);
  });
}
