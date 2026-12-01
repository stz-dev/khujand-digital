import '../data/models.dart';
import 'submissions.dart';

/// Нейросеть работает на сервере: ключ Gemini в приложение не попадает.
/// Она только выбирает из наших мест лучшие и объясняет почему.
class AiSearch {
  AiSearch({SubmissionService? service}) : _given = service;

  final SubmissionService? _given;
  SubmissionService get _service => _given ?? SubmissionService.instance;
  bool? _enabled;

  static const limit = 5;
  static const candidates = 40;

  /// Включена ли нейросеть на сервере. Неудачная проверка повторяется.
  Future<bool> enabled() async {
    if (_enabled != null) return _enabled!;
    if (!_service.connected) return false;
    try {
      return _enabled = await _service.aiEnabled();
    } catch (_) {
      return false;
    }
  }

  static String _cut(String text, int max) =>
      text.length > max ? text.substring(0, max) : text;

  /// Номера лучших мест по порядку и причина для каждого.
  Future<Map<String, String>> pick(
    String query,
    List<Place> places,
    String lang,
  ) async {
    final sent = places.take(candidates).toList();
    final answer = await _service.aiRecommend(_cut(query, 200), [
      for (final p in sent)
        {
          'id': p.id,
          'name': p.name,
          'type': p.typeLabel,
          if (p.description.isNotEmpty) 'about': _cut(p.description, 80),
          if (p.tags.isNotEmpty) 'tags': p.tags.take(5).toList(),
        },
    ], lang);
    // Незнакомые номера отбрасываются: мест нейросеть не придумывает.
    final known = {for (final p in sent) p.id};
    return {
      for (final a in answer.where((a) => known.contains(a['id'])).take(limit))
        a['id'] as String: _cut('${a['reason'] ?? ''}', 160),
    };
  }
}
