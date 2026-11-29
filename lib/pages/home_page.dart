import 'package:material_ui/material_ui.dart';

import '../data/demo_places.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/search_field.dart';
import '../widgets/shell.dart';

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
    final small = places.where((p) => p.isSmall).take(3).toList();
    DateTime freshness(Place p) {
      final added = p.addedAt ?? DateTime(0);
      final checked = p.checkedAt ?? DateTime(0);
      return added.isAfter(checked) ? added : checked;
    }

    final recent =
        (places.where((p) => p.addedAt != null || p.checkedAt != null).toList()
              ..sort((a, b) => freshness(b).compareTo(freshness(a))))
            .take(3)
            .toList();
    final collections = [
      for (final c in demoCollections)
        (c, places.where((p) => c.placeIds.contains(p.id)).toList()),
    ].where((e) => e.$2.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: context.fluid(20, 72)),
        const _DemoBadge(),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(S.heroTitle, style: context.h1),
              ),
              SizedBox(height: context.fluid(20, 32)),
              SearchField(
                places: places,
                onSubmit: (q) => _openSearch(context, {'q': q}),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final q in S.quickQueries)
                    AppChip(
                      label: q,
                      onTap: () => _openSearch(context, {'q': q}),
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
        const SectionTitle(S.wishes),
        const _Bento(),
        if (collections.isNotEmpty) ...[
          const SectionTitle(S.collections),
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
        if (small.isNotEmpty) ...[
          const SizedBox(height: 48),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.fluid(16, 32)),
            decoration: BoxDecoration(
              color: Brand.peach,
              borderRadius: BorderRadius.circular(Radii.l),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    S.smallPlaces,
                    style: context.h2.copyWith(color: Brand.ink),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  S.smallPlacesNote,
                  style: context.body.copyWith(color: Brand.ink2),
                ),
                const SizedBox(height: 20),
                CardGrid(children: [for (final p in small) PlaceCard(p)]),
                const SizedBox(height: 16),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Brand.ink,
                    side: const BorderSide(color: Brand.ink, width: 1.5),
                  ),
                  onPressed: () => _openSearch(context, {'small': '1'}),
                  child: const Text(S.showAll),
                ),
              ],
            ),
          ),
        ],
        if (recent.isNotEmpty) ...[
          const SectionTitle(S.recent),
          CardGrid(
            children: [for (final p in recent) PlaceCard(p, showDate: true)],
          ),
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

class _Bento extends StatelessWidget {
  const _Bento();

  @override
  Widget build(BuildContext context) {
    const fills = [
      Brand.peach,
      Brand.sand,
      Brand.lavender,
      Brand.mint,
      Brand.sky,
    ];
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0;
        final wide = box.maxWidth >= 720;
        double width(int i) {
          // ПК: ряд из 2 крупных и ряд из 3. Телефон: первая во всю ширину.
          if (wide) {
            return i < 2
                ? (box.maxWidth - gap) / 2
                : (box.maxWidth - gap * 2) / 3;
          }
          return i == 0 ? box.maxWidth : (box.maxWidth - gap) / 2;
        }

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, category) in Category.values.indexed)
              SizedBox(
                width: width(i).floorToDouble(),
                child: Material(
                  color: fills[i],
                  borderRadius: BorderRadius.circular(Radii.l),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () =>
                        _openSearch(context, {'category': category.name}),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: wide ? (i < 2 ? 200 : 160) : 132,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              categoryIcon(category),
                              size: 36,
                              color: Brand.ink,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              category.label,
                              style: context.h3.copyWith(color: Brand.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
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
        color: Brand.violet,
        borderRadius: BorderRadius.circular(Radii.l),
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
            onPressed: () => showSoon(context, S.soonAdd),
            icon: const Icon(Icons.add),
            label: const Text(S.addPlace),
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
            child: const Text(S.ownersAction),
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
    const blocks = [
      (S.aboutTitle, S.aboutText),
      (S.checkTitle, S.checkText),
      (S.contactsTitle, S.contactsText),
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
              for (final (title, text) in blocks)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.texts.titleMedium),
                    const SizedBox(height: 8),
                    Text(text, style: context.caption),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
