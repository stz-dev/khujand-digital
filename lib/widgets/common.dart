import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.note, this.small = false});
  final String title;
  final String? note;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: small ? 32 : context.fluid(48, 80),
        bottom: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: small ? context.h3 : context.h2),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                note!,
                style: context.body.copyWith(color: context.colors.text2),
              ),
            ),
        ],
      ),
    );
  }
}

/// Чип высотой 44. Активный залит цветом текста.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.onTap,
    this.active = false,
    this.removable = false,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final bool active, removable;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = active ? c.bg : c.text;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? c.text : c.surface,
        shape: StadiumBorder(side: BorderSide(color: active ? c.text : c.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge!.copyWith(
                        color: fg,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (removable) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.close, size: 18, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Метка статуса: значок и текст, смысл не только в цвете.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.badge, {super.key});
  final TrustBadge badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color? fill, IconData icon, String text) = switch (badge) {
      TrustBadge.owner => (
        Brand.mint,
        Icons.check_circle_outline,
        S.statusOwner,
      ),
      TrustBadge.editor => (Brand.sky, Icons.shield_outlined, S.statusEditor),
      TrustBadge.user => (null, Icons.help_outline, S.statusUser),
      TrustBadge.stale => (Brand.sand, Icons.schedule, S.statusStale),
    };
    final fg = fill == null ? c.text2 : Brand.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fill,
        border: fill == null ? Border.all(color: c.line) : null,
        borderRadius: BorderRadius.circular(Radii.s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text, style: context.caption.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

const _artColors = [
  Brand.peach,
  Brand.lavender,
  Brand.mint,
  Brand.sky,
  Brand.sand,
];

IconData categoryIcon(Category c) => switch (c) {
  Category.food => Icons.restaurant,
  Category.coffee => Icons.local_cafe_outlined,
  Category.friends => Icons.groups_outlined,
  Category.shop => Icons.storefront_outlined,
  Category.service => Icons.handyman_outlined,
};

/// Заглушка вместо фото: настоящих снимков пока нет.
class PhotoStub extends StatelessWidget {
  const PhotoStub(this.place, {super.key, this.variant = 0});
  final Place place;
  final int variant;

  @override
  Widget build(BuildContext context) {
    final seed = place.id.codeUnits.fold(0, (a, b) => a + b) + variant;
    return Semantics(
      image: true,
      label: '${S.photoStub}: ${place.name}',
      child: ColoredBox(
        color: _artColors[seed % _artColors.length],
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(categoryIcon(place.category), size: 48, color: Brand.ink),
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: Text(
                  S.photoStub,
                  style: context.caption.copyWith(color: Brand.ink2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String priceText(Place p) =>
    p.avgPrice == null ? S.priceUnknown : '≈ ${p.avgPrice} ${S.somoni}';

class RatingLine extends StatelessWidget {
  const RatingLine(this.place, {super.key});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final rating = place.rating;
    if (rating == null) return Text(S.noRatings, style: context.caption);
    final count = place.reviews.length;
    final few = count < 3 ? ', ${S.fewRatings}' : '';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 18, color: context.colors.accent),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '${rating.toStringAsFixed(1)} · ${S.reviewsCount(count)}$few',
            style: context.caption,
          ),
        ),
      ],
    );
  }
}

class PlaceCard extends StatelessWidget {
  const PlaceCard(
    this.place, {
    super.key,
    this.distance,
    this.reason,
    this.showDate = false,
  });

  final Place place;
  final double? distance;
  final String? reason;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final checked = place.checkedAt;
    return Appear(
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.m),
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).pushNamed('/place/${place.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(aspectRatio: 4 / 3, child: PhotoStub(place)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name, style: context.h3),
                    const SizedBox(height: 4),
                    Text(
                      [
                        place.typeLabel,
                        priceText(place),
                        if (distance != null) S.km(distance!),
                      ].join(' · '),
                      style: context.caption,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      place.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodyMedium,
                    ),
                    if (reason != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${S.why}: $reason',
                        style: context.caption.copyWith(color: c.accent),
                      ),
                    ],
                    const SizedBox(height: 8),
                    RatingLine(place),
                    const SizedBox(height: 12),
                    StatusBadge(place.badge(DateTime.now())),
                    if (showDate || checked == null) ...[
                      const SizedBox(height: 8),
                      Text(
                        checked == null
                            ? S.notConfirmed
                            : '${S.confirmedOn}: ${formatDate(checked)}',
                        style: context.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1 колонка на телефоне, 2 на планшете, 3 на ПК.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.maxColumns = 3});
  final List<Widget> children;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = box.maxWidth >= 840 ? 3 : (box.maxWidth >= 520 ? 2 : 1);
        final columns = fit.clamp(1, maxColumns);
        const gap = 16.0;
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Мягкое появление: прозрачность и сдвиг 16 px.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.duration,
      curve: Motion.curve,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

class Skeletons extends StatelessWidget {
  const Skeletons({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: S.loading,
      child: CardGrid(
        children: List.generate(
          3,
          (_) => AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.line,
                borderRadius: BorderRadius.circular(Radii.m),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: context.colors.text2),
          const SizedBox(height: 12),
          Text(title, style: context.h3, textAlign: TextAlign.center),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(text!, style: context.body, textAlign: TextAlign.center),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

/// Загрузка, ошибка и данные в одном месте.
class Loaded extends StatefulWidget {
  const Loaded({super.key, required this.load, required this.builder});
  final Future<List<Place>> Function() load;
  final Widget Function(BuildContext, List<Place>) builder;

  @override
  State<Loaded> createState() => _LoadedState();
}

class _LoadedState extends State<Loaded> {
  late Future<List<Place>> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Place>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return StateMessage(
            icon: Icons.cloud_off_outlined,
            title: S.errorTitle,
            text: S.errorText,
            actions: [
              FilledButton(
                onPressed: () => setState(() => _future = widget.load()),
                child: const Text(S.retry),
              ),
            ],
          );
        }
        final data = snapshot.data;
        return data == null ? const Skeletons() : widget.builder(context, data);
      },
    );
  }
}

/// Схематичная карта с метками. Позже заменяется настоящей.
class MapStub extends StatelessWidget {
  const MapStub({super.key, required this.places, this.height = 360});
  final List<Place> places;
  final double height;

  @override
  Widget build(BuildContext context) {
    final located = places
        .where((p) => p.lat != null && p.lng != null)
        .toList();
    double norm(double v, Iterable<double> all) {
      final min = all.reduce((a, b) => a < b ? a : b);
      final max = all.reduce((a, b) => a > b ? a : b);
      return max == min ? 0.5 : (v - min) / (max - min);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.m),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StreetsPainter(
                        context.colors.surface,
                        context.colors.line,
                      ),
                    ),
                  ),
                  for (final p in located)
                    Positioned(
                      left:
                          16 +
                          norm(p.lng!, located.map((e) => e.lng!)) *
                              (box.maxWidth - 80),
                      top:
                          16 +
                          (1 - norm(p.lat!, located.map((e) => e.lat!))) *
                              (height - 80),
                      child: IconButton.filled(
                        tooltip: p.name,
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/place/${p.id}'),
                        icon: Icon(categoryIcon(p.category)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(S.mapStub, style: context.caption),
      ],
    );
  }
}

class _StreetsPainter extends CustomPainter {
  _StreetsPainter(this.background, this.line);
  final Color background, line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final street = Paint()
      ..color = line
      ..strokeWidth = 6;
    for (var x = 40.0; x < size.width; x += 96) {
      canvas.drawLine(Offset(x, 0), Offset(x + 30, size.height), street);
    }
    for (var y = 36.0; y < size.height; y += 80) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 18), street);
    }
  }

  @override
  bool shouldRepaint(_StreetsPainter old) =>
      old.background != background || old.line != line;
}
