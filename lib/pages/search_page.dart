import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/demo_places.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/search_field.dart';
import '../widgets/shell.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.repository,
    this.initialQuery = '',
    this.initialCategory,
    this.smallOnly = false,
    this.mapView = false,
  });

  final PlaceRepository repository;
  final String initialQuery;
  final String? initialCategory;
  final bool smallOnly, mapView;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late String _query = widget.initialQuery;
  late bool _map = widget.mapView;
  late Set<Condition> _parsed = parseQuery(_query).conditions;
  late final Set<Condition> _manual = {
    if (Category.values.asNameMap()[widget.initialCategory] case final c?)
      CategoryIs(c),
    if (widget.smallOnly) const SmallOnly(),
  };
  GeoPoint? _location;
  bool _locationFailed = false;

  /// Фильтры слушают это значение, чтобы лист снизу обновлялся сразу.
  final _revision = ValueNotifier(0);

  Set<Condition> get _conditions => {..._parsed, ..._manual};

  @override
  void initState() {
    super.initState();
    // Место спрашиваем только потому, что человек сам попросил «рядом».
    if (parseQuery(_query).nearby) _locate();
  }

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    setState(change);
    _revision.value++;
  }

  void _submit(String text) {
    final parsed = parseQuery(text);
    _update(() {
      _query = text;
      _parsed = parsed.conditions;
    });
    if (parsed.nearby) _locate();
  }

  Future<void> _locate() async {
    GeoPoint? point;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
        point = GeoPoint(position.latitude, position.longitude);
      }
    } catch (_) {
      // Отказ или недоступность: ниже предложим выбрать район.
    }
    if (!mounted) return;
    _update(() {
      _location = point;
      _locationFailed = point == null;
      if (point == null) _manual.removeWhere((c) => c is WithinKm);
    });
  }

  void _remove(Condition c) => _update(() {
    _parsed.remove(c);
    _manual.remove(c);
  });

  /// Переключает фильтр; для групп с одним значением заменяет прежнее.
  void _toggle(Condition c, {bool single = true}) {
    final active = _conditions.contains(c);
    _update(() {
      if (active) {
        _parsed.remove(c);
        _manual.remove(c);
      } else {
        if (single) {
          _parsed.removeWhere((e) => e.runtimeType == c.runtimeType);
          _manual.removeWhere((e) => e.runtimeType == c.runtimeType);
        }
        _manual.add(c);
      }
    });
    if (!active && c is WithinKm && _location == null) _locate();
  }

  void _reset() => _update(() {
    _query = '';
    _parsed = {};
    _manual.clear();
  });

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => FractionallySizedBox(
        heightFactor: 0.85,
        child: ValueListenableBuilder(
          valueListenable: _revision,
          builder: (context, _, _) => Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _filters(context),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheet),
                      child: const Text(S.apply),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final selected = _conditions;
    Widget group(
      String title,
      List<Condition> options, {
      bool single = true,
      String? note,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.texts.titleMedium),
          if (note != null) Text(note, style: context.caption),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options)
                AppChip(
                  label: o is PriceIs ? o.value.label : o.label,
                  active: selected.contains(o),
                  onTap: () => _toggle(o, single: single),
                ),
            ],
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        group(S.category, [for (final v in Category.values) CategoryIs(v)]),
        group(S.kind, [for (final v in PlaceKind.values) KindIs(v)]),
        group(
          S.price,
          [for (final v in PriceLevel.values) PriceIs(v)],
          note:
              '${S.priceLow}: до ${AppConfig.cheapUpTo}, ${S.priceMedium.toLowerCase()}: до ${AppConfig.mediumUpTo} ${S.somoni}',
        ),
        group(S.distance, [
          for (final v in AppConfig.distanceOptionsKm) WithinKm(v),
        ]),
        group(S.district, [for (final v in demoDistricts) DistrictIs(v)]),
        group(S.features, [
          for (final v in Feature.values) HasFeature(v),
          const SmallOnly(),
        ], single: false),
        group(S.openNow, const [OpenNow()], single: false, note: S.openNowNote),
        TextButton(onPressed: _reset, child: const Text(S.reset)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _results(BuildContext context, List<Place> places) {
    final now = DateTime.now();
    final conditions = _conditions;
    final found = search(places, conditions, from: _location, now: now);

    PlaceCard card(Place p) => PlaceCard(
      p,
      key: ValueKey(p.id),
      distance: distanceTo(p, _location),
      reason: reasonFor(p, conditions),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (conditions.isNotEmpty) ...[
          Text(S.understood, style: context.caption),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in conditions)
                AppChip(
                  label: c.label,
                  active: true,
                  removable: true,
                  onTap: () => _remove(c),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (_locationFailed) ...[
          Text(S.locationDenied, style: context.body),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in demoDistricts)
                AppChip(
                  label: d,
                  active: conditions.contains(DistrictIs(d)),
                  onTap: () => _toggle(DistrictIs(d)),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (_location != null) ...[
          Text(S.locationOn, style: context.caption),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(S.found(found.length), style: context.h3),
            ),
            AppChip(
              label: S.list,
              icon: Icons.view_agenda_outlined,
              active: !_map,
              onTap: () => setState(() => _map = false),
            ),
            AppChip(
              label: S.map,
              icon: Icons.map_outlined,
              active: _map,
              onTap: () => setState(() => _map = true),
            ),
            AppChip(
              label: S.nearMe,
              icon: Icons.near_me_outlined,
              active: _location != null,
              onTap: _locate,
            ),
            if (!context.isDesktop)
              AppChip(label: S.filters, icon: Icons.tune, onTap: _openFilters),
          ],
        ),
        const SizedBox(height: 16),
        if (found.isEmpty) ...[
          StateMessage(
            icon: Icons.search_off,
            title: S.emptyTitle,
            text: S.emptyText,
            actions: [
              FilledButton(onPressed: _reset, child: const Text(S.reset)),
              OutlinedButton(
                onPressed: () => showSoon(context, S.soonAdd),
                child: const Text(S.addPlace),
              ),
            ],
          ),
          Text(S.similar, style: context.h3),
          const SizedBox(height: 12),
          CardGrid(
            children: [
              for (final p in similarPlaces(
                places,
                conditions,
                from: _location,
                now: now,
              ))
                PlaceCard(p),
            ],
          ),
        ] else if (_map)
          MapStub(places: found, height: 440)
        else
          CardGrid(children: [for (final p in found) card(p)]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: _map ? NavTab.map : NavTab.search,
      onTab: (next) {
        if (next == NavTab.home) return false;
        setState(() => _map = next == NavTab.map);
        return true;
      },
      children: [
        Contained(
          child: Loaded(
            load: widget.repository.load,
            builder: (context, places) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: S.toHome,
                        onPressed: () => goHome(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: SearchField(
                          places: places,
                          initial: _query,
                          onSubmit: _submit,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (context.isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 280, child: _filters(context)),
                        const SizedBox(width: 24),
                        Expanded(child: _results(context, places)),
                      ],
                    )
                  else
                    _results(context, places),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
