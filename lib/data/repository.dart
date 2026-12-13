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

  /// Средняя оценка и число отзывов жителей по номеру карточки.
  static Map<String, (double, int)> scores = const {};

  static Future<List<Place>> _read(
    String file,
    Place Function(Map<String, dynamic>) parse,
  ) async {
    final text = await rootBundle.loadString('assets/data/$file');
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['fetchedAt'] case final String date) {
      TeamChecks.osmDate = DateTime.tryParse(date);
    }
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
    // Медленный интернет не держит экран: через [serverWait] показываем
    // прошлый ответ, а свежий запомнится для следующего раза.
    final service = SubmissionService.instance;
    final (approved, hidden, rated, checks) = await (
      _soft(service.published(), () => _approved, (v) => _approved = v),
      _soft(service.hidden(), () => _hidden, (v) => _hidden = v),
      // До обновления базы оценок нет: прежние остаются.
      _soft(service.ratings(), () => scores, (v) => scores = v),
      _soft(
        service.cardChecks(),
        () => TeamChecks.dates,
        (v) => TeamChecks.dates = v,
      ),
    ).wait;
    scores = rated;
    TeamChecks.dates = checks;
    return (mergePlaces(bundled, approved), hidden);
  }

  /// Сколько ждать сервер, прежде чем показать места без него.
  static Duration serverWait = const Duration(seconds: 4);
  static List<Place> _approved = const [];
  static Set<String> _hidden = const {};

  static Future<T> _soft<T>(
    Future<T> request,
    T Function() last,
    void Function(T) keep,
  ) {
    final fresh = request
        .then((value) {
          keep(value);
          return value;
        })
        .catchError((Object _) => last());
    return fresh.timeout(serverWait, onTimeout: last);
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
