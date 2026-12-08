import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/models.dart';
import '../l10n/lang.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import 'common.dart';

class _Entry {
  const _Entry({
    required this.kind,
    required this.title,
    required this.when,
    required this.date,
    required this.route,
    required this.category,
    this.text = '',
    this.photo,
    this.unchecked = false,
  });
  final String kind, title, text, when, route;
  final DateTime date;
  final Category category;
  final String? photo;
  final bool unchecked;
}

/// Лента «Сегодня»: ближайшие события, свежие истории и фото, новые места.
class TodayFeed extends StatefulWidget {
  const TodayFeed(this.places, {super.key});
  final List<Place> places;

  @override
  State<TodayFeed> createState() => _TodayFeedState();
}

class _TodayFeedState extends State<TodayFeed> {
  late final _future = _load();

  /// Каждый источник отдельный: недоступный не прячет остальные.
  static Future<List<T>> _safe<T>(Future<List<T>> Function() work) async {
    try {
      return await work();
    } catch (_) {
      return <T>[];
    }
  }

  static String _day(DateTime d) =>
      formatDate(d.toUtc().add(AppConfig.utcOffset));

  Future<List<_Entry>> _load() async {
    final service = SubmissionService.instance;
    final events = _safe(service.events);
    final history = _safe(service.historyFeed);
    final photos = _safe(service.photoFeed);
    final byId = {for (final p in widget.places) p.id: p};

    final soon = [
      for (final e in (await events).take(3))
        _Entry(
          kind: S.addEventShort,
          title: e.title,
          text: e.placeName,
          when: e.when,
          date: e.startsAt,
          route: '/events?id=${e.id}',
          category: Category.space,
          photo: service.photoUrl(e.photo),
        ),
    ];
    final rest = <_Entry>[
      for (final h in await history)
        if (byId[h.card] case final p?)
          _Entry(
            kind: S.story,
            title: p.name,
            text: h.text,
            when: _day(h.date),
            date: h.date,
            route: '/place/${p.id}',
            category: p.category,
            photo: service.photoUrl(h.path) ?? p.photo,
            unchecked: !h.verified,
          ),
    ];
    // Несколько снимков одного места занимают одну строку.
    final seen = <String>{};
    for (final f in await photos) {
      final p = byId[f.card];
      if (p == null || !seen.add(p.id)) continue;
      rest.add(
        _Entry(
          kind: S.freshPhoto,
          title: p.name,
          text: localAddress(p.address),
          when: _day(f.date),
          date: f.date,
          route: '/place/${p.id}',
          category: p.category,
          photo: service.photoUrl(f.path),
        ),
      );
    }
    final added =
        widget.places
            .where((p) => p.status == SourceStatus.user && p.addedAt != null)
            .toList()
          ..sort((a, b) => b.addedAt!.compareTo(a.addedAt!));
    for (final p in added.take(4)) {
      rest.add(
        _Entry(
          kind: S.freshPlace,
          title: p.name,
          text: p.description.isEmpty ? localAddress(p.address) : p.description,
          when: _day(p.addedAt!),
          date: p.addedAt!,
          route: '/place/${p.id}',
          category: p.category,
          photo: p.photo,
          unchecked: !p.verified,
        ),
      );
    }
    rest.sort((a, b) => b.date.compareTo(a.date));
    return [...soon, ...rest.take(12 - soon.length)];
  }

  Widget _row(BuildContext context, _Entry e) => Raised(
    child: InkWell(
      onTap: () => Navigator.of(context).pushNamed(e.route),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.s),
              child: SizedBox(
                width: 84,
                height: 84,
                child: Cover(
                  category: e.category,
                  photo: e.photo,
                  label: false,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${e.kind.toUpperCase()}  ·  ${e.when}',
                    style: context.caption.copyWith(
                      color: context.colors.accent,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium,
                  ),
                  if (e.text.isNotEmpty)
                    Text(
                      e.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.caption,
                    ),
                  if (e.unchecked) ...[
                    const SizedBox(height: 4),
                    const StatusBadge(TrustBadge.fresh),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _future,
    builder: (context, snapshot) {
      final list = snapshot.data;
      if (list == null) return const Skeletons();
      if (list.isEmpty) return Text(S.quiet, style: context.body);
      return CardGrid(children: [for (final e in list) _row(context, e)]);
    },
  );
}
