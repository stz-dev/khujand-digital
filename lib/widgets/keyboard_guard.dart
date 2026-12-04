import 'package:material_ui/material_ui.dart';

/// Некоторые телефоны после закрытия клавиатуры (свернули приложение,
/// закрылась клавиатура пароля) продолжают сообщать её высоту, и внизу
/// остаётся пустая полоса. Клавиатура нужна только полю ввода: пока ни одно
/// не выбрано, место под неё не оставляется.
class KeyboardGuard extends StatefulWidget {
  const KeyboardGuard({super.key, required this.child});
  final Widget child;

  @override
  State<KeyboardGuard> createState() => _KeyboardGuardState();
}

class _KeyboardGuardState extends State<KeyboardGuard> {
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_check);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final focused = FocusManager.instance.primaryFocus?.context;
    final typing =
        focused != null &&
        focused.mounted &&
        focused.findAncestorStateOfType<EditableTextState>() != null;
    if (typing != _typing && mounted) setState(() => _typing = typing);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: _typing ? media : media.removeViewInsets(removeBottom: true),
      child: widget.child,
    );
  }
}
