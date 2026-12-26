import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_motion.dart';

/// App-wide theme mode controller (defaults to Light mode).
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

// =============================================================================
// 1. MODERN MINIMALIST DESIGN TOKENS
// Crisp cool-neutral canvas, borderless pure-white elevated cards,
// soft capsule pills, Plus Jakarta Sans typography, single Cobalt accent.
// =============================================================================

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfacePressed;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color inkPrimary;
  final Color onInkPrimary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color glassTint;
  final Color glassRimTop;
  final Color glassRimBottom;
  final Color auraPrimary;
  final Color auraSecondary;
  final Color cardHairline;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> navShadow;

  const AppTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfacePressed,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.inkPrimary,
    required this.onInkPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.glassTint,
    required this.glassRimTop,
    required this.glassRimBottom,
    required this.auraPrimary,
    required this.auraSecondary,
    required this.cardHairline,
    required this.cardShadow,
    required this.navShadow,
  });

  Color statusBorder(Color foreground) => foreground.withValues(alpha: 0.16);

  @override
  AppTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfacePressed,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? inkPrimary,
    Color? onInkPrimary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? glassTint,
    Color? glassRimTop,
    Color? glassRimBottom,
    Color? auraPrimary,
    Color? auraSecondary,
    Color? cardHairline,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? navShadow,
  }) =>
      AppTokens(
        canvas: canvas ?? this.canvas,
        surface: surface ?? this.surface,
        surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
        surfacePressed: surfacePressed ?? this.surfacePressed,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        borderStrong: borderStrong ?? this.borderStrong,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        inkPrimary: inkPrimary ?? this.inkPrimary,
        onInkPrimary: onInkPrimary ?? this.onInkPrimary,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        accentSoft: accentSoft ?? this.accentSoft,
        success: success ?? this.success,
        successSoft: successSoft ?? this.successSoft,
        warning: warning ?? this.warning,
        warningSoft: warningSoft ?? this.warningSoft,
        danger: danger ?? this.danger,
        dangerSoft: dangerSoft ?? this.dangerSoft,
        glassTint: glassTint ?? this.glassTint,
        glassRimTop: glassRimTop ?? this.glassRimTop,
        glassRimBottom: glassRimBottom ?? this.glassRimBottom,
        auraPrimary: auraPrimary ?? this.auraPrimary,
        auraSecondary: auraSecondary ?? this.auraSecondary,
        cardHairline: cardHairline ?? this.cardHairline,
        cardShadow: cardShadow ?? this.cardShadow,
        navShadow: navShadow ?? this.navShadow,
      );

  @override
  AppTokens lerp(covariant ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfacePressed: Color.lerp(surfacePressed, other.surfacePressed, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      onInkPrimary: Color.lerp(onInkPrimary, other.onInkPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassRimTop: Color.lerp(glassRimTop, other.glassRimTop, t)!,
      glassRimBottom: Color.lerp(glassRimBottom, other.glassRimBottom, t)!,
      auraPrimary: Color.lerp(auraPrimary, other.auraPrimary, t)!,
      auraSecondary: Color.lerp(auraSecondary, other.auraSecondary, t)!,
      cardHairline: Color.lerp(cardHairline, other.cardHairline, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      navShadow: t < 0.5 ? navShadow : other.navShadow,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTheme.lightTokens;
}

/// Static light aliases (kept for compatibility).
abstract final class AppColors {
  static const Color canvas = Color(0xFFF4F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF0F2F5);
  static const Color borderSubtle = Color(0xFFECEEF2);
  static const Color borderStrong = Color(0xFFD1D5DB);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF5A6577);

  static const Color primary = Color(0xFF0F172A);
  static const Color primarySoft = Color(0xFFF0F2F5);

  static const Color accent = Color(0xFF2563EB);
  static const Color accentSoft = Color(0xFFEFF6FF);

  static const Color success = Color(0xFF047857);
  static const Color successSoft = Color(0xFFECFDF5);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);

  static const Color purple = Color(0xFF475569);
  static const Color purpleSoft = Color(0xFFF0F2F5);

  static Color statusBorder(Color foreground) => foreground.withValues(alpha: 0.16);

  /// Restrained muted brand tint (bgSoft, fg) for UAE retail chains.
  static (Color, Color) retailerColors(String chain, {bool dark = false}) {
    final c = chain.toLowerCase();
    if (c.contains('lulu') || c.contains('emke')) {
      return dark
          ? (const Color(0xFF1E332C), const Color(0xFF57C292))
          : (const Color(0xFFECFDF5), const Color(0xFF047857));
    }
    if (c.contains('carrefour') || c.contains('maf')) {
      return dark
          ? (const Color(0xFF212D40), const Color(0xFF8CB4EC))
          : (const Color(0xFFEFF4FC), const Color(0xFF1E40AF));
    }
    if (c.contains('union')) {
      return dark
          ? (const Color(0xFF362225), const Color(0xFFE88282))
          : (const Color(0xFFFEF2F2), const Color(0xFFB91C1C));
    }
    if (c.contains('spinneys') || c.contains('waitrose')) {
      return dark
          ? (const Color(0xFF1D3232), const Color(0xFF64C9C0))
          : (const Color(0xFFF0FDFA), const Color(0xFF0F766E));
    }
    if (c.contains('nesto')) {
      return dark
          ? (const Color(0xFF342A1B), const Color(0xFFE6B15C))
          : (const Color(0xFFFFFBEB), const Color(0xFFA14807));
    }
    if (c.contains('choithrams') || c.contains('grandiose')) {
      return dark
          ? (const Color(0xFF2A2738), const Color(0xFFB8AEE8))
          : (const Color(0xFFF5F3FF), const Color(0xFF5B21B6));
    }
    return dark
        ? (const Color(0xFF2E333E), const Color(0xFFCFD5E0))
        : (surfaceMuted, textSecondary);
  }
}

// =============================================================================
// 2. TYPOGRAPHY (Plus Jakarta Sans + tabular numerals, 11.5sp floor)
// =============================================================================

abstract final class AppText {
  static const String sansFamily = 'PlusJakartaSans';
  static const String monoFamily = 'PlusJakartaSans';

  static const TextStyle display = TextStyle(
    fontFamily: sansFamily,
    fontSize: 30.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
    height: 1.12,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle heroNumber = TextStyle(
    fontFamily: sansFamily,
    fontSize: 36.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    height: 1.05,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 22.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.18,
  );

  static const TextStyle title = TextStyle(
    fontFamily: sansFamily,
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.32,
  );

  static const TextStyle bodyBold = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.38,
  );

  static const TextStyle body = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: sansFamily,
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    height: 1.42,
  );

  static const TextStyle label = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.05,
    height: 1.25,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: sansFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.25,
  );

  static const TextStyle micro = overline;

  /// Clean modern tabular numeric style (replaces harsh 90s monospace on cards).
  static const TextStyle mono = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.05,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

// =============================================================================
// 3. SPACING & MODERN SOFT GEOMETRY
// =============================================================================

abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double screenH = 16.0;
  static const double screenHExpanded = 24.0;
  static const double cardPadCompact = 14.0;
  static const double cardPad = 16.0;
  static const double sectionGap = 22.0;
  static const double itemGap = 12.0;
  static const double minTouch = 48.0;
  static const double navClearance = 104.0;
}

abstract final class AppRadius {
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 18.0;
  static const double lg = 24.0;
  static const double full = 999.0;

  static const double card = md;
  static const double inner = sm;
  static const double input = sm;
  static const double iconBox = sm;
  static const double pill = full;
  static const double sheet = lg;
}

abstract final class AppShadows {
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 16,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];
  static const List<BoxShadow> raised = <BoxShadow>[
    BoxShadow(
      color: Color(0x0E0F172A),
      blurRadius: 20,
      offset: Offset(0, -4),
    ),
  ];
}

// =============================================================================
// 4. MATERIAL 3 LIGHT & DARK THEMES
// =============================================================================

class AppTheme {
  static const AppTokens lightTokens = AppTokens(
    canvas: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEFEEF2),
    surfacePressed: Color(0xFFE4E4E9),
    borderSubtle: Color(0xFFE4E4E7),
    borderStrong: Color(0xFFD4D4D8),
    textPrimary: Color(0xFF111113),
    textSecondary: Color(0xFF52525B),
    textMuted: Color(0xFF65656F),
    inkPrimary: Color(0xFF111113),
    onInkPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF1E40AF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFEEF2FA),
    success: Color(0xFF047857),
    successSoft: Color(0xFFECFDF5),
    warning: Color(0xFFA14807),
    warningSoft: Color(0xFFFFFBEB),
    danger: Color(0xFFB91C1C),
    dangerSoft: Color(0xFFFEF2F2),
    glassTint: Color(0xA8FFFFFF),
    glassRimTop: Color(0xF5FFFFFF),
    glassRimBottom: Color(0x2A000000),
    auraPrimary: Color(0x00000000),
    auraSecondary: Color(0x00000000),
    cardHairline: Color(0x0A000000),
    cardShadow: AppShadows.card,
    navShadow: AppShadows.raised,
  );

  // Elevated warm-slate graphite dark mode (calm, layered, human — never OLED pitch-black).
  static const AppTokens darkTokens = AppTokens(
    canvas: Color(0xFF1C1F26),
    surface: Color(0xFF252932),
    surfaceSubtle: Color(0xFF2E333E),
    surfacePressed: Color(0xFF373D4A),
    borderSubtle: Color(0xFF353B48),
    borderStrong: Color(0xFF485060),
    textPrimary: Color(0xFFF1F3F7),
    textSecondary: Color(0xFFBCC4D2),
    textMuted: Color(0xFF949DB0),
    inkPrimary: Color(0xFFF1F3F7),
    onInkPrimary: Color(0xFF1C1F26),
    accent: Color(0xFF6FA3EF),
    onAccent: Color(0xFF12161E),
    accentSoft: Color(0xFF243146),
    success: Color(0xFF57C292),
    successSoft: Color(0xFF1D322C),
    warning: Color(0xFFE6B15C),
    warningSoft: Color(0xFF342A1B),
    danger: Color(0xFFE88282),
    dangerSoft: Color(0xFF362124),
    glassTint: Color(0xA62A2F3A),
    glassRimTop: Color(0x80FFFFFF),
    glassRimBottom: Color(0x24FFFFFF),
    auraPrimary: Color(0x00000000),
    auraSecondary: Color(0x00000000),
    cardHairline: Color(0x14FFFFFF),
    cardShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x2E000000),
        blurRadius: 14,
        spreadRadius: -2,
        offset: Offset(0, 4),
      ),
    ],
    navShadow: <BoxShadow>[
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 22,
        offset: Offset(0, 8),
      ),
    ],
  );

  static ThemeData get lightTheme => _buildTheme(Brightness.light, lightTokens);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark, darkTokens);

  static ThemeData _buildTheme(Brightness brightness, AppTokens t) {
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppText.sansFamily,
      extensions: [t],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: t.inkPrimary,
        onPrimary: t.onInkPrimary,
        secondary: t.accent,
        onSecondary: t.onAccent,
        secondaryContainer: t.accentSoft,
        onSecondaryContainer: t.accent,
        error: t.danger,
        onError: isDark ? const Color(0xFF1C1F26) : Colors.white,
        surface: t.surface,
        onSurface: t.textPrimary,
        onSurfaceVariant: t.textSecondary,
        surfaceContainerLowest: t.canvas,
        surfaceContainerLow: t.surface,
        surfaceContainer: t.surfaceSubtle,
        surfaceContainerHigh: t.surfacePressed,
        surfaceContainerHighest: t.surfacePressed,
        outline: t.borderSubtle,
        outlineVariant: t.borderStrong,
      ),
      scaffoldBackgroundColor: t.canvas,
      dividerColor: t.borderSubtle,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FluidPageTransitionsBuilder(),
          TargetPlatform.iOS: FluidPageTransitionsBuilder(),
          TargetPlatform.macOS: FluidPageTransitionsBuilder(),
        },
      ),
      textTheme: TextTheme(
        headlineSmall: AppText.display.copyWith(color: t.textPrimary),
        titleLarge: AppText.titleLarge.copyWith(color: t.textPrimary),
        titleMedium: AppText.title.copyWith(color: t.textPrimary),
        bodyLarge: AppText.bodyBold.copyWith(color: t.textPrimary),
        bodyMedium: AppText.body.copyWith(color: t.textPrimary),
        bodySmall: AppText.bodySmall.copyWith(color: t.textSecondary),
        labelLarge: AppText.label.copyWith(color: t.textPrimary),
        labelMedium: AppText.caption.copyWith(color: t.textMuted),
        labelSmall: AppText.overline.copyWith(color: t.textMuted),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.accent,
        selectionColor: t.accent.withValues(alpha: 0.18),
        selectionHandleColor: t.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
        titleTextStyle: AppText.titleLarge.copyWith(color: t.textPrimary),
        iconTheme: IconThemeData(color: t.textPrimary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.borderSubtle,
        thickness: 1.0,
        space: 1.0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.accentSoft,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppText.caption.copyWith(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? t.accent : t.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? t.accent : t.textMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: t.surface,
        indicatorColor: t.accentSoft,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: IconThemeData(color: t.accent, size: 22),
        unselectedIconTheme: IconThemeData(color: t.textMuted, size: 22),
        selectedLabelTextStyle: AppText.caption.copyWith(
          color: t.accent,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: AppText.caption.copyWith(color: t.textMuted),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: t.textPrimary,
        unselectedLabelColor: t.textMuted,
        labelStyle: AppText.label.copyWith(fontSize: 13.5),
        unselectedLabelStyle: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: isDark ? t.surfacePressed : t.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm - 2),
          boxShadow: isDark
              ? const <BoxShadow>[]
              : const [
                  BoxShadow(
                    color: Color(0x0F0F172A),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.65 : 0.30),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        titleTextStyle: AppText.titleLarge.copyWith(color: t.textPrimary),
        contentTextStyle: AppText.body.copyWith(color: t.textSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.inkPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        contentTextStyle: AppText.bodySmall.copyWith(
          color: t.onInkPrimary,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: t.onInkPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceSubtle,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.danger, width: 1.5),
        ),
        labelStyle: AppText.label.copyWith(color: t.textSecondary),
        hintStyle: AppText.body.copyWith(color: t.textMuted),
        helperStyle: AppText.caption.copyWith(color: t.textMuted),
        errorStyle: AppText.caption.copyWith(color: t.danger),
        prefixIconColor: t.textMuted,
        suffixIconColor: t.textMuted,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: t.inkPrimary,
          foregroundColor: t.onInkPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: AppText.bodyBold,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.surfaceSubtle,
          foregroundColor: t.textPrimary,
          minimumSize: const Size.fromHeight(AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: AppText.bodyBold,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accent,
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: AppText.label.copyWith(fontSize: 13.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? t.inkPrimary : t.surfaceSubtle;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? t.onInkPrimary : t.textSecondary;
          }),
          textStyle: const WidgetStatePropertyAll(AppText.label),
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
          foregroundColor: t.textPrimary,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: t.inkPrimary,
        headerForegroundColor: t.onInkPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.inkPrimary,
        foregroundColor: t.onInkPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }
}
