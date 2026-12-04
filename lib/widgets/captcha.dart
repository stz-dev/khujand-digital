import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../config.dart';
import '../l10n/strings.dart';

/// Капча открывается страницей сайта проекта и возвращает одноразовый пропуск.
/// Пустая строка: капча выключена. null: человек закрыл окно.
Future<String?> askCaptcha(BuildContext context) async {
  if (AppConfig.turnstileSiteKey.isEmpty || kIsWeb) return '';
  return showDialog<String>(context: context, builder: (_) => const _Captcha());
}

class _Captcha extends StatefulWidget {
  const _Captcha();

  @override
  State<_Captcha> createState() => _CaptchaState();
}

class _CaptchaState extends State<_Captcha> {
  late final _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..addJavaScriptChannel(
      'Captcha',
      onMessageReceived: (message) {
        if (mounted) Navigator.of(context).pop(message.message);
      },
    )
    ..loadRequest(Uri.parse('${AppConfig.siteUrl}captcha/'));

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(S.robotCheck),
    contentPadding: const EdgeInsets.all(8),
    content: SizedBox(
      width: 340,
      height: 200,
      child: WebViewWidget(controller: _web),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.cancel),
      ),
    ],
  );
}
