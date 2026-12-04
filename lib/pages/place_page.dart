import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/community.dart';
import '../widgets/history.dart';
import '../widgets/report.dart';
import '../widgets/khujand_map.dart';
import '../widgets/shell.dart';
import '../services/route.dart';
import '../l10n/lang.dart';

class PlacePage extends StatelessWidget {
  const PlacePage({super.key, required this.repository, required this.id});
  final PlaceRepository repository;
  final String id;

  @override
  Widget build(BuildContext context) {
    return PageShell(
      children: [
        Contained(
          child: Loaded(
            load: repository.load,
            builder: (context, places) {
              final place = places.where((p) => p.id == id).firstOrNull;
              if (place == null) {
                return StateMessage(
                  icon: Icons.wrong_location_outlined,
                  title: S.placeNotFound,
                  actions: [
                    FilledButton(
                      onPressed: () => goHome(context),
                      child: Text(S.toHome),
                    ),
                  ],
                );
              }
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: _PlaceContent(place),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PlaceContent extends StatelessWidget {
  const _PlaceContent(this.place);
  final Place place;

  @override
  Widget build(BuildContext context) {
    final checked = place.checkedAt;
    final located = place.lat != null && place.lng != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
          label: Text(S.back),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.m),
          child: AspectRatio(aspectRatio: 16 / 9, child: Cover.of(place)),
        ),
        const SizedBox(height: 20),
        if (place.isDemo) ...[const DemoTag(), const SizedBox(height: 8)],
        Semantics(header: true, child: Text(place.name, style: context.h2)),
        const SizedBox(height: 8),
        Text(
          '${tr(place.typeLabel)} · ${priceText(place)}',
          style: context.caption,
        ),
        const SizedBox(height: 8),
        RatingLine(place),
        const SizedBox(height: 12),
        StatusBadge(place.badge(DateTime.now())),
        const SizedBox(height: 8),
        Text(
          checked == null
              ? S.notConfirmed
              : '${S.confirmedOn}: ${formatDate(checked)}',
          style: context.caption,
        ),
        if (place.sources.isNotEmpty)
          Text(
            '${S.sources}: ${place.sources.join(', ')}',
            style: context.caption,
          ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (place.phone != null)
              FilledButton.icon(
                onPressed: () =>
                    openLink(context, Uri(scheme: 'tel', path: place.phone)),
                icon: const Icon(Icons.call_outlined),
                label: Text(S.call),
              ),
            if (located)
              FilledButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(routePath(place.lat!, place.lng!, place.name)),
                icon: const Icon(Icons.directions_outlined),
                label: Text(S.route),
              ),
            if (place.instagram != null)
              OutlinedButton.icon(
                onPressed: () => openLink(
                  context,
                  Uri.https('www.instagram.com', '/${place.instagram}'),
                ),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(S.instagram),
              ),
            OutlinedButton.icon(
              onPressed: () async {
                final link =
                    Uri.base.hasScheme && Uri.base.scheme.startsWith('http')
                    ? Uri.base
                          .replace(fragment: '/place/${place.id}')
                          .toString()
                    : [
                        place.name,
                        place.address,
                      ].where((s) => s.isNotEmpty).join(', ');
                await Clipboard.setData(ClipboardData(text: link));
                if (context.mounted) showMessage(context, S.linkCopied);
              },
              icon: const Icon(Icons.share_outlined),
              label: Text(S.share),
            ),
            _EditButton(place),
          ],
        ),
        if (place.description.isNotEmpty) ...[
          SectionTitle(S.about, small: true),
          Text(place.description, style: context.body),
        ],
        PlaceHistory(place),
        SectionTitle(S.address, small: true),
        Text(
          place.address.isEmpty
              ? S.unknown
              : [
                  place.district,
                  place.address,
                ].where((s) => s.isNotEmpty).join('. '),
          style: context.body,
        ),
        if (place.addressNote != null)
          Text(place.addressNote!, style: context.caption),
        if (located) ...[
          const SizedBox(height: 12),
          Raised(
            child: SizedBox(
              height: 220,
              child: KhujandMap(
                places: [place],
                focus: place,
                interactive: false,
              ),
            ),
          ),
          if (place.isDemo) ...[
            const SizedBox(height: 8),
            Text(S.demoCoords, style: context.caption),
          ],
        ],
        SectionTitle(S.contacts, small: true),
        Text(
          place.phone == null ? S.phoneUnknown : '📞 ${place.phone}',
          style: context.body,
        ),
        if (place.phoneNote != null)
          Text(place.phoneNote!, style: context.caption),
        if (_contacts(place) case final list when list.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (icon, label, uri) in list)
                OutlinedButton.icon(
                  onPressed: () => openLink(context, uri),
                  icon: Icon(icon),
                  label: Text(label),
                ),
            ],
          ),
        ],
        SectionTitle(S.hours, small: true),
        if (place.hours != null)
          Text('${S.daily} ${place.hours!.label}', style: context.body)
        else if (place.openingHours != null) ...[
          Text(place.openingHours!, style: context.body),
          Text(S.osmHours, style: context.caption),
        ] else
          Text(S.hoursUnknown, style: context.body),
        if (place.menu.isNotEmpty) ...[
          SectionTitle(S.menu, small: true),
          for (final item in place.menu)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(item.name, style: context.body)),
                  Text('${item.price} ${S.somoni}', style: context.body),
                ],
              ),
            ),
        ],
        if (place.pros.isNotEmpty || place.cons.isNotEmpty) ...[
          SectionTitle(S.prosCons, small: true),
          for (final text in place.pros)
            _Point(Icons.add_circle_outline, S.pro, text),
          for (final text in place.cons)
            _Point(Icons.remove_circle_outline, S.con, text),
          if (place.prosBasis != null)
            Text(place.prosBasis!, style: context.caption),
        ],
        _Reviews(place),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => openReport(context, 'card', place.id),
              icon: const Icon(Icons.flag_outlined),
              label: Text(S.report),
            ),
            TextButton(
              onPressed: () => showSoon(context, S.soonOwner),
              child: Text(S.ownersTitle),
            ),
          ],
        ),
        const SizedBox(height: 48),
      ],
    );
  }
}

/// Свою карточку автор меняет, чужую можно предложить исправить.
class _EditButton extends StatefulWidget {
  const _EditButton(this.place);
  final Place place;

  @override
  State<_EditButton> createState() => _EditButtonState();
}

class _EditButtonState extends State<_EditButton> {
  late final _me = SubmissionService.instance.myId();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _me,
    builder: (context, snapshot) {
      final p = widget.place;
      // Опубликованную карточку меняют только заявкой на проверку.
      return OutlinedButton.icon(
        onPressed: () =>
            Navigator.of(context)
                .pushNamed('/add?replace=${Uri.encodeQueryComponent(p.id)}'),
        icon: const Icon(Icons.edit_outlined),
        label: Text(S.suggestEdit),
      );
    },
  );
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.kind, this.text);
  final IconData icon;
  final String kind, text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, semanticLabel: kind),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: context.body)),
        ],
      ),
    );
  }
}

/// Telegram, WhatsApp и сайт: ссылки собираются только из проверенных значений.
List<(IconData, String, Uri)> _contacts(Place p) {
  final telegram = p.telegram?.replaceFirst('@', '');
  final whatsapp = p.whatsapp?.replaceAll(RegExp(r'\D'), '');
  final site = p.website;
  return [
    if (telegram != null && RegExp(r'^[A-Za-z0-9_]{4,32}$').hasMatch(telegram))
      (Icons.send_outlined, 'Telegram', Uri.https('t.me', '/$telegram')),
    if (whatsapp != null && whatsapp.length >= 5)
      (Icons.chat_outlined, 'WhatsApp', Uri.https('wa.me', '/$whatsapp')),
    if (site != null && RegExp(r'^https?://[^\s<>"]+$').hasMatch(site))
      if (Uri.tryParse(site) case final uri?) (Icons.public, S.website, uri),
  ];
}

/// Свои отзывы и фото отдельно от внешних сведений.
class _Reviews extends StatelessWidget {
  const _Reviews(this.place);
  final Place place;

  @override
  Widget build(BuildContext context) {
    final editorial = place.editorial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlaceCommunity(place),
        if (place.reviews.isNotEmpty) ...[
          SectionTitle(S.exampleReviews, small: true),
          for (final r in place.reviews)
            _Box(
              children: [
                Text(
                  '${S.example} · ${S.stars(r.rating)} · ${formatDate(r.date)}',
                  style: context.caption,
                ),
                const SizedBox(height: 4),
                Text(r.text, style: context.body),
              ],
            ),
        ],
        if (editorial != null || place.external.isNotEmpty) ...[
          SectionTitle(S.externalReviews, small: true),
          if (editorial != null)
            _Box(
              children: [
                Text(
                  '${S.editorial} · ${formatDate(editorial.date)}',
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(editorial.text, style: context.body),
                const SizedBox(height: 4),
                Text(
                  '${S.sources}: ${editorial.sources.join(', ')}',
                  style: context.caption,
                ),
              ],
            ),
          for (final note in place.external)
            _Box(
              children: [
                Text(
                  '${note.sourceName} · ${formatDate(note.date)}',
                  style: context.caption,
                ),
                const SizedBox(height: 4),
                Text(note.summary, style: context.body),
                const SizedBox(height: 4),
                if (note.url == null)
                  Text(S.sourceSoon, style: context.caption)
                else
                  TextButton(
                    onPressed: () => openLink(context, Uri.parse(note.url!)),
                    child: Text(note.sourceName),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.line),
        borderRadius: BorderRadius.circular(Radii.m),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
