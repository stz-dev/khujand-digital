import 'dart:convert';

import 'package:flutter/services.dart';

import '../config.dart';
import '../services/submissions.dart';
import 'demo_places.dart';
import 'models.dart';

/// Одобренные заявки добавляются в начало или заменяют карточку, которую правят.
List<Place> mergePlaces(List<Place> base, List<Place> users) {
  final result = [...base];
  final added = <Place>[];
  for (final user in users) {
    final inBase = result.indexWhere((p) => p.id == user.replaces);
    final inAdded = added.indexWhere((p) => p.id == user.replaces);
    if (inBase >= 0) {
      result[inBase] = result[inBase].revisedBy(user);
    } else if (inAdded >= 0) {
      added[inAdded] = added[inAdded].revisedBy(user);
    } else {
      added.add(user);
    }
  }
  return [...added, ...result];
}

/// Единая точка получения мест: каталог, OpenStreetMap, заявки и примеры.
class PlaceRepository {
  const PlaceRepository();

  static Future<List<Place>>? _bundled;

  static Future<List<Place>> _read(
    String file,
    Place Function(Map<String, dynamic>) parse,
  ) async {
    final text = await rootBundle.loadString('assets/data/$file');
    final data = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final item in data['places'] as List)
        parse(item as Map<String, dynamic>),
    ];
  }

  static Future<List<Place>> _loadBundled() async => [
    ...await _read('places_curated.json', Place.fromCurated),
    ...await _read('places_osm.json', Place.fromOsm),
    if (AppConfig.showDemo) ...demoPlaces,
  ];

  Future<List<Place>> load() async {
    final (places, hidden) = await loadAll();
    return [
      for (final p in places)
        if (!hidden.contains(p.id)) p,
    ];
  }

  /// Все карточки вместе с номерами удалённых: нужно администратору.
  Future<(List<Place>, Set<String>)> loadAll() async {
    final bundled = await (_bundled ??= _loadBundled());
    // Если сервер заявок недоступен, остальные места всё равно показываются.
    final approved = await SubmissionService.instance.published().catchError(
      (Object _) => <Place>[],
    );
    final hidden = await SubmissionService.instance.hidden().catchError(
      (Object _) => <String>{},
    );
    return (mergePlaces(bundled, approved), hidden);
  }
}

/// Только примеры, без сети и файлов. Для тестов.
class DemoRepository extends PlaceRepository {
  const DemoRepository();

  @override
  Future<List<Place>> load() async => demoPlaces;

  @override
  Future<(List<Place>, Set<String>)> loadAll() async =>
      (demoPlaces, <String>{});
}
