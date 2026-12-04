import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../services/update.dart';
import '../theme.dart';

/// Окно обновления. Обязательное не имеет кнопки «Позже».
class UpdateDialog extends StatefulWidget {
  const UpdateDialog(this.update, {super.key});
  final AppUpdate update;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _failed = false;
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    return AlertDialog(
      icon: const Icon(Icons.system_update, size: 40),
      title: Text(update.required ? S.updateNeeded : S.updateFound),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              S.versionLine(
                versionName(Updates.instance.build),
                versionName(update.latest),
              ),
              textAlign: TextAlign.center,
              style: context.texts.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              update.required ? S.updateNeededText : S.updateFoundText,
              textAlign: TextAlign.center,
            ),
            if (_failed) ...[
              const SizedBox(height: 8),
              // Окно стоит выше навигатора: выделяемый текст здесь не работает.
              const Text(AppConfig.apkUrl, textAlign: TextAlign.center),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: AppConfig.apkUrl),
                  );
                  if (mounted) setState(() => _copied = true);
                },
                icon: Icon(_copied ? Icons.check : Icons.copy),
                label: Text(S.copyLink),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!update.required)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.updateLater),
          ),
        FilledButton.icon(
          onPressed: () async {
            final opened = await downloadUpdate();
            if (mounted) setState(() => _failed = !opened);
          },
          icon: const Icon(Icons.download),
          label: Text(S.updateNow),
        ),
      ],
    );
  }
}

/// Открывает загрузку свежего APK в браузере.
Future<bool> downloadUpdate() async {
  try {
    return await launchUrl(
      Uri.parse(AppConfig.apkUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// Пока нужно обязательное обновление, окно закрывает всё приложение:
/// ни кнопка «Назад», ни переход по уведомлению его не убирают.
class UpdateGate extends StatelessWidget {
  const UpdateGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: Updates.instance.found,
    builder: (context, update, _) {
      final blocked = update?.required ?? false;
      return Stack(
        children: [
          // Что под окном не читается вслух (ModalBarrier) и не берёт фокус.
          ExcludeFocus(excluding: blocked, child: child),
          if (blocked) ...[
            const ModalBarrier(dismissible: false, color: Color(0xDD000000)),
            UpdateDialog(update!),
          ],
        ],
      );
    },
  );
}
