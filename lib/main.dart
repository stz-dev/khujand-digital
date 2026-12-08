import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'data/repository.dart';
import 'l10n/strings.dart';
import 'links.dart';
import 'pages/account_page.dart';
import 'pages/add_event_page.dart';
import 'pages/add_place_page.dart';
import 'pages/events_page.dart';
import 'pages/home_page.dart';
import 'pages/place_page.dart';
import 'pages/profile_page.dart';
import 'pages/review_page.dart';
import 'pages/search_page.dart';
import 'pages/settings_page.dart';
import 'services/ai.dart';
import 'services/notifications.dart';
import 'services/push.dart';
import 'services/update.dart';
import 'theme.dart';
import 'widgets/keyboard_guard.dart';
import 'widgets/splash.dart';
import 'widgets/update_gate.dart';
import 'pages/route_page.dart';
import 'services/route.dart';
import 'pages/admin_page.dart';
import 'l10n/lang.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLang();
  // Без этого экранные дикторы в веб-версии не видят содержимое страницы.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(
    KhujandApp(
      fontTheme: (base) => GoogleFonts.onestTextTheme(base),
      splash: true,
    ),
  );
}

class KhujandApp extends StatefulWidget {
  const KhujandApp({
    super.key,
    this.fontTheme,
    this.initialRoute,
    this.initialDark,
    this.repository = const PlaceRepository(),
    this.ai,
    this.splash = false,
  });

  /// Заставка при запуске; в тестах выключена.
  final bool splash;

  /// Подключает шрифт Onest. В тестах не передаётся, чтобы не ходить в сеть.
  final TextTheme Function(TextTheme)? fontTheme;
  final String? initialRoute;
  final bool? initialDark;
  final PlaceRepository repository;
  final AiSearch? ai;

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

  late final AiSearch _ai = widget.ai ?? AiSearch();

  Timer? _timer;

  late final AppLifecycleListener _lifecycle;

  /// Необязательное обновление предлагается один раз за запуск.
  bool _offered = false;

  Future<void> _checkUpdate() async {
    try {
      final update = await Updates.instance.check();
      if (update == null || update.required || _offered || !mounted) return;
      final context = _navigator.currentState?.overlay?.context;
      if (context == null || !context.mounted) return;
      _offered = true;
      await showDialog<void>(
        context: context,
        builder: (_) => UpdateDialog(update),
      );
    } catch (_) {
      // Без интернета приложение работает как обычно.
    }
  }

  var _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!Updates.instance.recent) _checkUpdate();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Updates.instance.restore();
      await _checkUpdate();
    });
    // Нажатие на уведомление открывает ивент.
    Push.start((id) => _navigator.currentState?.pushNamed('/events?id=$id'))
        .catchError((Object _) => false);
    // Пока приложение открыто, новые события проверяются раз в минуту.
    if (EventNotifications.supported) {
      void check() => EventNotifications.check().catchError((Object _) {});
      check();
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Куда вернуться после смены языка.
  String? _restart;

  Future<void> setLang(Lang lang) async {
    if (lang == appLang) return;
    await saveLang(lang);
    if (!mounted) return;
    setState(() {
      _navigator = GlobalKey<NavigatorState>();
      _restart = '/settings';
    });
    Push.register().catchError((Object _) => false);
  }

  void toggleTheme(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    setState(() => _mode = dark ? ThemeMode.light : ThemeMode.dark);
  }

  Route<void> _route(RouteSettings settings) {
    final uri = appUri(settings.name ?? '/');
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
        adminId: uri.queryParameters['admin'],
      );
    } else if (uri.path == '/route') {
      page = RoutePage(
        to: parsePoint(uri.queryParameters['to']),
        name: uri.queryParameters['name'],
        address: uri.queryParameters['q'],
      );
    } else if (uri.path == '/events') {
      page = EventsPage(
        targetId: uri.queryParameters['id'],
        invite: uri.queryParameters['invite'],
      );
    } else if (uri.path == '/events/add') {
      page = AddEventPage(
        editId: uri.queryParameters['edit'],
        adminId: uri.queryParameters['admin'],
      );
    } else if (uri.path == '/admin') {
      page = AdminPage(repository: widget.repository);
    } else if (uri.path == '/review') {
      page = ReviewPage(repository: widget.repository);
    } else if (uri.path == '/profile') {
      page = ProfilePage(repository: widget.repository);
    } else if (uri.path == '/account') {
      page = const AccountPage();
    } else if (uri.path == '/settings') {
      page = const SettingsPage();
    } else {
      page = HomePage(repository: widget.repository);
    }
    return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
  }

  /// Заставка стоит выше приложения и не повторяется при смене языка.
  @override
  Widget build(BuildContext context) {
    final app = _app(context);
    return widget.splash
        ? Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery.fromView(
              view: View.of(context),
              child: SplashGate(child: app),
            ),
          )
        : app;
  }

  Widget _app(BuildContext context) {
    return MaterialApp(
      // Смена языка пересоздаёт экраны, чтобы все тексты обновились.
      key: ValueKey(appLang),
      navigatorKey: _navigator,
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, widget.fontTheme),
      darkTheme: buildTheme(Brightness.dark, widget.fontTheme),
      themeMode: _mode,
      initialRoute: _restart ?? widget.initialRoute,
      onGenerateRoute: _route,
      builder: (context, child) =>
          UpdateGate(child: KeyboardGuard(child: child!)),
      // Прямая ссылка открывает главную и поверх неё нужную страницу.
      onGenerateInitialRoutes: (name) => [
        _route(const RouteSettings(name: '/')),
        if (name != '/') _route(RouteSettings(name: name)),
      ],
    );
  }
}
