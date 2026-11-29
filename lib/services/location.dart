import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../l10n/strings.dart';
import '../search.dart';

class LocationResult {
  const LocationResult.found(GeoPoint this.point)
    : problem = null,
      openSettings = null;
  const LocationResult.failed(String this.problem, {this.openSettings})
    : point = null;

  final GeoPoint? point;
  final String? problem;

  /// Открывает настройки телефона, если это может помочь.
  final Future<bool> Function()? openSettings;
}

/// Вызывается только после нажатия человека.
Future<LocationResult> locate() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult.failed(
        S.locationOff,
        openSettings: kIsWeb ? null : Geolocator.openLocationSettings,
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.failed(
        S.locationBlocked,
        openSettings: kIsWeb ? null : Geolocator.openAppSettings,
      );
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult.failed(S.locationError);
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationResult.found(
      GeoPoint(position.latitude, position.longitude),
    );
  } catch (_) {
    // В помещении GPS может не успеть: берём последнее известное место.
    try {
      final last = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      if (last != null) {
        return LocationResult.found(GeoPoint(last.latitude, last.longitude));
      }
    } catch (_) {}
    return const LocationResult.failed(S.locationError);
  }
}

/// Ссылка на построение маршрута. Открывается приложением карт на телефоне.
Uri routeUri(double lat, double lng) => Uri.https(
  'www.google.com',
  '/maps/dir/',
  {'api': '1', 'destination': '$lat,$lng'},
);
