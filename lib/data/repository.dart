import 'demo_places.dart';
import 'models.dart';

/// Единая точка получения данных. Позже здесь появится настоящий источник.
class PlaceRepository {
  const PlaceRepository();

  Future<List<Place>> load() async => demoPlaces;
}
