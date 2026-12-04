import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/demo_places.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../widgets/category_blocks.dart';
import '../widgets/check_places.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/map_events.dart';
import '../widgets/search_field.dart';
import '../widgets/shell.dart';
import '../widgets/today_feed.dart';
import '../l10n/lang.dart';
import '../services/submissions.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.repository});
  final PlaceRepository repository;

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: NavTab.home,
      children: [
        Contained(
          child: Loaded(
            load: repository.load,
            builder: (context, places) => _HomeContent(places),
          ),
        ),
        const _Footer(),
      ],
    );
  }
}

void _openSearch(BuildContext context, Map<String, String> query) {
  Navigator.of(context)
      .pushNamed(Uri(path: '/search', queryParameters: query).toString());
}

class _HomeContent extends StatelessWidget {
  const _HomeContent(this.places);
  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    final collections = [
      for (final c in demoCollections)
        (c, places.where((p) => c.placeIds.contains(p.id)).toList()),
    ].where((e) => e.$2.isNotEmpty).toList();
    final phone = context.isPhone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: context.fluid(16, 72)),
        if (AppConfig.showDemo) ...[
          const _DemoBadge(),
          const SizedBox(height: 12),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  S.heroTitle,
                  style: phone ? context.h2 : context.h1,
                ),
              ),
              SizedBox(height: context.fluid(14, 32)),
              SearchField(
                places: places,
                onSubmit: (q) => _openSearch(context, {'q': q}),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppChip(
                    label: tr('Открыто сейчас'),
                    onTap: () => _openSearch(context, {'q': 'Открыто сейчас'}),
                  ),
                  AppChip(
                    label: S.nearMe,
                    icon: Icons.near_me_outlined,
                    onTap: () => _openSearch(context, {'q': S.nearMe}),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        CategoryRounds(onSelect: (query) => _openSearch(context, query)),
        const _CheckCard(),
        SectionTitle(S.todayTitle, small: phone),
        TodayFeed(places),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => openTab(context, NavTab.events),
          icon: const Icon(Icons.event_outlined),
          label: Text(S.allEvents),
        ),
        CheckPlaces(places),
        SectionTitle(S.mapTitle),
        Raised(
          radius: Radii.l,
          child: SizedBox(
            height: context.isPhone ? 260 : 360,
            child: MapEvents(
              builder: (events, _) => KhujandMap(
                places: places,
                events: events,
                interactive: false,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _openSearch(context, {'view': 'map'}),
          icon: const Icon(Icons.map_outlined),
          label: Text(S.openMap),
        ),
        if (collections.isNotEmpty) ...[
          SectionTitle(S.collections),
          for (final (collection, items) in collections) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(collection.title, style: context.h3),
                  const SizedBox(height: 4),
                  Text(collection.reason, style: context.caption),
                ],
              ),
            ),
            CardGrid(children: [for (final p in items) PlaceCard(p)]),
          ],
        ],
        const SizedBox(height: 64),
        const _AddCta(),
        const SizedBox(height: 16),
        const _OwnersCta(),
        const SizedBox(height: 48),
      ],
    );
  }
}

/// Приглашение проверить чужие заявки. Нет заявок — нет карточки.
class _CheckCard extends StatefulWidget {
  const _CheckCard();

  @override
  State<_CheckCard> createState() => _CheckCardState();
}

class _CheckCardState extends State<_CheckCard> {
  late var _count = SubmissionService.instance.waitingCount();

  Future<void> _open() async {
    await Navigator.of(context).pushNamed('/review');
    // Пока человек проверял, заявок стало меньше.
    if (mounted) {
      setState(() {
        _count = SubmissionService.instance.waitingCount();
      });
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _count,
    builder: (context, snapshot) {
      final n = snapshot.data ?? 0;
      if (n == 0) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Material(
          color: Brand.leaf,
          borderRadius: BorderRadius.circular(Radii.m),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.fact_check_outlined, color: Brand.ink),
            title: Text(
              S.waiting(n),
              style: context.texts.titleMedium!.copyWith(color: Brand.ink),
            ),
            subtitle: Text(
              S.waitingHint,
              style: context.caption.copyWith(color: Brand.ink2),
            ),
            trailing: const Icon(Icons.chevron_right, color: Brand.ink),
            onTap: _open,
          ),
        ),
      );
    },
  );
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const ShapeDecoration(
        color: Brand.lime,
        shape: StadiumBorder(),
      ),
      child: Text(
        S.demoBadge,
        style: context.caption.copyWith(color: Brand.ink),
      ),
    );
  }
}

class _AddCta extends StatelessWidget {
  const _AddCta();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.fluid(24, 56)),
      decoration: BoxDecoration(
        color: Brand.emerald,
        borderRadius: BorderRadius.circular(Radii.l),
        boxShadow: const [
          BoxShadow(color: Color(0xFF07402F), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              S.ctaTitle,
              style: context.h2.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Text(S.ctaText, style: context.body.copyWith(color: Colors.white)),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Brand.lime,
              foregroundColor: Brand.ink,
            ),
            onPressed: () => openAddPlace(context),
            icon: const Icon(Icons.add),
            label: Text(S.addPlace),
          ),
        ],
      ),
    );
  }
}

class _OwnersCta extends StatelessWidget {
  const _OwnersCta();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.fluid(24, 32)),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.line),
        borderRadius: BorderRadius.circular(Radii.l),
        boxShadow: context.volume,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.ownersTitle, style: context.h3),
          const SizedBox(height: 8),
          Text(S.ownersText, style: context.body),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => showSoon(context, S.soonOwner),
            child: Text(S.ownersAction),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    Widget text(String value) => Text(value, style: context.caption);
    Widget contact(IconData icon, String label, Uri uri) => TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => openLink(context, uri),
      icon: Icon(icon, size: 20),
      label: Text(label),
    );
    final blocks = [
      (S.aboutTitle, text(S.aboutText)),
      (S.checkTitle, text(S.checkText)),
      (
        S.contactsTitle,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            contact(
              Icons.mail_outline,
              AppConfig.contactEmail,
              Uri(scheme: 'mailto', path: AppConfig.contactEmail),
            ),
            contact(
              Icons.send_outlined,
              'Telegram @${AppConfig.contactTelegram}',
              Uri.https('t.me', '/${AppConfig.contactTelegram}'),
            ),
          ],
        ),
      ),
      (
        'OpenStreetMap',
        contact(
          Icons.map_outlined,
          S.osmCredit,
          Uri.https('www.openstreetmap.org', '/copyright'),
        ),
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      child: Contained(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: CardGrid(
            children: [
              for (final (title, body) in blocks)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.texts.titleMedium),
                    const SizedBox(height: 8),
                    body,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
