// Вход по почте, жалобы, блокировка и удаление аккаунта. Права проверяет сервер
// (supabase/migration_7.sql).
part of 'submissions.dart';

final emailRule = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
final codeRule = RegExp(r'^\d{6,10}$');

/// Причины жалобы, понятные серверу.
const reportReasons = ['spam', 'abuse', 'wrong', 'other'];

class Report {
  const Report({
    required this.kind,
    required this.item,
    required this.count,
    required this.reasons,
    required this.notes,
    this.author,
    this.text,
    this.path,
    this.card,
  });
  final String kind, item;
  final int count;
  final List<String> reasons, notes;
  final String? author, text, path, card;

  factory Report.fromJson(Map<String, dynamic> j) => Report(
    kind: j['kind'] as String,
    item: j['item'] as String,
    count: j['count'] as int,
    reasons: (j['reasons'] as List).cast<String>(),
    notes: (j['notes'] as List).cast<String>(),
    author: j['author'] as String?,
    text: j['text'] as String?,
    path: j['path'] as String?,
    card: j['card'] as String?,
  );
}

extension Accounts on SubmissionService {
  /// Настоящая почта вошедшего. У старых аккаунтов по логину её нет.
  Future<String?> currentEmail() async {
    final email = (await _session())?['email'] as String?;
    return email == null || email.endsWith('@${SubmissionService.loginDomain}')
        ? null
        : email;
  }

  /// Возвращает true, если нужно ввести код из письма.
  Future<bool> register(
    String username,
    String email,
    String password, {
    String captcha = '',
  }) async {
    // До обновления базы проверки занятости нет.
    final free = await _call(
      'POST',
      '/rest/v1/rpc/username_free',
      body: {'p_name': username},
    ).catchError((Object _) => true);
    if (free == false) throw const BackendError('user_exists');
    final data = await _authCall('/auth/v1/signup', {
      'email': email,
      'password': password,
      'data': {
        'username': username,
        'terms': DateTime.now().toUtc().toIso8601String(),
      },
    }, captcha: captcha);
    if (data['access_token'] != null) {
      await _enter(data);
      return false;
    }
    if ((data['identities'] as List?)?.isEmpty ?? false) {
      throw const BackendError('email_exists');
    }
    return true;
  }

  /// type: signup, recovery или email_change.
  Future<void> verifyCode(String type, String email, String code) async =>
      _enter(
        await _authCall('/auth/v1/verify', {
          'type': type,
          'email': email,
          'token': code,
        }),
      );

  Future<void> resendSignup(String email, {String captcha = ''}) => _authCall(
    '/auth/v1/resend',
    {'type': 'signup', 'email': email},
    captcha: captcha,
  );

  Future<void> recover(String email, {String captcha = ''}) =>
      _authCall('/auth/v1/recover', {'email': email}, captcha: captcha);

  Future<void> setPassword(String password) async => _authCall(
    '/auth/v1/user',
    {'password': password},
    method: 'PUT',
    token: await _token(),
  );

  /// Привязывает или меняет почту: на новый адрес уходит код.
  Future<void> changeEmail(String email) async => _authCall(
    '/auth/v1/user',
    {'email': email},
    method: 'PUT',
    token: await _token(),
  );

  Future<bool> isBlocked() async =>
      (await _rpc('my_profile') as Map)['blocked'] == true;

  /// Удаляет свои файлы, затем аккаунт. Отменить нельзя.
  Future<void> deleteAccount() async {
    // Проверка прежде файлов: до обновления базы ничего не стираем.
    await _rpc('my_profile');
    final token = await _token();
    final folder = await myId();
    try {
      final files = await _call(
        'POST',
        '/storage/v1/object/list/photos',
        body: {'prefix': folder, 'limit': 1000},
        token: token,
      ) as List;
      if (files.isNotEmpty) {
        await _call(
          'DELETE',
          '/storage/v1/object/photos',
          body: {
            'prefixes': [for (final f in files) '$folder/${f['name']}'],
          },
          token: token,
        );
      }
    } catch (_) {
      // Файлы без аккаунта никому не видны в каталоге: удаление не отменяем.
    }
    await _rpc('delete_my_account');
    await signOut();
  }

  /// kind: card, event, review или photo.
  Future<void> reportItem(
    String kind,
    String item,
    String reason,
    String note,
  ) => _rpc('report_item', {
    'p_kind': kind,
    'p_item': item,
    'p_reason': reason,
    'p_note': note,
  });

  Future<List<Report>> adminReports() async => [
    for (final r in await _rpc('admin_reports') as List)
      Report.fromJson(r as Map<String, dynamic>),
  ];

  /// action: dismiss, delete или block.
  Future<void> adminResolve(String kind, String item, String action) => _rpc(
    'admin_resolve',
    {'p_kind': kind, 'p_item': item, 'p_action': action},
  );

  Future<List<String>> adminBlocked() async =>
      (await _rpc('admin_blocked') as List).cast<String>();

  Future<void> adminBlock(String login, bool blocked) =>
      _rpc('admin_block', {'p_login': login, 'p_blocked': blocked});

  Future<void> saveDevice(String token, String lang, bool news) async => _call(
    'POST',
    '/rest/v1/rpc/save_device',
    body: {'p_token': token, 'p_lang': lang, 'p_news': news},
    token: await _maybeToken(),
  );
}
