import 'dart:async';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/push.dart';
import '../services/submissions.dart';
import '../theme.dart';
import 'common.dart';
import 'report.dart';
import 'shell.dart';

/// Простое подтверждение перед удалением.
Future<bool> confirm(BuildContext context, String question) async =>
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

/// Снимок во весь экран; можно приближать пальцами.
void showPhoto(BuildContext context, String url, {String? reportId}) =>
    showDialog<void>(
      context: context,
      builder: (dialog) => Dialog(
        insetPadding: const EdgeInsets.all(8),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: Image.network(
                url,
                errorBuilder: (_, _, _) => const _Broken(),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filled(
                tooltip: S.close,
                onPressed: () => Navigator.pop(dialog),
                icon: const Icon(Icons.close),
              ),
            ),
            if (reportId != null)
              Positioned(
                left: 4,
                top: 4,
                child: IconButton.filled(
                  tooltip: S.complain,
                  onPressed: () => openReport(context, 'photo', reportId),
                  icon: const Icon(Icons.flag_outlined),
                ),
              ),
          ],
        ),
      ),
    );

class _Broken extends StatelessWidget {
  const _Broken();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Icon(Icons.broken_image_outlined, color: Colors.grey),
  );
}

/// «Участвовать» и число участников.
class Participation extends StatefulWidget {
  const Participation({
    super.key,
    required this.eventId,
    required this.stat,
    required this.past,
  });
  final String eventId;
  final EventStat stat;
  final bool past;

  @override
  State<Participation> createState() => _ParticipationState();
}

class _ParticipationState extends State<Participation> {
  late EventStat _stat = widget.stat;
  bool _busy = false;

  @override
  void didUpdateWidget(Participation old) {
    super.didUpdateWidget(old);
    if (old.stat != widget.stat) _stat = widget.stat;
  }

  Future<void> _toggle() async {
    final service = SubmissionService.instance;
    if (await service.currentUser() == null) {
      if (mounted) await Navigator.of(context).pushNamed('/account');
      return;
    }
    setState(() => _busy = true);
    try {
      final next = await service.joinEvent(widget.eventId, !_stat.going);
      if (mounted) setState(() => _stat = next);
      // Напоминания настраиваются отдельно: отменить участие можно сразу.
      if (next.going) unawaited(Push.remind().catchError((Object _) {}));
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (!widget.past)
        if (_stat.going) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: context.colors.accent),
              const SizedBox(width: 6),
              Text(S.youGoing, style: context.texts.titleMedium),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _toggle,
            icon: const Icon(Icons.event_busy_outlined),
            label: Text(S.cancelGoing),
          ),
        ] else
          FilledButton.icon(
            onPressed: _busy ? null : _toggle,
            icon: const Icon(Icons.group_add_outlined),
            label: Text(S.joinEvent),
          ),
      Text(
        widget.past ? S.attended(_stat.count) : S.going(_stat.count),
        style: context.texts.titleMedium,
      ),
    ],
  );
}

/// Копирует ссылку-приглашение закрытого события.
Future<void> copyInvite(BuildContext context, String id) async {
  try {
    final access = await SubmissionService.instance.eventAccess(id);
    await Clipboard.setData(ClipboardData(text: access.link));
    if (context.mounted) showMessage(context, S.linkCopied);
  } catch (e) {
    if (context.mounted) showMessage(context, errorMessage(e));
  }
}

/// Фото жителей и отзывы со звёздами на странице места.
class PlaceCommunity extends StatefulWidget {
  const PlaceCommunity(this.place, {super.key});
  final Place place;

  @override
  State<PlaceCommunity> createState() => _PlaceCommunityState();
}

class _PlaceCommunityState extends State<PlaceCommunity> {
  final _service = SubmissionService.instance;
  final _text = TextEditingController();
  PlaceExtra _data = const PlaceExtra([], []);
  bool _admin = false;
  bool _failed = false;
  bool _busy = false;
  bool _uploading = false;
  bool _tried = false;
  int _stars = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _service
        .isAdmin()
        .then((yes) {
          if (mounted && yes) setState(() => _admin = true);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _service.placeExtra(widget.place.id);
      if (!mounted) return;
      final mine = data.reviews.where((r) => r.mine).firstOrNull;
      setState(() {
        _data = data;
        _failed = false;
        if (mine != null && _stars == 0) {
          _stars = mine.stars;
          _text.text = mine.text ?? '';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<bool> _signedIn() async {
    if (!_service.connected) {
      showMessage(context, S.serverOff);
      return false;
    }
    if (await _service.currentUser() != null) return true;
    if (mounted) await Navigator.of(context).pushNamed('/account');
    return false;
  }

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

  Future<void> _send() async {
    setState(() => _tried = true);
    if (_stars == 0 || !await _signedIn() || !mounted) return;
    await _act(
      () => _service.saveReview(widget.place.id, _stars, _text.text.trim()),
      S.thanksReview,
    );
  }

  Future<void> _addPhotos() async {
    if (!await _signedIn() || !mounted) return;
    var state = '';
    try {
      final files = await ImagePicker().pickMultiImage(
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (files.isEmpty || !mounted) return;
      setState(() => _uploading = true);
      for (final file in files.take(4)) {
        state = await _service.addPlacePhoto(
          widget.place.id,
          await file.readAsBytes(),
        );
      }
      if (mounted) {
        showMessage(context, state == 'published' ? S.photoAdded : S.photoSent);
      }
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
    }
    if (mounted) setState(() => _uploading = false);
    await _load();
  }

  Widget _shot(PlacePhoto photo) {
    final url = _service.photoUrl(photo.path)!;
    return SizedBox.square(
      dimension: 108,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.s),
        child: Stack(
          fit: StackFit.expand,
          children: [
            InkWell(
              onTap: () => showPhoto(
                context,
                url,
                reportId: photo.mine ? null : photo.id,
              ),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                cacheWidth: 324,
                semanticLabel: S.placePhoto,
                errorBuilder: (_, _, _) => const _Broken(),
              ),
            ),
            if (photo.pending)
              Positioned(
                left: 4,
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: const Color(0xCC14161F),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    S.waitingReview,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
            if (photo.mine || _admin)
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  tooltip: S.deletePhoto,
                  iconSize: 16,
                  onPressed: () async {
                    if (await confirm(context, S.deletePhotoQuestion)) {
                      await _act(
                        () => _service.deletePlacePhoto(photo.id),
                        S.photoDeleted,
                      );
                    }
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _starRow(int value, {double size = 18}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: const Color(0xFFF5A800),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final reviews = _data.reviews;
    final average = reviews.isEmpty
        ? 0.0
        : reviews.fold(0, (sum, r) => sum + r.stars) / reviews.length;
    final error = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(S.residentPhotos, small: true),
        if (_failed) Text(S.communityOff, style: context.caption),
        if (_data.photos.isEmpty)
          Text(S.noPhotos, style: context.body)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final p in _data.photos) _shot(p)],
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _uploading ? null : _addPhotos,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(_uploading ? S.uploading : S.addPhotos),
        ),
        const SizedBox(height: 4),
        Text(S.photosNote, style: context.caption),
        SectionTitle(S.userReviews, small: true),
        if (reviews.isEmpty)
          Text(S.noReviewsFirst, style: context.body)
        else
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _starRow(average.round(), size: 22),
              Text(
                '${average.toStringAsFixed(1)} · ${S.reviewsCount(reviews.length)}',
                style: context.texts.titleMedium,
              ),
            ],
          ),
        const SizedBox(height: 12),
        Raised(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.yourRating, style: context.caption),
                Wrap(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        tooltip: S.stars(i),
                        isSelected: i <= _stars,
                        onPressed: () => setState(() => _stars = i),
                        icon: const Icon(Icons.star_outline_rounded, size: 32),
                        selectedIcon: const Icon(
                          Icons.star_rounded,
                          size: 32,
                          color: Color(0xFFF5A800),
                        ),
                      ),
                  ],
                ),
                if (_tried && _stars == 0)
                  Text(
                    S.needRating,
                    style: context.caption.copyWith(color: error),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _text,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: InputDecoration(
                    labelText: S.reviewOptional,
                    alignLabelWithHint: true,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _send,
                  child: Text(
                    reviews.any((r) => r.mine) ? S.updateReview : S.leaveReview,
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final r in reviews)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Raised(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(r.login, style: context.texts.titleMedium),
                          Semantics(
                            label: S.stars(r.stars),
                            child: _starRow(r.stars),
                          ),
                          Text(
                            formatDate(r.date.toLocal()),
                            style: context.caption,
                          ),
                        ],
                      ),
                      if (r.text != null) ...[
                        const SizedBox(height: 4),
                        Text(r.text!, style: context.body),
                      ],
                      if (!r.mine)
                        TextButton.icon(
                          onPressed: () => openReport(context, 'review', r.id),
                          icon: const Icon(Icons.flag_outlined),
                          label: Text(S.complain),
                        ),
                      if (r.mine || _admin)
                        TextButton.icon(
                          onPressed: () async {
                            if (await confirm(
                              context,
                              S.deleteReviewQuestion,
                            )) {
                              await _act(() async {
                                await _service.deleteReview(r.id);
                                if (r.mine && mounted) {
                                  setState(() {
                                    _stars = 0;
                                    _tried = false;
                                    _text.clear();
                                  });
                                }
                              }, S.reviewDeleted);
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: Text(S.delete),
                        ),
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
