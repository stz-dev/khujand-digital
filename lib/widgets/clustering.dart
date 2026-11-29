import 'dart:math';

import '../data/models.dart';

class PlaceCluster {
  PlaceCluster(this.places, this.lat, this.lng);
  final List<Place> places;
  final double lat, lng;
}

/// Объединяет метки, попавшие в одну клетку экрана. На самом крупном
/// масштабе (от 17) все метки показываются по отдельности.
List<PlaceCluster> clusterPlaces(
  List<Place> places,
  int zoom, {
  double cell = 64,
}) {
  final scale = 256 * pow(2, zoom).toDouble();
  final cells = <Object, List<Place>>{};
  for (final p in places) {
    final lat = p.lat, lng = p.lng;
    if (lat == null || lng == null) continue;
    // Проекция Меркатора: координаты точки в пикселях на этом масштабе.
    final x = (lng + 180) / 360 * scale;
    final s = sin(lat * pi / 180);
    final y = (0.5 - log((1 + s) / (1 - s)) / (4 * pi)) * scale;
    final Object key = zoom >= 17 ? p.id : (x ~/ cell, y ~/ cell);
    (cells[key] ??= []).add(p);
  }
  return [
    for (final group in cells.values)
      PlaceCluster(
        group,
        group.fold(0.0, (sum, p) => sum + p.lat!) / group.length,
        group.fold(0.0, (sum, p) => sum + p.lng!) / group.length,
      ),
  ];
}
