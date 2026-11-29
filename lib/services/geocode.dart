import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class FoundLocation {
  const FoundLocation(this.name, this.details, this.lat, this.lng);
  final String name, details;
  final double lat, lng;
}

DateTime _last = DateTime(0);
final _cache = <String, List<FoundLocation>>{};

/// Поиск улиц и ориентиров через Nominatim (OpenStreetMap). Только по
/// нажатию: правила сервиса запрещают подсказки по мере ввода.
Future<List<FoundLocation>> findLocation(
  String query, {
  http.Client? client,
}) async {
  final text = query.trim();
  if (text.length < 2) return const [];
  if (_cache[text] case final saved?) return saved;
  final wait = _last
      .add(const Duration(milliseconds: 1100))
      .difference(DateTime.now());
  if (wait > Duration.zero) await Future<void>.delayed(wait);
  _last = DateTime.now();
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'format': 'jsonv2',
    'q': text,
    'limit': '6',
    'accept-language': 'ru',
    'viewbox': '69.50,40.40,69.80,40.18',
    'bounded': '1',
  });
  final response = await (client?.get ?? http.get)(
    uri,
    headers: {if (!kIsWeb) 'User-Agent': 'khujand-digital-demo/1.0'},
  ).timeout(const Duration(seconds: 12));
  if (response.statusCode != 200) throw Exception('geocode');
  final found = [
    for (final r in jsonDecode(utf8.decode(response.bodyBytes)) as List)
      () {
        final parts = (r['display_name'] as String).split(', ');
        return FoundLocation(
          parts.first,
          parts.skip(1).take(2).join(', '),
          double.parse(r['lat'] as String),
          double.parse(r['lon'] as String),
        );
      }(),
  ];
  // Одна улица часто приходит несколькими отрезками.
  return _cache[text] = {for (final f in found) '${f.name}|${f.details}': f}
      .values
      .toList();
}
