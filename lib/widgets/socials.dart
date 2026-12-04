import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import 'shell.dart';

/// Социальные сети и сайт места. Ссылки собираются только из проверенных
/// значений.
List<(IconData, String, Uri)> socialLinks(Place p) {
  String? name(String? value, String pattern) {
    final text = value?.replaceFirst('@', '');
    return text != null && RegExp(pattern).hasMatch(text) ? text : null;
  }

  final instagram = name(p.instagram, r'^[A-Za-z0-9._]{1,30}$');
  final telegram = name(p.telegram, r'^[A-Za-z0-9_]{4,32}$');
  final tiktok = name(p.tiktok, r'^[A-Za-z0-9._]{2,24}$');
  final whatsapp = p.whatsapp?.replaceAll(RegExp(r'\D'), '');
  final site = p.website;
  return [
    if (instagram != null)
      (
        Icons.photo_camera_outlined,
        'Instagram',
        Uri.https('www.instagram.com', '/$instagram'),
      ),
    if (telegram != null)
      (Icons.send_outlined, 'Telegram', Uri.https('t.me', '/$telegram')),
    if (tiktok != null)
      (
        Icons.music_note_outlined,
        'TikTok',
        Uri.https('www.tiktok.com', '/@$tiktok'),
      ),
    if (whatsapp != null && whatsapp.length >= 5)
      (Icons.chat_outlined, 'WhatsApp', Uri.https('wa.me', '/$whatsapp')),
    if (site != null && RegExp(r'^https?://[^\s<>"]+$').hasMatch(site))
      if (Uri.tryParse(site) case final uri?) (Icons.public, S.website, uri),
  ];
}

class SocialButtons extends StatelessWidget {
  const SocialButtons(this.links, {super.key});
  final List<(IconData, String, Uri)> links;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (icon, label, uri) in links)
        OutlinedButton.icon(
          onPressed: () => openLink(context, uri),
          icon: Icon(icon),
          label: Text(label),
        ),
    ],
  );
}
