import 'dart:convert';

import 'package:flutter/services.dart';

import '../config.dart';
import '../services/submissions.dart';
import 'demo_places.dart';
import 'models.dart';

/// Единая точка получения мест: примеры, OpenStreetMap и одобренные заявки.
class PlaceRepository {
  const PlaceRepository();

  static Future<List<Place>>? _osm;

  static Future<List<Place>> _loadOsm() async {
    final text = await rootBundle.loadString('assets/data/places_osm.json');
    final data = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final item in data['places'] as List)
        Place.fromOsm(item as Map<String, dynamic>),
    ];
  }

  Future<List<Place>> load() async {
    final osm = await (_osm ??= _loadOsm());
    // Если сервер заявок недоступен, остальные места всё равно показываются.
    final approved = await SubmissionService.instance.published().catchError(
      (Object _) => <Place>[],
    );
    return [if (AppConfig.showDemo) ...demoPlaces, ...approved, ...osm];
  }
}

/// Только примеры, без сети и файлов. Для тестов.
class DemoRepository extends PlaceRepository {
  const DemoRepository();

  @override
  Future<List<Place>> load() async => demoPlaces;
}
