// Участие в событиях, приглашения, отзывы и фото мест. Права проверяет сервер
// (supabase/migration_6.sql).
part of 'submissions.dart';

class EventStat {
  const EventStat(this.count, this.going);
  final int count;
  final bool going;
}

/// Код ссылки-приглашения, приглашённые и неизвестные логины.
class EventAccess {
  const EventAccess(this.code, this.logins, [this.unknown = const []]);
  final String code;
  final List<String> logins, unknown;

  factory EventAccess.fromJson(Map<String, dynamic> json) => EventAccess(
    json['code'] as String,
    (json['logins'] as List? ?? const []).cast<String>(),
    (json['unknown'] as List? ?? const []).cast<String>(),
  );

  /// Ссылка открывается на сайте; в приложении её можно вставить в «Событиях».
  String get link => '${AppConfig.siteUrl}events/?invite=$code';
}

class UserReview {
  const UserReview(
    this.id,
    this.login,
    this.stars,
    this.text,
    this.date,
    this.mine,
  );
  final String id, login;
  final int stars;
  final String? text;
  final DateTime date;
  final bool mine;
}

class PlacePhoto {
  const PlacePhoto(this.id, this.path, this.pending, this.mine);
  final String id, path;
  final bool pending, mine;
}

class PlaceExtra {
  const PlaceExtra(this.reviews, this.photos);
  final List<UserReview> reviews;
  final List<PlacePhoto> photos;
}

class PhotoItem {
  const PhotoItem({
    required this.id,
    required this.card,
    required this.path,
    this.mine = false,
    this.myVote,
    this.approvals = 0,
    this.rejections = 0,
    this.flagged = false,
  });
  final String id, card, path;
  final bool mine, flagged;
  final bool? myVote;
  final int approvals, rejections;

  factory PhotoItem.fromJson(Map<String, dynamic> j) => PhotoItem(
    id: j['id'] as String,
    card: j['card'] as String,
    path: j['path'] as String,
    mine: j['mine'] == true,
    myVote: j['my_vote'] as bool?,
    approvals: j['approvals'] as int? ?? 0,
    rejections: j['rejections'] as int? ?? 0,
    flagged: j['flagged'] == true,
  );
}

/// Принимает ссылку целиком или только код.
String? inviteCode(String text) {
  final value = text.trim();
  final fromLink = RegExp(r'invite=([0-9a-f]{32})').firstMatch(value)?[1];
  return fromLink ?? (RegExp(r'^[0-9a-f]{32}$').hasMatch(value) ? value : null);
}

/// «ali, @madina_99» → список логинов.
List<String> parseLogins(String text) => [
  for (final part in text.split(RegExp(r'[\s,;]+')))
    if (part.isNotEmpty) part,
];

extension Community on SubmissionService {
  /// Функция, доступная и гостю: вошедший дополнительно видит своё.
  Future<dynamic> _open(String function, Map<String, dynamic> body) async =>
      _call(
        'POST',
        '/rest/v1/rpc/$function',
        body: body,
        token: await _maybeToken(),
      );

  Future<Map<String, EventStat>> eventStats(List<String> ids) async {
    if (!connected || ids.isEmpty) return const {};
    final rows = await _open('event_stats', {'p_ids': ids}) as List;
    return {
      for (final r in rows)
        r['id'] as String: EventStat(r['count'] as int, r['going'] == true),
    };
  }

  Future<EventStat> joinEvent(String id, bool going) async {
    final data =
        await _rpc('join_event', {'p_id': id, 'p_going': going}) as Map;
    return EventStat(data['count'] as int, data['going'] == true);
  }

  Future<EventAccess> eventAccess(String id) async => EventAccess.fromJson(
    await _rpc('event_access', {'p_id': id}) as Map<String, dynamic>,
  );

  Future<EventAccess> setInvites(String id, List<String> logins) async =>
      EventAccess.fromJson(
        await _rpc('set_event_invites', {'p_id': id, 'p_logins': logins})
            as Map<String, dynamic>,
      );

  Future<String> joinByCode(String code) async =>
      await _rpc('join_by_code', {'p_code': code}) as String;

  Future<PlaceExtra> placeExtra(String card) async {
    if (!connected) return const PlaceExtra([], []);
    final data = await _open('place_extra', {'p_card': card}) as Map;
    return PlaceExtra(
      [
        for (final r in data['reviews'] as List)
          UserReview(
            r['id'] as String,
            r['login'] as String,
            r['stars'] as int,
            r['text'] as String?,
            DateTime.parse(r['date'] as String),
            r['mine'] == true,
          ),
      ],
      [
        for (final f in data['photos'] as List)
          PlacePhoto(
            f['id'] as String,
            f['path'] as String,
            f['status'] == 'pending',
            f['mine'] == true,
          ),
      ],
    );
  }

  /// Средняя оценка и число отзывов по карточкам.
  Future<Map<String, (double, int)>> ratings() async {
    if (!connected) return const {};
    final data = await _call(
      'POST',
      '/rest/v1/rpc/ratings',
      body: <String, dynamic>{},
    ) as Map;
    return {
      for (final e in data.entries)
        e.key as String: (
          double.parse('${(e.value as List)[0]}'),
          (e.value as List)[1] as int,
        ),
    };
  }

  Future<void> saveReview(String card, int stars, String text) =>
      _rpc('save_review', {'p_card': card, 'p_stars': stars, 'p_text': text});

  Future<void> deleteReview(String id) => _rpc('delete_review', {'p_id': id});

  /// Возвращает pending или published.
  Future<String> addPlacePhoto(String card, Uint8List bytes) async =>
      await _rpc('add_place_photo', {
        'p_card': card,
        'p_path': await uploadPhoto(bytes),
      }) as String;

  Future<void> deletePlacePhoto(String id) =>
      _rpc('delete_place_photo', {'p_id': id});

  Future<({int needed, int waiting, List<PhotoItem> items})>
  photoQueue() async {
    if (!connected) return (needed: 3, waiting: 0, items: <PhotoItem>[]);
    final data = await _open('photo_queue', {}) as Map;
    return (
      needed: data['approvals_needed'] as int,
      waiting: data['waiting'] as int? ?? 0,
      items: [
        for (final i in data['items'] as List)
          PhotoItem.fromJson(i as Map<String, dynamic>),
      ],
    );
  }

  /// pending, published или hidden.
  Future<String> votePhoto(String id, bool approve) async =>
      (await _rpc('vote_photo', {'p_id': id, 'p_approve': approve})
              as Map)['status']
          as String;

  Future<List<PhotoItem>> adminPhotos() async => [
    for (final i in await _rpc('admin_photos') as List)
      PhotoItem.fromJson(i as Map<String, dynamic>),
  ];

  Future<void> adminSetPhoto(String id, bool publish) => _rpc(
    'admin_set_photo',
    {'p_id': id, 'p_status': publish ? 'published' : 'rejected'},
  );
}
