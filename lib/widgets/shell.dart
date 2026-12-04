import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import '../l10n/lang.dart';

/// Центрирует содержимое и задаёт поля.
class Contained extends StatelessWidget {
  const Contained({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Layout.container + 48),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.isPhone ? 16 : 24),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

Future<void> showSoon(BuildContext context, String message) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(S.soonTitle, style: sheet.h3)),
            const SizedBox(height: 8),
            Text(message, style: sheet.body),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(sheet),
              child: Text(S.ok),
            ),
          ],
        ),
      ),
    ),
  );
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> openLink(BuildContext context, Uri uri) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) showMessage(context, S.linkFailed);
}

void openAddPlace(BuildContext context) =>
    Navigator.of(context).pushNamed('/add');

void goHome(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst);

enum NavTab {
  home(Icons.home_outlined, '/'),
  search(Icons.search, '/search'),
  map(Icons.map_outlined, '/search?view=map'),
  events(Icons.event_outlined, '/events'),
  review(Icons.fact_check_outlined, '/review'),
  profile(Icons.account_circle_outlined, '/profile');

  const NavTab(this.icon, this.route);
  final IconData icon;
  final String route;

  String get label => switch (this) {
    home => S.home,
    search => S.search,
    map => S.map,
    events => S.events,
    review => S.review,
    profile => S.profile,
  };

  /// Вкладки в шапке большого экрана.
  static const header = [home, search, map, events, review];

  /// Нижняя панель телефона; null — кнопка «+» посередине.
  static const bar = [home, map, null, events, profile];

  /// Поиск и проверка своей вкладки на телефоне не имеют.
  NavTab get onBar => switch (this) {
    search => home,
    review => profile,
    _ => this,
  };

  /// Для нижней панели: длинные слова не переносятся.
  String get shortLabel =>
      this == events && appLang == Lang.tg ? 'Чорабинӣ' : label;
}

/// Что добавить: место или ивент.
Future<void> showAddMenu(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) {
      void go(String route) {
        Navigator.pop(sheet);
        Navigator.of(context).pushNamed(route);
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(S.addWhat, style: sheet.h3)),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  Icons.add_location_alt_outlined,
                  color: sheet.colors.accent,
                ),
                title: Text(S.addPlaceShort),
                subtitle: Text(S.addPlaceHint),
                onTap: () => go('/add'),
              ),
              ListTile(
                leading: Icon(
                  Icons.event_available_outlined,
                  color: sheet.colors.accent,
                ),
                title: Text(S.addEventShort),
                subtitle: Text(S.addEventHint),
                onTap: () => go('/events/add'),
              ),
              const SizedBox(height: 8),
              Text(S.addStoryHint, style: sheet.caption),
            ],
          ),
        ),
      );
    },
  );
}

void openTab(BuildContext context, NavTab tab) {
  goHome(context);
  if (tab != NavTab.home) Navigator.of(context).pushNamed(tab.route);
}

/// Общий каркас: шапка, прокрутка и нижняя панель на телефоне.
class PageShell extends StatelessWidget {
  const PageShell({
    super.key,
    this.children = const [],
    this.body,
    this.tab,
    this.onTab,
  });

  /// Содержимое на весь экран без общей прокрутки (карта).
  final Widget? body;

  final List<Widget> children;
  final NavTab? tab;

  /// Позволяет странице самой переключить вкладку. Вернуть true, если сделано.
  final bool Function(NavTab)? onTab;

  void _select(BuildContext context, NavTab next) {
    if (next == tab || (onTab?.call(next) ?? false)) return;
    openTab(context, next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(tab: tab, onSelect: (t) => _select(context, t)),
            Expanded(
              child:
                  body ??
                  ListView.builder(
                    itemCount: children.length,
                    itemBuilder: (_, i) => children[i],
                  ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: context.isDesktop ? null : _bar(context),
    );
  }

  Widget _bar(BuildContext context) {
    final active = tab?.onBar;
    final index = active == null ? -1 : NavTab.bar.indexOf(active);
    final bar = NavigationBar(
      backgroundColor: context.colors.surface,
      selectedIndex: index < 0 ? 0 : index,
      indicatorColor: index < 0 ? Colors.transparent : Brand.leaf,
      onDestinationSelected: (i) {
        final next = NavTab.bar[i];
        next == null ? showAddMenu(context) : _select(context, next);
      },
      destinations: [
        for (final item in NavTab.bar)
          if (item == null)
            NavigationDestination(
              icon: CircleAvatar(
                radius: 22,
                backgroundColor: context.colors.accent,
                child: Icon(Icons.add, color: context.colors.onAccent),
              ),
              label: '',
              tooltip: S.addPlace,
            )
          else
            NavigationDestination(
              icon: Icon(item.icon),
              // На светлой подложке значок тёмный в обеих темах.
              selectedIcon: index < 0
                  ? null
                  : Icon(item.icon, color: active == item ? Brand.ink : null),
              label: item.shortLabel,
            ),
      ],
    );
    if (index >= 0) return bar;
    // У страницы нет своей вкладки: ни одна не выглядит выбранной.
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return NavigationBarTheme(
      data: NavigationBarTheme.of(context).copyWith(
        labelTextStyle: WidgetStatePropertyAll(
          context.texts.labelMedium!.copyWith(color: muted),
        ),
        iconTheme: WidgetStatePropertyAll(
          IconThemeData(color: muted, size: 24),
        ),
      ),
      child: bar,
    );
  }
}

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.tab, required this.onSelect});
  final NavTab? tab;
  final ValueChanged<NavTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final desktop = context.isDesktop;
    final logo = InkWell(
      borderRadius: BorderRadius.circular(Radii.s),
      onTap: () => goHome(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Image.asset(
                'assets/brand/logo.png',
                width: 32,
                height: 32,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 8),
              Text(
                S.appName,
                style: context.texts.titleMedium!.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: phone ? 17 : 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Contained(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              if (desktop) ...[
                logo,
                const SizedBox(width: 24),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in NavTab.header)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: tab == item ? c.text : null,
                                foregroundColor: tab == item ? c.bg : c.text,
                              ),
                              onPressed: () => onSelect(item),
                              child: Text(
                                item == NavTab.review
                                    ? S.reviewTitle
                                    : item.label,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ] else
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: logo),
                ),
              // На телефоне и планшете «+» и профиль живут в нижней панели.
              if (desktop) ...[
                IconButton(
                  tooltip: S.profile,
                  onPressed: () => onSelect(NavTab.profile),
                  icon: const Icon(Icons.account_circle_outlined),
                ),
                FilledButton.icon(
                  onPressed: () => openAddPlace(context),
                  icon: const Icon(Icons.add),
                  label: Text(S.addPlace),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
