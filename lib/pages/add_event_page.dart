import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/login_notice.dart';
import '../widgets/khujand_map.dart';
import '../widgets/photo_field.dart';
import '../widgets/shell.dart';

class AddEventPage extends StatefulWidget {
  const AddEventPage({super.key, this.editId, this.adminId});

  /// Свой ивент или любой — для администратора.
  final String? editId, adminId;

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  final _title = TextEditingController();
  final _place = TextEditingController();
  final _about = TextEditingController();
  final _contact = TextEditingController();
  final _logins = TextEditingController();
  bool _closed = false;

  /// Приглашение после сохранения закрытого события.
  EventAccess? _access;
  String? _inviteError;
  DateTime? _date;
  TimeOfDay? _time;
  GeoPoint? _point;
  String? _error;
  bool _sending = false;
  bool _sent = false;
  Uint8List? _photo;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    if (_id != null) _load(_id!);
  }

  String? get _id => widget.adminId ?? widget.editId;

  Future<void> _load(String id) async {
    setState(() => _sending = true);
    try {
      final service = SubmissionService.instance;
      final event = widget.adminId != null
          ? await service.event(id)
          : CityEvent.fromJson(await service.row('events', id));
      final t = event.startsAt.toUtc().add(AppConfig.utcOffset);
      if (!mounted) return;
      setState(() {
        _title.text = event.title;
        _place.text = event.placeName;
        _about.text = event.description ?? '';
        _contact.text = event.contact ?? '';
        _closed = event.closed;
        _date = DateTime(t.year, t.month, t.day);
        _time = TimeOfDay(hour: t.hour, minute: t.minute);
        _photoPath = event.photo;
        if (event.lat != null) _point = GeoPoint(event.lat!, event.lng!);
      });
      if (event.closed) {
        final access = await service.eventAccess(id);
        if (mounted) _logins.text = access.logins.join(', ');
      }
      // Пока приглашённые не загружены, сохранять нельзя: список бы стёрся.
      if (mounted) setState(() => _sending = false);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _about.dispose();
    _contact.dispose();
    _logins.dispose();
    super.dispose();
  }

  /// Выбранные дата и время считаются временем Худжанда.
  DateTime? get _startsAt {
    final d = _date, t = _time;
    if (d == null || t == null) return null;
    return DateTime.utc(
      d.year,
      d.month,
      d.day,
      t.hour,
      t.minute,
    ).subtract(AppConfig.utcOffset);
  }

  Future<void> _send() async {
    final starts = _startsAt;
    final error = _title.text.trim().length < 3
        ? S.needEventTitle
        : starts == null ||
              (_id == null && starts.isBefore(DateTime.now().toUtc()))
        ? S.needEventTime
        : _place.text.trim().length < 2
        ? S.needEventPlace
        : null;
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _sending = true);
    try {
      if (_photo != null) {
        _photoPath = await SubmissionService.instance.uploadPhoto(_photo!);
        _photo = null;
      }
      final id = await SubmissionService.instance.saveEvent(
        id: _id,
        contact: _contact.text.trim(),
        closed: _closed,
        asAdmin: widget.adminId != null,
        photo: _photoPath,
        title: _title.text.trim(),
        startsAt: starts!,
        placeName: _place.text.trim(),
        description: _about.text.trim(),
        lat: _point?.lat,
        lng: _point?.lng,
      );
      // Список приглашённых меняет только автор из своей формы.
      if (_closed && widget.adminId == null && id.isNotEmpty) {
        try {
          _access = await SubmissionService.instance.setInvites(
            id,
            parseLogins(_logins.text),
          );
        } catch (e) {
          // Ивент уже сохранён: приглашения можно поправить позже.
          _inviteError = errorMessage(e);
        }
      }
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int max, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: controller,
      maxLength: max,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        alignLabelWithHint: true,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: NavTab.events,
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: _sent
                    ? StateMessage(
                        icon: Icons.check_circle_outline,
                        title: S.eventSaved,
                        text:
                            _inviteError ??
                            (_closed ? S.privateSaved : S.eventSavedText),
                        actions: [
                          if (_access case final access?) ...[
                            SelectableText(access.link),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: access.link),
                                );
                                if (context.mounted) {
                                  showMessage(context, S.linkCopied);
                                }
                              },
                              icon: const Icon(Icons.link),
                              label: Text(S.copyLink),
                            ),
                            if (access.unknown.isNotEmpty)
                              Text(S.unknownLogins(access.unknown.join(', '))),
                          ],
                          FilledButton(
                            onPressed: () => openTab(context, NavTab.events),
                            child: Text(S.events),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              _id == null ? S.addEvent : S.editEvent,
                              style: context.h2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const LoginNotice(),
                          Text(S.whoSees, style: context.texts.titleMedium),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AppChip(
                                label: S.publicEvent,
                                icon: Icons.public,
                                active: !_closed,
                                onTap: () => setState(() => _closed = false),
                              ),
                              AppChip(
                                label: S.privateEvent,
                                icon: Icons.lock_outline,
                                active: _closed,
                                onTap: () => setState(() => _closed = true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_closed && widget.adminId == null) ...[
                            _field(_logins, S.friendLogins, 2500, lines: 2),
                            Text(S.loginsNote, style: context.caption),
                            const SizedBox(height: 16),
                          ],
                          _field(_title, S.fieldName, 100),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.event),
                                label: Text(
                                  _date == null
                                      ? S.pickDate
                                      : formatDate(_date!),
                                ),
                                onPressed: () async {
                                  final now = DateTime.now();
                                  final date = await showDatePicker(
                                    context: context,
                                    firstDate: now,
                                    lastDate: now.add(
                                      const Duration(days: 360),
                                    ),
                                    initialDate: _date ?? now,
                                  );
                                  if (date != null && mounted) {
                                    setState(() => _date = date);
                                  }
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.schedule),
                                label: Text(
                                  _time?.format(context) ?? S.pickTime,
                                ),
                                onPressed: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime:
                                        _time ??
                                        const TimeOfDay(hour: 18, minute: 0),
                                  );
                                  if (time != null && mounted) {
                                    setState(() => _time = time);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _field(_place, S.eventPlace, 120),
                          _field(_contact, S.organizerContact, 100),
                          _field(_about, S.fieldDescription, 800, lines: 3),
                          Text(S.pickOnMapOptional, style: context.body),
                          const SizedBox(height: 8),
                          Raised(
                            child: SizedBox(
                              height: 380,
                              child: KhujandMap(
                                searchable: true,
                                locateOnStart: _id == null,
                                picked: _point,
                                onPick: (p) => setState(() => _point = p),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          PhotoField(
                            bytes: _photo,
                            current: SubmissionService.instance.photoUrl(
                              _photoPath,
                            ),
                            onPicked: (b) => setState(() => _photo = b),
                            onRemove: () => setState(() {
                              if (_photo != null) {
                                _photo = null;
                              } else {
                                _photoPath = null;
                              }
                            }),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: context.body.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _sending ? null : _send,
                            child: Text(_id == null ? S.publish : S.save),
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
