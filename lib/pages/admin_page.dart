import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/lang.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/submissions.dart';
import '../services/update.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

enum _Tab {
  overview,
  cards,
  requests,
  events,
  photos,
  stories,
  reports,
  team,
  rights,
  journal,
  settings,
}

/// Какие права открывают вкладку.
const _tabNeeds = {
  _Tab.overview: ['stats.read'],
  _Tab.cards: ['content.edit', 'content.delete', 'content.review'],
  _Tab.requests: ['content.review'],
  _Tab.events: ['content.edit', 'content.delete'],
  _Tab.photos: ['content.review'],
  _Tab.stories: ['content.review'],
  _Tab.reports: ['reports.handle', 'users.block'],
  _Tab.team: ['team.admins', 'team.moderators'],
  _Tab.rights: ['team.permissions'],
  _Tab.journal: ['audit.read'],
  _Tab.settings: ['settings.app', 'settings.ai'],
};

class _Data {
  const _Data(this.places, this.hidden, this.requests, this.events, this.ai);
  final List<Place> places;
  final Set<String> hidden;
  final List<Map<String, dynamic>> requests;
  final List<CityEvent> events;
  final ({bool enabled, String model}) ai;
}

/// Управление без голосования. Права проверяет сервер при каждом действии.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key, required this.repository});
  final PlaceRepository repository;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _service = SubmissionService.instance;
  final _approve = TextEditingController(text: '3');
  final _reject = TextEditingController(text: '3');
  final _key = TextEditingController();
  final _model = TextEditingController();
  final _build = TextEditingController();

  /// 0 — база ещё не обновлена, настройки версии нет.
  int _minBuild = 0;
  int? _latest;
  _Tab _tab = _Tab.cards;
  _Data? _data;
  StaffAccess _access = StaffAccess.none;
  final _teamSearch = TextEditingController();
  List<TeamMember>? _team;
  List<(String, bool, bool, bool)>? _matrix;
  List<AuditEntry>? _audit;
  bool _auditMore = false;
  Map<String, int>? _stats;
  String? _tabProblem;
  String _cardFilter = 'all';
  List<PhotoItem> _photos = const [];
  List<HistoryItem> _stories = const [];
  List<Report> _reports = const [];
  List<String> _blocked = const [];
  final _offender = TextEditingController();
  String? _problem;
  String _find = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _approve.dispose();
    _reject.dispose();
    _key.dispose();
    _model.dispose();
    _build.dispose();
    _offender.dispose();
    _teamSearch.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final access = await _service.myAccess();
      if (access.role == null) {
        if (mounted) setState(() => _problem = S.noPanelAccess);
        return;
      }
      final can = access.can;
      final (places, hidden) = await widget.repository.loadAll();
      // Разделы появляются после обновления базы и только при нужном праве.
      final photos = can('content.review')
          ? await _service.adminPhotos().catchError((Object _) => <PhotoItem>[])
          : <PhotoItem>[];
      final stories = can('content.review')
          ? await _service.adminHistory().catchError(
              (Object _) => <HistoryItem>[],
            )
          : <HistoryItem>[];
      final minimum = can('settings.app')
          ? await _service.minBuild().catchError((Object _) => 0)
          : 0;
      final latest = await Updates.instance
          .latestBuild()
          .then<int?>((n) => n)
          .catchError((Object _) => null);
      var reports = <Report>[];
      var blocked = <String>[];
      try {
        if (can('reports.handle')) reports = await _service.adminReports();
        if (can('users.block')) blocked = await _service.adminBlocked();
      } catch (_) {
        // Жалобы появляются после обновления базы.
      }
      final data = _Data(
        places,
        hidden,
        can('content.review') ? await _service.adminPlaces() : const [],
        await _service.events(),
        can('settings.ai')
            ? await _service.aiStatus()
            : (enabled: false, model: ''),
      );
      if (!mounted) return;
      setState(() {
        _access = access;
        if (!_visible(_tab)) _tab = _Tab.values.firstWhere(_visible);
        _data = data;
        _photos = photos;
        _stories = stories;
        _minBuild = minimum;
        _latest = latest;
        _build.text = '$minimum';
        _reports = reports;
        _blocked = blocked;
        _problem = null;
        _model.text = data.ai.model;
      });
    } catch (e) {
      if (mounted) setState(() => _problem = errorMessage(e));
    }
  }

  /// Действие администратора: сообщение и обновление списка.
  Future<void> _act(Future<void> Function() work, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
      if (mounted) showMessage(context, done);
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _visible(_Tab tab) => _access.any(_tabNeeds[tab]!);
  bool _can(String permission) => _access.can(permission);

  /// Вкладки, которые грузятся только при открытии.
  Future<void> _openTab(_Tab tab) async {
    setState(() {
      _tab = tab;
      _tabProblem = null;
    });
    try {
      switch (tab) {
        case _Tab.overview:
          final stats = await _service.stats();
          if (mounted) setState(() => _stats = stats);
        case _Tab.team:
          final team = await _service.teamList(_teamSearch.text.trim());
          if (mounted) setState(() => _team = team);
        case _Tab.rights:
          final matrix = await _service.roleMatrix();
          if (mounted) setState(() => _matrix = matrix);
        case _Tab.journal:
          final audit = await _service.audit();
          if (mounted) {
            setState(() {
              _audit = audit;
              _auditMore = audit.length >= 50;
            });
          }
        default:
      }
    } catch (e) {
      if (mounted) setState(() => _tabProblem = errorMessage(e));
    }
  }

  /// Действие команды на вкладке, которая грузится отдельно.
  Future<void> _actHere(Future<void> Function() work, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) await _openTab(_tab);
  }

  Future<bool> _confirm(String question) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          content: Text(question),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(S.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(S.yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _open(String route) async {
    await Navigator.of(context).pushNamed(route);
    if (mounted) await _load();
  }

  Widget _row(String title, String subtitle, List<Widget> actions) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Raised(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.texts.titleMedium),
              if (subtitle.isNotEmpty) Text(subtitle, style: context.caption),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _button(String label, VoidCallback onTap) =>
      OutlinedButton(onPressed: _busy ? null : onTap, child: Text(label));

  List<Widget> _cards(_Data data) {
    final needle = normalize(_find.trim());
    final found = [
      for (final p in data.places)
        if ((needle.isEmpty ||
                normalize('${p.name} ${p.address}').contains(needle)) &&
            switch (_cardFilter) {
              'checked' => p.teamCheckedAt != null,
              'unchecked' => p.teamCheckedAt == null,
              'unverified' => !p.verified,
              _ => true,
            })
          p,
    ];
    final visible = found.where((p) => !data.hidden.contains(p.id)).toList();
    final gone = data.places.where((p) => data.hidden.contains(p.id)).toList();
    return [
      TextField(
        onChanged: (v) => setState(() => _find = v),
        decoration: InputDecoration(
          labelText: S.findCard,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (value, label) in [
            ('all', S.allCards),
            ('unchecked', S.notCheckedByTeam),
            ('checked', S.checkedByTeam),
            ('unverified', S.notVerified),
          ])
            AppChip(
              label: label,
              active: _cardFilter == value,
              onTap: () => setState(() => _cardFilter = value),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(S.checkNote, style: context.caption),
      const SizedBox(height: 8),
      if (_can('content.edit')) _button('+ ${S.addPlace}', () => _open('/add')),
      const SizedBox(height: 8),
      Text(S.found(visible.length), style: context.caption),
      const SizedBox(height: 8),
      for (final p in visible.take(40))
        _row(
          p.name,
          [
            p.category.label,
            localAddress(p.address),
            if (p.teamCheckedAt case final at?)
              S.checkedByTeamOn(formatDate(at)),
          ].where((s) => s.isNotEmpty).join(' · '),
          [
            _button(S.open, () => _open('/place/${p.id}')),
            if (_can('content.review'))
              p.teamCheckedAt != null
                  ? _button(
                      S.uncheck,
                      () => _act(
                        () => _service.checkCard(p.id, false),
                        S.uncheckDone,
                      ),
                    )
                  : _button(S.markChecked, () async {
                      if (await _confirm(S.checkQuestion(p.name))) {
                        await _act(
                          () => _service.checkCard(p.id, true),
                          S.checkDone,
                        );
                      }
                    }),
            if (_can('content.edit'))
              _button(
                S.edit,
                () => _open('/add?admin=${Uri.encodeQueryComponent(p.id)}'),
              ),
            if (_can('content.delete'))
              _button(S.delete, () async {
                if (await _confirm(S.confirmRemove(p.name))) {
                  await _act(
                    () => _service.adminRemoveCard(p.id),
                    S.cardRemoved,
                  );
                }
              }),
          ],
        ),
      if (_can('content.delete')) ...[
        Text(S.removedCards, style: context.h3),
        const SizedBox(height: 8),
        if (gone.isEmpty) Text(S.empty, style: context.caption),
        for (final p in gone)
          _row(p.name, p.category.label, [
            _button(
              S.restore,
              () => _act(() => _service.adminRestoreCard(p.id), S.cardRestored),
            ),
          ]),
      ],
    ];
  }

  List<Widget> _requests(_Data data) => [
    if (data.requests.isEmpty) Text(S.noRequests, style: context.body),
    // Ждущие модератора показываются первыми.
    for (final r in [
      ...data.requests.where((r) => r['flagged'] == true),
      ...data.requests.where((r) => r['flagged'] != true),
    ])
      _row(
        '${r['name']}',
        [
          r['action'] == 'delete'
              ? S.kindDelete
              : r['replaces'] != null
              ? S.kindEdit
              : S.kindNew,
          r['flagged'] == true
              ? S.waitingModerator
              : r['status'] == 'published' && r['verified'] == false
              ? S.notVerified
              : S.requestStatus('${r['status']}'),
          if (r['flagged'] == true)
            r['ai_status'] == 'rejected'
                ? '${S.aiSays}: ${r['ai_note'] ?? ''}'
                : S.peopleSayWrong,
          if (r['address'] case final String a when a.isNotEmpty) a,
        ].join(' · '),
        [
          if (r['status'] != 'published' || r['verified'] == false)
            _button(
              r['status'] == 'published' ? S.confirmPlace : S.publish,
              () => _act(
                () => _service.adminSetStatus('${r['id']}', 'published'),
                S.votePublished,
              ),
            ),
          if (r['status'] != 'rejected')
            _button(
              S.decline,
              () => _act(
                () => _service.adminSetStatus('${r['id']}', 'rejected'),
                S.voteRejected,
              ),
            ),
          _button(S.staffNotes, () => _notes('request', '${r['id']}')),
          if (_can('content.delete'))
            _button(S.delete, () async {
              if (await _confirm(S.confirmForever('${r['name']}'))) {
                await _act(
                  () => _service.adminDeletePlace('${r['id']}'),
                  S.deleted,
                );
              }
            }),
        ],
      ),
  ];

  List<Widget> _events(_Data data) => [
    if (data.events.isEmpty) Text(S.noUpcoming, style: context.body),
    for (final e in data.events)
      _row(e.title, '${e.when} · ${e.placeName}', [
        if (_can('content.edit'))
          _button(S.edit, () => _open('/events/add?admin=${e.id}')),
        if (_can('content.delete'))
          _button(S.delete, () async {
            if (await _confirm(S.confirmForever(e.title))) {
              await _act(() => _service.adminDeleteEvent(e.id), S.deleted);
            }
          }),
      ]),
  ];

  List<Widget> _pictures(_Data data) {
    final names = {for (final p in data.places) p.id: p.name};
    return [
      if (_photos.isEmpty) Text(S.noNewPhotos, style: context.body),
      for (final f in _photos) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.s),
          child: Image.network(
            _service.photoUrl(f.path)!,
            height: 200,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
        ),
        const SizedBox(height: 8),
        _row(
          names[f.card] ?? f.card,
          [
            if (f.flagged) S.waitingModerator,
            S.votes(
              f.approvals,
              int.tryParse(_approve.text) ?? 3,
              f.rejections,
            ),
          ].join(' · '),
          [
            _button(
              S.publish,
              () => _act(
                () => _service.adminSetPhoto(f.id, true),
                S.votePublished,
              ),
            ),
            _button(
              S.decline,
              () => _act(
                () => _service.adminSetPhoto(f.id, false),
                S.voteRejected,
              ),
            ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _history(_Data data) {
    final names = {for (final p in data.places) p.id: p.name};
    return [
      if (_stories.isEmpty) Text(S.noStories, style: context.body),
      for (final h in _stories) ...[
        if (h.path != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.s),
            child: Image.network(
              _service.photoUrl(h.path)!,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
          const SizedBox(height: 8),
        ],
        _row(
          names[h.card] ?? h.card,
          [
            formatDate(h.date.toLocal()),
            ?h.login,
            if (h.hidden) S.waitingModerator,
            h.text,
          ].join(' · '),
          [
            if (!h.verified || h.hidden)
              _button(
                S.publish,
                () => _act(
                  () => _service.adminSetHistory(h.id, true),
                  S.votePublished,
                ),
              ),
            _button(S.removeEntry, () async {
              if (await _confirm(S.deleteStory)) {
                await _act(
                  () => _service.adminSetHistory(h.id, false),
                  S.entryRemoved,
                );
              }
            }),
          ],
        ),
      ],
    ];
  }

  List<Widget> _complaints(_Data data) {
    final names = {for (final p in data.places) p.id: p.name};
    Future<void> resolve(Report r, String action, [String? question]) async {
      if (question != null && !await _confirm(question)) return;
      await _act(
        () => _service.adminResolve(r.kind, r.item, action),
        action == 'dismiss' ? S.reportClosed : S.deleted,
      );
    }

    return [
      if (_can('reports.handle') && _reports.isEmpty)
        Text(S.noReports, style: context.body),
      for (final r in _reports) ...[
        if (r.path != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.s),
            child: Image.network(
              _service.photoUrl(r.path)!,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
          const SizedBox(height: 8),
        ],
        _row(
          '${S.reportKind(r.kind)}: ${r.text ?? names[r.card] ?? r.card ?? ''}',
          [
            S.reportsCount(r.count),
            if (r.author != null) S.authorIs(r.author!),
            ...r.reasons.map(S.reason),
            ...r.notes.map((n) => '«$n»'),
          ].join(' · '),
          [
            _button(S.looksFine, () => resolve(r, 'dismiss')),
            if (r.card != null &&
                r.reasons.contains('wrong') &&
                _can('content.edit'))
              _button(
                S.fixInfo,
                () => _open('/add?admin=${Uri.encodeQueryComponent(r.card!)}'),
              ),
            _button(
              S.staffNotes,
              () => _notes('report', '${r.kind}:${r.item}'),
            ),
            _button(S.delete, () => resolve(r, 'delete', S.removeQuestion)),
            if (r.author != null && _can('users.block'))
              _button(
                S.deleteAndBlock,
                () => resolve(r, 'block', S.blockQuestion(r.author!)),
              ),
          ],
        ),
      ],
      if (_can('users.block')) ..._blockedSection(),
    ];
  }

  List<Widget> _blockedSection() => [
    SectionTitle(S.blockedUsers, small: true),
    TextField(
      controller: _offender,
      autocorrect: false,
      maxLength: 30,
      decoration: InputDecoration(labelText: S.offenderLogin, counterText: ''),
    ),
    const SizedBox(height: 8),
    _button(S.block, () async {
      final name = _offender.text.trim();
      if (name.isEmpty || !await _confirm(S.blockQuestion(name))) return;
      await _act(() async {
        await _service.adminBlock(name, true);
        _offender.clear();
      }, S.blockedDone);
    }),
    const SizedBox(height: 12),
    for (final name in _blocked)
      _row(name, '', [
        _button(
          S.unblock,
          () => _act(() => _service.adminBlock(name, false), S.unblocked),
        ),
      ]),
  ];

  List<Widget> _settings(_Data data) {
    Widget number(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
      ),
    );
    return [
      if (_can('settings.app')) ...[
        Text(S.voting, style: context.h3),
        const SizedBox(height: 8),
        number(_approve, S.approvalsNeeded),
        number(_reject, S.rejectionsNeeded),
        Text(S.rejectionsNote, style: context.caption),
        const SizedBox(height: 8),
        _button(S.save, () {
          final yes = int.tryParse(_approve.text) ?? 0;
          final no = int.tryParse(_reject.text) ?? 0;
          if (yes < 1 || yes > 50 || no < 1 || no > 50) {
            showMessage(context, S.numberRange);
            return;
          }
          _act(() async {
            await _service.adminSetSetting('approvals_needed', yes);
            await _service.adminSetSetting('rejections_needed', no);
          }, S.saved);
        }),
        if (_minBuild > 0) ...[
          const SizedBox(height: 24),
          Text(S.appUpdates, style: context.h3),
          if (_latest case final latest?)
            Text(S.latestVersion(versionName(latest)), style: context.caption),
          const SizedBox(height: 8),
          number(_build, S.minBuildLabel),
          Text(S.minBuildNote, style: context.caption),
          const SizedBox(height: 8),
          _button(S.save, () async {
            final value = int.tryParse(_build.text.trim()) ?? 0;
            if (value < 1 || value > 1000000) {
              showMessage(context, S.minBuildRange);
              return;
            }
            // Выше последнего выпуска: заставить обновиться пока нечем.
            if (_latest case final latest? when value > latest && value > 1) {
              showMessage(context, S.minBuildTooHigh(versionName(latest)));
              return;
            }
            await _act(
              () => _service.adminSetSetting('min_build', value),
              S.saved,
            );
          }),
        ],
        const SizedBox(height: 24),
      ],
      if (_can('settings.ai')) ...[
        Text(S.geminiTitle, style: context.h3),
        Text(data.ai.enabled ? S.keySet : S.keyMissing, style: context.caption),
        const SizedBox(height: 8),
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: S.newKey,
            helperText: S.keyNote,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _model,
          maxLength: 60,
          decoration: InputDecoration(labelText: S.model, counterText: ''),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _button(S.save, () {
              final entered = _key.text.trim();
              _act(() async {
                await _service.adminSetGemini(
                  entered.isEmpty ? null : entered,
                  _model.text.trim(),
                );
                _key.clear();
              }, S.saved);
            }),
            _button(S.removeKey, () async {
              if (await _confirm(S.confirmRemoveKey)) {
                await _act(() => _service.adminSetGemini('', ''), S.deleted);
              }
            }),
          ],
        ),
      ],
    ];
  }

  // ---------- Обзор, команда, права, журнал ----------
  List<Widget> _overview() {
    final s = _stats;
    if (s == null) return [const Center(child: CircularProgressIndicator())];
    Widget tile(String key, String label) => SizedBox(
      width: 160,
      child: Raised(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s[key] ?? 0}', style: context.h2),
              Text(label, style: context.caption),
            ],
          ),
        ),
      ),
    );
    return [
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          tile('places', S.statPlaces),
          tile('unverified', S.statUnverified),
          tile('requests', S.statRequests),
          tile('flagged', S.statFlagged),
          tile('photos', S.statPhotos),
          tile('reports', S.statReports),
          tile('events', S.statEvents),
          tile('checked', S.statChecked),
          tile('users', S.statUsers),
          tile('blocked', S.statBlocked),
          tile('team', S.statTeam),
          tile('ai_hour', S.statAiHour),
          tile('ai_cached', S.statAiCached),
        ],
      ),
    ];
  }

  Widget _roleChip(StaffRole role) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: switch (role) {
        StaffRole.owner => Brand.sand,
        StaffRole.admin => Brand.mint,
        StaffRole.moderator => Brand.sky,
        StaffRole.user => null,
      },
      border: role == StaffRole.user
          ? Border.all(color: context.colors.line)
          : null,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      S.roleName(role.name),
      style: context.caption.copyWith(
        color: role == StaffRole.user ? null : Brand.ink,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  List<Widget> _teamTab() {
    final list = _team;
    final owner = _can('team.admins');
    List<StaffRole> choices(TeamMember m) => owner
        ? StaffRole.values
        : m.role == StaffRole.user || m.role == StaffRole.moderator
        ? [StaffRole.moderator, StaffRole.user]
        : const [];
    Widget member(TeamMember m) {
      final options = choices(m);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Raised(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(m.login, style: context.texts.titleMedium),
                    _roleChip(m.role),
                    if (m.blocked) Text(S.blockedLabel, style: context.caption),
                    if (m.me) Text(S.thisIsYou, style: context.caption),
                  ],
                ),
                Text(
                  [
                    if (m.joined case final d?) S.joinedOn(formatDate(d)),
                    if (m.lastSeen case final d?) S.lastSeenOn(formatDate(d)),
                    if (m.addedBy case final who?) S.roleGivenBy(who),
                  ].join(' · '),
                  style: context.caption,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!m.me && !m.blocked && options.isNotEmpty)
                      DropdownButton<StaffRole>(
                        value: options.contains(m.role) ? m.role : null,
                        hint: Text(S.roleName(m.role.name)),
                        items: [
                          for (final r in options)
                            DropdownMenuItem(
                              value: r,
                              child: Text(S.roleName(r.name)),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (r) async {
                                if (r == null || r == m.role) return;
                                final question = switch (r) {
                                  StaffRole.owner => S.makeOwnerQuestion(
                                    m.login,
                                  ),
                                  StaffRole.user => S.revokeQuestion(m.login),
                                  _ => S.grantQuestion(
                                    m.login,
                                    S.roleName(r.name),
                                  ),
                                };
                                if (await _confirm(question)) {
                                  await _actHere(
                                    () => _service.setRole(m.login, r),
                                    S.roleChanged,
                                  );
                                }
                              },
                      ),
                    if (!m.me &&
                        _can('users.block') &&
                        m.role != StaffRole.owner &&
                        (m.role == StaffRole.user || owner))
                      m.blocked
                          ? _button(
                              S.unblock,
                              () => _actHere(
                                () => _service.adminBlock(m.login, false),
                                S.unblocked,
                              ),
                            )
                          : _button(S.block, () async {
                              if (await _confirm(S.blockQuestion(m.login))) {
                                await _actHere(
                                  () => _service.adminBlock(m.login, true),
                                  S.blockedDone,
                                );
                              }
                            }),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final staff = [...?list?.where((m) => m.role != StaffRole.user)];
    final others = [...?list?.where((m) => m.role == StaffRole.user)];
    final searching = _teamSearch.text.trim().isNotEmpty;
    return [
      Text(S.teamNote, style: context.caption),
      const SizedBox(height: 12),
      TextField(
        controller: _teamSearch,
        autocorrect: false,
        maxLength: 30,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _openTab(_Tab.team),
        decoration: InputDecoration(
          labelText: S.findUser,
          counterText: '',
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      const SizedBox(height: 12),
      if (list == null)
        const Center(child: CircularProgressIndicator())
      else ...[
        Text(S.teamCount(staff.length), style: context.h3),
        const SizedBox(height: 8),
        ...staff.map(member),
        if (searching) ...[
          Text(S.foundUsers, style: context.h3),
          const SizedBox(height: 8),
          if (others.isEmpty) Text(S.nobodyFound, style: context.caption),
          ...others.map(member),
        ] else if (others.isNotEmpty) ...[
          Text(S.blockedUsers, style: context.h3),
          const SizedBox(height: 8),
          ...others.map(member),
        ],
      ],
    ];
  }

  List<Widget> _rightsTab() {
    final matrix = _matrix;
    if (matrix == null) {
      return [const Center(child: CircularProgressIndicator())];
    }
    Widget box(String role, String code, bool on, bool locked) => Checkbox(
      value: !locked && on,
      onChanged: locked || _busy
          ? null
          : (v) => _actHere(
              () => _service.setRolePermission(role, code, v ?? false),
              S.rightsSaved,
            ),
    );
    return [
      Text(S.rightsNote, style: context.caption),
      const SizedBox(height: 12),
      Row(
        children: [
          const Expanded(child: SizedBox()),
          SizedBox(
            width: 96,
            child: Text(S.roleName('admin'), style: context.caption),
          ),
          SizedBox(
            width: 96,
            child: Text(S.roleName('moderator'), style: context.caption),
          ),
        ],
      ),
      for (final (code, ownerOnly, admin, moderator) in matrix)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${ownerOnly ? '🔒 ' : ''}${S.permissionName(code)}',
                  style: context.body,
                ),
              ),
              SizedBox(width: 96, child: box('admin', code, admin, ownerOnly)),
              SizedBox(
                width: 96,
                child: box('moderator', code, moderator, ownerOnly),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _journalTab() {
    final list = _audit;
    if (list == null) return [const Center(child: CircularProgressIndicator())];
    String time(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return [
      Text(S.journalNote, style: context.caption),
      const SizedBox(height: 12),
      if (list.isEmpty) Text(S.empty, style: context.body),
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  a.actor ??
                      (a.actorRole == 'sql' ? S.sqlEditor : S.deletedAccount),
                  if (a.actorRole case final r? when r != 'sql')
                    '(${S.roleName(r)})',
                  S.auditAction(a.action),
                  if (a.targetName case final n?) '«$n»',
                ].join(' '),
                style: context.body,
              ),
              Text(
                [
                  formatDate(a.at.toLocal()),
                  time(a.at.toLocal()),
                  if (a.details case final d?
                      when a.action.startsWith('team.') && d['to'] != d['from'])
                    '${S.roleName('${d['from'] ?? 'user'}')} → '
                        '${S.roleName('${d['to'] ?? 'user'}')}',
                ].join(' · '),
                style: context.caption,
              ),
            ],
          ),
        ),
      if (_auditMore)
        _button(S.showMore, () async {
          try {
            final more = await _service.audit(before: list.last.id);
            if (mounted) {
              setState(() {
                _audit = [...list, ...more];
                _auditMore = more.length >= 50;
              });
            }
          } catch (e) {
            if (mounted) showMessage(context, errorMessage(e));
          }
        }),
    ];
  }

  /// Внутренние комментарии команды. Жители их не видят.
  Future<void> _notes(String kind, String item) async {
    final text = TextEditingController();
    var notes = <StaffNote>[];
    String? problem;
    try {
      notes = await _service.staffNotes(kind, item);
    } catch (e) {
      problem = errorMessage(e);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          title: Text(S.staffNotes),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (problem case final p?) Text(p),
                  if (problem == null && notes.isEmpty)
                    Text(S.noNotes, style: dialog.caption),
                  for (final n in notes) ...[
                    Text(
                      [
                        n.login ?? S.deletedAccount,
                        if (n.role case final r?) S.roleName(r),
                        formatDate(n.at.toLocal()),
                      ].join(' · '),
                      style: dialog.caption,
                    ),
                    Text(n.body),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: text,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: S.noteForTeam),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(S.close),
            ),
            FilledButton(
              onPressed: () async {
                final body = text.text.trim();
                if (body.isEmpty) return;
                try {
                  await _service.addStaffNote(kind, item, body);
                  final fresh = await _service.staffNotes(kind, item);
                  text.clear();
                  update(() => notes = fresh);
                } catch (e) {
                  update(() => problem = errorMessage(e));
                }
              },
              child: Text(S.add),
            ),
          ],
        ),
      ),
    );
    text.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(S.adminPanel, style: context.h2),
                        ),
                        if (_access.role case final role?) _roleChip(role),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_problem != null) ...[
                      Text(_problem!, style: context.body),
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: _load, child: Text(S.retry)),
                    ] else if (data == null)
                      const Center(child: CircularProgressIndicator())
                    else ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (tab, label) in [
                            (_Tab.overview, S.overviewTab),
                            (_Tab.cards, S.cards),
                            (_Tab.requests, S.requests),
                            (_Tab.events, S.events),
                            (_Tab.photos, S.photosTab),
                            (_Tab.stories, S.storiesTab),
                            (_Tab.reports, S.reportsTab),
                            (_Tab.team, S.teamTab),
                            (_Tab.rights, S.rightsTab),
                            (_Tab.journal, S.journalTab),
                            (_Tab.settings, S.settings),
                          ])
                            if (_visible(tab))
                              AppChip(
                                label: label,
                                active: _tab == tab,
                                onTap: () => _openTab(tab),
                              ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_tabProblem != null) ...[
                        Text(_tabProblem!, style: context.body),
                        const SizedBox(height: 12),
                      ],
                      ...switch (_tab) {
                        _Tab.overview => _overview(),
                        _Tab.team => _teamTab(),
                        _Tab.rights => _rightsTab(),
                        _Tab.journal => _journalTab(),
                        _Tab.cards => _cards(data),
                        _Tab.requests => _requests(data),
                        _Tab.events => _events(data),
                        _Tab.photos => _pictures(data),
                        _Tab.stories => _history(data),
                        _Tab.reports => _complaints(data),
                        _Tab.settings => _settings(data),
                      },
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
