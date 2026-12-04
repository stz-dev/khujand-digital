import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../l10n/strings.dart';
import '../search.dart';

enum TravelMode { foot, car, bike }

class RouteStep {
  const RouteStep(
    this.type,
    this.modifier,
    this.road,
    this.exit,
    this.distance,
  );
  final String type, road;
  final String? modifier;
  final int? exit;
  final double distance;

  /// Подсказка на выбранном языке.
  String get text {
    final dir = S.direction(modifier);
    if (type == 'depart') return S.stepStart(road);
    if (type == 'arrive') return S.stepArrive;
    if (type.contains('roundabout') || type.contains('rotary')) {
      return S.stepRoundabout(exit, road);
    }
    if (modifier == 'uturn') return S.stepUturn;
    if (const {'fork', 'merge', 'on ramp', 'off ramp'}.contains(type)) {
      return S.stepKeep(dir, road);
    }
    if (modifier == null || modifier == 'straight' || type == 'new name') {
      return S.stepStraight(road);
    }
    return S.stepTurn(dir, road);
  }
}

class CityRoute {
  const CityRoute(this.distance, this.duration, this.line, this.steps);

  /// Метры и секунды.
  final double distance, duration;
  final List<GeoPoint> line;
  final List<RouteStep> steps;

  factory CityRoute.fromJson(Map<String, dynamic> data) {
    final routes = data['routes'] as List?;
    if (data['code'] != 'Ok' || routes == null || routes.isEmpty) {
      throw const FormatException('no_route');
    }
    final best = routes.first as Map<String, dynamic>;
    return CityRoute(
      (best['distance'] as num).toDouble(),
      (best['duration'] as num).toDouble(),
      [
        for (final c in best['geometry']['coordinates'] as List)
          GeoPoint((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ],
      [
        for (final leg in best['legs'] as List)
          for (final s in leg['steps'] as List)
            RouteStep(
              s['maneuver']['type'] as String,
              s['maneuver']['modifier'] as String?,
              (s['name'] as String?)?.isNotEmpty == true
                  ? s['name'] as String
                  : s['ref'] as String? ?? '',
              s['maneuver']['exit'] as int?,
              (s['distance'] as num).toDouble(),
            ),
      ],
    );
  }
}

final _cache = <String, CityRoute>{};

/// Открытый сервис FOSSGIS на данных OpenStreetMap, тот же, что на сайте.
Future<CityRoute> findRoute(
  GeoPoint from,
  GeoPoint to,
  TravelMode mode, {
  http.Client? client,
}) async {
  String pair(GeoPoint p) =>
      '${p.lng.toStringAsFixed(6)},${p.lat.toStringAsFixed(6)}';
  final key = '${mode.name}|${pair(from)}|${pair(to)}';
  if (_cache[key] case final saved?) return saved;
  final uri = Uri.parse(
    'https://routing.openstreetmap.de/routed-${mode.name}/route/v1/driving/'
    '${pair(from)};${pair(to)}?overview=full&geometries=geojson&steps=true',
  );
  final response = await (client?.get ?? http.get)(
    uri,
    headers: {if (!kIsWeb) 'User-Agent': 'khujand-digital-demo/1.0'},
  ).timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) throw Exception('route');
  return _cache[key] = CityRoute.fromJson(
    jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
  );
}

/// Адрес страницы маршрута внутри приложения.
String routePath(double lat, double lng, [String? name]) => Uri(
  path: '/route',
  queryParameters: {'to': '$lat,$lng', 'name': ?name},
).toString();

/// Маршрут к месту без координат: точка ищется по адресу и названию.
String routeSearchPath(String name, String address) => Uri(
  path: '/route',
  queryParameters: {'name': name, if (address.isNotEmpty) 'q': address},
).toString();

GeoPoint? parsePoint(String? value) {
  final parts = (value ?? '').split(',');
  if (parts.length != 2) return null;
  final lat = double.tryParse(parts[0]), lng = double.tryParse(parts[1]);
  if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
    return null;
  }
  return GeoPoint(lat, lng);
}
