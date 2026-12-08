import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

/// Аккаунт, проверка заявок, свои места и события, настройки.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.repository = const PlaceRepository()});
  final PlaceRepository repository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _Profile {
  const _Profile({
    this.name,
    this.email,
    this.admin = false,
    this.places = const [],
    this.events = const [],
    this.failed,
  });
  final String? name, email, failed;
  final bool admin;
  final List<Map<String, dynamic>> places, events;
}

class _ProfilePageState extends State<ProfilePage> {
  final _service = SubmissionService.instance;
  late Future<_Profile> _profile = _load();
  late Future<int> _waiting = _service.waitingCount();

  Future<_Profile> _load() async {
    final name = await _service.currentUser();
    if (name == null) return const _Profile();
    final email = await _service.currentEmail();
    final admin = await _service.isAdmin().catchError((Object _) => false);
    try {
      return _Profile(
        name: name,
        email: email,
        admin: admin,
        places: await _service.myItems('places'),
        events: await _service.myItems('events'),
      );
    } catch (e) {
      return _Profile(
        name: name,
        email: email,
        admin: admin,
        failed: errorMessage(e),
      );
    }
  }

  /// После другой страницы вход и заявки могли измениться.
  Future<void> _open(String route) async {
    await Navigator.of(context).pushNamed(route);
    if (!mounted) return;
    setState(() {
      _profile = _load();
      _waiting = _service.waitingCount();
    });
  }

  Widget _row(
    IconData icon,
    String title, {
    String? hint,
    Widget? trailing,
    required VoidCallback onTap,
  }) => ListTile(
    leading: Icon(icon, color: context.colors.accent),
    title: Text(title),
    subtitle: hint == null ? null : Text(hint),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [?trailing, const Icon(Icons.chevron_right)],
    ),
    onTap: onTap,
  );

  Widget _who(BuildContext context, _Profile p) {
    final name = p.name;
    if (name == null) {
      return Raised(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.guestHint, style: context.body),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _open('/account'),
                child: Text(S.signInOrUp),
              ),
            ],
          ),
        ),
      );
    }
    return Raised(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: context.colors.accent,
          child: Text(
            name.substring(0, 1).toUpperCase(),
            style: context.h3.copyWith(color: context.colors.onAccent),
          ),
        ),
        title: Text(name, style: context.h3),
        subtitle: p.email == null ? null : Text(p.email!),
        onTap: () => _open('/account'),
      ),
    );
  }

  static String _date(Object? iso) {
    final d = DateTime.tryParse('$iso');
    return d == null ? '' : formatDate(d.toUtc().add(AppConfig.utcOffset));
  }

  static String _placeState(Map<String, dynamic> r) {
    if (r['action'] == 'delete') return S.stateDeletion;
    if (r['status'] == 'rejected') return S.stateRejected;
    if (r['flagged'] == true) return S.stateModerator;
    if (r['status'] != 'published') return S.statePending;
    return r['verified'] == false ? S.stateUnverified : S.statePublished;
  }

  List<Widget> _mine(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> rows,
    (String, String, String?) Function(Map<String, dynamic>) describe,
  ) => [
    SectionTitle(title, small: true),
    if (rows.isEmpty) Text(S.nothingYet, style: context.caption),
    for (final (name, note, route) in rows.map(describe))
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Raised(
          child: ListTile(
            title: Text(name),
            subtitle: Text(note),
            trailing: route == null ? null : const Icon(Icons.chevron_right),
            onTap: route == null ? null : () => _open(route),
          ),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return PageShell(
      tab: NavTab.profile,
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: FutureBuilder(
                  future: _profile,
                  builder: (context, snapshot) {
                    final p = snapshot.data;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(S.profile, style: context.h2),
                        ),
                        const SizedBox(height: 16),
                        if (p == null) const Skeletons() else _who(context, p),
                        const SizedBox(height: 16),
                        Raised(
                          child: Column(
                            children: [
                              _row(
                                Icons.fact_check_outlined,
                                S.reviewRow,
                                hint: S.reviewRowHint,
                                trailing: FutureBuilder(
                                  future: _waiting,
                                  builder: (context, count) =>
                                      (count.data ?? 0) == 0
                                      ? const SizedBox.shrink()
                                      : Badge.count(
                                          count: count.data!,
                                          backgroundColor: Brand.lime,
                                          textColor: Brand.ink,
                                        ),
                                ),
                                onTap: () => _open('/review'),
                              ),
                              const Divider(height: 1),
                              _row(
                                Icons.manage_accounts_outlined,
                                S.account,
                                hint: S.accountHint,
                                onTap: () => _open('/account'),
                              ),
                              const Divider(height: 1),
                              _row(
                                Icons.settings_outlined,
                                S.settings,
                                hint: S.settingsHint,
                                onTap: () => _open('/settings'),
                              ),
                              if (p?.admin == true) ...[
                                const Divider(height: 1),
                                _row(
                                  Icons.admin_panel_settings_outlined,
                                  S.adminPanel,
                                  onTap: () => _open('/admin'),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (p?.failed != null) ...[
                          const SizedBox(height: 16),
                          Text(p!.failed!, style: context.caption),
                        ] else if (p?.name != null) ...[
                          ..._mine(
                            context,
                            S.myPlaces,
                            p!.places,
                            (r) => (
                              '${r['name']}',
                              '${_placeState(r)} · ${_date(r['created_at'])}',
                              r['action'] == 'delete'
                                  ? null
                                  : r['status'] == 'published'
                                  ? '/place/user-${r['id']}'
                                  : r['status'] == 'pending'
                                  ? '/add?edit=${r['id']}'
                                  : null,
                            ),
                          ),
                          ..._mine(context, S.myEvents, p.events, (r) {
                            final event = CityEvent.fromJson(r);
                            return (
                              event.title,
                              '${event.when} · ${r['status'] == 'published'
                                  ? S.statePublished
                                  : r['status'] == 'rejected'
                                  ? S.stateRejected
                                  : S.statePending}',
                              r['status'] == 'published'
                                  ? '/events?id=${event.id}'
                                  : '/events/add?edit=${event.id}',
                            );
                          }),
                        ],
                        const SizedBox(height: 16),
                        for (final (title, page) in [
                          (S.rules, 'terms/'),
                          (S.privacyPolicy, 'privacy/'),
                        ])
                          TextButton.icon(
                            onPressed: () => openLink(
                              context,
                              Uri.parse('${AppConfig.siteUrl}$page'),
                            ),
                            icon: const Icon(Icons.description_outlined),
                            label: Text(title),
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
