import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../services/location.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/shell.dart';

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
                      child: const Text(S.toHome),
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
          label: const Text(S.back),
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
          '${place.typeLabel} · ${priceText(place)}',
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
                label: const Text(S.call),
              ),
            if (located)
              FilledButton.icon(
                onPressed: () =>
                    openLink(context, routeUri(place.lat!, place.lng!)),
                icon: const Icon(Icons.directions_outlined),
                label: const Text(S.route),
              ),
            if (place.instagram != null)
              OutlinedButton.icon(
                onPressed: () => openLink(
                  context,
                  Uri.https('www.instagram.com', '/${place.instagram}'),
                ),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text(S.instagram),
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
              label: const Text(S.share),
            ),
            _EditButton(place),
          ],
        ),
        if (place.description.isNotEmpty) ...[
          const SectionTitle(S.about, small: true),
          Text(place.description, style: context.body),
        ],
        const SectionTitle(S.address, small: true),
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
        const SectionTitle(S.fieldPhone, small: true),
        Text(place.phone ?? S.unknown, style: context.body),
        if (place.phoneNote != null)
          Text(place.phoneNote!, style: context.caption),
        const SectionTitle(S.hours, small: true),
        if (place.hours != null)
          Text('${S.daily} ${place.hours!.label}', style: context.body)
        else if (place.openingHours != null) ...[
          Text(place.openingHours!, style: context.body),
          Text(S.osmHours, style: context.caption),
        ] else
          Text(S.hoursUnknown, style: context.body),
        if (place.menu.isNotEmpty) ...[
          const SectionTitle(S.menu, small: true),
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
          const SectionTitle(S.prosCons, small: true),
          for (final text in place.pros)
            _Point(Icons.add_circle_outline, S.pro, text),
          for (final text in place.cons)
            _Point(Icons.remove_circle_outline, S.con, text),
          if (place.prosBasis != null)
            Text(place.prosBasis!, style: context.caption),
        ],
        const SectionTitle(S.reviews, small: true),
        _Reviews(place),
        const SizedBox(height: 32),
        const Divider(),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => showSoon(context, S.soonReport),
              icon: const Icon(Icons.flag_outlined),
              label: const Text(S.report),
            ),
            TextButton(
              onPressed: () => showSoon(context, S.soonOwner),
              child: const Text(S.ownersTitle),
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
      final mine = p.rowId != null && snapshot.data == p.authorId;
      return OutlinedButton.icon(
        onPressed: () => Navigator.of(context).pushNamed(
          mine
              ? '/add?edit=${p.rowId}'
              : '/add?replace=${Uri.encodeQueryComponent(p.id)}',
        ),
        icon: const Icon(Icons.edit_outlined),
        label: Text(mine ? S.edit : S.suggestEdit),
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

/// Свои отзывы и внешние сведения всегда раздельно.
class _Reviews extends StatefulWidget {
  const _Reviews(this.place);
  final Place place;

  @override
  State<_Reviews> createState() => _ReviewsState();
}

class _ReviewsState extends State<_Reviews> {
  bool _external = false;

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final editorial = place.editorial;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppChip(
              label: S.ownReviews,
              active: !_external,
              onTap: () => setState(() => _external = false),
            ),
            AppChip(
              label: S.externalReviews,
              active: _external,
              onTap: () => setState(() => _external = true),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Offstage сохраняет черновик отзыва при переключении вкладок.
        Offstage(
          offstage: _external,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (place.reviews.isEmpty) Text(S.noRatings, style: context.body),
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
              const SizedBox(height: 8),
              const _ReviewForm(),
            ],
          ),
        ),
        if (_external) ...[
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
          if (editorial == null && place.external.isEmpty)
            Text(S.noExternal, style: context.body),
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

class _ReviewForm extends StatefulWidget {
  const _ReviewForm();

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  final _text = TextEditingController();
  int _rating = 0;
  bool _tried = false;
  bool _done = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    setState(() {
      _tried = true;
      _done = _rating > 0 && _text.text.trim().isNotEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    if (_done) {
      return _Box(
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline),
                const SizedBox(width: 8),
                Expanded(child: Text(S.demoNotSent, style: context.body)),
              ],
            ),
          ),
        ],
      );
    }
    return _Box(
      children: [
        Text(S.leaveReview, style: context.h3),
        const SizedBox(height: 12),
        Text(S.yourRating, style: context.caption),
        Wrap(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: S.stars(i),
                isSelected: i <= _rating,
                onPressed: () => setState(() => _rating = i),
                icon: const Icon(Icons.star_outline_rounded, size: 30),
                selectedIcon: Icon(
                  Icons.star_rounded,
                  size: 30,
                  color: context.colors.accent,
                ),
              ),
          ],
        ),
        if (_tried && _rating == 0)
          Text(S.needRating, style: context.caption.copyWith(color: error)),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: S.yourReview,
            alignLabelWithHint: true,
            errorText: _tried && _text.text.trim().isEmpty ? S.needText : null,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _send, child: const Text(S.send)),
        const SizedBox(height: 8),
        Text(S.demoNotSent, style: context.caption),
      ],
    );
  }
}
