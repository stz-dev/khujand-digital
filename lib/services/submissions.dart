import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../data/models.dart';

enum SubmissionStatus {
  sent('Отправлено', 'Заявка получена. Ничего делать не нужно.'),
  pending('На проверке', 'Мы проверяем сведения.'),
  needsInfo(
    'Нужны уточнения',
    'Отправьте новую заявку с недостающими данными.',
  ),
  published('Опубликовано', 'Место уже видно на сайте.'),
  rejected('Отклонено', 'Прочитайте комментарий и исправьте сведения.'),
  duplicate('Дубликат', 'Такое место уже есть. Найдите его через поиск.');

  const SubmissionStatus(this.label, this.advice);
  final String label, advice;

  static SubmissionStatus of(String? value) => switch (value) {
    'pending' => pending,
    'needs_info' => needsInfo,
    'published' => published,
    'rejected' => rejected,
    'duplicate' => duplicate,
    _ => sent,
  };
}

/// Заявка на новое место.
class Draft {
  Draft({
    this.name = '',
    this.category,
    this.address = '',
    this.lat,
    this.lng,
    this.phone = '',
    this.instagram = '',
    this.description = '',
  });

  String name, address, phone, instagram, description;
  Category? category;
  double? lat, lng;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'category': category?.name,
    'address': address.trim(),
    'lat': lat,
    'lng': lng,
    'phone': phone.trim(),
    'instagram': instagram.trim(),
    'description': description.trim(),
  };

  factory Draft.fromJson(Map<String, dynamic> json) => Draft(
    name: json['name'] as String? ?? '',
    category: Category.values.asNameMap()[json['category']],
    address: json['address'] as String? ?? '',
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    phone: json['phone'] as String? ?? '',
    instagram: json['instagram'] as String? ?? '',
    description: json['description'] as String? ?? '',
  );
}

class MyRequest {
  const MyRequest(
    this.id,
    this.name,
    this.status, {
    this.note,
    this.demo = false,
  });
  final String id, name;
  final SubmissionStatus status;
  final String? note;
  final bool demo;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'status': status.name,
    'note': note,
    'demo': demo,
  };

  factory MyRequest.fromJson(Map<String, dynamic> json) => MyRequest(
    json['id'] as String,
    json['name'] as String,
    SubmissionStatus.values.asNameMap()[json['status']] ??
        SubmissionStatus.sent,
    note: json['note'] as String?,
    demo: json['demo'] == true,
  );
}

/// Заявки хранятся в Supabase. Права задаются в supabase/schema.sql.
class SubmissionService {
  SubmissionService({
    this.url = AppConfig.supabaseUrl,
    this.key = AppConfig.supabaseAnonKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static SubmissionService instance = SubmissionService();

  final String url, key;
  final http.Client _client;

  static const _draftKey = 'draft';
  static const _requestsKey = 'requests';
  static const _timeout = Duration(seconds: 10);

  bool get connected => url.isNotEmpty && key.isNotEmpty;

  Map<String, String> get _headers => {
    'apikey': key,
    // Новые публичные ключи (sb_publishable_…) не являются JWT.
    if (key.startsWith('eyJ')) 'Authorization': 'Bearer $key',
    'Content-Type': 'application/json',
  };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$url/rest/v1/$path').replace(queryParameters: query);

  static String _newId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// Отправляет заявку. Без подключённого сервера сохраняет только на устройстве.
  Future<MyRequest> submit(Draft draft) async {
    final id = _newId();
    if (connected) {
      final body = draft.toJson()
        ..removeWhere((_, v) => v == null || v == '')
        ..['id'] = id;
      final response = await _client
          .post(
            _uri('submissions'),
            headers: {..._headers, 'Prefer': 'return=minimal'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (response.statusCode != 201) {
        throw Exception('Supabase: ${response.statusCode}');
      }
    }
    final request = MyRequest(
      id,
      draft.name.trim(),
      SubmissionStatus.sent,
      demo: !connected,
    );
    await _saveRequests([request, ...await requests()]);
    await saveDraft(null);
    return request;
  }

  Future<List<Place>> published() async {
    if (!connected) return const [];
    final response = await _client
        .get(
          _uri('submissions', {
            'select': 'id,name,category,address,lat,lng,phone,instagram,description,published_at',
            'status': 'eq.published',
            'limit': '500',
          }),
          headers: _headers,
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Supabase: ${response.statusCode}');
    }
    final rows = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        if (Category.values.asNameMap()[row['category']] case final category?)
          Place(
            id: 'user-${row['id']}',
            name: row['name'] as String,
            category: category,
            kind: switch (category) {
              Category.shop => PlaceKind.goods,
              Category.service => PlaceKind.service,
              _ => PlaceKind.food,
            },
            typeLabel: category.label,
            address: row['address'] as String? ?? '',
            description: row['description'] as String? ?? '',
            lat: (row['lat'] as num?)?.toDouble(),
            lng: (row['lng'] as num?)?.toDouble(),
            phone: row['phone'] as String?,
            instagram: row['instagram'] as String?,
            status: SourceStatus.user,
            isSmall: true,
            addedAt: DateTime.tryParse(row['published_at'] as String? ?? ''),
          ),
    ];
  }

  Future<List<MyRequest>> requests() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final item in prefs.getStringList(_requestsKey) ?? const <String>[])
        MyRequest.fromJson(jsonDecode(item) as Map<String, dynamic>),
    ];
  }

  Future<void> _saveRequests(List<MyRequest> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_requestsKey, [
      for (final r in list.take(50)) jsonEncode(r.toJson()),
    ]);
  }

  /// Спрашивает у сервера статусы заявок этого устройства.
  Future<List<MyRequest>> refreshStatuses() async {
    final result = <MyRequest>[];
    for (final request in await requests()) {
      if (!connected || request.demo) {
        result.add(request);
        continue;
      }
      final response = await _client
          .post(
            _uri('rpc/submission_status'),
            headers: _headers,
            body: jsonEncode({'submission_id': request.id}),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw Exception('Supabase: ${response.statusCode}');
      }
      final rows = jsonDecode(utf8.decode(response.bodyBytes)) as List;
      result.add(
        rows.isEmpty
            ? request
            : MyRequest(
                request.id,
                request.name,
                SubmissionStatus.of(rows.first['status'] as String?),
                note: rows.first['moderator_note'] as String?,
              ),
      );
    }
    await _saveRequests(result);
    return result;
  }

  Future<Draft?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_draftKey);
    if (text == null) return null;
    return Draft.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<void> saveDraft(Draft? draft) async {
    final prefs = await SharedPreferences.getInstance();
    if (draft == null) {
      await prefs.remove(_draftKey);
    } else {
      await prefs.setString(_draftKey, jsonEncode(draft.toJson()));
    }
  }
}
