import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/notifications.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/community.dart';
import '../widgets/report.dart';
import '../widgets/shell.dart';
import '../services/route.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key, this.targetId, this.invite});

  /// Ивент, который показать первым, и код ссылки-приглашения.
  final String? targetId, invite;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final _service = SubmissionService.instance;
  late Future<(List<CityEvent>, Map<String, EventStat>)> _future = _fetch();
  late final _me = _service.myId();
  late String? _target = widget.targetId;
  bool _past = false;

  Future<(List<CityEvent>, Map<String, EventStat>)> _fetch() async {
    final list = await (_past ? _service.pastEvents() : _service.events());
    // Без счётчиков (старая база) события всё равно показываются.
    final stats = await _service
        .eventStats([for (final e in list) e.id])
        .catchError((Object _) => <String, EventStat>{});
    // Ивент, к которому пришли с карты или по приглашению, стоит первым.
    list.sort((a, b) => (b.id == _target ? 1 : 0) - (a.id == _target ? 1 : 0));
    return (list, stats);
  }

  void _load() => _future = _fetch();

  @override
  void initState() {
    super.initState();
    if (widget.invite case final code?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _accept(code));
    }
  }

  Future<void> _accept(String code) async {
    try {
      if (await _service.currentUser() == null) {
        if (!mounted) return;
        showMessage(context, S.inviteLogin);
        await Navigator.of(context).pushNamed('/account');
        if (await _service.currentUser() == null) return;
      }
      final id = await _service.joinByCode(code);
      if (!mounted) return;
      showMessage(context, S.inviteAccepted);
      setState(() {
        _target = id;
        _past = false;
        _load();
      });
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    }
  }

  /// В приложении приглашение вставляют вручную: ссылка или код.
  Future<void> _enterInvite() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _InviteDialog(),
    );
    if (text == null || !mounted) return;
    final code = inviteCode(text);
    if (code == null) {
      showMessage(context, S.badInvite);
      return;
    }
    await _accept(code);
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: NavTab.events,
      children: [
        Contained(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(S.eventsTitle, style: context.h2),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          Navigator.of(context).pushNamed('/events/add'),
                      icon: const Icon(Icons.add),
                      label: Text(S.addEvent),
                    ),
                    OutlinedButton.icon(
                      onPressed: _enterInvite,
                      icon: const Icon(Icons.key_outlined),
                      label: Text(S.enterInvite),
                    ),
                    const _NotifyButton(),
                    OutlinedButton(
                      onPressed: () => setState(_load),
                      child: Text(S.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (past, label) in [
                      (false, S.upcoming),
                      (true, S.past),
                    ])
                      AppChip(
                        label: label,
                        active: _past == past,
                        onTap: () {
                          if (_past == past) return;
                          setState(() {
                            _past = past;
                            _load();
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FutureBuilder(
                  // Ключ не даёт показать список другой вкладки при загрузке.
                  key: ValueKey(_past),
                  future: _future,
                  builder: (context, snapshot) {
                    if (!_service.connected) {
                      return Text(S.serverOff, style: context.body);
                    }
                    if (snapshot.hasError) {
                      return Text(S.errorText, style: context.body);
                    }
                    final data = snapshot.data;
                    if (data == null) return const Skeletons();
                    final (list, stats) = data;
                    if (list.isEmpty) {
                      return Text(
                        _past ? S.noPast : S.noUpcoming,
                        style: context.body,
                      );
                    }
                    return FutureBuilder(
                      future: _me,
                      builder: (context, me) => CardGrid(
                        children: [
                          for (final e in list)
                            _EventCard(
                              e,
                              key: ValueKey(e.id),
                              stat: stats[e.id],
                              target: e.id == _target,
                              past: _past,
                              mine: me.data != null && me.data == e.authorId,
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Одно нажатие включает или выключает уведомления о новых событиях.
class _NotifyButton extends StatefulWidget {
  const _NotifyButton();

  @override
  State<_NotifyButton> createState() => _NotifyButtonState();
}

class _NotifyButtonState extends State<_NotifyButton> {
  bool _on = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    EventNotifications.isEnabled().then(
      (v) => mounted ? setState(() => _on = v) : null,
    );
  }

  Future<void> _toggle() async {
    if (!EventNotifications.supported) {
      showMessage(context, S.notifyAndroidOnly);
      return;
    }
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await EventNotifications.setEnabled(!_on);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      if (ok) _on = !_on;
      _busy = false;
    });
    showMessage(
      context,
      !ok
          ? S.notifyDenied
          : _on
          ? S.notifyHint
          : S.notifyOff,
    );
  }

  @override
  Widget build(BuildContext context) {
    final main = OutlinedButton.icon(
      // Уже включённые уведомления второй раз включить нельзя.
      onPressed: _on || _busy ? null : _toggle,
      icon: Icon(_on ? Icons.notifications_active : Icons.notifications_none),
      label: Text(_on ? S.notifyOnButton : S.notifyButton),
    );
    if (!_on) return main;
    return Wrap(
      spacing: 4,
      children: [
        main,
        TextButton(
          onPressed: _busy ? null : _toggle,
          child: Text(S.notifyDisable),
        ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard(
    this.event, {
    super.key,
    required this.mine,
    required this.past,
    required this.target,
    this.stat,
  });
  final CityEvent event;
  final bool mine, past, target;
  final EventStat? stat;

  @override
  Widget build(BuildContext context) {
    return Raised(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: target
            ? BoxDecoration(
                border: Border.all(color: context.colors.accent, width: 3),
                borderRadius: BorderRadius.circular(Radii.m),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.s),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Cover(
                  category: Category.space,
                  art: 'learn',
                  photo: SubmissionService.instance.photoUrl(event.photo),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              [event.when, ?(past ? S.ended : event.soonLabel())].join(' · '),
              style: context.caption,
            ),
            const SizedBox(height: 8),
            Text(event.title, style: context.h3),
            const SizedBox(height: 4),
            Text(event.placeName, style: context.body),
            if (event.closed) ...[
              const SizedBox(height: 4),
              Text('🔒 ${S.friendsOnly}', style: context.texts.titleMedium),
            ],
            if (event.contact != null) ...[
              const SizedBox(height: 4),
              Text(S.contactIs(event.contact!), style: context.body),
            ],
            if (event.description != null) ...[
              const SizedBox(height: 8),
              Text(event.description!, style: context.texts.bodyMedium),
            ],
            if (stat case final s?) ...[
              const SizedBox(height: 12),
              Participation(eventId: event.id, stat: s, past: past),
            ],
            if (!past && event.lat != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context)
                    .pushNamed(routePath(event.lat!, event.lng!, event.title)),
                icon: const Icon(Icons.directions_outlined),
                label: Text(S.route),
              ),
            ],
            if (!mine) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => openReport(context, 'event', event.id),
                icon: const Icon(Icons.flag_outlined),
                label: Text(S.complain),
              ),
            ],
            if (mine && !past) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed('/events/add?edit=${event.id}'),
                icon: const Icon(Icons.edit_outlined),
                label: Text(event.closed ? S.editInvite : S.edit),
              ),
              if (event.closed)
                TextButton.icon(
                  onPressed: () => copyInvite(context, event.id),
                  icon: const Icon(Icons.link),
                  label: Text(S.copyLink),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(S.enterInvite),
    content: TextField(
      controller: _text,
      autofocus: true,
      autocorrect: false,
      decoration: InputDecoration(labelText: S.inviteHint),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: Text(S.joinInvite),
      ),
    ],
  );
}
