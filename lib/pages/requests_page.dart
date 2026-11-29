import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

/// Заявки этого устройства и что делать с каждым статусом.
class RequestsPage extends StatefulWidget {
  const RequestsPage({super.key});

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  final _service = SubmissionService.instance;
  late Future<List<MyRequest>> _future = _service.requests();

  Future<void> _refresh() async {
    try {
      final list = await _service.refreshStatuses();
      if (mounted) setState(() => _future = Future.value(list));
    } catch (_) {
      if (mounted) showMessage(context, S.errorText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: FutureBuilder(
                  future: _future,
                  builder: (context, snapshot) {
                    final list = snapshot.data;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(S.myRequests, style: context.h2),
                        ),
                        const SizedBox(height: 16),
                        if (list == null)
                          const Center(child: CircularProgressIndicator())
                        else if (list.isEmpty)
                          Text(S.noRequests, style: context.body),
                        for (final r in list ?? const <MyRequest>[])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Raised(
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.name, style: context.h3),
                                    const SizedBox(height: 4),
                                    Text(
                                      r.status.label,
                                      style: context.texts.titleMedium,
                                    ),
                                    Text(
                                      r.demo ? S.demoSentText : r.status.advice,
                                      style: context.body,
                                    ),
                                    if (r.note != null)
                                      Text(r.note!, style: context.caption),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            if (_service.connected)
                              FilledButton(
                                onPressed: _refresh,
                                child: const Text(S.refresh),
                              ),
                            OutlinedButton(
                              onPressed: () => openAddPlace(context),
                              child: const Text(S.addPlace),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
