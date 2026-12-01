import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/login_notice.dart';
import '../widgets/shell.dart';
import '../services/route.dart';

/// Жители проверяют новые места и ивенты. Своё одобрить нельзя.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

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
    final details = [
      category.label,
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
            for (final key in ['description', 'phone', 'instagram'])
              if (d[key] != null) ...[
                const SizedBox(height: 4),
                Text('${d[key]}', style: context.texts.bodyMedium),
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
              ],
            ),
          ),
        ),
      ],
    );
  }
}
