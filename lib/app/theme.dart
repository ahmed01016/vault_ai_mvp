import 'package:flutter/material.dart';

/// Colour tokens for the Vault AI look: deep navy background, violet to blue
/// gradient accents, glassy cards with soft glows.
class Palette {
  const Palette({
    required this.brightness,
    required this.bg,
    required this.bgSoft,
    required this.surface,
    required this.surfaceAlt,
    required this.stroke,
    required this.text,
    required this.textDim,
    required this.primary,
    required this.secondary,
    required this.success,
    required this.warn,
    required this.danger,
    required this.shadow,
  });

  final Brightness brightness;
  final Color bg;
  final Color bgSoft;
  final Color surface;
  final Color surfaceAlt;
  final Color stroke;
  final Color text;
  final Color textDim;
  final Color primary;
  final Color secondary;
  final Color success;
  final Color warn;
  final Color danger;
  final Color shadow;

  bool get isDark => brightness == Brightness.dark;

  static const dark = Palette(
    brightness: Brightness.dark,
    bg: Color(0xFF070B16),
    bgSoft: Color(0xFF0B1120),
    surface: Color(0xFF111829),
    surfaceAlt: Color(0xFF161E33),
    stroke: Color(0x1FFFFFFF),
    text: Color(0xFFEAF0FF),
    textDim: Color(0xFF97A3C0),
    primary: Color(0xFF7B5CFF),
    secondary: Color(0xFF3E7BFA),
    success: Color(0xFF2FD08A),
    warn: Color(0xFFF5A524),
    danger: Color(0xFFFF5C7A),
    shadow: Color(0xFF7B5CFF),
  );

  static const light = Palette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F6FC),
    bgSoft: Color(0xFFEAEFFA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F4FB),
    stroke: Color(0x14000000),
    text: Color(0xFF101828),
    textDim: Color(0xFF667090),
    primary: Color(0xFF6B4EFF),
    secondary: Color(0xFF2F6BFF),
    success: Color(0xFF12A56B),
    warn: Color(0xFFC77700),
    danger: Color(0xFFE23A5A),
    shadow: Color(0xFF6B4EFF),
  );

  LinearGradient get accentGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [primary, secondary],
  );

  LinearGradient get screenGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: isDark
        ? [const Color(0xFF0A1020), bg, const Color(0xFF06090F)]
        : [const Color(0xFFFBFCFF), bg, const Color(0xFFEDF1FB)],
  );

  Color get cardFill => isDark ? const Color(0xFF111829) : Colors.white;

  List<BoxShadow> glow({double alpha = 0.35, double blur = 40, double y = 14}) => [
    BoxShadow(
      color: primary.withValues(alpha: isDark ? alpha : alpha * 0.35),
      blurRadius: blur,
      offset: Offset(0, y),
    ),
  ];

  List<BoxShadow> get softShadow => isDark
      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))]
      : [BoxShadow(color: const Color(0xFF1B2A4A).withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 10))];
}

extension PaletteContext on BuildContext {
  Palette get p => Theme.of(this).extension<PaletteToken>()?.palette ?? Palette.dark;
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}

class PaletteToken extends ThemeExtension<PaletteToken> {
  const PaletteToken(this.palette);

  final Palette palette;

  @override
  PaletteToken copyWith({Palette? palette}) => PaletteToken(palette ?? this.palette);

  @override
  PaletteToken lerp(ThemeExtension<PaletteToken>? other, double t) {
    if (other is! PaletteToken) return this;
    return t < 0.5 ? this : other;
  }
}

const String kFontLatin = 'Poppins';
const String kFontArabic = 'Almarai';

ThemeData buildTheme(Palette p) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    fontFamily: kFontLatin,
    fontFamilyFallback: const [kFontArabic, 'Roboto', 'sans-serif'],
    scaffoldBackgroundColor: p.bg,
    splashFactory: InkSparkle.splashFactory,
    extensions: [PaletteToken(p)],
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
      primary: p.primary,
      secondary: p.secondary,
      surface: p.surface,
      error: p.danger,
    ),
  );

  TextStyle title(double size, {FontWeight w = FontWeight.w700, Color? color}) => TextStyle(
    fontSize: size,
    fontWeight: w,
    color: color ?? p.text,
    height: 1.35,
    letterSpacing: -0.2,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: p.text, displayColor: p.text)
        .copyWith(
          headlineLarge: title(30),
          headlineMedium: title(24),
          headlineSmall: title(20),
          titleLarge: title(18),
          titleMedium: title(15, w: FontWeight.w600),
          titleSmall: title(13, w: FontWeight.w600),
          bodyLarge: TextStyle(fontSize: 15, color: p.text, height: 1.5),
          bodyMedium: TextStyle(fontSize: 13.5, color: p.text, height: 1.5),
          bodySmall: TextStyle(fontSize: 12, color: p.textDim, height: 1.45),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: p.text,
      titleTextStyle: title(19),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? const Color(0xFF1B2540) : const Color(0xFF15213B),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.isDark ? const Color(0xFF141C30) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: title(18),
      contentTextStyle: TextStyle(fontSize: 14, color: p.textDim, height: 1.55),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.isDark ? const Color(0xFF0E1526) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.isDark ? const Color(0xFF0D1424) : const Color(0xFFF4F6FC),
      hintStyle: TextStyle(color: p.textDim, fontSize: 13.5),
      labelStyle: TextStyle(color: p.textDim, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.stroke),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.stroke),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.primary.withValues(alpha: 0.85), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.danger.withValues(alpha: 0.7)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.danger, width: 1.4),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.primary,
      inactiveTrackColor: p.primary.withValues(alpha: 0.18),
      thumbColor: Colors.white,
      overlayColor: p.primary.withValues(alpha: 0.16),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : p.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.primary : p.surfaceAlt,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dividerTheme: DividerThemeData(color: p.stroke, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: p.surfaceAlt,
      side: BorderSide(color: p.stroke),
      labelStyle: TextStyle(fontSize: 12.5, color: p.text, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
  );
}
