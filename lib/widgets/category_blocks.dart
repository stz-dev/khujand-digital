import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme.dart';
import 'category_art.dart';
import 'common.dart';

/// Пять блоков категорий: значок и название слева, фигура отдельно справа.
class CategoryBlocks extends StatelessWidget {
  const CategoryBlocks({super.key, required this.onSelect});
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.sizeOf(context).width <= 900;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, category) in Category.values.indexed)
              SizedBox(
                // ПК: два широких блока и три обычных. Узко: по одному.
                width: stacked || category == Category.space
                    ? box.maxWidth
                    : (i < 2
                              ? (box.maxWidth - gap) / 2
                              : (box.maxWidth - gap * 2) / 3)
                          .floorToDouble(),
                child: _Block(
                  category: category,
                  wide: i < 2,
                  minHeight: stacked ? 136 : (i < 2 ? 200 : 160),
                  onTap: () => onSelect(category),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Block extends StatefulWidget {
  const _Block({
    required this.category,
    required this.wide,
    required this.minHeight,
    required this.onTap,
  });

  final Category category;
  final bool wide;
  final double minHeight;
  final VoidCallback onTap;

  @override
  State<_Block> createState() => _BlockState();
}

class _BlockState extends State<_Block> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final art = categoryArt[widget.category]!;
    final still = MediaQuery.disableAnimationsOf(context);
    final active = _hover || _focus;
    final radius = BorderRadius.circular(active ? 24 : 32);
    final duration = still ? Duration.zero : const Duration(milliseconds: 300);

    return AnimatedContainer(
      duration: duration,
      curve: Motion.curve,
      decoration: BoxDecoration(
        borderRadius: radius,
        // Объём: грань тоном самого блока и мягкая тень.
        boxShadow: [
          BoxShadow(color: art.edge, offset: const Offset(0, 4)),
          context.volume.last,
        ],
      ),
      foregroundDecoration: _focus
          ? BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: Brand.violet, width: 3),
            )
          : null,
      child: Material(
        color: art.background,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => _hover = v),
          onFocusChange: (v) => setState(
            () => _focus =
                v &&
                FocusManager.instance.highlightMode ==
                    FocusHighlightMode.traditional,
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final artWidth = widget.wide
                  ? (w * 0.38).clamp(120.0, 240.0)
                  : (w * 0.32).clamp(96.0, 200.0);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: widget.minHeight),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 0, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              categoryIcon(widget.category),
                              size: 36,
                              color: Brand.ink,
                            ),
                            const SizedBox(height: 28),
                            Text(
                              widget.category.label,
                              style: context.texts.titleLarge!.copyWith(
                                color: Brand.ink,
                                fontWeight: FontWeight.w500,
                                fontSize: (w * 0.062).clamp(18.0, 24.0),
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Обрезка не даёт фигуре выйти из своей колонки.
                  ClipRect(
                    child: SizedBox(
                      width: artWidth,
                      height: widget.minHeight,
                      child: AnimatedScale(
                        scale: active && !still ? 1.05 : 1,
                        alignment: Alignment.bottomRight,
                        duration: still
                            ? Duration.zero
                            : const Duration(milliseconds: 350),
                        curve: const Cubic(0.34, 1.4, 0.64, 1),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                          child: SvgPicture.string(
                            art.svg,
                            alignment: Alignment.bottomRight,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
