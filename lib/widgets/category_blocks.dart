import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../theme.dart';

/// Категории одной прокручиваемой строкой круглых значков.
class CategoryRounds extends StatelessWidget {
  const CategoryRounds({super.key, required this.onSelect});

  /// Параметры поиска выбранного значка.
  final ValueChanged<Map<String, String>> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, Color, String, Map<String, String>)>[
      (
        Icons.restaurant,
        Brand.peach,
        S.roundEat,
        {'category': Category.food.name},
      ),
      (
        Icons.local_cafe_outlined,
        Brand.sand,
        S.roundCoffee,
        {'category': Category.coffee.name},
      ),
      (
        Icons.group_outlined,
        Brand.leaf,
        S.roundFriends,
        {'category': Category.friends.name},
      ),
      (
        Icons.storefront_outlined,
        Brand.mint,
        S.roundShops,
        {'category': Category.shop.name},
      ),
      (
        Icons.build_outlined,
        Brand.sky,
        S.roundServices,
        {'category': Category.service.name},
      ),
      (
        Icons.school_outlined,
        const Color(0xFFCFEDEF),
        S.roundStudy,
        {'category': Category.space.name},
      ),
      (
        Icons.medication_outlined,
        const Color(0xFFFFD9DE),
        S.roundPharmacy,
        {'q': 'Аптека'},
      ),
      (Icons.grid_view_outlined, context.colors.surface, S.roundAll, const {}),
    ];
    final wide = !context.isPhone;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icon, color, label, query) in items)
            Padding(
              padding: EdgeInsets.only(right: wide ? 16 : 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.s),
                onTap: () => onSelect(query),
                child: SizedBox(
                  width: wide ? 96 : 76,
                  child: Column(
                    children: [
                      Container(
                        width: wide ? 68 : 56,
                        height: wide ? 68 : 56,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: query.isEmpty
                              ? Border.all(color: context.colors.line)
                              : null,
                        ),
                        child: Icon(
                          icon,
                          color: query.isEmpty
                              ? context.colors.accent
                              : Brand.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: context.caption.copyWith(
                          color: context.colors.text,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
