import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Заставка при запуске поверх приложения: значок собирается из частей,
/// ниже — фигура Material 3 Expressive, меняющая форму.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});
  final Widget child;

  static const shown = Duration(milliseconds: 1700);
  static const fade = Duration(milliseconds: 400);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();
  Timer? _timer;
  bool _leaving = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashGate.shown, () => setState(() => _leaving = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Stack(
      children: [
        widget.child,
        if (!_gone)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _leaving,
              child: AnimatedOpacity(
                opacity: _leaving ? 0 : 1,
                duration: SplashGate.fade,
                curve: Curves.easeIn,
                onEnd: () {
                  _clock.stop();
                  setState(() => _gone = true);
                },
                child: AnimatedScale(
                  scale: _leaving ? 1.06 : 1,
                  duration: SplashGate.fade,
                  child: ExcludeSemantics(child: _screen(still)),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _screen(bool still) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF6747F8), Color(0xFF5333E6)],
      ),
    ),
    child: AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        // Секунды с запуска для сборки значка и фаза для бесконечной фигуры.
        final elapsed = _clock.lastElapsedDuration?.inMilliseconds ?? 0;
        final seconds = still ? 10.0 : elapsed / 1000;
        final phase = still ? 0.0 : _clock.value;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 240,
              height: 194,
              child: CustomPaint(painter: _LogoPainter(seconds, phase)),
            ),
            const SizedBox(height: 20),
            Text(
              S.appName,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox.square(
              dimension: 56,
              child: CustomPaint(painter: _MorphPainter(phase)),
            ),
          ],
        );
      },
    ),
  );
}

/// Доля выполненной части анимации с «пружиной» в конце.
double _spring(double seconds, double delay, [double length = 0.65]) =>
    Curves.easeOutBack.transform(((seconds - delay) / length).clamp(0.0, 1.0));

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.seconds, this.phase);
  final double seconds, phase;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;

  @override
  void paint(Canvas canvas, Size size) {
    // Рисуем в координатах значка 1024×1024.
    canvas.scale(size.width / 940);
    canvas.translate(-40, -130);

    void capsule(double t, Offset from, Offset a, Offset b, Color color) {
      if (t <= 0) return;
      canvas.save();
      canvas.translate(from.dx * (1 - t), from.dy * (1 - t));
      canvas.drawLine(a, b, _line(color, 170));
      canvas.restore();
    }

    final road = _spring(seconds, 0.2);
    capsule(
      road,
      const Offset(190, -150),
      const Offset(674, 414),
      const Offset(836, 273),
      const Color(0xFF111111),
    );
    if (seconds > 0.8) {
      for (final (a, b) in const [
        (Offset(674, 414), Offset(697, 394)),
        (Offset(744, 353), Offset(766, 333)),
        (Offset(813, 293), Offset(836, 273)),
      ]) {
        canvas.drawLine(a, b, _line(Colors.white, 20));
      }
    }

    final river = _spring(seconds, 0.32);
    capsule(
      river,
      const Offset(190, 150),
      const Offset(674, 610),
      const Offset(836, 751),
      const Color(0xFF47B7F5),
    );
    final drawn = ((seconds - 0.8) / 0.7).clamp(0.0, 1.0);
    if (drawn > 0) {
      final wave = Path()
        ..moveTo(674, 610)
        ..cubicTo(682, 662, 702, 655, 736, 660)
        ..cubicTo(770, 665, 774, 675, 779, 705)
        ..cubicTo(784, 735, 796, 750, 836, 751);
      for (final part in wave.computeMetrics()) {
        canvas.drawPath(
          part.extractPath(0, part.length * drawn),
          _line(Colors.white, 20),
        );
      }
    }

    final base = _spring(seconds, 0.45, 0.5);
    if (base > 0) {
      canvas.drawLine(
        Offset(328 - 85 * base, 810),
        Offset(328 + 85 * base, 810),
        _line(Colors.white, 51),
      );
    }

    canvas.translate(0, -260 * (1 - _spring(seconds, 0, 0.75)));
    final pin = Path()
      ..moveTo(328, 188)
      ..cubicTo(453, 188, 554, 289, 554, 414)
      ..cubicTo(554, 540, 446, 640, 360, 735)
      ..quadraticBezierTo(328, 765, 296, 735)
      ..cubicTo(210, 640, 102, 540, 102, 414)
      ..cubicTo(102, 289, 203, 188, 328, 188)
      ..close();
    canvas.drawPath(pin, Paint()..color = Colors.white);
    canvas.drawPath(
      _cookie(const Offset(328, 414), 104, 8, 0.1, phase * 2 * pi),
      Paint()..color = const Color(0xFF5B3DF5),
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.seconds != seconds || old.phase != phase;
}

/// Фигура «печенье»: [waves] волн глубиной [depth].
Path _cookie(Offset center, double r, int waves, double depth, double turn) {
  final path = Path();
  for (var i = 0; i <= 96; i++) {
    final a = i / 96 * 2 * pi;
    final radius = r * (1 + depth * cos(waves * a));
    final point = center + Offset(cos(a + turn), sin(a + turn)) * radius;
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.phase);
  final double phase;

  static const _shapes = [(8, 0.14), (4, 0.2), (0, 0.0), (6, 0.18), (2, 0.22)];

  @override
  void paint(Canvas canvas, Size size) {
    final at = phase * _shapes.length;
    final from = _shapes[at.floor() % _shapes.length];
    final to = _shapes[(at.floor() + 1) % _shapes.length];
    final t = Curves.easeInOutCubic.transform(at - at.floor());
    final center = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i <= 96; i++) {
      final a = i / 96 * 2 * pi;
      double radius((int, double) s) => (1 + s.$2 * cos(s.$1 * a)) / (1 + s.$2);
      final r = size.width / 2 * (radius(from) * (1 - t) + radius(to) * t);
      final turned = a + phase * 2 * pi;
      final point = center + Offset(cos(turned), sin(turned)) * r;
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFC8F560));
  }

  @override
  bool shouldRepaint(_MorphPainter old) => old.phase != phase;
}
