import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../services/push.dart';
import '../services/submissions.dart';
import '../theme.dart';
import '../widgets/captcha.dart';
import '../widgets/common.dart';
import '../widgets/community.dart';
import '../widgets/shell.dart';

enum _Mode { signIn, signUp, code, forgot, reset }

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _service = SubmissionService.instance;
  final _login = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _newEmail = TextEditingController();
  final _newPassword = TextEditingController();
  _Mode _mode = _Mode.signIn;
  String? _user, _mail, _error;

  /// Почта, на которую ушёл код.
  String _address = '';
  String? _pendingEmail;
  bool _agree = false;
  bool _blocked = false;
  bool _busy = false;
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await _service.currentUser();
    final mail = await _service.currentEmail();
    if (!mounted) return;
    setState(() {
      _user = user;
      _mail = mail;
    });
    if (user == null) return;
    try {
      final blocked = await _service.isBlocked();
      if (mounted) setState(() => _blocked = blocked);
    } catch (_) {
      // Без связи или до обновления базы пометки нет.
    }
  }

  @override
  void dispose() {
    for (final c in [
      _login,
      _email,
      _code,
      _password,
      _newEmail,
      _newPassword,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _show(_Mode mode) => setState(() {
    _mode = mode;
    _error = null;
  });

  /// Чего не хватает в форме; null — всё заполнено.
  String? _problem(String email) {
    final password = _password.text;
    final code = _code.text.trim();
    if (_mode == _Mode.signUp &&
        !SubmissionService.usernameRule.hasMatch(
          _login.text.trim().toLowerCase(),
        )) {
      return S.badUsername;
    }
    if ((_mode == _Mode.signUp || _mode == _Mode.forgot) &&
        !emailRule.hasMatch(email)) {
      return S.badEmail;
    }
    if (_mode == _Mode.signIn &&
        !emailRule.hasMatch(email) &&
        !SubmissionService.usernameRule.hasMatch(email)) {
      return S.needLoginOrEmail;
    }
    if ((_mode == _Mode.code || _mode == _Mode.reset) &&
        !codeRule.hasMatch(code)) {
      return S.needCode;
    }
    if (_mode == _Mode.signIn && password.isEmpty) return S.needPassword;
    if ((_mode == _Mode.signUp || _mode == _Mode.reset) &&
        password.length < 8) {
      return S.weakPassword;
    }
    if (_mode == _Mode.signUp && !_agree) return S.needAgree;
    return null;
  }

  /// Выполняет запрос, показывая занятость и понятную ошибку.
  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
      // Вход с неподтверждённой почтой: даём ввести код.
      if (mounted &&
          _mode == _Mode.signIn &&
          e is BackendError &&
          e.code == 'confirm_email') {
        setState(() {
          _address = SubmissionService.toEmail(
            _email.text.trim().toLowerCase(),
          );
          _mode = _Mode.code;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _entered() async {
    _password.clear();
    _code.clear();
    _mode = _Mode.signIn;
    await _load();
    await Push.register();
  }

  Future<void> _send() async {
    final email = _email.text.trim().toLowerCase();
    final problem = _problem(email);
    setState(() => _error = problem);
    if (problem != null) return;
    await _run(() async {
      switch (_mode) {
        case _Mode.signIn:
          final pass = await askCaptcha(context);
          if (pass == null) return;
          await _service.signIn(email, _password.text, captcha: pass);
          await _entered();
        case _Mode.signUp:
          final pass = await askCaptcha(context);
          if (pass == null) return;
          _address = email;
          final needCode = await _service.register(
            _login.text.trim().toLowerCase(),
            email,
            _password.text,
            captcha: pass,
          );
          if (needCode) {
            _show(_Mode.code);
          } else {
            await _entered();
          }
        case _Mode.code:
          await _service.verifyCode('signup', _address, _code.text.trim());
          await _entered();
        case _Mode.forgot:
          final pass = await askCaptcha(context);
          if (pass == null) return;
          _address = email;
          await _service.recover(email, captcha: pass);
          _password.clear();
          _show(_Mode.reset);
        case _Mode.reset:
          // Код одноразовый: если не подошёл только пароль, повторять не нужно.
          if (await _service.currentUser() == null) {
            await _service.verifyCode('recovery', _address, _code.text.trim());
          }
          await _service.setPassword(_password.text);
          await _entered();
      }
    });
  }

  Future<void> _resend() => _run(() async {
    final pass = await askCaptcha(context);
    if (pass == null) return;
    await _service.resendSignup(_address, captcha: pass);
    if (mounted) showMessage(context, S.codeSent);
  });

  Future<void> _linkEmail() async {
    final email = _newEmail.text.trim().toLowerCase();
    if (!emailRule.hasMatch(email)) {
      setState(() => _error = S.badEmail);
      return;
    }
    await _run(() async {
      if (_pendingEmail == email) {
        await _service.verifyCode('email_change', email, _code.text.trim());
        _pendingEmail = null;
        _newEmail.clear();
        _code.clear();
        await _load();
        if (mounted) showMessage(context, S.emailLinked);
      } else {
        await _service.changeEmail(email);
        setState(() => _pendingEmail = email);
        if (mounted) showMessage(context, S.codeSent);
      }
    });
  }

  Future<void> _changePassword() async {
    if (_newPassword.text.length < 8) {
      setState(() => _error = S.weakPassword);
      return;
    }
    await _run(() async {
      await _service.setPassword(_newPassword.text);
      _newPassword.clear();
      if (mounted) showMessage(context, S.passwordChanged);
    });
  }

  Future<void> _delete() async {
    if (!await confirm(context, S.deleteAccountQuestion)) return;
    await _run(() async {
      await _service.deleteAccount();
      _blocked = false;
      await _load();
      if (mounted) showMessage(context, S.accountDeleted);
    });
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? helper,
    int max = 100,
    bool secret = false,
    TextInputType? keyboard,
    Iterable<String>? hints,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: controller,
      autocorrect: false,
      obscureText: secret && _hidden,
      maxLength: max,
      keyboardType: keyboard,
      autofillHints: hints,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        counterText: '',
        suffixIcon: secret
            ? IconButton(
                tooltip: S.showPassword,
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
              )
            : null,
      ),
    ),
  );

  Widget _errorText(BuildContext context) => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _error!,
            style: context.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        );

  Widget _legal() => Wrap(
    spacing: 8,
    children: [
      for (final (title, page) in [
        (S.rules, 'terms/'),
        (S.privacyPolicy, 'privacy/'),
      ])
        TextButton(
          onPressed: () =>
              openLink(context, Uri.parse('${AppConfig.siteUrl}$page')),
          child: Text(title),
        ),
    ],
  );

  List<Widget> _signedIn(BuildContext context) => [
    Text(S.signedInAs(_user!), style: context.body),
    if (_blocked)
      Text(
        S.youAreBlocked,
        style: context.body.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    const SizedBox(height: 12),
    OutlinedButton(
      onPressed: () async {
        await _service.signOut();
        await _load();
        await Push.register();
      },
      child: Text(S.signOut),
    ),
    SectionTitle(S.email, small: true),
    Text(_mail ?? S.noEmailLinked, style: context.body),
    const SizedBox(height: 12),
    _field(_newEmail, S.newEmail, keyboard: TextInputType.emailAddress),
    if (_pendingEmail != null)
      _field(_code, S.emailCode, max: 10, keyboard: TextInputType.number),
    OutlinedButton(
      onPressed: _busy ? null : _linkEmail,
      child: Text(_pendingEmail == null ? S.getCode : S.confirmCode),
    ),
    SectionTitle(S.newPasswordTitle, small: true),
    _field(_newPassword, S.newPasswordTitle, max: 72, secret: true),
    OutlinedButton(
      onPressed: _busy ? null : _changePassword,
      child: Text(S.changePassword),
    ),
    SectionTitle(S.accountDeletion, small: true),
    Text(S.deleteAccountNote, style: context.caption),
    const SizedBox(height: 8),
    TextButton.icon(
      onPressed: _busy ? null : _delete,
      icon: const Icon(Icons.delete_forever_outlined),
      label: Text(S.deleteAccount),
    ),
    _errorText(context),
    _legal(),
  ];

  List<Widget> _form(BuildContext context) {
    final withCode = _mode == _Mode.code || _mode == _Mode.reset;
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          AppChip(
            label: S.signIn,
            active: _mode == _Mode.signIn,
            onTap: () => _show(_Mode.signIn),
          ),
          AppChip(
            label: S.signUp,
            active: _mode == _Mode.signUp || _mode == _Mode.code,
            onTap: () => _show(_Mode.signUp),
          ),
          AppChip(
            label: S.forgotPassword,
            active: _mode == _Mode.forgot || _mode == _Mode.reset,
            onTap: () => _show(_Mode.forgot),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (_mode == _Mode.code) ...[
        Text(S.codeIntro, style: context.body),
        const SizedBox(height: 12),
      ],
      if (_mode == _Mode.forgot) ...[
        Text(S.forgotIntro, style: context.body),
        const SizedBox(height: 12),
      ],
      if (_mode == _Mode.reset) ...[
        Text(S.resetIntro, style: context.body),
        const SizedBox(height: 12),
      ],
      if (_mode == _Mode.signUp)
        _field(_login, S.username, helper: S.usernameHint, max: 20),
      if (!withCode)
        _field(
          _email,
          _mode == _Mode.signIn ? S.emailOrLogin : S.email,
          keyboard: TextInputType.emailAddress,
          hints: const [AutofillHints.email],
        ),
      if (withCode)
        _field(_code, S.emailCode, max: 10, keyboard: TextInputType.number),
      if (_mode != _Mode.code && _mode != _Mode.forgot)
        _field(
          _password,
          _mode == _Mode.reset ? S.newPasswordTitle : S.password,
          helper: _mode == _Mode.signIn ? null : S.passwordHint,
          max: 72,
          secret: true,
          hints: const [AutofillHints.password],
        ),
      if (_mode == _Mode.signUp)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          title: Text(S.agree),
        ),
      _errorText(context),
      FilledButton(
        onPressed: _busy || !_service.connected ? null : _send,
        child: Text(switch (_mode) {
          _Mode.signIn => S.signIn,
          _Mode.signUp => S.createAccount,
          _Mode.code => S.confirmCode,
          _Mode.forgot => S.getCode,
          _Mode.reset => S.changePassword,
        }),
      ),
      if (_mode == _Mode.code)
        TextButton(
          onPressed: _busy ? null : _resend,
          child: Text(S.resendCode),
        ),
      if (!_service.connected) Text(S.serverOff, style: context.caption),
      const SizedBox(height: 8),
      _legal(),
    ];
  }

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
