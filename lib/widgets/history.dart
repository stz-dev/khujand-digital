import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import 'common.dart';
import 'community.dart';
import 'photo_field.dart';
import 'report.dart';
import 'shell.dart';

/// Одна запись истории с голосованием; после действия вызывается [onChanged].
class HistoryCard extends StatefulWidget {
  const HistoryCard({
    super.key,
    required this.item,
    required this.list,
    required this.onChanged,
    required this.signedIn,
    this.admin = false,
    this.heading,
  });
  final HistoryItem item;
  final HistoryList list;
  final Future<void> Function() onChanged;
  final bool signedIn, admin;
  final Widget? heading;

  @override
  State<HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<HistoryCard> {
  final _service = SubmissionService.instance;
  bool _busy = false;

  Future<void> _act(Future<String> Function() work) async {
    setState(() => _busy = true);
    try {
      final done = await work();
      if (mounted) showMessage(context, done);
      await widget.onChanged();
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  void _vote(bool approve) => _act(
    () async => switch (await _service.voteHistory(widget.item.id, approve)) {
      'published' => S.voteVerified,
      'hidden' => S.storyToModerator,
      _ => S.voteAccepted,
    },
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final url = _service.photoUrl(item.path);
    final open = !item.verified && !item.hidden;
    return Raised(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?widget.heading,
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    formatDate(item.date.toLocal()),
                    style: context.texts.titleMedium,
                  ),
                  if (item.login != null)
                    Text(item.login!, style: context.caption),
                  if (item.hidden)
                    Text(S.storyHidden, style: context.caption)
                  else if (item.verified)
                    const _Verified()
                  else
                    const StatusBadge(TrustBadge.fresh),
                ],
              ),
              const SizedBox(height: 8),
              Text(item.text, style: context.body),
              if (url != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.s),
                  child: InkWell(
                    onTap: () => showPhoto(context, url),
                    child: Image.network(
                      url,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      semanticLabel: S.storyPhoto,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ],
              if (open) ...[
                const SizedBox(height: 8),
                Text(
                  S.votes(item.approvals, widget.list.needed, item.rejections),
                  style: context.caption,
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (open && !item.mine && widget.signedIn)
                    if (item.myVote == null) ...[
                      FilledButton(
                        onPressed: _busy ? null : () => _vote(true),
                        child: Text(S.approve),
                      ),
                      OutlinedButton(
                        onPressed: _busy ? null : () => _vote(false),
                        child: Text(S.reject),
                      ),
                    ] else
                      Text(
                        item.myVote! ? S.youApproved : S.youRejected,
                        style: context.texts.titleMedium,
                      ),
                  if (item.mine || widget.admin)
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await confirm(context, S.deleteStory)) {
                                await _act(() async {
                                  await _service.deleteHistory(item.id);
                                  return S.storyDeleted;
                                });
                              }
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: Text(S.delete),
                    ),
                  if (!item.mine)
                    TextButton.icon(
                      onPressed: () => openReport(context, 'history', item.id),
                      icon: const Icon(Icons.flag_outlined),
                      label: Text(S.complain),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Verified extends StatelessWidget {
  const _Verified();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Brand.mint,
      borderRadius: BorderRadius.circular(Radii.s),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_outline, size: 16, color: Brand.ink),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            S.storyVerified,
            style: context.caption.copyWith(color: Brand.ink),
          ),
        ),
      ],
    ),
  );
}

/// «История места»: жители рассказывают, что изменилось. Раздела нет, пока
/// сервер его не отдаёт.
class PlaceHistory extends StatefulWidget {
  const PlaceHistory(this.place, {super.key});
  final Place place;

  @override
  State<PlaceHistory> createState() => _PlaceHistoryState();
}

class _PlaceHistoryState extends State<PlaceHistory> {
  final _service = SubmissionService.instance;
  final _text = TextEditingController();
  HistoryList? _list;
  Uint8List? _photo;
  String? _error;
  bool _signedIn = false;
  bool _admin = false;
  bool _writing = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_service.connected) return;
    try {
      final list = await _service.historyList(widget.place.id);
      final signedIn = await _service.currentUser() != null;
      final admin =
          signedIn && await _service.isAdmin().catchError((Object _) => false);
      if (!mounted) return;
      setState(() {
        _list = list;
        _signedIn = signedIn;
        _admin = admin;
      });
    } catch (_) {
      // Раздела нет, пока сервер его не отдал; уже показанное остаётся.
    }
  }

  Future<void> _start() async {
    if (await _service.currentUser() == null) {
      if (mounted) await Navigator.of(context).pushNamed('/account');
      await _load();
      return;
    }
    if (mounted) setState(() => _writing = !_writing);
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.length < 3) {
      setState(() => _error = S.shortText);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hidden = await _service.addHistory(widget.place.id, text, _photo);
      if (!mounted) return;
      showMessage(context, hidden ? S.storySent : S.storyThanks);
      setState(() {
        _text.clear();
        _photo = null;
        _writing = false;
      });
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.placeStory, small: true),
        FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.add),
          label: Text(S.tellNews),
        ),
        if (_writing) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 6,
            maxLength: 600,
            decoration: InputDecoration(
              labelText: S.whatChanged,
              helperText: S.whatChangedHint,
              helperMaxLines: 2,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          PhotoField(
            bytes: _photo,
            onPicked: (bytes) => setState(() => _photo = bytes),
            onRemove: () => setState(() => _photo = null),
          ),
          if (_error != null)
            Text(
              _error!,
              style: context.caption.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? S.uploading : S.publish),
          ),
          const SizedBox(height: 4),
          Text(S.storyNote, style: context.caption),
        ],
        const SizedBox(height: 12),
        if (list.items.isEmpty) Text(S.noStoryYet, style: context.body),
        for (final item in list.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HistoryCard(
              key: ValueKey(item.id),
              item: item,
              list: list,
              signedIn: _signedIn,
              admin: _admin,
              onChanged: _load,
            ),
          ),
      ],
    );
  }
}

/// Непроверенные истории для страницы проверки.
class HistoryQueue extends StatefulWidget {
  const HistoryQueue(this.repository, {super.key});
  final PlaceRepository repository;

  @override
  State<HistoryQueue> createState() => _HistoryQueueState();
}

class _HistoryQueueState extends State<HistoryQueue> {
  final _service = SubmissionService.instance;
  HistoryList? _list;
  Map<String, String> _names = const {};
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_service.connected) return;
    try {
      final list = await _service.historyQueue();
      final names = list.items.isEmpty
          ? <String, String>{}
          : {for (final p in await widget.repository.load()) p.id: p.name};
      final signedIn = await _service.currentUser() != null;
      if (!mounted) return;
      setState(() {
        _list = list;
        _names = names;
        _signedIn = signedIn;
      });
    } catch (_) {
      // Раздела нет, пока сервер его не отдал; уже показанное остаётся.
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.storiesTitle),
        if (list.items.isEmpty)
          Text(S.noStoriesToReview, style: context.body)
        else
          CardGrid(
            children: [
              for (final item in list.items)
                HistoryCard(
                  key: ValueKey(item.id),
                  item: item,
                  list: list,
                  signedIn: _signedIn,
                  onChanged: _load,
                  heading: TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/place/${item.card}'),
                    child: Text(_names[item.card] ?? S.placeNotFound),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
