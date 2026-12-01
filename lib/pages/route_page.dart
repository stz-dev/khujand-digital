import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../search.dart';
import '../services/location.dart';
import '../services/route.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/shell.dart';

/// Маршрут целиком внутри приложения: карта, время, расстояние и шаги.
class RoutePage extends StatefulWidget {
  const RoutePage({super.key, required this.to, this.name});
  final GeoPoint? to;
  final String? name;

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

  @override
  void initState() {
    super.initState();
    if (widget.to != null) _locateMe();
  }

  Future<void> _locateMe() async {
    setState(() => _status = S.locating);
    final result = await locate();
    if (!mounted) return;
    final point = result.point;
    if (point == null) {
      // Человек мог уже выбрать начало на карте.
      if (_from == null) {
        setState(() => _status = '${result.problem} ${S.pickStart}');
      }
      return;
    }
    _setFrom(point, me: true);
  }

  void _setFrom(GeoPoint point, {bool me = false}) {
    _from = point;
    _fromMe = me;
    _build();
  }

  Future<void> _build() async {
    final from = _from, to = widget.to;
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
            AppChip(label: S.fromMe, icon: Icons.my_location, onTap: _locateMe),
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
              color: Brand.violet,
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
                backgroundColor: Brand.lavender,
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
    final to = widget.to;
    if (to == null) {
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
    final map = KhujandMap(
      picked: to,
      start: _from,
      line: _route?.line,
      onPick: _setFrom,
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
