import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/lang.dart';
import '../filters.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/community.dart';
import '../widgets/history.dart';
import '../widgets/login_notice.dart';
import '../widgets/shell.dart';
import '../services/route.dart';

/// Жители проверяют новые места и события. Своё одобрить нельзя.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, this.repository = const PlaceRepository()});
  final PlaceRepository repository;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final _service = SubmissionService.instance;
  late Future<ReviewQueue> _future = _service.reviewQueue();
  bool _busy = false;

  void _reload() => setState(() {
    _future = _service.reviewQueue();
  });

  Future<void> _vote(ReviewItem item, bool approve) async {
    setState(() => _busy = true);
    try {
      final status = await _service.vote(item, approve);
      if (!mounted) return;
      showMessage(context, switch (status) {
        'published' => S.voteVerified,
        'hidden' => S.voteHidden,
        'rejected' => S.voteRejected,
        _ => S.voteAccepted,
      });
      _reload();
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card(BuildContext context, ReviewItem item, int needed) {
    final d = item.data;
    final category =
        Category.values.asNameMap()[d['category']] ?? Category.food;
    final type = kindById(d['place_type'])?.typeName;
    final details = [
      category.label,
      if (type != null) tr(type),
      d['address'] as String? ?? '',
    ].where((s) => s.isNotEmpty).join(' · ');
    final lat = (d['lat'] as num?)?.toDouble();
    final lng = (d['lng'] as num?)?.toDouble();

    return Raised(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.s),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Cover(
                  category: category,
                  photo: _service.photoUrl(d['photo'] as String?),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              d['action'] == 'delete'
                  ? S.kindDelete
                  : d['replaces'] == null
                  ? S.kindNew
                  : S.kindEdit,
              style: context.caption,
            ),
            if (d['status'] == 'published') ...[
              const SizedBox(height: 4),
              const StatusBadge(TrustBadge.fresh),
            ],
            const SizedBox(height: 4),
            Text(item.title, style: context.h3),
            Text(details, style: context.caption),
            for (final (key, label) in const [
              ('description', ''),
              ('phone', ''),
              ('instagram', 'Instagram: '),
              ('telegram', 'Telegram: '),
              ('tiktok', 'TikTok: '),
              ('whatsapp', 'WhatsApp: '),
              ('website', ''),
            ])
              if (d[key] != null) ...[
                const SizedBox(height: 4),
                Text('$label${d[key]}', style: context.texts.bodyMedium),
              ],
            if (lat != null && lng != null)
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed(routePath(lat, lng, item.title)),
                icon: const Icon(Icons.place_outlined),
                label: Text(S.seePoint),
              ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (item.approvals / needed).clamp(0, 1),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              S.votes(item.approvals, needed, item.rejections),
              style: context.caption,
            ),
            const SizedBox(height: 12),
            if (item.mine) ...[
              Text(S.yourItem, style: context.texts.titleMedium),
              // Показанное на карте автор меняет через «Предложить изменение».
              if (d['status'] != 'published')
                TextButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/add?edit=${item.id}'),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(S.edit),
                ),
            ] else if (item.myVote != null)
              Text(
                item.myVote! ? S.youApproved : S.youRejected,
                style: context.texts.titleMedium,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : () => _vote(item, true),
                    child: Text(S.approve),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _vote(item, false),
                    child: Text(S.reject),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: NavTab.review,
      children: [
        Contained(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(S.reviewTitle, style: context.h2),
                ),
                const SizedBox(height: 8),
                FutureBuilder(
                  future: _future,
                  builder: (context, snapshot) => Text(
                    snapshot.data == null
                        ? S.reviewRule
                        : S.reviewNumbers(
                            snapshot.data!.needed,
                            snapshot.data!.against,
                          ),
                    style: context.body,
                  ),
                ),
                const SizedBox(height: 12),
                const LoginNotice(),
                OutlinedButton(onPressed: _reload, child: Text(S.refresh)),
                const SizedBox(height: 20),
                FutureBuilder(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        errorMessage(snapshot.error!),
                        style: context.body,
                      );
                    }
                    final queue = snapshot.data;
                    if (queue == null) return const Skeletons();
                    if (queue.items.isEmpty) {
                      return Text(S.nothingToReview, style: context.body);
                    }
                    return CardGrid(
                      children: [
                        for (final item in queue.items)
                          _card(context, item, queue.needed),
                      ],
                    );
                  },
                ),
                _PhotoQueue(widget.repository),
                HistoryQueue(widget.repository),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Новые фото мест. Раздела нет, пока сервер его не отдаёт.
class _PhotoQueue extends StatefulWidget {
  const _PhotoQueue(this.repository);
  final PlaceRepository repository;

  @override
  State<_PhotoQueue> createState() => _PhotoQueueState();
}

class _PhotoQueueState extends State<_PhotoQueue> {
  final _service = SubmissionService.instance;
  List<PhotoItem> _items = const [];
  Map<String, String> _names = const {};
  int _needed = 3;
  int _waiting = 0;
  bool _loaded = false;
  bool _busy = false;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final queue = await _service.photoQueue();
      final names = queue.items.isEmpty
          ? <String, String>{}
          : {for (final p in await widget.repository.load()) p.id: p.name};
      final user = await _service.currentUser();
      if (!mounted) return;
      setState(() {
        _items = queue.items;
        _needed = queue.needed;
        _waiting = queue.waiting;
        _names = names;
        _signedIn = user != null;
        _loaded = _service.connected;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = false);
    }
  }

  Future<void> _vote(PhotoItem item, bool approve) async {
    setState(() => _busy = true);
    try {
      final status = await _service.votePhoto(item.id, approve);
      if (!mounted) return;
      showMessage(context, switch (status) {
        'published' => S.voteVerified,
        'hidden' => S.photoToModerator,
        _ => S.voteAccepted,
      });
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _card(BuildContext context, PhotoItem item) {
    final url = _service.photoUrl(item.path)!;
    return Raised(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.s),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: InkWell(
                  onTap: () => showPhoto(context, url),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/place/${item.card}'),
              child: Text(_names[item.card] ?? S.placeNotFound),
            ),
            Text(S.photoQuestion, style: context.body),
            const SizedBox(height: 8),
            Text(
              S.votes(item.approvals, _needed, item.rejections),
              style: context.caption,
            ),
            const SizedBox(height: 8),
            if (item.mine)
              Text(S.yourPhoto, style: context.texts.titleMedium)
            else if (item.myVote != null)
              Text(
                item.myVote! ? S.youApproved : S.youRejected,
                style: context.texts.titleMedium,
              )
            else if (_signedIn)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : () => _vote(item, true),
                    child: Text(S.approve),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _vote(item, false),
                    child: Text(S.reject),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.newPhotos),
        if (_items.isEmpty)
          Text(
            // Непроверенные снимки гостю не показываются.
            !_signedIn && _waiting > 0
                ? S.photosForMembers(_waiting)
                : S.noNewPhotos,
            style: context.body,
          )
        else
          CardGrid(children: [for (final i in _items) _card(context, i)]),
      ],
    );
  }
}
