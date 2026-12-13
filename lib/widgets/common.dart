import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../l10n/lang.dart';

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
        elevation: 2,
        shadowColor: context.shadowColor,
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
      TrustBadge.team => (Brand.sky, Icons.verified_outlined, S.statusTeam),
      TrustBadge.partial => (Brand.sand, Icons.contrast, S.statusPartial),
      TrustBadge.unverified => (null, Icons.help_outline, S.statusUnverified),
      TrustBadge.user => (null, Icons.help_outline, S.statusUser),
      TrustBadge.stale => (Brand.sand, Icons.schedule, S.statusStale),
      TrustBadge.osm => (null, Icons.public, S.statusOsm),
      TrustBadge.fresh => (
        Brand.sand,
        Icons.new_releases_outlined,
        S.notVerified,
      ),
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

IconData categoryIcon(Category c) => switch (c) {
  Category.food => Icons.restaurant,
  Category.coffee => Icons.local_cafe_outlined,
  Category.friends => Icons.groups_outlined,
  Category.shop => Icons.storefront_outlined,
  Category.service => Icons.handyman_outlined,
  Category.space => Icons.school_outlined,
};

String _artFor(Category c) => switch (c) {
  Category.food => 'food',
  Category.coffee => 'coffee',
  Category.friends => 'cafe',
  Category.shop => 'shop',
  Category.service => 'service',
  Category.space => 'cowork',
};

/// Фото от жителя или тематическая иллюстрация с подписью.
class Cover extends StatelessWidget {
  const Cover({
    super.key,
    required this.category,
    this.art,
    this.photo,
    this.label = true,
  });
  Cover.of(Place p, {super.key, this.label = true})
    : category = p.category,
      art = p.art,
      photo = p.photo;

  final Category category;
  final String? art, photo;

  /// Подпись «фото» или «иллюстрация»; на маленьких картинках не помещается.
  final bool label;

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture.asset(
      'assets/art/${art ?? _artFor(category)}.svg',
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (photo == null)
          picture
        else
          Image.network(
            photo!,
            fit: BoxFit.cover,
            // Маленьким картинкам полный снимок в памяти не нужен.
            cacheWidth: label
                ? null
                : (200 * MediaQuery.devicePixelRatioOf(context)).round(),
            semanticLabel: S.userPhoto,
            errorBuilder: (_, _, _) => picture,
          ),
        if (label)
          Positioned(
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: const ShapeDecoration(
                color: Color(0xB814161F),
                shape: StadiumBorder(),
              ),
              child: Text(
                photo == null ? S.illustration : S.userPhoto,
                style: context.caption.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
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
    // Оценки жителей с сервера; у примеров — свои.
    final score = PlaceRepository.scores[place.id];
    final rating = score?.$1 ?? place.rating;
    if (rating == null) return Text(S.noRatings, style: context.caption);
    final count = score?.$2 ?? place.reviews.length;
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
      child: Raised(
        radius: Radii.m,
        child: InkWell(
          onTap: () => Navigator.of(context).pushNamed('/place/${place.id}'),
          // На узком телефоне карточка в строку: так на экран входит больше мест.
          child: LayoutBuilder(
            builder: (context, box) {
              final compact = box.maxWidth < 480;
              final body = Padding(
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (place.isDemo) ...[
                      const DemoTag(),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      place.name,
                      maxLines: compact ? 2 : null,
                      overflow: compact ? TextOverflow.ellipsis : null,
                      style: compact
                          ? context.h3.copyWith(fontSize: 18)
                          : context.h3,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        tr(place.typeLabel),
                        // «Цена неизвестна» у каждой карточки только мешает.
                        if (place.avgPrice != null) priceText(place),
                        if (distance != null) S.km(distance!),
                      ].join(' · '),
                      style: context.caption,
                    ),
                    if (place.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        place.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      place.address.isEmpty
                          ? S.addressUnknown
                          : '${localAddress(place.address)}${place.addressNote == null ? '' : ' (${S.beingChecked})'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.caption,
                    ),
                    if (reason != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${S.why}: $reason',
                        style: context.caption.copyWith(color: c.accent),
                      ),
                    ],
                    if (place.reviews.isNotEmpty ||
                        PlaceRepository.scores.containsKey(place.id)) ...[
                      const SizedBox(height: 8),
                      RatingLine(place),
                    ],
                    const SizedBox(height: 12),
                    StatusBadge(place.badge(DateTime.now())),
                    if (showDate && checked != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${S.confirmedOn}: ${formatDate(checked)}',
                        style: context.caption,
                      ),
                    ],
                  ],
                ),
              );
              if (!compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(aspectRatio: 16 / 9, child: Cover.of(place)),
                    body,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 104, child: Cover.of(place, label: false)),
                    Expanded(child: body),
                  ],
                ),
              );
            },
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
                onPressed: () => setState(() {
                  _future = widget.load();
                }),
                child: Text(S.retry),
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

/// Лёгкий объём: твёрдая нижняя грань и одна мягкая тень.
class Raised extends StatelessWidget {
  const Raised({super.key, required this.child, this.radius = Radii.m});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: context.volume),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class DemoTag extends StatelessWidget {
  const DemoTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const ShapeDecoration(
        color: Brand.lime,
        shape: StadiumBorder(),
      ),
      child: Text(
        S.demoExample,
        style: context.caption.copyWith(color: Brand.ink),
      ),
    );
  }
}

/// Откуда сведения о месте и кто их проверял. Только то, что известно.
class TrustPanel extends StatelessWidget {
  const TrustPanel(this.place, {super.key});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final osmDate = TeamChecks.osmDate;
    final origin = p.isDemo
        ? S.originDemo
        : switch (p.status) {
            SourceStatus.osm => S.originOsm(
              osmDate == null ? null : formatDate(osmDate),
            ),
            SourceStatus.user => S.originUser,
            SourceStatus.owner => S.originOwner,
            _ => S.originTeam,
          };
    final team = p.teamCheckedAt;
    final checked = p.checkedAt;
    final check = team != null
        ? S.checkTeamOn(formatDate(team))
        : p.verifiedHow == 'team' && checked != null
        ? S.checkTeamOn(formatDate(checked))
        : p.verifiedHow == 'people' && checked != null
        ? S.checkPeopleOn(formatDate(checked))
        : p.status == SourceStatus.user && !p.verified
        ? S.checkAiOnly
        : p.status == SourceStatus.user
        ? S.checkPeopleNoDate
        : checked != null
        ? '${S.confirmedOn}: ${formatDate(checked)}'
        : S.notCheckedTeam;
    final extra = p.sources.where((s) => s != 'OpenStreetMap').toList();
    final c = context.colors;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(Radii.s),
        border: Border.all(color: c.line),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3, color: c.accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.trustTitle, style: context.texts.titleSmall),
                    const SizedBox(height: 4),
                    Text(origin, style: context.body),
                    if (extra.isNotEmpty)
                      Text(S.addedFrom(extra.join(', ')), style: context.body),
                    Text(check, style: context.body),
                    const SizedBox(height: 4),
                    Text(S.foundError, style: context.caption),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
