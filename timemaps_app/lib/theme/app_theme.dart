import 'package:flutter/material.dart';

/// App-wide theme mode controller (defaults to system light/dark preference).
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

// =============================================================================
// 1. SWISS WARM-STONE DESIGN TOKENS (Matched to server/public/index.html)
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
  });

  Color statusBorder(Color foreground) => foreground.withOpacity(0.22);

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
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTheme.lightTokens;
}

/// Static light aliases (for legacy callers transitioning to `context.tokens`).
abstract final class AppColors {
  static const Color canvas = Color(0xFFF9F9F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF3F3F1);
  static const Color borderSubtle = Color(0xFFE4E4DF);
  static const Color borderStrong = Color(0xFFD1D1C8);

  static const Color textPrimary = Color(0xFF1A1A17);
  static const Color textSecondary = Color(0xFF525248);
  static const Color textMuted = Color(0xFF68685E);

  static const Color primary = Color(0xFF1A1A17);
  static const Color primarySoft = Color(0xFFF3F3F1);

  static const Color accent = Color(0xFF1E40AF);
  static const Color accentSoft = Color(0xFFEFF6FF);

  static const Color success = Color(0xFF047857);
  static const Color successSoft = Color(0xFFECFDF5);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);

  // Neutral alias kept for backwards compatibility (replaces decorative purple).
  static const Color purple = Color(0xFF525248);
  static const Color purpleSoft = Color(0xFFF3F3F1);

  static Color statusBorder(Color foreground) => foreground.withOpacity(0.22);

  static (Color, Color) retailerColors(String chain) => (surfaceMuted, textSecondary);
}

// =============================================================================
// 2. TYPOGRAPHY (IBM Plex Sans + JetBrains Mono, 11sp Hard Floor)
// =============================================================================

abstract final class AppText {
  static const String sansFamily = 'IBMPlexSans';
  static const String monoFamily = 'JetBrainsMono';

  static const TextStyle display = TextStyle(
    fontFamily: sansFamily,
    fontSize: 22.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.25,
  );

  static const TextStyle title = TextStyle(
    fontFamily: sansFamily,
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.3,
  );

  static const TextStyle bodyBold = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    height: 1.4,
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
    height: 1.4,
  );

  static const TextStyle label = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.25,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: sansFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: sansFamily,
    fontSize: 11.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    height: 1.2,
  );

  // Alias kept briefly for smooth migration (now honors 11sp floor).
  static const TextStyle micro = overline;

  static const TextStyle mono = TextStyle(
    fontFamily: monoFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

// =============================================================================
// 3. SPACING, RADIUS & ELEVATION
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
  static const double cardPadCompact = 12.0;
  static const double cardPad = 16.0;
  static const double sectionGap = 20.0;
  static const double itemGap = 8.0;
  static const double minTouch = 48.0;
  static const double navClearance = 80.0;
}

abstract final class AppRadius {
  static const double xs = 4.0;
  static const double sm = 6.0;
  static const double md = 10.0;
  static const double lg = 16.0;

  // Aliases mapped strictly to Swiss geometry.
  static const double card = md;
  static const double inner = sm;
  static const double input = sm;
  static const double iconBox = sm;
  static const double pill = xs;
  static const double sheet = lg;
}

abstract final class AppShadows {
  static const List<BoxShadow> card = <BoxShadow>[];
  static const List<BoxShadow> raised = <BoxShadow>[];
}

// =============================================================================
// 4. MATERIAL 3 LIGHT & DARK THEMES
// =============================================================================

class AppTheme {
  static const AppTokens lightTokens = AppTokens(
    canvas: Color(0xFFF9F9F8),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF3F3F1),
    surfacePressed: Color(0xFFEDEDE9),
    borderSubtle: Color(0xFFE4E4DF),
    borderStrong: Color(0xFFD1D1C8),
    textPrimary: Color(0xFF1A1A17),
    textSecondary: Color(0xFF525248),
    textMuted: Color(0xFF68685E),
    inkPrimary: Color(0xFF1A1A17),
    onInkPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF1E40AF),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFEFF6FF),
    success: Color(0xFF047857),
    successSoft: Color(0xFFECFDF5),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFFFBEB),
    danger: Color(0xFFB91C1C),
    dangerSoft: Color(0xFFFEF2F2),
  );

  static const AppTokens darkTokens = AppTokens(
    canvas: Color(0xFF11110F),
    surface: Color(0xFF1A1A17),
    surfaceSubtle: Color(0xFF242420),
    surfacePressed: Color(0xFF2D2D28),
    borderSubtle: Color(0xFF2D2D28),
    borderStrong: Color(0xFF45453E),
    textPrimary: Color(0xFFF4F4F0),
    textSecondary: Color(0xFFC4C4BA),
    textMuted: Color(0xFF9B9B90),
    inkPrimary: Color(0xFFF4F4F0),
    onInkPrimary: Color(0xFF11110F),
    accent: Color(0xFF93C5FD),
    onAccent: Color(0xFF0F172A),
    accentSoft: Color(0xFF172554),
    success: Color(0xFF6EE7B7),
    successSoft: Color(0xFF06281E),
    warning: Color(0xFFFCD34D),
    warningSoft: Color(0xFF2E1F05),
    danger: Color(0xFFFCA5A5),
    dangerSoft: Color(0xFF331111),
  );

  // Backwards-compatible aliases
  static const Color canvasBg = AppColors.canvas;
  static const Color bgLight = AppColors.canvas;
  static const Color surfaceWhite = AppColors.surface;
  static const Color cardBg = AppColors.surface;
  static const Color surfaceSubtle = AppColors.surfaceMuted;
  static const Color borderSubtle = AppColors.borderSubtle;
  static const Color borderStrong = AppColors.borderStrong;
  static const Color surfaceMuted = AppColors.surfaceMuted;
  static const Color primary = AppColors.primary;
  static const Color primaryDark = AppColors.primary;
  static const Color primaryLight = Color(0xFF292923);
  static const Color primarySlate = Color(0xFF3D3D35);
  static const Color accent = AppColors.accent;
  static const Color accentHover = Color(0xFF1E3A8A);
  static const Color accentGlow = Color(0xFF60A5FA);
  static const Color accentIndigo = AppColors.accent;
  static const Color accentTeal = AppColors.success;
  static const Color success = AppColors.success;
  static const Color successBg = AppColors.successSoft;
  static const Color successBorder = Color(0xFFA7F3D0);
  static const Color successText = AppColors.success;
  static const Color warning = AppColors.warning;
  static const Color warningBg = AppColors.warningSoft;
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningText = AppColors.warning;
  static const Color danger = AppColors.danger;
  static const Color dangerBg = AppColors.dangerSoft;
  static const Color dangerBorder = Color(0xFFFECACA);
  static const Color dangerText = AppColors.danger;
  static const Color info = AppColors.accent;
  static const Color infoBg = AppColors.accentSoft;
  static const Color infoBorder = Color(0xFFBFDBFE);
  static const Color infoText = AppColors.accent;
  static const Color purple = AppColors.purple;
  static const Color purpleBg = AppColors.purpleSoft;
  static const Color purpleBorder = AppColors.borderSubtle;
  static const Color purpleText = AppColors.textSecondary;
  static const Color accentEmerald = AppColors.success;
  static const Color accentAmber = AppColors.warning;
  static const Color accentRose = AppColors.danger;
  static const Color textMain = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textMuted = AppColors.textMuted;
  static const Color textLight = AppColors.textMuted;
  static const Color textInverse = Colors.white;
  static const double radiusSmall = AppRadius.sm;
  static const double radiusMedium = AppRadius.md;
  static const double radiusLarge = AppRadius.md;
  static const double radiusExtraLarge = AppRadius.lg;
  static const double radiusPill = AppRadius.xs;
  static List<BoxShadow> get cardShadow => const <BoxShadow>[];
  static List<BoxShadow> get elevatedShadow => const <BoxShadow>[];
  static List<BoxShadow> get floatingShadow => const <BoxShadow>[];
  static List<BoxShadow> get glassShadow => const <BoxShadow>[];
  static const TextStyle monoStyle = AppText.mono;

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
        onError: isDark ? const Color(0xFF11110F) : Colors.white,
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
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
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
        selectionColor: t.accent.withOpacity(0.18),
        selectionHandleColor: t.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: AppText.titleLarge.copyWith(color: t.textPrimary),
        iconTheme: IconThemeData(color: t.textPrimary, size: 22),
      ),
      cardTheme: CardTheme(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: t.borderSubtle, width: 1.0),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.borderSubtle,
        thickness: 1.0,
        space: 1.0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppText.caption.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? t.accent : t.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 21,
            color: selected ? t.accent : t.textMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: t.surface,
        indicatorColor: t.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        selectedIconTheme: IconThemeData(color: t.accent, size: 22),
        unselectedIconTheme: IconThemeData(color: t.textMuted, size: 22),
        selectedLabelTextStyle: AppText.caption.copyWith(
          color: t.accent,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: AppText.caption.copyWith(color: t.textMuted),
      ),
      tabBarTheme: TabBarTheme(
        labelColor: t.textPrimary,
        unselectedLabelColor: t.textMuted,
        labelStyle: AppText.bodyBold,
        unselectedLabelStyle: AppText.body,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: t.borderSubtle,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: t.inkPrimary, width: 2.0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withOpacity(isDark ? 0.6 : 0.32),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          side: BorderSide(color: t.borderSubtle, width: 1.0),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: t.borderSubtle, width: 1.0),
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
        actionTextColor: isDark ? const Color(0xFF1E40AF) : const Color(0xFF93C5FD),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.borderSubtle, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.borderSubtle, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          borderSide: BorderSide(color: t.danger, width: 1.0),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: AppText.bodyBold,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: t.surface,
          foregroundColor: t.textPrimary,
          minimumSize: const Size.fromHeight(AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: t.borderSubtle, width: 1.0),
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
          textStyle: AppText.label.copyWith(fontSize: 13),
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
          side: WidgetStatePropertyAll(BorderSide(color: t.borderSubtle)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? t.inkPrimary : t.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? t.onInkPrimary : t.textPrimary;
          }),
          textStyle: WidgetStatePropertyAll(AppText.label),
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
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: t.borderSubtle),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: t.borderSubtle),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.inkPrimary,
        foregroundColor: t.onInkPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: t.borderSubtle),
        ),
      ),
    );
  }
}
