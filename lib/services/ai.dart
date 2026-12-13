import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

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

  /// Меньше карточек — меньше расход нейросети; лучшие и так идут первыми.
  static const candidates = 25;
  static const _cacheKey = 'ai-cache-v1';
  static const _keep = Duration(days: 1);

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
  /// Тот же запрос к тем же местам сутки берётся из памяти телефона.
  Future<Map<String, String>> pick(
    String query,
    List<Place> places,
    String lang,
  ) async {
    final sent = places.take(candidates).toList();
    final key =
        '$lang|${query.trim().toLowerCase()}|${sent.map((p) => p.id).join(',')}';
    final saved = await _read();
    final hit = saved[key];
    if (hit is Map &&
        DateTime.now().millisecondsSinceEpoch - (hit['at'] as num) <
            _keep.inMilliseconds) {
      return Map<String, String>.from(hit['picks'] as Map);
    }
    final answer = await _service.aiRecommend(_cut(query, 200), [
      for (final p in sent)
        {
          'id': p.id,
          'name': p.name,
          'type': p.typeLabel,
          if (p.description.isNotEmpty) 'about': _cut(p.description, 60),
          if (p.tags.isNotEmpty) 'tags': p.tags.take(4).toList(),
        },
    ], lang);
    // Незнакомые номера отбрасываются: мест нейросеть не придумывает.
    final known = {for (final p in sent) p.id};
    final picks = {
      for (final a in answer.where((a) => known.contains(a['id'])).take(limit))
        a['id'] as String: _cut('${a['reason'] ?? ''}', 160),
    };
    await _write(saved, key, picks);
    return picks;
  }

  static Future<Map<String, dynamic>> _read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {
      return {};
    }
  }

  static Future<void> _write(
    Map<String, dynamic> saved,
    String key,
    Map<String, String> picks,
  ) async {
    try {
      saved[key] = {
        'at': DateTime.now().millisecondsSinceEpoch,
        'picks': picks,
      };
      final newest = saved.entries.toList()
        ..sort(
          (a, b) => ((b.value as Map)['at'] as num).compareTo(
            (a.value as Map)['at'] as num,
          ),
        );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode(Map.fromEntries(newest.take(40))),
      );
    } catch (_) {
      // Память телефона недоступна: ответ просто не запомнится.
    }
  }
}
