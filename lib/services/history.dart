// История мест, ленты для главной и свои заявки. Права проверяет сервер
// (supabase/migration_8.sql).
part of 'submissions.dart';

class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.card,
    required this.text,
    required this.date,
    this.path,
    this.login,
    this.verified = false,
    this.hidden = false,
    this.mine = false,
    this.myVote,
    this.approvals = 0,
    this.rejections = 0,
  });
  final String id, card, text;
  final DateTime date;
  final String? path, login;
  final bool verified, hidden, mine;
  final bool? myVote;
  final int approvals, rejections;

  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
    id: j['id'] as String,
    card: j['card'] as String,
    text: j['text'] as String,
    date: DateTime.parse(j['date'] as String),
    path: j['path'] as String?,
    login: j['login'] as String?,
    verified: j['verified'] == true,
    hidden: j['hidden'] == true,
    mine: j['mine'] == true,
    myVote: j['my_vote'] as bool?,
    approvals: j['approvals'] as int? ?? 0,
    rejections: j['rejections'] as int? ?? 0,
  );
}

class HistoryList {
  const HistoryList([this.needed = 3, this.against = 3, this.items = const []]);
  final int needed, against;
  final List<HistoryItem> items;

  factory HistoryList.fromJson(Map<String, dynamic> j) => HistoryList(
    j['approvals_needed'] as int? ?? 3,
    j['rejections_needed'] as int? ?? 3,
    HistoryList.parse(j['items']),
  );

  static List<HistoryItem> parse(Object? list) => [
    for (final i in list as List? ?? const [])
      HistoryItem.fromJson(i as Map<String, dynamic>),
  ];
}

/// Свежее фото места для ленты.
typedef FreshPhoto = ({String card, String path, DateTime date});

extension Stories on SubmissionService {
  Future<HistoryList> historyList(String card) async {
    if (!connected) return const HistoryList();
    final data = await _open('history_list', {'p_card': card});
    return HistoryList.fromJson(data as Map<String, dynamic>);
  }

  Future<HistoryList> historyQueue() async {
    if (!connected) return const HistoryList();
    final data = await _open('history_queue', {});
    return HistoryList.fromJson(data as Map<String, dynamic>);
  }

  Future<List<HistoryItem>> historyFeed() async =>
      connected ? HistoryList.parse(await _open('history_feed', {})) : const [];

  Future<List<FreshPhoto>> photoFeed() async {
    if (!connected) return const [];
    return [
      for (final p in await _open('photo_feed', {}) as List)
        (
          card: (p as Map)['card'] as String,
          path: p['path'] as String,
          date: DateTime.parse(p['date'] as String),
        ),
    ];
  }

  /// Какие карточки с фото жителей и со свежей историей: для фильтров.
  Future<({Set<String> photos, Set<String> news})> cardMarks() async {
    if (!connected) return (photos: <String>{}, news: <String>{});
    final data = await _open('card_marks', {}) as Map;
    return (
      photos: (data['photos'] as List).cast<String>().toSet(),
      news: (data['news'] as List).cast<String>().toSet(),
    );
  }

  /// Возвращает true, если нейросеть отправила запись модератору.
  Future<bool> addHistory(String card, String text, [Uint8List? photo]) async {
    final id = await _rpc('add_history', {
      'p_card': card,
      'p_text': text,
      'p_path': photo == null ? null : await uploadPhoto(photo),
    });
    try {
      return (await _rpc('ai_check_history', {'p_id': id}) as Map)['hidden'] ==
          true;
    } catch (_) {
      // Запись уже сохранена: без проверки её подтвердят жители.
      return false;
    }
  }

  Future<void> deleteHistory(String id) => _rpc('delete_history', {'p_id': id});

  /// pending, published или hidden.
  Future<String> voteHistory(String id, bool approve) async =>
      (await _rpc('vote_history', {'p_id': id, 'p_approve': approve})
              as Map)['status']
          as String;

  Future<List<HistoryItem>> adminHistory() async =>
      HistoryList.parse(await _rpc('admin_history'));

  Future<void> adminSetHistory(String id, bool ok) =>
      _rpc('admin_set_history', {'p_id': id, 'p_ok': ok});

  /// Сборки с меньшим номером обязаны обновиться.
  Future<int> minBuild() async =>
      (await _open('app_config', {}) as Map)['min_build'] as int? ?? 1;

  /// Свои заявки на места или свои события, свежие первыми.
  Future<List<Map<String, dynamic>>> myItems(String table) async {
    if (!connected || await currentUser() == null) return const [];
    final token = await _token();
    return (await _call(
      'GET',
      '/rest/v1/$table?select=*&author=eq.${await myId()}'
          '&order=created_at.desc&limit=50',
      token: token,
    ) as List).cast<Map<String, dynamic>>();
  }

  /// Сколько заявок, фото и историй ждут проверки этим человеком.
  Future<int> waitingCount() async {
    if (!connected) return 0;
    final signedIn = await currentUser() != null;
    Future<int> safe(Future<int> Function() work) async {
      try {
        return await work();
      } catch (_) {
        return 0;
      }
    }

    final counts = await Future.wait([
      safe(() async {
        final q = await reviewQueue();
        return q.items.where((i) => !i.mine && i.myVote == null).length;
      }),
      safe(() async {
        final q = await photoQueue();
        // Гостю сами снимки не отдаются, только их число.
        return signedIn
            ? q.items.where((i) => !i.mine && i.myVote == null).length
            : q.waiting;
      }),
      safe(() async {
        final q = await historyQueue();
        return q.items.where((i) => !i.mine && i.myVote == null).length;
      }),
    ]);
    return counts.fold<int>(0, (a, b) => a + b);
  }
}
