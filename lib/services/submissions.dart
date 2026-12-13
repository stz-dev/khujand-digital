import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../data/models.dart';
import '../filters.dart';
import '../l10n/strings.dart';

part 'account.dart';
part 'community.dart';
part 'history.dart';
part 'team.dart';

/// Имя страницы из того, что вставил человек: имя, @имя или ссылка на неё.
String socialName(String value) {
  final text = value.trim();
  final link = RegExp(
    r'^(?:https?://)?(?:www\.|m\.)?'
    r'(?:instagram\.com|tiktok\.com|t\.me|telegram\.me)/@?'
    r'([A-Za-z0-9._]+)/?(?:\?.*)?$',
    caseSensitive: false,
  ).firstMatch(text);
  return link?[1] ?? text;
}

/// Заявка на новое место.
class Draft {
  Draft({
    this.name = '',
    this.category,
    this.placeType,
    this.address = '',
    this.lat,
    this.lng,
    this.phone = '',
    this.instagram = '',
    this.telegram = '',
    this.tiktok = '',
    this.whatsapp = '',
    this.website = '',
    this.description = '',
    this.photo,
    this.replaces,
    this.clearPhoto = false,
  });

  /// Человек убрал уже загруженное фото.
  bool clearPhoto;

  String name,
      address,
      phone,
      instagram,
      telegram,
      tiktok,
      whatsapp,
      website,
      description;

  /// Путь загруженного фото и карточка, которую исправляет заявка.
  String? photo, replaces;
  Category? category;

  /// Тип места (id из lib/filters.dart), если человек его выбрал.
  String? placeType;
  double? lat, lng;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'category': category?.name,
    'place_type': placeType,
    'address': address.trim(),
    'lat': lat,
    'lng': lng,
    'phone': phone.trim(),
    'instagram': socialName(instagram),
    'telegram': socialName(telegram),
    'tiktok': socialName(tiktok),
    'whatsapp': whatsapp.trim(),
    'website': website.trim(),
    'description': description.trim(),
    'photo': photo,
    'replaces': replaces,
    if (clearPhoto) 'clear_photo': true,
  };

  factory Draft.fromJson(Map<String, dynamic> json) => Draft(
    name: json['name'] as String? ?? '',
    category: Category.values.asNameMap()[json['category']],
    placeType: json['place_type'] as String?,
    address: json['address'] as String? ?? '',
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    phone: json['phone'] as String? ?? '',
    instagram: json['instagram'] as String? ?? '',
    telegram: json['telegram'] as String? ?? '',
    tiktok: json['tiktok'] as String? ?? '',
    whatsapp: json['whatsapp'] as String? ?? '',
    website: json['website'] as String? ?? '',
    description: json['description'] as String? ?? '',
    photo: json['photo'] as String?,
    replaces: json['replaces'] as String?,
    clearPhoto: json['clear_photo'] == true,
  );
}

class CityEvent {
  const CityEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.placeName,
    this.description,
    this.lat,
    this.lng,
    this.publishedAt,
    this.photo,
    this.authorId,
    this.contact,
    this.closed = false,
  });

  final String id, title, placeName;
  final String? contact;

  /// Виден только автору и приглашённым.
  final bool closed;
  final DateTime startsAt;
  final String? description, publishedAt;
  final double? lat, lng;
  final String? photo, authorId;

  factory CityEvent.fromJson(Map<String, dynamic> json) => CityEvent(
    id: json['id'] as String,
    title: json['title'] as String,
    startsAt: DateTime.parse(json['starts_at'] as String),
    placeName: json['place_name'] as String,
    description: json['description'] as String?,
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    publishedAt: json['published_at'] as String?,
    photo: json['photo'] as String?,
    authorId: json['author'] as String?,
    contact: json['contact'] as String?,
    closed: json['visibility'] == 'private',
  );

  /// Ивент считается идущим ещё столько после начала.
  static const lasts = Duration(hours: 6);

  /// «Сегодня», «Завтра», «Идёт сейчас» или «Через N дн.» по времени Худжанда.
  String? soonLabel([DateTime? at]) {
    final now = (at ?? DateTime.now()).toUtc();
    if (!startsAt.toUtc().add(lasts).isAfter(now)) return null;
    int day(DateTime t) =>
        t.add(AppConfig.utcOffset).millisecondsSinceEpoch ~/ 86400000;
    final diff = day(startsAt.toUtc()) - day(now);
    if (diff < 0) return S.happeningNow;
    return diff == 0
        ? S.today
        : diff == 1
        ? S.tomorrow
        : diff < 7
        ? S.inDays(diff)
        : null;
  }

  /// Дата и время по Худжанду.
  String get when {
    final t = startsAt.toUtc().add(AppConfig.utcOffset);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${formatDate(t)}, ${two(t.hour)}:${two(t.minute)}';
  }
}

class ReviewItem {
  const ReviewItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.data,
    required this.mine,
    required this.myVote,
    required this.approvals,
    required this.rejections,
  });

  final String kind, id, title;
  final Map<String, dynamic> data;
  final bool mine;
  final bool? myVote;
  final int approvals, rejections;

  factory ReviewItem.fromJson(Map<String, dynamic> json) => ReviewItem(
    kind: json['kind'] as String,
    id: json['id'] as String,
    title: json['title'] as String,
    data: json['data'] as Map<String, dynamic>,
    mine: json['mine'] == true,
    myVote: json['my_vote'] as bool?,
    approvals: json['approvals'] as int,
    rejections: json['rejections'] as int,
  );

  bool get isPlace => kind == 'place';
}

/// Что стало с новым местом после проверки нейросетью.
enum Checked { published, flagged, pending }

class ReviewQueue {
  const ReviewQueue(this.needed, this.items, {this.against = 3});

  /// Сколько «да» подтверждают и больше скольких «нет» скрывают место.
  final int needed, against;
  final List<ReviewItem> items;
}

class BackendError implements Exception {
  const BackendError(this.code);
  final String code;

  /// Понятное объяснение для человека.
  String get message => switch (code) {
    'offline' => S.serverOff,
    'own_item' => S.ownItem,
    'already_voted' => S.alreadyVoted,
    'closed' => S.voteClosed,
    'too_many' => S.tooMany,
    'bad_time' => S.badTime,
    'not_yours' => S.notYours,
    'photo' => S.photoFailed,
    'login' => S.needLogin,
    'not_admin' => S.notAdmin,
    'bad_login' => S.badLogin,
    'user_exists' => S.userExists,
    'weak_password' => S.weakPassword,
    'confirm_email' => S.confirmEmail,
    'slow_down' => S.slowDown,
    'bad_invite' => S.badInvite,
    'event_over' => S.eventOver,
    'not_found' => S.noAccess,
    'not_ready' => S.notReady,
    'email_exists' => S.emailExists,
    'bad_email' => S.badEmail,
    'bad_code' => S.badCode,
    'captcha' => S.captchaFailed,
    'mail_failed' => S.mailFailed,
    'same_password' => S.samePassword,
    'blocked' => S.youAreBlocked,
    'already_reported' => S.alreadyReported,
    'is_admin' => S.cannotBlockAdmin,
    'last_admin' => S.lastAdmin,
    'not_allowed' => S.notAllowed,
    'own_role' => S.ownRole,
    'last_owner' => S.lastOwner,
    'blocked_user' => S.blockedUser,
    'is_owner' => S.isOwner,
    'owner_only' => S.ownerOnly,
    'short_text' => S.shortText,
    _ => S.sendFailed,
  };

  @override
  String toString() => 'BackendError($code)';
}

String errorMessage(Object error) =>
    error is BackendError ? error.message : S.sendFailed;

/// Supabase по REST. Права и голосование проверяет сервер (supabase/schema.sql).
class SubmissionService {
  SubmissionService({
    this.url = AppConfig.supabaseUrl,
    this.key = AppConfig.supabaseAnonKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  static SubmissionService instance = SubmissionService();

  final String url, key;
  final http.Client _client;
  Future<String>? _signingIn;

  static const _draftKey = 'draft';
  static const _sessionKey = 'account';

  /// Служебный домен без почты: человек видит только логин.
  static const loginDomain = 'users.stz-dev.github.io';
  static final usernameRule = RegExp(r'^[a-z0-9_]{3,20}$');
  static const _timeout = Duration(seconds: 12);

  bool get connected => url.isNotEmpty && key.isNotEmpty;

  Future<dynamic> _call(
    String method,
    String path, {
    Object? body,
    String? token,
    bool minimal = false,
    bool returning = false,
    Duration timeout = _timeout,
  }) async {
    if (!connected) throw const BackendError('offline');
    final request = http.Request(method, Uri.parse('$url$path'))
      ..headers.addAll({
        'apikey': key,
        'Content-Type': 'application/json',
        if (minimal) 'Prefer': 'return=minimal',
        if (returning) 'Prefer': 'return=representation',
        // Новые публичные ключи (sb_publishable_…) не являются JWT.
        if (token != null)
          'Authorization': 'Bearer $token'
        else if (key.startsWith('eyJ'))
          'Authorization': 'Bearer $key',
      });
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(timeout),
    );
    final text = utf8.decode(response.bodyBytes);
    final data = text.isEmpty ? null : jsonDecode(text);
    if (response.statusCode >= 300) {
      final map = data is Map ? data : const {};
      // PGRST202/204 и 42703: функции или столбца ещё нет.
      if (const {'PGRST202', 'PGRST204', '42703'}.contains(map['code'])) {
        throw const BackendError('not_ready');
      }
      throw BackendError(
        '${map['message'] ?? map['error_code'] ?? map['msg'] ?? response.statusCode}',
      );
    }
    return data;
  }

  Future<Map<String, dynamic>?> _session() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_sessionKey);
    return saved == null ? null : jsonDecode(saved) as Map<String, dynamic>;
  }

  Future<String> _remember(Map<String, dynamic> data) async {
    final user = data['user'] as Map<String, dynamic>;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionKey,
      jsonEncode({
        'access_token': data['access_token'],
        'refresh_token': data['refresh_token'],
        'expires_at': data['expires_at'] ?? now + (data['expires_in'] as num),
        'user_id': user['id'],
        'email': user['email'],
        'username':
            (user['user_metadata'] as Map?)?['username'] ??
            '${user['email']}'.split('@').first,
      }),
    );
    return data['access_token'] as String;
  }

  Future<String?> currentUser() async =>
      (await _session())?['username'] as String?;

  Future<String?> myId() async => (await _session())?['user_id'] as String?;

  Future<void> signOut() async =>
      (await SharedPreferences.getInstance()).remove(_sessionKey);

  static String _authCode(String code) => switch (code) {
    'invalid_credentials' || 'Invalid login credentials' => 'bad_login',
    'user_already_exists' || 'User already registered' => 'user_exists',
    'email_exists' => 'email_exists',
    'email_address_invalid' || 'validation_failed' => 'bad_email',
    'same_password' => 'same_password',
    'over_request_rate_limit' || 'over_email_send_rate_limit' => 'slow_down',
    'email_not_confirmed' || 'Email not confirmed' => 'confirm_email',
    'otp_expired' ||
    'otp_disabled' ||
    'Token has expired or is invalid' => 'bad_code',
    'email_address_not_authorized' || 'unexpected_failure' => 'mail_failed',
    _ when code.contains('captcha') => 'captcha',
    _ when code.contains('sending') => 'mail_failed',
    _ when code.contains('assword') => 'weak_password',
    _ => code,
  };

  /// Пароль уходит только в Supabase и нигде не сохраняется.
  Future<Map<String, dynamic>> _authCall(
    String path,
    Map<String, dynamic> body, {
    String captcha = '',
    String method = 'POST',
    String? token,
  }) async {
    try {
      final data = await _call(
        method,
        path,
        body: {
          ...body,
          if (captcha.isNotEmpty)
            'gotrue_meta_security': {'captcha_token': captcha},
        },
        token: token,
        timeout: const Duration(seconds: 30),
      );
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    } on BackendError catch (e) {
      throw BackendError(_authCode(e.code));
    }
  }

  /// Запоминает вход и уточняет логин: занятый получает номер на сервере.
  Future<void> _enter(Map<String, dynamic> data) async {
    if (data['access_token'] == null) {
      throw const BackendError('confirm_email');
    }
    final token = await _remember(data);
    try {
      final mine = await _call(
        'POST',
        '/rest/v1/rpc/my_profile',
        body: <String, dynamic>{},
        token: token,
      );
      if (mine case {'username': final String name}) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _sessionKey,
          jsonEncode({...(await _session())!, 'username': name}),
        );
      }
    } catch (_) {
      // До обновления базы профилей нет.
    }
  }

  /// Старый аккаунт входит по логину, новый — по почте.
  static String toEmail(String login) =>
      login.contains('@') ? login : '$login@$loginDomain';

  Future<void> signIn(
    String login,
    String password, {
    String captcha = '',
  }) async => _enter(
    await _authCall('/auth/v1/token?grant_type=password', {
      'email': toEmail(login),
      'password': password,
    }, captcha: captcha),
  );

  /// Действующий пропуск вошедшего человека.
  Future<String> _refresh() async {
    final session = await _session();
    if (session == null) throw const BackendError('login');
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if ((session['expires_at'] as num) - 60 > now) {
      return session['access_token'] as String;
    }
    try {
      return await _remember(
        await _call(
          'POST',
          '/auth/v1/token?grant_type=refresh_token',
          body: {'refresh_token': session['refresh_token']},
        ) as Map<String, dynamic>,
      );
    } on BackendError {
      await signOut();
      throw const BackendError('login');
    }
  }

  Future<String> _token() =>
      _signingIn ??= _refresh().whenComplete(() => _signingIn = null);

  /// Пропуск, если человек вошёл: так он видит и закрытые события.
  Future<String?> _maybeToken() async {
    if (await currentUser() == null) return null;
    try {
      return await _token();
    } catch (_) {
      return null;
    }
  }

  String? photoUrl(String? path) =>
      path == null ? null : '$url/storage/v1/object/public/photos/$path';

  /// Путь файла по его адресу; чужие адреса не подходят.
  String? photoPath(String? address) {
    final prefix = '$url/storage/v1/object/public/photos/';
    return address != null && address.startsWith(prefix)
        ? address.substring(prefix.length)
        : null;
  }

  /// Загружает уже уменьшенную картинку в свою папку.
  Future<String> uploadPhoto(Uint8List bytes) async {
    if (!connected) throw const BackendError('offline');
    final token = await _token();
    final path = '${await myId()}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    final response = await _client
        .post(
          Uri.parse('$url/storage/v1/object/photos/$path'),
          headers: {
            'apikey': key,
            'Authorization': 'Bearer $token',
            'Content-Type': 'image/jpeg',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 40));
    if (response.statusCode >= 300) throw const BackendError('photo');
    return path;
  }

  /// Своя заявка: автор видит её и до публикации.
  Future<Map<String, dynamic>> row(String table, String id) async {
    final token = await _token();
    final rows = await _call(
      'GET',
      '/rest/v1/$table?select=*&id=eq.${Uri.encodeQueryComponent(id)}',
      token: token,
    ) as List;
    if (rows.isEmpty || rows.first['author'] != await myId()) {
      throw const BackendError('not_yours');
    }
    return rows.first as Map<String, dynamic>;
  }

  /// Поля, которые при правке можно стереть.
  static const _clearable = {
    'place_type',
    'telegram',
    'tiktok',
    'whatsapp',
    'website',
    'contact',
  };

  static Map<String, dynamic> _changes(Map<String, dynamic> values) => {
    for (final e in values.entries)
      if (e.value != null && e.value != '')
        e.key: e.value
      else if (_clearable.contains(e.key))
        e.key: null,
  };

  Future<void> _update(String function, String id, Map<String, dynamic> v) =>
      _token().then(
        (token) => _call(
          'POST',
          '/rest/v1/rpc/$function',
          body: {'p_id': id, 'p': _changes(v)},
          token: token,
        ),
      );

  Future<void> updatePlace(String id, Draft draft) =>
      _update('update_place', id, draft.toJson()..remove('replaces'));

  Future<List<Map<String, dynamic>>> _rows(
    String path, {
    bool signed = false,
  }) async => (await _call(
    'GET',
    path,
    token: signed ? await _maybeToken() : null,
  ) as List).cast<Map<String, dynamic>>();

  Future<List<Place>> published() async {
    if (!connected) return const [];
    final rows = await _rows(
      '/rest/v1/places?select=*&status=eq.published'
      '&order=published_at&limit=500',
    );
    return [
      for (final row in rows.where((r) => r['action'] != 'delete'))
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
            typeLabel: kindById(row['place_type'])?.typeName ?? category.ru,
            address: row['address'] as String? ?? '',
            description: row['description'] as String? ?? '',
            lat: (row['lat'] as num?)?.toDouble(),
            lng: (row['lng'] as num?)?.toDouble(),
            phone: row['phone'] as String?,
            instagram: row['instagram'] as String?,
            telegram: row['telegram'] as String?,
            tiktok: row['tiktok'] as String?,
            whatsapp: row['whatsapp'] as String?,
            website: row['website'] as String?,
            status: SourceStatus.user,
            // До обновления базы поля нет: прежние одобренные проверены.
            verified: row['verified'] != false,
            verifiedHow: row['verified_how'] as String?,
            checkedAt: DateTime.tryParse(row['verified_at'] as String? ?? ''),
            photo: photoUrl(row['photo'] as String?),
            rowId: row['id'] as String,
            authorId: row['author'] as String?,
            replaces: row['replaces'] as String?,
            isSmall: true,
            addedAt: DateTime.tryParse(row['published_at'] as String? ?? ''),
          ),
    ];
  }

  /// Карточки, удалённые администратором или голосами жителей.
  Future<Set<String>> hidden() async {
    if (!connected) return const {};
    final rows = await _rows('/rest/v1/hidden_cards?select=card_id&limit=2000');
    return {for (final r in rows) r['card_id'] as String};
  }

  Future<List<CityEvent>> events() async {
    if (!connected) return const [];
    final rows = await _rows(
      '/rest/v1/events?select=*&status=eq.published'
      '&starts_at=gte.${_endedBefore()}&order=starts_at&limit=200',
      signed: true,
    );
    return rows.map(CityEvent.fromJson).toList();
  }

  String _endedBefore() =>
      DateTime.now().toUtc().subtract(CityEvent.lasts).toIso8601String();

  /// Прошедшие события, самые свежие первыми.
  Future<List<CityEvent>> pastEvents() async {
    if (!connected) return const [];
    final rows = await _rows(
      '/rest/v1/events?select=*&status=eq.published'
      '&starts_at=lt.${_endedBefore()}&order=starts_at.desc&limit=30',
      signed: true,
    );
    return rows.map(CityEvent.fromJson).toList();
  }

  Future<List<CityEvent>> newEvents(String since) async {
    final rows = await _rows(
      '/rest/v1/events?select=*&status=eq.published'
      '&published_at=gt.${Uri.encodeQueryComponent(since)}'
      '&order=published_at&limit=20',
      signed: true,
    );
    return rows.map(CityEvent.fromJson).toList();
  }

  /// Новое место сразу проверяет нейросеть на сервере.
  Future<Checked> submit(Draft draft) async {
    if (!connected) throw const BackendError('offline');
    final body = draft.toJson()..removeWhere((_, v) => v == null || v == '');
    final token = await _token();
    Future<dynamic> send() => _call(
      'POST',
      '/rest/v1/places?select=id',
      body: body,
      token: token,
      returning: true,
    );
    dynamic saved;
    try {
      saved = await send();
    } on BackendError catch (e) {
      // База ещё без migration_10: заявка уходит без типа места.
      if (e.code != 'not_ready' || body.remove('place_type') == null) rethrow;
      saved = await send();
    }
    await saveDraft(null);
    if (draft.replaces != null || saved is! List || saved.isEmpty) {
      return Checked.pending;
    }
    return aiCheck('${saved.first['id']}');
  }

  Future<Checked> aiCheck(String id) async {
    try {
      final result = await _call(
        'POST',
        '/rest/v1/rpc/ai_check_place',
        body: {'p_id': id},
        token: await _token(),
        timeout: const Duration(seconds: 15),
      );
      if (result is Map && result['status'] == 'published') {
        return Checked.published;
      }
      return result is Map && result['ai'] == 'rejected'
          ? Checked.flagged
          : Checked.pending;
    } catch (_) {
      // Заявка уже сохранена: без проверки её подтвердят жители.
      return Checked.pending;
    }
  }

  /// Без [id] создаёт ивент, с [id] меняет свой; [asAdmin] — любой.
  /// Возвращает номер события.
  Future<String> saveEvent({
    String? id,
    bool asAdmin = false,
    required String title,
    required DateTime startsAt,
    required String placeName,
    String description = '',
    double? lat,
    double? lng,
    String? photo,
    String contact = '',
    bool closed = false,
  }) async {
    if (!connected) throw const BackendError('offline');
    final values = <String, dynamic>{
      'title': title,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'place_name': placeName,
      if (description.isNotEmpty) 'description': description,
      'lat': ?lat,
      'lng': ?lng,
      'photo': ?photo,
    };
    if (id != null) {
      values['contact'] = contact.isEmpty ? null : contact;
      values['visibility'] = closed ? 'private' : 'public';
      if (asAdmin) {
        await _rpc('admin_save_event', {'p_id': id, 'p': values});
      } else {
        await _update('update_event', id, values);
      }
      return id;
    }
    if (contact.isNotEmpty) values['contact'] = contact;
    if (closed) values['visibility'] = 'private';
    final saved = await _call(
      'POST',
      '/rest/v1/events?select=id',
      body: values,
      token: await _token(),
      returning: true,
    );
    return saved is List && saved.isNotEmpty ? '${saved.first['id']}' : '';
  }

  Future<ReviewQueue> reviewQueue() async {
    if (!connected) throw const BackendError('offline');
    final data = await _call(
      'POST',
      '/rest/v1/rpc/review_queue',
      body: <String, dynamic>{},
      // Смотреть очередь можно и без входа; голосовать — нет.
      token: await currentUser() == null ? null : await _token(),
    ) as Map<String, dynamic>;
    return ReviewQueue(data['approvals_needed'] as int, [
      for (final item in data['items'] as List)
        ReviewItem.fromJson(item as Map<String, dynamic>),
    ], against: data['rejections_needed'] as int? ?? 3);
  }

  /// Возвращает новое состояние заявки: pending, published или rejected.
  Future<String> vote(ReviewItem item, bool approve) async {
    final data = await _call(
      'POST',
      '/rest/v1/rpc/cast_vote',
      body: {'p_kind': item.kind, 'p_item': item.id, 'p_approve': approve},
      token: await _token(),
    ) as Map<String, dynamic>;
    return data['status'] as String;
  }

  Future<({bool enabled, String model})> aiStatus() async {
    final data = await _call(
      'POST',
      '/rest/v1/rpc/gemini_status',
      body: <String, dynamic>{},
    );
    final map = data is Map ? data : const {};
    return (enabled: map['enabled'] == true, model: '${map['model'] ?? ''}');
  }

  Future<bool> aiEnabled() async => (await aiStatus()).enabled;

  Future<List<Map<String, dynamic>>> aiRecommend(
    String query,
    List<Map<String, dynamic>> cards,
    String lang,
  ) async {
    final data = await _call(
      'POST',
      '/rest/v1/rpc/ai_recommend',
      body: {'p_query': query, 'p_cards': cards, 'p_lang': lang},
      timeout: const Duration(seconds: 15),
    );
    final picks = data is Map ? data['picks'] : null;
    return picks is List
        ? picks.whereType<Map<String, dynamic>>().toList()
        : const [];
  }

  // ---------- администратор: права проверяет сервер ----------
  Future<dynamic> _rpc(String function, [Map<String, dynamic>? body]) async =>
      _call(
        'POST',
        '/rest/v1/rpc/$function',
        body: body ?? <String, dynamic>{},
        token: await _token(),
      );

  Future<bool> isAdmin() async {
    if (!connected || await currentUser() == null) return false;
    return await _rpc('is_admin') == true;
  }

  Future<List<Map<String, dynamic>>> adminPlaces() async =>
      (await _rpc('admin_places') as List).cast<Map<String, dynamic>>();

  /// Без [id] создаёт правку карточки, указанной в draft.replaces.
  Future<void> adminSavePlace(String? id, Draft draft) =>
      _rpc('admin_save_place', {'p_id': id, 'p': _changes(draft.toJson())});

  Future<void> adminSetStatus(String id, String status) =>
      _rpc('admin_set_status', {'p_id': id, 'p_status': status});
  Future<void> adminRemoveCard(String card) =>
      _rpc('admin_remove_card', {'p_card': card});
  Future<void> adminRestoreCard(String card) =>
      _rpc('admin_restore_card', {'p_card': card});
  Future<void> adminDeletePlace(String id) =>
      _rpc('admin_delete_place', {'p_id': id});
  Future<void> adminDeleteEvent(String id) =>
      _rpc('admin_delete_event', {'p_id': id});
  Future<void> adminSetSetting(String key, int value) =>
      _rpc('admin_set_setting', {'p_key': key, 'p_value': value});

  /// null оставляет ключ прежним, пустая строка удаляет его.
  Future<void> adminSetGemini(String? key, String model) =>
      _rpc('admin_set_gemini', {'p_key': key, 'p_model': model});

  /// Ивент любого автора.
  Future<CityEvent> event(String id) async {
    final rows = await _rows(
      '/rest/v1/events?select=*&id=eq.${Uri.encodeQueryComponent(id)}',
      signed: true,
    );
    if (rows.isEmpty) throw const BackendError('not_found');
    return CityEvent.fromJson(rows.first);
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
