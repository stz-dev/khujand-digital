import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'data/repository.dart';
import 'l10n/strings.dart';
import 'pages/account_page.dart';
import 'pages/add_event_page.dart';
import 'pages/add_place_page.dart';
import 'pages/events_page.dart';
import 'pages/home_page.dart';
import 'pages/place_page.dart';
import 'pages/review_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'services/gemini.dart';
import 'services/notifications.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Без этого экранные дикторы в веб-версии не видят содержимое страницы.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(KhujandApp(fontTheme: (base) => GoogleFonts.onestTextTheme(base)));
}

class KhujandApp extends StatefulWidget {
  const KhujandApp({
    super.key,
    this.fontTheme,
    this.initialRoute,
    this.initialDark,
    this.repository = const PlaceRepository(),
    this.ai,
  });

  /// Подключает шрифт Onest. В тестах не передаётся, чтобы не ходить в сеть.
  final TextTheme Function(TextTheme)? fontTheme;
  final String? initialRoute;
  final bool? initialDark;
  final PlaceRepository repository;
  final GeminiSearch? ai;

  static KhujandAppState of(BuildContext context) =>
      context.findAncestorStateOfType<KhujandAppState>()!;

  @override
  State<KhujandApp> createState() => KhujandAppState();
}

class KhujandAppState extends State<KhujandApp> {
  late ThemeMode _mode = switch (widget.initialDark) {
    true => ThemeMode.dark,
    false => ThemeMode.light,
    null => ThemeMode.system,
  };

  late final GeminiSearch _ai = widget.ai ?? GeminiSearch();

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Пока приложение открыто, новые ивенты проверяются раз в минуту.
    if (EventNotifications.supported) {
      void check() => EventNotifications.check().catchError((Object _) {});
      check();
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void toggleTheme(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    setState(() => _mode = dark ? ThemeMode.light : ThemeMode.dark);
  }

  Route<void> _route(RouteSettings settings) {
    final uri = Uri.parse(settings.name ?? '/');
    final segments = uri.pathSegments;
    final Widget page;
    if (segments.isNotEmpty && segments.first == 'search') {
      page = SearchPage(
        repository: widget.repository,
        ai: _ai,
        initialQuery: uri.queryParameters['q'] ?? '',
        initialCategory: uri.queryParameters['category'],
        smallOnly: uri.queryParameters['small'] == '1',
        mapView: uri.queryParameters['view'] == 'map',
      );
    } else if (segments.length == 2 && segments.first == 'place') {
      page = PlacePage(repository: widget.repository, id: segments[1]);
    } else if (uri.path == '/add') {
      page = AddPlacePage(
        repository: widget.repository,
        editId: uri.queryParameters['edit'],
        replaceId: uri.queryParameters['replace'],
      );
    } else if (uri.path == '/events') {
      page = const EventsPage();
    } else if (uri.path == '/events/add') {
      page = AddEventPage(editId: uri.queryParameters['edit']);
    } else if (uri.path == '/review') {
      page = const ReviewPage();
    } else if (uri.path == '/account') {
      page = const AccountPage();
    } else if (uri.path == '/settings') {
      page = const SettingsPage();
    } else {
      page = HomePage(repository: widget.repository);
    }
    return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, widget.fontTheme),
      darkTheme: buildTheme(Brightness.dark, widget.fontTheme),
      themeMode: _mode,
      initialRoute: widget.initialRoute,
      onGenerateRoute: _route,
      // Прямая ссылка открывает главную и поверх неё нужную страницу.
      onGenerateInitialRoutes: (name) => [
        _route(const RouteSettings(name: '/')),
        if (name != '/') _route(RouteSettings(name: name)),
      ],
    );
  }
}
