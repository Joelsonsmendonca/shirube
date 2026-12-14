import 'package:material_ui/material_ui.dart';

enum ShirubeThemeId {
  sumiOled,
  washi,
  dark,
  light,
}

/// Semantic stationery & calligraphy tokens shared across all 4 themes.
@immutable
class ShirubePalette extends ThemeExtension<ShirubePalette> {
  const ShirubePalette({
    required this.canvasBackground,
    required this.sheetSurface,
    required this.elevatedSurface,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.guideLine,
    required this.strokeGuide,
    required this.strokeUser,
    required this.strokeOverlayMatch,
    required this.accentIndigo,
    required this.hankoSeal,
    required this.streakGold,
    required this.hairline,
    required this.brightness,
  });

  final Color canvasBackground;
  final Color sheetSurface;
  final Color elevatedSurface;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color guideLine;
  final Color strokeGuide;
  final Color strokeUser;
  final Color strokeOverlayMatch;
  final Color accentIndigo;
  final Color hankoSeal;
  final Color streakGold;
  final Color hairline;
  final Brightness brightness;

  static const ShirubePalette sumiOled = ShirubePalette(
    canvasBackground: Color(0xFF000000),
    sheetSurface: Color(0xFF0E1115),
    elevatedSurface: Color(0xFF161B22),
    inkPrimary: Color(0xFFF2EFE9),
    inkSecondary: Color(0xFF8E95A0),
    guideLine: Color(0xFF262D37),
    strokeGuide: Color(0xFF3E4856),
    strokeUser: Color(0xFFF5F2EB),
    strokeOverlayMatch: Color(0xFF4CAF7D),
    accentIndigo: Color(0xFF5B8DEF),
    hankoSeal: Color(0xFFC83E37),
    streakGold: Color(0xFFD4A853),
    hairline: Color(0xFF202630),
    brightness: Brightness.dark,
  );

  static const ShirubePalette washi = ShirubePalette(
    canvasBackground: Color(0xFFF6F2E9),
    sheetSurface: Color(0xFFECE6D8),
    elevatedSurface: Color(0xFFFDFBF6),
    inkPrimary: Color(0xFF1A1918),
    inkSecondary: Color(0xFF5E5951),
    guideLine: Color(0xFFD7CEBC),
    strokeGuide: Color(0xFFB3A997),
    strokeUser: Color(0xFF1A1918),
    strokeOverlayMatch: Color(0xFF2B7A54),
    accentIndigo: Color(0xFF2E4A7D),
    hankoSeal: Color(0xFFB5352E),
    streakGold: Color(0xFFA67924),
    hairline: Color(0xFFDAD2C2),
    brightness: Brightness.light,
  );

  static const ShirubePalette standardDark = ShirubePalette(
    canvasBackground: Color(0xFF14171C),
    sheetSurface: Color(0xFF1C2128),
    elevatedSurface: Color(0xFF242B35),
    inkPrimary: Color(0xFFEEF1F5),
    inkSecondary: Color(0xFF939CA8),
    guideLine: Color(0xFF303846),
    strokeGuide: Color(0xFF4B5566),
    strokeUser: Color(0xFFEEF1F5),
    strokeOverlayMatch: Color(0xFF4EB883),
    accentIndigo: Color(0xFF5B87EB),
    hankoSeal: Color(0xFFD14B43),
    streakGold: Color(0xFFD8AE5E),
    hairline: Color(0xFF2B3340),
    brightness: Brightness.dark,
  );

  static const ShirubePalette standardLight = ShirubePalette(
    canvasBackground: Color(0xFFFFFFFF),
    sheetSurface: Color(0xFFF3F5F8),
    elevatedSurface: Color(0xFFFFFFFF),
    inkPrimary: Color(0xFF111418),
    inkSecondary: Color(0xFF57606A),
    guideLine: Color(0xFFD8DEE6),
    strokeGuide: Color(0xFFAAB4C0),
    strokeUser: Color(0xFF111418),
    strokeOverlayMatch: Color(0xFF237A4F),
    accentIndigo: Color(0xFF2B50A1),
    hankoSeal: Color(0xFFB83730),
    streakGold: Color(0xFFA8761A),
    hairline: Color(0xFFE1E6EC),
    brightness: Brightness.light,
  );

  static ShirubePalette forId(ShirubeThemeId id) {
    return switch (id) {
      ShirubeThemeId.sumiOled => sumiOled,
      ShirubeThemeId.washi => washi,
      ShirubeThemeId.dark => standardDark,
      ShirubeThemeId.light => standardLight,
    };
  }

  @override
  ShirubePalette copyWith({
    Color? canvasBackground,
    Color? sheetSurface,
    Color? elevatedSurface,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? guideLine,
    Color? strokeGuide,
    Color? strokeUser,
    Color? strokeOverlayMatch,
    Color? accentIndigo,
    Color? hankoSeal,
    Color? streakGold,
    Color? hairline,
    Brightness? brightness,
  }) {
    return ShirubePalette(
      canvasBackground: canvasBackground ?? this.canvasBackground,
      sheetSurface: sheetSurface ?? this.sheetSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      guideLine: guideLine ?? this.guideLine,
      strokeGuide: strokeGuide ?? this.strokeGuide,
      strokeUser: strokeUser ?? this.strokeUser,
      strokeOverlayMatch: strokeOverlayMatch ?? this.strokeOverlayMatch,
      accentIndigo: accentIndigo ?? this.accentIndigo,
      hankoSeal: hankoSeal ?? this.hankoSeal,
      streakGold: streakGold ?? this.streakGold,
      hairline: hairline ?? this.hairline,
      brightness: brightness ?? this.brightness,
    );
  }

  @override
  ShirubePalette lerp(ThemeExtension<ShirubePalette>? other, double t) {
    if (other is! ShirubePalette) return this;
    return ShirubePalette(
      canvasBackground:
          Color.lerp(canvasBackground, other.canvasBackground, t)!,
      sheetSurface: Color.lerp(sheetSurface, other.sheetSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      guideLine: Color.lerp(guideLine, other.guideLine, t)!,
      strokeGuide: Color.lerp(strokeGuide, other.strokeGuide, t)!,
      strokeUser: Color.lerp(strokeUser, other.strokeUser, t)!,
      strokeOverlayMatch:
          Color.lerp(strokeOverlayMatch, other.strokeOverlayMatch, t)!,
      accentIndigo: Color.lerp(accentIndigo, other.accentIndigo, t)!,
      hankoSeal: Color.lerp(hankoSeal, other.hankoSeal, t)!,
      streakGold: Color.lerp(streakGold, other.streakGold, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      brightness: t < 0.5 ? brightness : other.brightness,
    );
  }
}

class ShirubeTheme {
  static ThemeData build(ShirubeThemeId id) {
    final p = ShirubePalette.forId(id);
    final isDark = p.brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.accentIndigo,
      onPrimary: Colors.white,
      secondary: p.hankoSeal,
      onSecondary: Colors.white,
      error: p.hankoSeal,
      onError: Colors.white,
      surface: p.sheetSurface,
      onSurface: p.inkPrimary,
      outline: p.hairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvasBackground,
      fontFamily: 'NotoSansJP',
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvasBackground,
        foregroundColor: p.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.sheetSurface,
        indicatorColor: p.accentIndigo.withValues(alpha: isDark ? 0.22 : 0.14),
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(fontSize: 12, color: p.inkPrimary),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.sheetSurface,
        indicatorColor: p.accentIndigo.withValues(alpha: isDark ? 0.22 : 0.14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accentIndigo,
          // The dark themes use a light indigo, where white text is only 3.2:1.
          foregroundColor: isDark ? p.canvasBackground : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.inkPrimary,
          side: BorderSide(color: p.hairline),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

extension ShirubePaletteX on BuildContext {
  ShirubePalette get palette => Theme.of(this).extension<ShirubePalette>()!;
}
