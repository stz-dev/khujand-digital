import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../services/submissions.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/geocode.dart';
import '../services/location.dart';
import '../theme.dart';
import 'clustering.dart';
import 'common.dart';
import 'shell.dart';
import '../services/route.dart';
import 'socials.dart';
import '../l10n/lang.dart';

const _city = LatLng(AppConfig.cityLat, AppConfig.cityLng);

/// Плитки OpenStreetMap есть до 19-го уровня, дальше они растягиваются.
const _maxZoom = 21.0;

/// Фильтры перекрашивают плитки OpenStreetMap в цвета сайта.
const _lightTiles = ColorFilter.matrix(<double>[
  0.46, 0.46, 0.06, 0, 8, //
  0.24, 0.70, 0.06, 0, 6, //
  0.24, 0.46, 0.30, 0, 10, //
  0, 0, 0, 1, 0, //
]);
const _darkTiles = ColorFilter.matrix(<double>[
  -0.18, -0.60, -0.06, 0, 224, //
  -0.18, -0.60, -0.06, 0, 227, //
  -0.18, -0.62, -0.06, 0, 240, //
  0, 0, 0, 1, 0, //
]);

(Color, Color) _pinColors(Category c) => switch (c) {
  Category.food => (const Color(0xFFB84A24), Brand.peach),
  Category.coffee => (const Color(0xFF7A4B18), Brand.sand),
  Category.friends => (const Color(0xFF8A3B6B), const Color(0xFFF6DDEB)),
  Category.shop => (const Color(0xFF1F7A55), Brand.mint),
  Category.service => (const Color(0xFF2459B0), Brand.sky),
  Category.space => (const Color(0xFF0F6E7C), const Color(0xFFCFEDEF)),
};

class KhujandMap extends StatefulWidget {
  const KhujandMap({
    super.key,
    this.places = const [],
    this.interactive = true,
    this.focus,
    this.onPick,
    this.picked,
    this.searchable = false,
    this.start,
    this.line,
    this.locateOnStart = false,
    this.events = const [],
    this.eventCounts = const {},
  });

  /// События с точкой на карте и число участников по номеру.
  final List<CityEvent> events;
  final Map<String, int> eventCounts;

  /// Начало маршрута и его линия.
  final GeoPoint? start;
  final List<GeoPoint>? line;

  /// Сразу показать, где человек (для форм добавления).
  final bool locateOnStart;

  /// Строка поиска улиц и ориентиров поверх карты.
  final bool searchable;

  /// Плитки грузятся из сети; в тестах выключены.
  static bool tilesEnabled = true;

  final List<Place> places;

  /// false — неподвижная превью-карта, не мешает прокрутке.
  final bool interactive;

  /// Место, на котором нужно открыть карту. Иначе весь Худжанд.
  final Place? focus;

  /// Выбор точки нажатием.
  final ValueChanged<GeoPoint>? onPick;
  final GeoPoint? picked;

  @override
  State<KhujandMap> createState() => _KhujandMapState();
}

class _KhujandMapState extends State<KhujandMap> {
  final _controller = MapController();
  Place? _selected;
  CityEvent? _event;
  GeoPoint? _me;
  bool _locating = false;
  FoundLocation? _found;
  List<FoundLocation>? _results;
  bool _searching = false;

  /// Целый уровень масштаба: от него зависит, какие метки объединены.
  late int _level = widget.focus != null || widget.picked != null ? 16 : 13;

  @override
  void initState() {
    super.initState();
    if (widget.locateOnStart && KhujandMap.tilesEnabled) _showMe();
  }

  /// Тихо отмечает человека; ошибки не показываются.
  Future<void> _showMe() async {
    final point = (await locate()).point;
    if (!mounted || point == null) return;
    setState(() => _me = point);
    if (widget.picked == null) {
      _controller.move(LatLng(point.lat, point.lng), 16);
    }
  }

  @override
  void didUpdateWidget(KhujandMap old) {
    super.didUpdateWidget(old);
    final line = widget.line;
    final picked = widget.picked;
    if (line != null && line != old.line && line.length > 1) {
      // Камера подстраивается после отрисовки нового кадра.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.fitCamera(
          CameraFit.coordinates(
            coordinates: [for (final p in line) LatLng(p.lat, p.lng)],
            padding: const EdgeInsets.all(48),
            maxZoom: 17,
          ),
        );
      });
    } else if (widget.onPick != null && old.picked == null && picked != null) {
      // Точка из черновика загрузилась после карты.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.camera.zoom < 15) {
          _controller.move(LatLng(picked.lat, picked.lng), 16);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final result = await locate();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _me = result.point ?? _me;
    });
    final point = result.point;
    if (point != null) {
      _controller.move(LatLng(point.lat, point.lng), 17);
      widget.onPick?.call(point);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.problem!),
          action: result.openSettings == null
              ? null
              : SnackBarAction(
                  label: S.settings,
                  onPressed: () => result.openSettings!(),
                ),
        ),
      );
    }
  }

  Future<void> _find(String text) async {
    if (text.trim().length < 2) return;
    setState(() => _searching = true);
    try {
      final found = await findLocation(text);
      if (!mounted) return;
      if (found.length == 1) return _show(found.first);
      setState(() {
        _results = found;
        _searching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
      showMessage(context, S.geocodeFailed);
    }
  }

  void _show(FoundLocation place) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _found = place;
      _results = null;
      _searching = false;
    });
    _controller.move(LatLng(place.lat, place.lng), 17);
    widget.onPick?.call(GeoPoint(place.lat, place.lng));
  }

  Widget _searchBox(BuildContext context) {
    final results = _results;
    return Raised(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: _find,
            onChanged: (v) {
              if (v.isEmpty) {
                setState(() {
                  _results = null;
                  _found = null;
                });
              }
            },
            decoration: InputDecoration(
              hintText: S.findOnMap,
              prefixIcon: const Icon(Icons.travel_explore),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
            ),
          ),
          if (results != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  if (results.isEmpty)
                    ListTile(title: Text(S.locationNotFound)),
                  for (final r in results)
                    ListTile(
                      title: Text(r.name),
                      subtitle: Text(r.details),
                      onTap: () => _show(r),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _zoom(double delta) {
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + delta).clamp(10, _maxZoom));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final focus = widget.focus;
    final selected = widget.places.contains(_selected) ? _selected : null;
    final event = widget.events.contains(_event) ? _event : null;

    final map = FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: focus?.lat != null
            ? LatLng(focus!.lat!, focus.lng!)
            : widget.picked != null
            ? LatLng(widget.picked!.lat, widget.picked!.lng)
            : _city,
        initialZoom: focus != null || widget.picked != null ? 16 : 13,
        minZoom: 10,
        maxZoom: _maxZoom,
        backgroundColor: context.colors.surface,
        interactionOptions: InteractionOptions(
          flags: widget.interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onPositionChanged: (camera, _) {
          final zoom = camera.zoom.floor();
          if (zoom != _level) setState(() => _level = zoom);
        },
        onTap: (_, point) {
          if (widget.onPick != null) {
            widget.onPick!(GeoPoint(point.latitude, point.longitude));
          } else {
            setState(() {
              _selected = null;
              _event = null;
            });
          }
        },
      ),
      children: [
        if (KhujandMap.tilesEnabled)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'tj.khujanddigital.khujand_digital',
            maxNativeZoom: 19,
            // Фильтр на каждой плитке: общий фильтр слоя в вебе иногда
            // не перерисовывался до первого движения карты.
            tileDisplay: const TileDisplay.instantaneous(),
            tileBuilder: (_, tile, _) => ColorFiltered(
              colorFilter: dark ? _darkTiles : _lightTiles,
              child: tile,
            ),
          ),
        if (widget.line case final line?)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [for (final p in line) LatLng(p.lat, p.lng)],
                strokeWidth: 6,
                color: Brand.emerald,
                borderStrokeWidth: 3,
                borderColor: Colors.white,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (widget.start case final start?)
              Marker(
                point: LatLng(start.lat, start.lng),
                width: 22,
                height: 22,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Brand.lime,
                    shape: BoxShape.circle,
                    border: Border.all(color: Brand.ink, width: 3),
                  ),
                ),
              ),
            for (final group in clusterPlaces(widget.places, _level))
              if (group.places.length > 1)
                _cluster(group)
              else if (group.places.single != selected)
                _marker(group.places.single, false),
            // Выбранная метка рисуется последней, то есть сверху.
            if (selected != null) _marker(selected, true),
            for (final e in widget.events)
              if (e.lat != null) _eventMarker(e),
            if (_me != null)
              Marker(
                point: LatLng(_me!.lat, _me!.lng),
                width: 48,
                height: 48,
                child: Semantics(
                  label: S.youAreHere,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Brand.lime,
                      shape: BoxShape.circle,
                      border: Border.all(color: Brand.ink, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x665B3DF5), spreadRadius: 8),
                      ],
                    ),
                    child: const Icon(Icons.person, size: 28, color: Brand.ink),
                  ),
                ),
              ),
            if (_found != null)
              Marker(
                point: LatLng(_found!.lat, _found!.lng),
                width: 48,
                height: 48,
                alignment: Alignment.topCenter,
                child: Semantics(
                  label: _found!.name,
                  child: const Icon(
                    Icons.location_on,
                    size: 48,
                    color: Brand.emerald,
                  ),
                ),
              ),
            if (widget.picked != null)
              Marker(
                point: LatLng(widget.picked!.lat, widget.picked!.lng),
                width: 48,
                height: 48,
                alignment: Alignment.topCenter,
                child: const Icon(
                  Icons.location_on,
                  size: 48,
                  color: Brand.emerald,
                ),
              ),
          ],
        ),
      ],
    );

    return Stack(
      children: [
        Positioned.fill(child: map),
        Positioned(
          left: 8,
          bottom: 8,
          child: _Credit(interactive: widget.interactive),
        ),
        if (widget.searchable)
          Positioned(
            left: 12,
            right: 68,
            top: 12,
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _searchBox(context),
              ),
            ),
          ),
        if (widget.interactive)
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                _control(Icons.add, S.zoomIn, () => _zoom(1)),
                _control(Icons.remove, S.zoomOut, () => _zoom(-1)),
                _control(
                  Icons.location_city,
                  S.showCity,
                  () => _controller.move(_city, 13),
                ),
                _control(
                  _locating ? Icons.hourglass_top : Icons.my_location,
                  S.myLocation,
                  _locating ? null : _locate,
                ),
              ],
            ),
          ),
        if (event != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 40,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _EventPreview(
                  event: event,
                  count: widget.eventCounts[event.id],
                  onClose: () => setState(() => _event = null),
                ),
              ),
            ),
          ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 40,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: _Preview(
                  place: selected,
                  distance: distanceTo(selected, _me),
                  onClose: () => setState(() => _selected = null),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _control(IconData icon, String label, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: context.colors.surface,
        foregroundColor: context.colors.text,
        elevation: 3,
        shadowColor: context.shadowColor,
        minimumSize: const Size(44, 44),
      ),
    ),
  );

  /// Одна метка с числом вместо нескольких близких.
  Marker _cluster(PlaceCluster group) {
    final count = group.places.length;
    final size = count < 10 ? 40.0 : (count < 50 ? 48.0 : 58.0);
    final point = LatLng(group.lat, group.lng);
    return Marker(
      point: point,
      width: size,
      height: size,
      child: Semantics(
        button: widget.interactive,
        label: S.cluster(count),
        child: GestureDetector(
          onTap: widget.interactive && widget.onPick == null
              ? () => _controller.move(
                  point,
                  (_controller.camera.zoom + 2).clamp(10, _maxZoom),
                )
              : null,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Brand.emerald,
              shape: BoxShape.circle,
              border: Border.all(color: Brand.leaf, width: 4),
              boxShadow: const [
                BoxShadow(color: Color(0x55000000), offset: Offset(0, 2)),
              ],
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Метка события: квадратная со звездой, чтобы не путать с местами.
  Marker _eventMarker(CityEvent e) {
    final pin = Container(
      decoration: BoxDecoration(
        color: e.closed ? Brand.leaf : Brand.lime,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Brand.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), offset: Offset(0, 2)),
        ],
      ),
      child: const Icon(Icons.star_rounded, size: 22, color: Brand.ink),
    );
    return Marker(
      point: LatLng(e.lat!, e.lng!),
      width: 36,
      height: 36,
      child: widget.interactive && widget.onPick == null
          ? Semantics(
              button: true,
              label: e.title,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  _event = e;
                  _selected = null;
                }),
                child: pin,
              ),
            )
          : pin,
    );
  }

  Marker _marker(Place p, bool selected) {
    final (fill, icon) = _pinColors(p.category);
    final size = selected ? 44.0 : 30.0;
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        // Непроверенное место выделено толстой песочной каймой.
        border: Border.all(
          color: p.verified ? Colors.white : Brand.sand,
          width: p.verified ? 2 : 4,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), offset: Offset(0, 2)),
        ],
      ),
      child: Icon(categoryIcon(p.category), size: size * 0.55, color: icon),
    );
    final pin = Center(child: dot);
    return Marker(
      point: LatLng(p.lat!, p.lng!),
      width: size,
      height: size,
      child: widget.interactive && widget.onPick == null
          ? Semantics(
              button: true,
              label: p.name,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() {
                  _selected = p;
                  _event = null;
                }),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: pin,
                ),
              ),
            )
          : pin,
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit({required this.interactive});
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(S.osmCredit, style: context.caption.copyWith(fontSize: 12)),
    );
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(Radii.s),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.s),
        onTap: () => launchUrl(
          Uri.https('www.openstreetmap.org', '/copyright'),
          mode: LaunchMode.externalApplication,
        ),
        child: label,
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.place, required this.onClose, this.distance});
  final Place place;
  final double? distance;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Raised(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium,
                      ),
                      Text(
                        [
                          tr(place.typeLabel),
                          if (place.avgPrice != null) priceText(place),
                          if (distance != null) S.km(distance!),
                          if (place.isDemo) S.demoExample,
                          if (PlaceRepository.scores[place.id] case final s?)
                            '★ ${s.$1.toStringAsFixed(1)} (${s.$2})',
                          if (!place.verified) S.notVerified,
                          ?place.phone,
                        ].join(' · '),
                        style: context.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: S.close,
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (socialLinks(place) case final list when list.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${S.socials}:', style: context.caption),
              const SizedBox(height: 4),
              SocialButtons(list),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/place/${place.id}'),
                  child: Text(S.details),
                ),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(routePath(place.lat!, place.lng!, place.name)),
                  icon: const Icon(Icons.directions_outlined),
                  label: Text(S.route),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EventPreview extends StatelessWidget {
  const _EventPreview({required this.event, required this.onClose, this.count});
  final CityEvent event;
  final int? count;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Raised(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    Text(
                      [
                        event.when,
                        event.placeName,
                        if (event.closed) S.friendsOnly,
                        if (count != null) S.going(count!),
                      ].join(' · '),
                      style: context.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: S.close,
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/events?id=${event.id}'),
                child: Text(S.details),
              ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(routePath(event.lat!, event.lng!, event.title)),
                icon: const Icon(Icons.directions_outlined),
                label: Text(S.route),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
