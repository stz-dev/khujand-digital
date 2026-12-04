import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../filters.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/login_notice.dart';
import '../widgets/khujand_map.dart';
import '../widgets/photo_field.dart';
import '../widgets/shell.dart';
import '../l10n/lang.dart';

/// Три коротких шага. Обязательны название, категория и расположение.
class AddPlacePage extends StatefulWidget {
  const AddPlacePage({
    super.key,
    required this.repository,
    this.editId,
    this.replaceId,
    this.adminId,
  });

  /// Своя заявка, которую меняют, или карточка, для которой предлагают правку.
  final String? editId, replaceId;

  /// Карточка, которую администратор меняет без голосования.
  final String? adminId;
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
  bool _sent = false;
  Checked _checked = Checked.pending;
  Uint8List? _photo;
  String? _loadError;
  bool get _isNew =>
      widget.editId == null &&
      widget.replaceId == null &&
      widget.adminId == null;

  /// Номер строки на сервере, если карточку добавил житель.
  String? _adminRow;

  /// Место, про которое человек уже ответил «это другое».
  String? _notDuplicate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Draft? draft;
    try {
      if (widget.editId case final id?) {
        draft = Draft.fromJson(await _service.row('places', id));
      } else if (widget.replaceId ?? widget.adminId case final id?) {
        final p = (await widget.repository.load())
            .where((p) => p.id == id)
            .firstOrNull;
        if (p == null && widget.adminId != null) {
          throw const BackendError('not_found');
        }
        if (p != null) {
          if (widget.adminId != null && id.startsWith('user-')) {
            _adminRow = p.rowId;
          }
          draft = Draft(
            name: p.name,
            category: p.category,
            placeType: kindOf(p.category, p.typeLabel),
            address: p.address,
            lat: p.lat,
            lng: p.lng,
            phone: p.phone ?? '',
            instagram: p.instagram ?? '',
            telegram: p.telegram ?? '',
            tiktok: p.tiktok ?? '',
            whatsapp: p.whatsapp ?? '',
            website: p.website ?? '',
            description: p.description,
            replaces: p.id,
            photo: widget.adminId == null ? null : _service.photoPath(p.photo),
          );
        }
      } else {
        draft = await _service.loadDraft();
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = errorMessage(e));
      return;
    }
    if (mounted) setState(() => _draft = draft ?? Draft());
  }

  void _change(VoidCallback change) {
    setState(change);
    // Черновик хранится только для новой заявки.
    if (_isNew) _service.saveDraft(_draft);
  }

  bool get _valid {
    final d = _draft!;
    return switch (_step) {
      0 => d.name.trim().length >= 2 && d.category != null,
      // У старых карточек расположение может быть неизвестно.
      1 =>
        !_isNew && widget.editId == null ||
            d.lat != null ||
            d.address.trim().length >= 5,
      _ =>
        _instagramOk &&
            _phoneOk &&
            _telegramOk &&
            _tiktokOk &&
            _whatsappOk &&
            _websiteOk,
    };
  }

  bool get _phoneOk {
    final value = _draft!.phone.trim();
    return value.isEmpty || RegExp(r'^\+?[0-9 ()-]{5,25}$').hasMatch(value);
  }

  bool _matches(String value, String pattern) =>
      value.trim().isEmpty || RegExp(pattern).hasMatch(value.trim());
  bool get _telegramOk =>
      _matches(socialName(_draft!.telegram), r'^@?[A-Za-z0-9_]{4,32}$');
  bool get _tiktokOk =>
      _matches(socialName(_draft!.tiktok), r'^@?[A-Za-z0-9._]{2,24}$');
  bool get _whatsappOk => _matches(_draft!.whatsapp, r'^\+?[0-9 ()-]{5,25}$');
  bool get _websiteOk =>
      _matches(_draft!.website, r'^https?://[^\s<>"]{3,150}$');

  bool get _instagramOk {
    final value = socialName(_draft!.instagram);
    return value.isEmpty || RegExp(r'^@?[A-Za-z0-9._]{1,30}$').hasMatch(value);
  }

  /// Похожее по названию место; если есть точка — только поблизости.
  Place? _duplicate(List<Place> places) {
    final d = _draft!;
    if (_notDuplicate == d.name.trim()) return null;
    for (final p in places) {
      final near =
          d.lat == null ||
          (distanceTo(p, GeoPoint(d.lat!, d.lng!)) ?? double.infinity) < 0.3;
      if (near && similarName(p.name, d.name)) return p;
    }
    return null;
  }

  Future<void> _next() async {
    if (!_valid) {
      setState(() => _tried = true);
      return;
    }
    if (_step == 1 && _isNew) {
      final places = await widget.repository.load();
      if (!mounted) return;
      final same = _duplicate(places);
      if (same != null) {
        final isSame = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(S.duplicateTitle),
            content: Text(
              [
                same.name,
                tr(same.typeLabel),
                localAddress(same.address),
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(S.duplicateSame),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(S.duplicateOther),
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
        // Один ответ «это другое» закрывает вопрос для этого названия.
        _notDuplicate = _draft!.name.trim();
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
      if (_photo != null) {
        _draft!.photo = await _service.uploadPhoto(_photo!);
        _photo = null;
      }
      if (widget.adminId != null) {
        if (_adminRow != null) _draft!.replaces = null;
        await _service.adminSavePlace(_adminRow, _draft!);
        if (mounted) {
          showMessage(context, S.saved);
          Navigator.of(context).pop();
        }
        return;
      } else if (widget.editId case final id?) {
        await _service.updatePlace(id, _draft!);
        _checked = await _service.aiCheck(id);
      } else {
        _checked = await _service.submit(_draft!);
      }
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showMessage(context, errorMessage(e));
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
                  onTap: () => _change(() {
                    d.category = c;
                    if (!categoryKinds[c]!.contains(d.placeType)) {
                      d.placeType = null;
                    }
                  }),
                ),
            ],
          ),
          if (_tried && d.category == null)
            Text(S.needCategory, style: errorStyle),
          if (d.category case final category?) ...[
            const SizedBox(height: 16),
            Text(S.placeType, style: context.texts.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in categoryKinds[category]!)
                  AppChip(
                    label: tr(kindById(id)!.typeName),
                    active: d.placeType == id,
                    // Повторное нажатие снимает выбор.
                    onTap: () => _change(
                      () => d.placeType = d.placeType == id ? null : id,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(d.lat == null ? S.pickOnMap : S.pointSet, style: context.body),
          const SizedBox(height: 8),
          Raised(
            child: SizedBox(
              height: 380,
              child: KhujandMap(
                searchable: true,
                locateOnStart: _isNew,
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
            max: 25,
            keyboard: TextInputType.phone,
            error: _phoneOk ? null : S.badPhone,
          ),
          _field(
            S.fieldInstagram,
            d.instagram,
            (v) => d.instagram = v,
            max: 100,
            error: _instagramOk ? null : S.pageNameOnly,
          ),
          _field(
            S.telegramField,
            d.telegram,
            (v) => d.telegram = v,
            max: 100,
            error: _telegramOk ? null : S.badTelegram,
          ),
          _field(
            S.tiktokField,
            d.tiktok,
            (v) => d.tiktok = v,
            max: 100,
            error: _tiktokOk ? null : S.badTiktok,
          ),
          _field(
            S.whatsappField,
            d.whatsapp,
            (v) => d.whatsapp = v,
            max: 25,
            keyboard: TextInputType.phone,
            error: _whatsappOk ? null : S.badWhatsapp,
          ),
          _field(
            S.websiteField,
            d.website,
            (v) => d.website = v,
            max: 150,
            keyboard: TextInputType.url,
            error: _websiteOk ? null : S.badWebsite,
          ),
          _field(
            S.fieldDescription,
            d.description,
            (v) => d.description = v,
            lines: 3,
            max: 500,
          ),
          PhotoField(
            bytes: _photo,
            current: _service.photoUrl(d.photo),
            onPicked: (b) => setState(() {
              _photo = b;
              d.clearPhoto = false;
            }),
            onRemove: () => _change(() {
              if (_photo != null) {
                _photo = null;
              } else {
                d.photo = null;
                d.clearPhoto = true;
              }
            }),
          ),
        ],
      ),
    };
  }

  Widget _done(BuildContext context) => StateMessage(
    icon: Icons.check_circle_outline,
    title: switch (_checked) {
      Checked.published => S.onMapTitle,
      Checked.flagged => S.moderatorTitle,
      Checked.pending => S.sentTitle,
    },
    text: switch (_checked) {
      Checked.published => S.onMapText,
      Checked.flagged => S.moderatorText,
      Checked.pending => S.sentText,
    },
    actions: [
      FilledButton(
        onPressed: () => openTab(context, NavTab.review),
        child: Text(S.reviewTitle),
      ),
      OutlinedButton(
        onPressed: () => setState(() {
          _sent = false;
          _checked = Checked.pending;
          _draft = Draft();
          _step = 0;
          _tried = false;
        }),
        child: Text(S.addAnother),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final titles = [S.stepName, S.stepPlace, S.stepMore];
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: _loadError != null
                    ? Text(_loadError!, style: context.body)
                    : _draft == null
                    ? const Center(child: CircularProgressIndicator())
                    : _sent
                    ? _done(context)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              widget.adminId != null
                                  ? S.editCard
                                  : widget.editId != null
                                  ? S.editTitle
                                  : widget.replaceId != null
                                  ? S.suggestEdit
                                  : S.addPlace,
                              style: context.h2,
                            ),
                          ),
                          const LoginNotice(),
                          if (!_isNew) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.adminId != null ? S.adminNote : S.editNote,
                              style: context.body,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            S.step(_step + 1, titles[_step]),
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
                                  child: Text(S.back),
                                ),
                              FilledButton(
                                onPressed: _sending ? null : _next,
                                child: Text(
                                  _step < 2
                                      ? S.next
                                      : widget.adminId != null
                                      ? S.save
                                      : S.sendRequest,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_isNew)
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
