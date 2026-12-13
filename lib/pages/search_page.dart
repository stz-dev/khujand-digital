import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/demo_places.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../filters.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/ai.dart';
import '../services/location.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/map_events.dart';
import '../widgets/search_field.dart';
import '../widgets/shell.dart';
import '../l10n/lang.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.repository,
    required this.ai,
    this.initialQuery = '',
    this.initialCategory,
    this.smallOnly = false,
    this.mapView = false,
  });

  final PlaceRepository repository;
  final AiSearch ai;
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
  LocationResult? _failure;
  _AiState _ai = _AiState.off;
  Map<String, String> _picks = const {};
  List<String> _ignored = const [];
  bool _eventsWanted = false;
  int _request = 0;
  int _shown = AppConfig.pageSize;

  /// Панели фильтров, которые прячутся своей кнопкой.
  bool _markers = false;
  bool _side = true;

  /// Фильтр меток карты.
  bool _showPlaces = true, _showEvents = true;
  final Set<Category> _categories = {};

  /// Подробные фильтры (lib/filters.dart), общие для списка и карты.
  final Set<String> _extra = {};
  Marks _marks = const Marks();

  int get _markerFilters =>
      _categories.length +
      _extra.length +
      (_showPlaces ? 0 : 1) +
      (_showEvents ? 0 : 1);

  List<Place> _narrow(List<Place> places) {
    if (_extra.isEmpty) return places;
    final now = DateTime.now();
    return [
      for (final p in places)
        if (passes(
          p,
          _extra,
          marks: Marks(
            photos: _marks.photos,
            news: _marks.news,
            scores: PlaceRepository.scores,
          ),
          from: _location,
          now: now,
        ))
          p,
    ];
  }

  bool _onMap(Place p) =>
      _showPlaces && (_categories.isEmpty || _categories.any(p.inCategory));

  Future<void> _loadMarks() async {
    try {
      final marks = await SubmissionService.instance.cardMarks();
      if (mounted) {
        _update(() => _marks = Marks(photos: marks.photos, news: marks.news));
      }
    } catch (_) {
      // Без сервера эти два фильтра ничего не найдут.
    }
  }

  void _flip(String token) {
    _update(() => flip(_extra, token));
    if (token.startsWith('d:') && _extra.contains(token) && _location == null) {
      _locate();
    }
  }

  /// Одна группа чипов — одна прокручиваемая строка.
  Widget _row(BuildContext context, String title, List<Widget> chips) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.caption),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  for (final chip in chips)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: chip,
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _tokenChip(String token, String label) => AppChip(
    label: label,
    active: _extra.contains(token),
    onTap: () => _flip(token),
  );

  /// Расстояние и «открыто» в списке есть среди обычных фильтров.
  List<Widget> _extraRows(BuildContext context, {required bool onMap}) => [
    if (onMap)
      _row(context, S.distance, [
        for (final km in filterDistances)
          _tokenChip('d:$km', pick('$km км', '$km км', '$km km')),
      ]),
    _row(context, S.conditions, [
      for (final (token, name) in flagFilters)
        if (onMap || token != 'open') _tokenChip(token, tr(name)),
    ]),
    for (final (title, kinds) in kindGroups)
      _row(context, tr(title), [
        for (final k in kinds) _tokenChip(k.token, k.label),
      ]),
  ];

  Widget _markerPanel(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _row(context, S.mapMarkers, [
        AppChip(
          label: S.placesLayer,
          active: _showPlaces,
          onTap: () => setState(() => _showPlaces = !_showPlaces),
        ),
        AppChip(
          label: S.events,
          active: _showEvents,
          onTap: () => setState(() => _showEvents = !_showEvents),
        ),
      ]),
      _row(context, S.category, [
        for (final c in Category.values)
          AppChip(
            label: c.label,
            active: _categories.contains(c),
            onTap: () => setState(
              () => _categories.contains(c)
                  ? _categories.remove(c)
                  : _categories.add(c),
            ),
          ),
      ]),
      ..._extraRows(context, onMap: true),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppChip(label: S.moreFilters, icon: Icons.tune, onTap: _openFilters),
          if (_markerFilters > 0)
            AppChip(
              label: S.reset,
              icon: Icons.close,
              onTap: () => _update(() {
                _showPlaces = _showEvents = true;
                _categories.clear();
                _extra.clear();
              }),
            ),
        ],
      ),
      const SizedBox(height: 12),
    ],
  );

  /// Фильтры слушают это значение, чтобы лист снизу обновлялся сразу.
  final _revision = ValueNotifier(0);

  Set<Condition> get _conditions => {..._parsed, ..._manual};

  @override
  void initState() {
    super.initState();
    // Место спрашиваем только потому, что человек сам попросил «рядом».
    if (parseQuery(_query).nearby) _locate();
    _askAi(_query);
    _loadMarks();
  }

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    setState(() {
      change();
      _shown = AppConfig.pageSize;
    });
    _revision.value++;
  }

  void _submit(String text) {
    final parsed = parseQuery(text);
    _update(() {
      _query = text;
      _parsed = parsed.conditions;
    });
    if (parsed.nearby) _locate();
    _askAi(text);
  }

  /// Сначала сразу обычный поиск, затем нейросеть поднимает лучшее наверх.
  Future<void> _askAi(String text) async {
    final request = ++_request;
    _picks = const {};
    _ai = _AiState.off;
    final places = await widget.repository.load();
    if (!mounted || request != _request) return;
    final soft = soften(places, usable(places, _conditions));
    setState(() {
      _ignored = soft.ignored;
      _eventsWanted = wantsEvents(text);
    });
    // Нейросеть зовётся, только когда обычный поиск не понял запрос целиком.
    if (!needsAi(text, places, _conditions, soft.ignored)) return;
    if (!await widget.ai.enabled()) return;
    if (!mounted || request != _request) return;
    setState(() => _ai = _AiState.working);
    try {
      // Нейросети отдаются подходящие места, а если их нет — похожие.
      final applied = soft.applied;
      List<Place> matching(Set<Condition> c) =>
          search(places, c, from: _location, now: DateTime.now());
      var found = matching(applied);
      if (found.isEmpty) {
        found = [
          for (final p in matching(const {}))
            if (applied.any((c) => matches(p, c, now: DateTime.now()))) p,
        ];
      }
      if (found.isEmpty) found = matching(const {});
      final picks = await widget.ai.pick(text, found, appLang.name);
      // Пока ждали ответ, человек мог изменить запрос.
      if (!mounted || request != _request) return;
      _update(() {
        _picks = picks;
        _ai = picks.isEmpty ? _AiState.none : _AiState.done;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _ai = _AiState.failed);
      }
    }
  }

  Future<void> _locate() async {
    final result = await locate();
    if (!mounted) return;
    _update(() {
      _location = result.point ?? _location;
      _failure = result.point == null ? result : null;
      if (_location == null) _manual.removeWhere((c) => c is WithinKm);
    });
  }

  void _remove(Condition c) => _update(() {
    _cancelAi();
    _parsed.remove(c);
    _manual.remove(c);
  });

  /// Переключает фильтр; для групп с одним значением заменяет прежнее.
  void _toggle(Condition c, {bool single = true}) {
    final active = _conditions.contains(c);
    _update(() {
      _cancelAi();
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

  void _cancelAi() {
    _request++;
    _picks = const {};
    _ai = _AiState.off;
  }

  void _reset() => _update(() {
    _cancelAi();
    _query = '';
    _parsed = {};
    _manual.clear();
    _extra.clear();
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
                      child: Text(S.apply),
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
        if (AppConfig.showDemo)
          group(
            S.price,
            [for (final v in PriceLevel.values) PriceIs(v)],
            note:
                '${S.priceLow}: до ${AppConfig.cheapUpTo}, ${S.priceMedium.toLowerCase()}: до ${AppConfig.mediumUpTo} ${S.somoni}',
          ),
        group(S.distance, [
          for (final v in AppConfig.distanceOptionsKm) WithinKm(v),
        ]),
        if (AppConfig.showDemo)
          group(S.district, [for (final v in demoDistricts) DistrictIs(v)]),
        group(S.features, [
          for (final v in Feature.values) HasFeature(v),
          const SmallOnly(),
        ], single: false),
        group(S.openNow, const [OpenNow()], single: false, note: S.openNowNote),
        ..._extraRows(context, onMap: false),
        TextButton(onPressed: _reset, child: Text(S.reset)),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _notes(BuildContext context) {
    final failure = _failure;
    final conditions = _conditions;
    return [
      if (_ai != _AiState.off) ...[
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              if (_ai == _AiState.working)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(Icons.auto_awesome, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(switch (_ai) {
                  _AiState.working => '${S.aiWorking} ${S.aiPrivacy}',
                  _AiState.failed => S.aiFailed,
                  _AiState.none => S.aiNone,
                  _ => '${S.aiDone}. ${S.aiPrivacy}',
                }, style: context.caption),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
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
        const SizedBox(height: 12),
      ],
      if (failure != null) ...[
        Text(failure.problem!, style: context.body),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (failure.openSettings != null)
              AppChip(
                label: S.settings,
                icon: Icons.settings_outlined,
                onTap: () => failure.openSettings!(),
              ),
            if (AppConfig.showDemo)
              for (final d in demoDistricts)
                AppChip(
                  label: d,
                  active: conditions.contains(DistrictIs(d)),
                  onTap: () => _toggle(DistrictIs(d)),
                ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      if (_location != null) ...[
        Text(S.locationOn, style: context.caption),
        const SizedBox(height: 8),
      ],
      if (_ignored.isNotEmpty) ...[
        Text(S.ignoredWords(_ignored), style: context.caption),
        const SizedBox(height: 8),
      ],
      if (_eventsWanted) ...[
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.event_outlined),
            title: Text(S.eventsHint),
            subtitle: Text(S.eventsHintNote),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openTab(context, NavTab.events),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _toolbar(BuildContext context, int count, {required bool filters}) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(S.found(count), style: context.h3),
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
        if (!_map)
          AppChip(
            label: S.nearMe,
            icon: Icons.near_me_outlined,
            active: _location != null,
            onTap: _locate,
          ),
        if (_map)
          AppChip(
            label: [
              _markers ? S.hideFilters : S.filters,
              if (_markerFilters > 0) '$_markerFilters',
            ].join(' · '),
            icon: _markers ? Icons.close : Icons.tune,
            active: _markers,
            onTap: () => setState(() => _markers = !_markers),
          )
        else if (filters)
          AppChip(label: S.filters, icon: Icons.tune, onTap: _openFilters)
        else
          AppChip(
            label: _side ? S.hideFilters : S.filters,
            icon: _side ? Icons.close : Icons.tune,
            onTap: () => setState(() => _side = !_side),
          ),
      ],
    );
  }

  Widget _results(BuildContext context, List<Place> places) {
    final now = DateTime.now();
    final conditions = _conditions;
    final applied = applicable(places, conditions);
    final matching = search(places, applied, from: _location, now: now);
    final byId = {for (final p in places) p.id: p};
    final found = _narrow([
      for (final id in _picks.keys) ?byId[id],
      for (final p in matching)
        if (!_picks.containsKey(p.id)) p,
    ]);

    PlaceCard card(Place p) => PlaceCard(
      p,
      key: ValueKey(p.id),
      distance: distanceTo(p, _location),
      reason: _picks.containsKey(p.id)
          ? '✨ ${_picks[p.id]}'
          : reasonFor(p, conditions),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._notes(context),
        if (applied.length != conditions.length) ...[
          Text(S.priceUnknownNote, style: context.caption),
          const SizedBox(height: 8),
        ],
        _toolbar(context, found.length, filters: !context.isDesktop),
        const SizedBox(height: 16),
        if (found.isEmpty) ...[
          StateMessage(
            icon: Icons.search_off,
            title: S.emptyTitle,
            text: S.emptyText,
            actions: [
              FilledButton(onPressed: _reset, child: Text(S.reset)),
              OutlinedButton(
                onPressed: () => openAddPlace(context),
                child: Text(S.addPlace),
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
        ] else ...[
          CardGrid(children: [for (final p in found.take(_shown)) card(p)]),
          if (found.length > _shown) ...[
            const SizedBox(height: 20),
            Center(
              child: OutlinedButton(
                onPressed: () => setState(() => _shown += AppConfig.pageSize),
                child: Text(S.showMore),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _searchRow(BuildContext context, List<Place> places) => Row(
    children: [
      IconButton(
        tooltip: S.toHome,
        onPressed: () => goHome(context),
        icon: const Icon(Icons.arrow_back),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: SearchField(places: places, initial: _query, onSubmit: _submit),
      ),
    ],
  );

  /// Карта на весь экран; подсказки и чипы занимают не больше трети.
  Widget _mapBody(BuildContext context, List<Place> places) {
    final found = _narrow(
      search(
        places,
        applicable(places, _conditions),
        from: _location,
        now: DateTime.now(),
      ),
    );
    return Column(
      children: [
        Contained(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _searchRow(context, places),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        MediaQuery.sizeOf(context).height *
                        (_markers ? 0.45 : 0.25),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ..._notes(context),
                        _toolbar(
                          context,
                          found.where(_onMap).length,
                          filters: true,
                        ),
                        if (_markers) ...[
                          const SizedBox(height: 12),
                          _markerPanel(context),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: MapEvents(
            builder: (events, counts) => KhujandMap(
              places: found.where(_onMap).toList(),
              events: _showEvents ? events : const [],
              eventCounts: counts,
              searchable: true,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool onTab(NavTab next) {
      if (next != NavTab.search && next != NavTab.map) return false;
      setState(() => _map = next == NavTab.map);
      return true;
    }

    if (_map) {
      return PageShell(
        tab: NavTab.map,
        onTab: onTab,
        body: Loaded(load: widget.repository.load, builder: _mapBody),
      );
    }
    return PageShell(
      tab: NavTab.search,
      onTab: onTab,
      children: [
        Contained(
          child: Loaded(
            load: widget.repository.load,
            builder: (context, places) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _searchRow(context, places),
                  const SizedBox(height: 20),
                  if (context.isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_side) ...[
                          SizedBox(width: 280, child: _filters(context)),
                          const SizedBox(width: 24),
                        ],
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

enum _AiState { off, working, done, none, failed }
