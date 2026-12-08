import 'package:material_ui/material_ui.dart';

import '../services/submissions.dart';

/// Ближайшие события с точкой и число участников. Без сервера список пуст.
class MapEvents extends StatefulWidget {
  const MapEvents({super.key, required this.builder});
  final Widget Function(List<CityEvent> events, Map<String, int> counts)
  builder;

  @override
  State<MapEvents> createState() => _MapEventsState();
}

class _MapEventsState extends State<MapEvents> {
  List<CityEvent> _events = const [];
  Map<String, int> _counts = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = SubmissionService.instance;
    try {
      final events = [
        for (final e in await service.events())
          if (e.lat != null) e,
      ];
      if (!mounted) return;
      setState(() => _events = events);
      final stats = await service.eventStats([for (final e in events) e.id]);
      if (!mounted) return;
      setState(
        () => _counts = {for (final e in stats.entries) e.key: e.value.count},
      );
    } catch (_) {
      // Карта работает и без событий.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(_events, _counts);
}
