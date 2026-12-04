import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/submissions.dart';
import 'shell.dart';

/// «Пожаловаться»: причина и пояснение уходят модератору.
Future<void> openReport(BuildContext context, String kind, String item) async {
  final service = SubmissionService.instance;
  if (!service.connected) {
    showMessage(context, S.serverOff);
    return;
  }
  if (await service.currentUser() == null) {
    if (context.mounted) await Navigator.of(context).pushNamed('/account');
    return;
  }
  if (!context.mounted) return;
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _ReportDialog(kind, item),
  );
  if (sent == true && context.mounted) showMessage(context, S.reportSent);
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog(this.kind, this.item);
  final String kind, item;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _note = TextEditingController();
  String _reason = reportReasons.first;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      await SubmissionService.instance.reportItem(
        widget.kind,
        widget.item,
        _reason,
        _note.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = errorMessage(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(S.reportTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reason in reportReasons)
                ChoiceChip(
                  label: Text(S.reason(reason)),
                  selected: _reason == reason,
                  onSelected: (_) => setState(() => _reason = reason),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: S.reportNote),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.cancel),
      ),
      FilledButton(onPressed: _busy ? null : _send, child: Text(S.sendReport)),
    ],
  );
}
