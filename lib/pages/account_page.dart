import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shell.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _service = SubmissionService.instance;
  final _login = TextEditingController();
  final _password = TextEditingController();
  String? _user;
  String? _error;
  bool _register = false;
  bool _busy = false;
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await _service.currentUser();
    if (mounted) setState(() => _user = user);
  }

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final login = _login.text.trim().toLowerCase();
    final password = _password.text;
    final error = !SubmissionService.usernameRule.hasMatch(login)
        ? S.badUsername
        : password.length < (_register ? 8 : 1)
        ? (_register ? S.weakPassword : S.needPassword)
        : null;
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _busy = true);
    try {
      await (_register ? _service.signUp : _service.signIn)(login, password);
      _password.clear();
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _signedIn(BuildContext context) => [
    Text(S.signedInAs(_user!), style: context.body),
    const SizedBox(height: 16),
    OutlinedButton(
      onPressed: () async {
        await _service.signOut();
        await _load();
      },
      child: const Text(S.signOut),
    ),
  ];

  List<Widget> _form(BuildContext context) => [
    Wrap(
      spacing: 8,
      children: [
        AppChip(
          label: S.signIn,
          active: !_register,
          onTap: () => setState(() {
            _register = false;
            _error = null;
          }),
        ),
        AppChip(
          label: S.signUp,
          active: _register,
          onTap: () => setState(() {
            _register = true;
            _error = null;
          }),
        ),
      ],
    ),
    const SizedBox(height: 16),
    TextField(
      controller: _login,
      autocorrect: false,
      maxLength: 20,
      autofillHints: const [AutofillHints.username],
      decoration: const InputDecoration(
        labelText: S.username,
        helperText: S.usernameHint,
        counterText: '',
      ),
    ),
    const SizedBox(height: 16),
    TextField(
      controller: _password,
      obscureText: _hidden,
      maxLength: 72,
      autofillHints: const [AutofillHints.password],
      onSubmitted: (_) => _send(),
      decoration: InputDecoration(
        labelText: S.password,
        helperText: _register ? S.passwordHint : null,
        helperMaxLines: 2,
        counterText: '',
        suffixIcon: IconButton(
          tooltip: S.showPassword,
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
        ),
      ),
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
      onPressed: _busy || !_service.connected ? null : _send,
      child: Text(_register ? S.createAccount : S.signIn),
    ),
    if (!_service.connected) Text(S.serverOff, style: context.caption),
  ];

  @override
  Widget build(BuildContext context) {
    return PageShell(
      children: [
        Contained(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(S.account, style: context.h2),
                    ),
                    const SizedBox(height: 16),
                    ...(_user == null ? _form(context) : _signedIn(context)),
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
