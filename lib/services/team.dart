// Роли команды, права, журнал, статистика и проверка карточек.
// Все права проверяет сервер (supabase/migration_11.sql); интерфейс только
// прячет то, что роли всё равно не разрешено.
part of 'submissions.dart';

enum StaffRole { owner, admin, moderator, user }

/// Роль человека и его отдельные права.
class StaffAccess {
  const StaffAccess(this.role, this.permissions);
  static const none = StaffAccess(null, {});
  final StaffRole? role;
  final Set<String> permissions;
  bool can(String permission) => permissions.contains(permission);
  bool any(List<String> list) => list.any(permissions.contains);
}

class TeamMember {
  const TeamMember({
    required this.login,
    required this.role,
    required this.blocked,
    required this.me,
    this.joined,
    this.lastSeen,
    this.addedBy,
  });
  final String login;
  final StaffRole role;
  final bool blocked, me;
  final DateTime? joined, lastSeen;
  final String? addedBy;
}

class AuditEntry {
  const AuditEntry(this.raw);
  final Map<String, dynamic> raw;
  int get id => raw['id'] as int;
  DateTime get at => DateTime.parse(raw['at'] as String);
  String? get actor => raw['actor_login'] as String?;
  String? get actorRole => raw['actor_role'] as String?;
  String get action => raw['action'] as String;
  String? get targetName => raw['target_name'] as String?;
  String? get targetKind => raw['target_kind'] as String?;
  String? get targetId => raw['target_id'] as String?;
  Map<String, dynamic>? get details => raw['details'] as Map<String, dynamic>?;
}

class StaffNote {
  const StaffNote(this.login, this.role, this.body, this.at);
  final String? login, role;
  final String body;
  final DateTime at;
}

StaffRole _role(Object? value) =>
    StaffRole.values.asNameMap()[value] ?? StaffRole.user;

const _oldAdminPermissions = {
  'content.review',
  'content.edit',
  'content.delete',
  'reports.handle',
  'users.block',
  'settings.app',
  'settings.ai',
};

extension Team on SubmissionService {
  /// Роль и права. До обновления 11 на сервере администратор равен владельцу.
  Future<StaffAccess> myAccess() async {
    if (!connected || await currentUser() == null) return StaffAccess.none;
    try {
      final data = await _rpc('my_access') as Map;
      final role = data['role'];
      return StaffAccess(role == null ? null : _role(role), {
        for (final p in data['permissions'] as List? ?? const []) p as String,
      });
    } on BackendError catch (e) {
      if (e.code != 'not_ready') rethrow;
      return await isAdmin()
          ? const StaffAccess(StaffRole.owner, _oldAdminPermissions)
          : StaffAccess.none;
    }
  }

  Future<List<TeamMember>> teamList(String search) async => [
    for (final m in await _rpc('team_list', {'p_search': search}) as List)
      TeamMember(
        login: m['login'] as String,
        role: _role(m['role']),
        blocked: m['blocked'] == true,
        me: m['me'] == true,
        joined: DateTime.tryParse(m['joined'] as String? ?? ''),
        lastSeen: DateTime.tryParse(m['last_seen'] as String? ?? ''),
        addedBy: m['added_by'] as String?,
      ),
  ];

  Future<void> setRole(String login, StaffRole role) =>
      _rpc('team_set_role', {'p_login': login, 'p_role': role.name});

  /// Права ролей: код права → (только владелец, у администратора, у модератора).
  Future<List<(String, bool, bool, bool)>> roleMatrix() async {
    final data = await _rpc('role_matrix') as Map;
    final admin = {...data['admin'] as List};
    final moderator = {...data['moderator'] as List};
    return [
      for (final p in data['permissions'] as List)
        (
          p['code'] as String,
          p['owner_only'] == true,
          admin.contains(p['code']),
          moderator.contains(p['code']),
        ),
    ];
  }

  Future<void> setRolePermission(String role, String permission, bool on) =>
      _rpc('set_role_permission', {
        'p_role': role,
        'p_perm': permission,
        'p_on': on,
      });

  Future<List<AuditEntry>> audit({int? before}) async => [
    for (final a in await _rpc('admin_audit', {
      'p_before': before,
      'p_limit': 50,
    }) as List)
      AuditEntry(a as Map<String, dynamic>),
  ];

  Future<Map<String, int>> stats() async => {
    for (final e in (await _rpc('admin_stats') as Map).entries)
      e.key as String: (e.value as num).toInt(),
  };

  Future<List<StaffNote>> staffNotes(String kind, String item) async => [
    for (final n
        in await _rpc('staff_notes', {'p_kind': kind, 'p_item': item}) as List)
      StaffNote(
        n['login'] as String?,
        n['role'] as String?,
        n['body'] as String,
        DateTime.parse(n['at'] as String),
      ),
  ];

  Future<void> addStaffNote(String kind, String item, String body) =>
      _rpc('add_staff_note', {'p_kind': kind, 'p_item': item, 'p_body': body});

  Future<void> checkCard(String card, bool ok) =>
      _rpc('admin_check_card', {'p_card': card, 'p_ok': ok});

  /// Когда команда проверила карточки. До обновления базы пусто.
  Future<Map<String, DateTime>> cardChecks() async {
    if (!connected) return const {};
    try {
      final data = await _call(
        'POST',
        '/rest/v1/rpc/card_checks',
        body: <String, dynamic>{},
      );
      return {
        for (final e in (data as Map).entries)
          e.key as String: ?DateTime.tryParse('${e.value}'),
      };
    } on BackendError {
      return const {};
    }
  }
}
