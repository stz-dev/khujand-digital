import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(S.settings, style: context.h2),
                    ),
                    const SizedBox(height: 16),
                    Raised(
                      child: ListTile(
                        leading: const Icon(Icons.account_circle_outlined),
                        title: const Text(S.account),
                        subtitle: const Text(S.accountHint),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.of(context).pushNamed('/account'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Raised(
                      child: SwitchListTile(
                        title: const Text(S.darkTheme),
                        value: dark,
                        onChanged: (_) =>
                            KhujandApp.of(context).toggleTheme(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Raised(
                      child: ListTile(
                        title: const Text(S.language),
                        subtitle: const Text('Русский'),
                        trailing: const Text('TJ'),
                        onTap: () => showMessage(context, S.tjNotReady),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
