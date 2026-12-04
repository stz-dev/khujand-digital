import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/lang.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'common.dart';

/// Несколько мест из OpenStreetMap, сведения о которых стоит перепроверить.
/// Набор меняется каждый день и по кнопке.
class CheckPlaces extends StatefulWidget {
  const CheckPlaces(this.places, {super.key});
  final List<Place> places;
  static const count = 3;

  @override
  State<CheckPlaces> createState() => _CheckPlacesState();
}

class _CheckPlacesState extends State<CheckPlaces> {
  late final _list = [
    for (final p in widget.places)
      if (p.status == SourceStatus.osm && p.address.isNotEmpty) p,
  ];
  int _page = DateTime.now().difference(DateTime(2026)).inDays;

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    const count = CheckPlaces.count;
    final shown = {
      // Шаг 37 разносит соседние по списку (одинаковые) места по разным дням.
      for (var i = 0; i < count; i++)
        _list[(_page * count + i) * 37 % _list.length],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.verifyTitle, small: context.isPhone),
        Text(S.verifyHint, style: context.body),
        const SizedBox(height: 12),
        CardGrid(
          children: [
            for (final p in shown)
              Raised(
                child: ListTile(
                  leading: Icon(
                    categoryIcon(p.category),
                    color: context.colors.accent,
                  ),
                  title: Text(p.name, style: context.texts.titleMedium),
                  subtitle: Text(
                    '${tr(p.typeLabel)} · ${localAddress(p.address)}',
                    style: context.caption,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/place/${p.id}'),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() => _page++),
          icon: const Icon(Icons.refresh),
          label: Text(S.verifyMore),
        ),
      ],
    );
  }
}
