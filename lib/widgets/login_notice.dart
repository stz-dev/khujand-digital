import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import 'common.dart';

/// Показывается тем, кто ещё не вошёл: добавлять и голосовать могут только свои.
class LoginNotice extends StatefulWidget {
  const LoginNotice({super.key});

  @override
  State<LoginNotice> createState() => _LoginNoticeState();
}

class _LoginNoticeState extends State<LoginNotice> {
  final _service = SubmissionService.instance;
  late Future<String?> _user = _service.currentUser();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _user,
    builder: (context, snapshot) {
      if (!_service.connected ||
          snapshot.connectionState != ConnectionState.done ||
          snapshot.data != null) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Raised(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.needLogin, style: context.body),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () async {
                    await Navigator.of(context).pushNamed('/account');
                    if (mounted) {
                      setState(() {
                        _user = _service.currentUser();
                      });
                    }
                  },
                  child: const Text(S.signInOrUp),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
