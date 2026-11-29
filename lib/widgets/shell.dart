import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';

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
              child: const Text(S.ok),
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

enum NavTab { home, search, map }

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

  void _select(BuildContext context, int index) {
    if (index == 3) {
      openAddPlace(context);
      return;
    }
    final next = NavTab.values[index];
    if (next == tab || (onTab?.call(next) ?? false)) return;
    if (next == NavTab.home) return goHome(context);
    goHome(context);
    Navigator.of(context)
        .pushNamed(next == NavTab.map ? '/search?view=map' : '/search');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppHeader(),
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
      bottomNavigationBar: context.isPhone
          ? NavigationBar(
              backgroundColor: context.colors.surface,
              selectedIndex: tab?.index ?? 0,
              indicatorColor: tab == null ? Colors.transparent : Brand.lavender,
              onDestinationSelected: (i) => _select(context, i),
              destinations: [
                _destination(context, Icons.home_outlined, S.home, 0),
                _destination(context, Icons.search, S.search, 1),
                _destination(context, Icons.map_outlined, S.map, 2),
                _destination(context, Icons.add_circle_outline, S.add, 3),
              ],
            )
          : null,
    );
  }

  NavigationDestination _destination(
    BuildContext context,
    IconData icon,
    String label,
    int index,
  ) => NavigationDestination(
    icon: Icon(icon),
    // На лавандовой подложке значок тёмный в обеих темах.
    selectedIcon: Icon(icon, color: tab?.index == index ? Brand.ink : null),
    label: label,
  );
}

class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Contained(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Radii.s),
                    onTap: () => goHome(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          S.appName,
                          style: context.texts.titleMedium!.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: phone ? 18 : 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const _LanguageMenu(),
              IconButton(
                tooltip: S.themeToggle,
                onPressed: () => KhujandApp.of(context).toggleTheme(context),
                icon: Icon(
                  dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
              if (!phone) ...[
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => openAddPlace(context),
                  icon: const Icon(Icons.add),
                  label: const Text(S.addPlace),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: S.language,
      onSelected: (code) {
        if (code == 'TJ') showMessage(context, S.tjNotReady);
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'RU', child: Text('RU · Русский')),
        PopupMenuItem(value: 'TJ', child: Text('TJ · Тоҷикӣ')),
      ],
      child: SizedBox(
        width: 48,
        height: 44,
        child: Center(child: Text('RU', style: context.texts.labelLarge)),
      ),
    );
  }
}
