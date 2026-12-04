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

enum _Tab { cards, requests, events, photos, stories, reports, settings }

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
    super.dispose();
  }

  Future<void> _load() async {
    try {
      if (!await _service.isAdmin()) {
        if (mounted) setState(() => _problem = S.notAdmin);
        return;
      }
      final (places, hidden) = await widget.repository.loadAll();
      // Раздел фото появляется после обновления базы.
      final photos = await _service.adminPhotos().catchError(
        (Object _) => <PhotoItem>[],
      );
      final stories = await _service.adminHistory().catchError(
        (Object _) => <HistoryItem>[],
      );
      final minimum = await _service.minBuild().catchError((Object _) => 0);
      final latest = await Updates.instance
          .latestBuild()
          .then<int?>((n) => n)
          .catchError((Object _) => null);
      var reports = <Report>[];
      var blocked = <String>[];
      try {
        reports = await _service.adminReports();
        blocked = await _service.adminBlocked();
      } catch (_) {
        // Жалобы появляются после обновления базы.
      }
      final data = _Data(
        places,
        hidden,
        await _service.adminPlaces(),
        await _service.events(),
        await _service.aiStatus(),
      );
      if (!mounted) return;
      setState(() {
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
        if (needle.isEmpty ||
            normalize('${p.name} ${p.address}').contains(needle))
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
      _button('+ ${S.addPlace}', () => _open('/add')),
      const SizedBox(height: 8),
      Text(S.found(visible.length), style: context.caption),
      const SizedBox(height: 8),
      for (final p in visible.take(40))
        _row(p.name, [p.category.label, localAddress(p.address)].join(' · '), [
          _button(S.open, () => _open('/place/${p.id}')),
          _button(
            S.edit,
            () => _open('/add?admin=${Uri.encodeQueryComponent(p.id)}'),
          ),
          _button(S.delete, () async {
            if (await _confirm(S.confirmRemove(p.name))) {
              await _act(() => _service.adminRemoveCard(p.id), S.cardRemoved);
            }
          }),
        ]),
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
        _button(S.edit, () => _open('/events/add?admin=${e.id}')),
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
      if (_reports.isEmpty) Text(S.noReports, style: context.body),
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
            _button(S.delete, () => resolve(r, 'delete', S.removeQuestion)),
            if (r.author != null)
              _button(
                S.deleteAndBlock,
                () => resolve(r, 'block', S.blockQuestion(r.author!)),
              ),
          ],
        ),
      ],
      SectionTitle(S.blockedUsers, small: true),
      TextField(
        controller: _offender,
        autocorrect: false,
        maxLength: 30,
        decoration: InputDecoration(
          labelText: S.offenderLogin,
          counterText: '',
        ),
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
  }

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
    ];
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
                    Semantics(
                      header: true,
                      child: Text(S.adminPanel, style: context.h2),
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
                            (_Tab.cards, S.cards),
                            (_Tab.requests, S.requests),
                            (_Tab.events, S.events),
                            (_Tab.photos, S.photosTab),
                            (_Tab.stories, S.storiesTab),
                            (_Tab.reports, S.reportsTab),
                            (_Tab.settings, S.settings),
                          ])
                            AppChip(
                              label: label,
                              active: _tab == tab,
                              onTap: () => setState(() => _tab = tab),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ...switch (_tab) {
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
