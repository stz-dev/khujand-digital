import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../config.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';
import '../services/submissions.dart';
import '../l10n/lang.dart';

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
                        title: Text(S.account),
                        subtitle: Text(S.accountHint),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.of(context).pushNamed('/account'),
                      ),
                    ),
                    const _AdminTile(),
                    const SizedBox(height: 16),
                    Raised(
                      child: SwitchListTile(
                        title: Text(S.darkTheme),
                        value: dark,
                        onChanged: (_) =>
                            KhujandApp.of(context).toggleTheme(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final (title, page) in [
                      (S.rules, 'terms/'),
                      (S.privacyPolicy, 'privacy/'),
                    ])
                      TextButton.icon(
                        onPressed: () => openLink(
                          context,
                          Uri.parse('${AppConfig.siteUrl}$page'),
                        ),
                        icon: const Icon(Icons.description_outlined),
                        label: Text(title),
                      ),
                    const SizedBox(height: 16),
                    Text(S.language, style: context.texts.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (lang, name) in const [
                          (Lang.ru, 'Русский'),
                          (Lang.tg, 'Тоҷикӣ'),
                          (Lang.en, 'English'),
                        ])
                          AppChip(
                            label: name,
                            active: appLang == lang,
                            onTap: () => KhujandApp.of(context).setLang(lang),
                          ),
                      ],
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

/// Вход в админ-панель виден только администратору.
class _AdminTile extends StatefulWidget {
  const _AdminTile();

  @override
  State<_AdminTile> createState() => _AdminTileState();
}

class _AdminTileState extends State<_AdminTile> {
  late final _allowed = SubmissionService.instance.isAdmin().catchError(
    (Object _) => false,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _allowed,
    builder: (context, snapshot) => snapshot.data != true
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Raised(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: Text(S.adminPanel),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pushNamed('/admin'),
              ),
            ),
          ),
  );
}
