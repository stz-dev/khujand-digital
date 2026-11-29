import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/khujand_map.dart';
import '../widgets/shell.dart';

/// Три коротких шага. Обязательны название, категория и расположение.
class AddPlacePage extends StatefulWidget {
  const AddPlacePage({super.key, required this.repository});
  final PlaceRepository repository;

  @override
  State<AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends State<AddPlacePage> {
  final _service = SubmissionService.instance;
  Draft? _draft;
  int _step = 0;
  bool _tried = false;
  bool _sending = false;
  MyRequest? _sent;

  /// Место, про которое человек уже ответил «это другое».
  String? _notDuplicate;

  @override
  void initState() {
    super.initState();
    _service
        .loadDraft()
        .catchError((Object _) => null)
        .then((d) => mounted ? setState(() => _draft = d ?? Draft()) : null);
  }

  void _change(VoidCallback change) {
    setState(change);
    _service.saveDraft(_draft);
  }

  bool get _valid {
    final d = _draft!;
    return switch (_step) {
      0 => d.name.trim().length >= 2 && d.category != null,
      1 => d.lat != null || d.address.trim().length >= 5,
      _ => _instagramOk,
    };
  }

  bool get _instagramOk {
    final value = _draft!.instagram.trim();
    return value.isEmpty || RegExp(r'^@?[A-Za-z0-9._]{1,30}$').hasMatch(value);
  }

  /// Похожее по названию место; если есть точка — только поблизости.
  Place? _duplicate(List<Place> places) {
    final d = _draft!;
    String key(String s) =>
        normalize(s).replaceAll(RegExp(r'[^a-zа-яғӣқӯҳҷ0-9]'), '');
    final name = key(d.name);
    if (name.length < 3) return null;
    for (final p in places) {
      final other = key(p.name);
      if (other.length < 3 || p.id == _notDuplicate) continue;
      final similar =
          other == name || other.contains(name) || name.contains(other);
      final near =
          d.lat == null ||
          (distanceTo(p, GeoPoint(d.lat!, d.lng!)) ?? double.infinity) < 0.3;
      if (similar && near) return p;
    }
    return null;
  }

  Future<void> _next() async {
    if (!_valid) {
      setState(() => _tried = true);
      return;
    }
    if (_step == 1) {
      final places = await widget.repository.load();
      if (!mounted) return;
      final same = _duplicate(places);
      if (same != null) {
        final isSame = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text(S.duplicateTitle),
            content: Text(
              [
                same.name,
                same.typeLabel,
                same.address,
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text(S.duplicateSame),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text(S.duplicateOther),
              ),
            ],
          ),
        );
        if (!mounted || isSame == null) return;
        if (isSame) {
          await _service.saveDraft(null);
          if (mounted) {
            Navigator.of(context).pushReplacementNamed('/place/${same.id}');
          }
          return;
        }
        _notDuplicate = same.id;
      }
    }
    if (_step < 2) {
      setState(() {
        _step++;
        _tried = false;
      });
      return;
    }
    setState(() => _sending = true);
    try {
      final request = await _service.submit(_draft!);
      if (mounted) setState(() => _sent = request);
    } catch (_) {
      if (mounted) showMessage(context, S.sendFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _field(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    String? error,
    int lines = 1,
    int max = 80,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: ValueKey('$_step $label'),
      initialValue: value,
      minLines: lines,
      maxLines: lines,
      maxLength: max,
      keyboardType: keyboard,
      onChanged: (v) => _change(() => onChanged(v)),
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        alignLabelWithHint: true,
        counterText: '',
      ),
    ),
  );

  Widget _stepContent(BuildContext context) {
    final d = _draft!;
    final errorStyle = context.caption.copyWith(
      color: Theme.of(context).colorScheme.error,
    );
    return switch (_step) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            S.fieldName,
            d.name,
            (v) => d.name = v,
            error: _tried && d.name.trim().length < 2 ? S.needName : null,
          ),
          Text(S.category, style: context.texts.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Category.values)
                AppChip(
                  label: c.label,
                  active: d.category == c,
                  onTap: () => _change(() => d.category = c),
                ),
            ],
          ),
          if (_tried && d.category == null)
            Text(S.needCategory, style: errorStyle),
        ],
      ),
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(d.lat == null ? S.pickOnMap : S.pointSet, style: context.body),
          const SizedBox(height: 8),
          Raised(
            child: SizedBox(
              height: 320,
              child: KhujandMap(
                picked: d.lat == null ? null : GeoPoint(d.lat!, d.lng!),
                onPick: (p) => _change(() {
                  d.lat = p.lat;
                  d.lng = p.lng;
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _field(S.fieldAddress, d.address, (v) => d.address = v, max: 200),
          if (_tried && !_valid) Text(S.needLocation, style: errorStyle),
        ],
      ),
      _ => Column(
        children: [
          _field(
            S.fieldPhone,
            d.phone,
            (v) => d.phone = v,
            max: 30,
            keyboard: TextInputType.phone,
          ),
          _field(
            S.fieldInstagram,
            d.instagram,
            (v) => d.instagram = v,
            max: 31,
            error: _instagramOk ? null : 'Только имя страницы, без ссылки',
          ),
          _field(
            S.fieldDescription,
            d.description,
            (v) => d.description = v,
            lines: 3,
            max: 500,
          ),
        ],
      ),
    };
  }

  Widget _done(BuildContext context, MyRequest request) => StateMessage(
    icon: Icons.check_circle_outline,
    title: request.demo ? S.demoSentTitle : S.sentTitle,
    text: request.demo ? S.demoSentText : S.sentText,
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pushNamed('/requests'),
        child: const Text(S.myRequests),
      ),
      OutlinedButton(
        onPressed: () => setState(() {
          _sent = null;
          _draft = Draft();
          _step = 0;
          _tried = false;
        }),
        child: const Text(S.addAnother),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    const titles = [S.stepName, S.stepPlace, S.stepMore];
    final sent = _sent;
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: _draft == null
                    ? const Center(child: CircularProgressIndicator())
                    : sent != null
                    ? _done(context, sent)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(S.addPlace, style: context.h2),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Шаг ${_step + 1} из 3: ${titles[_step]}',
                            style: context.caption,
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: (_step + 1) / 3,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: 24),
                          _stepContent(context),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              if (_step > 0)
                                OutlinedButton(
                                  onPressed: () => setState(() => _step--),
                                  child: const Text(S.back),
                                ),
                              FilledButton(
                                onPressed: _sending ? null : _next,
                                child: Text(_step < 2 ? S.next : S.sendRequest),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context)
                                        .pushNamed('/requests'),
                                child: const Text(S.myRequests),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(S.draftSaved, style: context.caption),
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
