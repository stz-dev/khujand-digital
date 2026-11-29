import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../services/notifications.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _notify = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    EventNotifications.isEnabled().then(
      (v) => mounted ? setState(() => _notify = v) : null,
    );
  }

  Future<void> _toggle(bool value) async {
    var ok = false;
    try {
      ok = await EventNotifications.setEnabled(value);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      if (ok) _notify = value;
      _note = ok ? null : S.notifyDenied;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final supported = EventNotifications.supported;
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
                      child: SwitchListTile(
                        title: const Text(S.notifyEvents),
                        subtitle: Text(
                          _note ??
                              (supported ? S.notifyHint : S.notifyAndroidOnly),
                        ),
                        value: _notify,
                        onChanged: supported ? _toggle : null,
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
