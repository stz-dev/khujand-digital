import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/location.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final _service = SubmissionService.instance;
  late Future<List<CityEvent>> _future = _service.events();
  late final _me = _service.myId();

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
                      label: const Text(S.addEvent),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _future = _service.events();
                      }),
                      child: const Text(S.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FutureBuilder(
                  future: _future,
                  builder: (context, snapshot) {
                    if (!_service.connected) {
                      return Text(S.serverOff, style: context.body);
                    }
                    if (snapshot.hasError) {
                      return Text(S.errorText, style: context.body);
                    }
                    final list = snapshot.data;
                    if (list == null) return const Skeletons();
                    if (list.isEmpty) {
                      return Text(S.noEvents, style: context.body);
                    }
                    return FutureBuilder(
                      future: _me,
                      builder: (context, me) => CardGrid(
                        children: [
                          for (final e in list)
                            _EventCard(
                              e,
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

class _EventCard extends StatelessWidget {
  const _EventCard(this.event, {required this.mine});
  final CityEvent event;
  final bool mine;

  @override
  Widget build(BuildContext context) {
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
                  category: Category.space,
                  art: 'learn',
                  photo: SubmissionService.instance.photoUrl(event.photo),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(event.when, style: context.caption),
            const SizedBox(height: 8),
            Text(event.title, style: context.h3),
            const SizedBox(height: 4),
            Text(event.placeName, style: context.body),
            if (event.description != null) ...[
              const SizedBox(height: 8),
              Text(event.description!, style: context.texts.bodyMedium),
            ],
            if (event.lat != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    openLink(context, routeUri(event.lat!, event.lng!)),
                icon: const Icon(Icons.directions_outlined),
                label: const Text(S.route),
              ),
            ],
            if (mine) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed('/events/add?edit=${event.id}'),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(S.edit),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
