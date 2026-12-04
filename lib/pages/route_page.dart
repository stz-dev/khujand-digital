import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../search.dart';
import '../services/geocode.dart';
import '../services/location.dart';
import '../services/route.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/shell.dart';

/// Маршрут целиком внутри приложения: карта, время, расстояние и шаги.
class RoutePage extends StatefulWidget {
  const RoutePage({super.key, required this.to, this.name, this.address});
  final GeoPoint? to;
  final String? name, address;

  /// Подменяются в тестах: там нет ни GPS, ни сети.
  static Future<LocationResult> Function() locator = locate;
  static Future<List<FoundLocation>> Function(String) finder = findLocation;

  @override
  State<RoutePage> createState() => _RoutePageState();
}

class _RoutePageState extends State<RoutePage> {
  TravelMode _mode = TravelMode.foot;
  GeoPoint? _from;
  bool _fromMe = false;
  CityRoute? _route;
  String? _status;
  int _request = 0;

  /// Куда идём: из ссылки, найдено по адресу или выбрано на карте.
  late GeoPoint? _to = widget.to;
  bool _searching = false;
  bool _guessed = false;
  bool _asking = false;

  /// Человек ушёл в настройки телефона включать геолокацию.
  bool _inSettings = false;
  late final AppLifecycleListener _lifecycle;

  bool get _hasTarget =>
      widget.to != null || widget.name != null || widget.address != null;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_inSettings) return;
        _inSettings = false;
        _locateMe();
      },
    );
    if (_to != null) {
      _locateMe();
    } else if (_hasTarget) {
      _findTarget();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _findTarget() async {
    _searching = true;
    _status = S.searchingPlace;
    final address = widget.address ?? '';
    // Сначала точный адрес, потом название, потом улица без номера дома.
    final street = address
        .replaceFirst(RegExp(r'[,\s]+\d+[^\s,]{0,3}\s*$'), '')
        .trim();
    for (final query in {address, widget.name ?? '', street}) {
      if (query.length < 3) continue;
      final List<FoundLocation> found;
      try {
        found = await RoutePage.finder(query);
      } catch (_) {
        break;
      }
      if (!mounted) return;
      // Пока искали, человек мог сам указать место.
      if (_to != null) return;
      if (found.isEmpty) continue;
      setState(() {
        _to = GeoPoint(found.first.lat, found.first.lng);
        _guessed = true;
        _searching = false;
      });
      await _locateMe();
      return;
    }
    if (!mounted || _to != null) return;
    setState(() {
      _searching = false;
      _status = S.pickTarget;
    });
  }

  Future<void> _locateMe() async {
    setState(() => _status = S.locating);
    final result = await RoutePage.locator();
    if (!mounted) return;
    final point = result.point;
    if (point == null) {
      // Человек мог уже выбрать начало на карте.
      if (_from == null) {
        setState(() => _status = '${result.problem} ${S.pickStart}');
      }
      await _askLocation(result);
      return;
    }
    _setFrom(point, me: true);
  }

  /// Окно «Включите геолокацию»: без неё маршрут «от меня» не построить.
  Future<void> _askLocation(LocationResult result) async {
    if (_asking) return;
    _asking = true;
    final settings = result.openSettings;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.location_off_outlined, size: 40),
        title: Text(S.enableLocation),
        content: Text(
          '${result.problem}\n\n${S.enableLocationText}',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(settings == null ? S.retry : S.turnOn),
          ),
        ],
      ),
    );
    _asking = false;
    if (yes != true || !mounted) return;
    if (settings == null) return _locateMe();
    _inSettings = true;
    await settings();
  }

  /// Нажатие на карту: выбирает начало, а без точки назначения — её.
  void _tap(GeoPoint point) {
    if (_to != null) return _setFrom(point);
    setState(() {
      _to = point;
      _guessed = false;
      _searching = false;
    });
    _locateMe();
  }

  void _setFrom(GeoPoint point, {bool me = false}) {
    _from = point;
    _fromMe = me;
    _build();
  }

  Future<void> _build() async {
    final from = _from, to = _to;
    if (from == null || to == null) return;
    final request = ++_request;
    if (distanceKm(from, to.lat, to.lng) > 80) {
      setState(() {
        _route = null;
        _status = S.startTooFar;
      });
      return;
    }
    setState(() {
      _route = null;
      _status = S.buildingRoute;
    });
    try {
      final route = await findRoute(from, to, _mode);
      if (!mounted || request != _request) return;
      setState(() {
        _route = route;
        _status = null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _status = S.routeFailed);
    }
  }

  Widget _panel(BuildContext context) {
    final route = _route;
    final start = _from == null
        ? S.notChosen
        : _fromMe
        ? S.yourLocation
        : S.pointOnMap;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          header: true,
          child: Text(widget.name ?? S.pointOnMap, style: context.h3),
        ),
        const SizedBox(height: 4),
        Text('${S.from}: $start', style: context.caption),
        if (_guessed) Text(S.foundByAddress, style: context.caption),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (mode, label, icon) in [
              (TravelMode.foot, S.byFoot, Icons.directions_walk),
              (TravelMode.car, S.byCar, Icons.directions_car_outlined),
              (TravelMode.bike, S.byBike, Icons.directions_bike),
            ])
              AppChip(
                label: label,
                icon: icon,
                active: _mode == mode,
                onTap: () {
                  setState(() => _mode = mode);
                  _build();
                },
              ),
            AppChip(
              label: S.fromMe,
              icon: Icons.my_location,
              onTap: () {
                if (_to != null) _locateMe();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_status != null)
          Semantics(
            liveRegion: true,
            child: Text(_status!, style: context.body),
          ),
        if (route != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Brand.emerald,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(
                  S.duration(route.duration),
                  style: context.h2.copyWith(color: Colors.white),
                ),
                Text(
                  S.meters(route.distance),
                  style: context.body.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final (i, step) in route.steps.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: Brand.leaf,
                foregroundColor: Brand.ink,
                child: Text('${i + 1}', style: const TextStyle(fontSize: 12)),
              ),
              title: Text(step.text),
              trailing: step.distance > 0
                  ? Text(S.meters(step.distance), style: context.caption)
                  : null,
            ),
        ],
        const SizedBox(height: 8),
        Text(S.routeCredit, style: context.caption),
        if (_status == S.routeFailed) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _build, child: Text(S.retry)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasTarget) {
      return PageShell(
        tab: NavTab.map,
        children: [
          StateMessage(
            icon: Icons.directions_outlined,
            title: S.routeNoTarget,
            actions: [
              FilledButton(
                onPressed: () => openTab(context, NavTab.map),
                child: Text(S.openMap),
              ),
            ],
          ),
        ],
      );
    }
    // Пока точка ищется, карта ждёт: иначе она не переехала бы к месту.
    final map = _searching
        ? const Center(child: CircularProgressIndicator())
        : KhujandMap(
            picked: _to,
            start: _from,
            line: _route?.line,
            onPick: _tap,
          );
    return PageShell(
      tab: NavTab.map,
      body: context.isDesktop
          ? Row(
              children: [
                SizedBox(width: 400, child: _panel(context)),
                Expanded(child: map),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 5, child: map),
                Expanded(flex: 4, child: _panel(context)),
              ],
            ),
    );
  }
}
