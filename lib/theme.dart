import 'package:material_ui/material_ui.dart';

/// Цвета, зависящие от темы.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.line,
    required this.text,
    required this.text2,
    required this.accent,
    required this.accentHover,
    required this.onAccent,
  });

  final Color bg, surface, line, text, text2, accent, accentHover, onAccent;

  static const light = Palette(
    bg: Color(0xFFFAF9F6),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFE4E2DC),
    text: Color(0xFF14161F),
    text2: Color(0xFF4A5064),
    accent: Color(0xFF5B3DF5),
    accentHover: Color(0xFF4527D1),
    onAccent: Color(0xFFFFFFFF),
  );

  static const dark = Palette(
    bg: Color(0xFF0F1117),
    surface: Color(0xFF181B24),
    line: Color(0xFF2A2F3C),
    text: Color(0xFFF2F1ED),
    text2: Color(0xFFAEB4C6),
    accent: Color(0xFFA996FF),
    accentHover: Color(0xFFBFB1FF),
    onAccent: Color(0xFF0F1117),
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Цвета, одинаковые в обеих темах.
abstract final class Brand {
  static const lime = Color(0xFFC8F560);
  static const ink = Color(0xFF14161F);
  static const ink2 = Color(0xFF4A5064);
  static const violet = Color(0xFF5B3DF5);
  static const lavender = Color(0xFFE5DEFF);
  static const peach = Color(0xFFFFDDCC);
  static const mint = Color(0xFFD3F2E3);
  static const sky = Color(0xFFD6ECFF);
  static const sand = Color(0xFFFFE9B3);
}

abstract final class Radii {
  static const s = 12.0;
  static const m = 20.0;
  static const l = 32.0;
}

abstract final class Motion {
  static const duration = Duration(milliseconds: 220);
  static const curve = Cubic(0.2, 0.8, 0.2, 1);
}

abstract final class Layout {
  static const container = 1200.0;
  static const phoneBelow = 600.0;
  static const desktopFrom = 1024.0;
}

extension ThemeContext on BuildContext {
  Palette get colors => Theme.of(this).extension<Palette>()!;
  TextTheme get texts => Theme.of(this).textTheme;
  bool get isPhone => MediaQuery.sizeOf(this).width < Layout.phoneBelow;
  bool get isDesktop => MediaQuery.sizeOf(this).width >= Layout.desktopFrom;

  /// Плавный размер между телефоном (360) и ПК (1200).
  double fluid(double min, double max) {
    final t = ((MediaQuery.sizeOf(this).width - 360) / (Layout.container - 360))
        .clamp(0.0, 1.0);
    return min + (max - min) * t;
  }

  Color get shadowColor => Theme.of(this).brightness == Brightness.dark
      ? const Color(0x99000000)
      : const Color(0x4014161F);

  /// Объём без нагрузки: грань без размытия и одна небольшая тень.
  List<BoxShadow> get volume {
    final dark = Theme.of(this).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: dark ? const Color(0xFF07080C) : const Color(0xFFE0DDD4),
        offset: const Offset(0, 3),
      ),
      BoxShadow(
        color: dark ? const Color(0x66000000) : const Color(0x1414161F),
        offset: const Offset(0, 10),
        blurRadius: 18,
      ),
    ];
  }

  TextStyle get h1 => texts.displayLarge!.copyWith(fontSize: fluid(36, 80));
  TextStyle get h2 => texts.displayMedium!.copyWith(fontSize: fluid(28, 48));
  TextStyle get h3 => texts.titleLarge!.copyWith(fontSize: fluid(20, 24));
  TextStyle get body => texts.bodyLarge!.copyWith(fontSize: fluid(16, 18));
  TextStyle get caption => texts.labelMedium!;
}

ThemeData buildTheme(
  Brightness brightness, [
  TextTheme Function(TextTheme)? fontTheme,
]) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;

  TextStyle style(
    double size,
    FontWeight weight, {
    Color? color,
    double h = 1.4,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color ?? p.text,
    height: h,
    letterSpacing: size >= 28 ? -0.02 * size : 0,
  );

  var textTheme = TextTheme(
    displayLarge: style(80, FontWeight.w800, h: 1.08),
    displayMedium: style(48, FontWeight.w700, h: 1.15),
    titleLarge: style(24, FontWeight.w600, h: 1.25),
    titleMedium: style(18, FontWeight.w600),
    bodyLarge: style(18, FontWeight.w400, h: 1.5),
    bodyMedium: style(16, FontWeight.w400, h: 1.5),
    labelLarge: style(16, FontWeight.w600),
    labelMedium: style(14, FontWeight.w500, color: p.text2),
  );
  if (fontTheme != null) textTheme = fontTheme(textTheme);

  const pill = StadiumBorder();
  final buttonText = textTheme.labelLarge!;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: p.bg,
    textTheme: textTheme,
    extensions: [p],
    focusColor: p.accent.withValues(alpha: 0.22),
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: Brand.violet,
          brightness: brightness,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.onAccent,
          surface: p.surface,
          onSurface: p.text,
          outline: p.line,
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(52, 52),
        shape: pill,
        elevation: 3,
        shadowColor: p.accent,
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(52, 52),
        shape: pill,
        side: BorderSide(color: p.line, width: 1.5),
        foregroundColor: p.text,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: p.text,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.s),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.s),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.s),
        borderSide: BorderSide(color: p.accent, width: 2),
      ),
    ),
  );
}
