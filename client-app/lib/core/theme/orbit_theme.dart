import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

export 'theme_provider.dart';

/// ORBIT Client Design System — Single Source of Truth
/// Brand Palette:
/// - Black: #000000 (Black theme background)
/// - Orange: #FF7100 (Primary buttons & active states; Midnight Ink text on orange)
/// - Midnight Ink: #04061B (Dark surface/cards & Light primary text/nav)
/// - Off-White: #FCF5E3 (Light theme background & Black primary text)
/// - Font: Plus Jakarta Sans (sizes 28, 20, 15, 12; weights 400, 600, 700)
class OrbitColors {
  OrbitColors._();

  /// Returns the active light or dark [OrbitPalette] from [BuildContext].
  static OrbitPalette of(BuildContext context) => OrbitPalette.of(context);

  // ── Raw Brand Constants ───────────────────────────────────────────────────────
  static const Color black = Color(0xFF000000);
  static const Color orange = Color(0xFFFF7100);
  static const Color orangePressed = Color(0xFFE06200);
  static const Color midnightInk = Color(0xFF04061B);
  static const Color offWhite = Color(0xFFFCF5E3);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // ── Light Default Tokens (for static / backward-compat references) ───────────
  static const Color background = offWhite;
  static const Color surface = pureWhite;
  static const Color surfaceElevated = pureWhite;
  static const Color surfaceMuted = Color(0xFFF2EAD2);
  static const Color surfaceHighlight = Color(0xFFE7DEC2);
  static const Color surfaceContainerLowest = offWhite;

  // ── Single Accent (#FF7100) ──────────────────────────────────────────────────
  static const Color accent = orange;
  static const Color accentPressed = orangePressed;
  static const Color onAccent = midnightInk;
  static const Color primary = accent;
  static const Color secondary = accent;

  // ── Text & Icons ─────────────────────────────────────────────────────────────
  static const Color textPrimary = midnightInk;
  static const Color textSecondary = Color(0xFF565563);
  static const Color textMuted = Color(0xFF565563);
  static const Color textDisabled = Color(0xFF9C9892);
  static const Color textOnDark = offWhite;
  static const Color textOnDarkSecondary = Color(0xFFDAD2BE);

  // ── Navigation Bar ───────────────────────────────────────────────────────────
  static const Color navBar = midnightInk;
  static const Color navInactive = Color(0xFFC2BBAA);

  // ── Subtle Dividers & Input Strokes ──────────────────────────────────────────
  static const Color borderSubtle = Color(0xFFE8DFC6);
  static const Color borderMedium = Color(0xFFD9CEB0);
  static const Color borderStrong = Color(0xFFC2B593);

  // ── Semantic Status ──────────────────────────────────────────────────────────
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFE6F4EA);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSurface = Color(0xFFFEE2E2);

  @Deprecated('Use solid OrbitColors.accent instead of gradients')
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [accent, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

/// Runtime Light / Black theme palette attached as a [ThemeExtension].
@immutable
class OrbitPalette extends ThemeExtension<OrbitPalette> {
  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceMuted;
  final Color surfaceHighlight;
  final Color surfaceContainerLowest;
  final Color accent;
  final Color accentPressed;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color textOnDark;
  final Color textOnDarkSecondary;
  final Color navBar;
  final Color navInactive;
  final Color? navBarBorder;
  final Color? cardBorder;
  final Color borderSubtle;
  final Color borderMedium;
  final Color borderStrong;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final List<BoxShadow> cardShadow;

  const OrbitPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceMuted,
    required this.surfaceHighlight,
    required this.surfaceContainerLowest,
    required this.accent,
    required this.accentPressed,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.textOnDark,
    required this.textOnDarkSecondary,
    required this.navBar,
    required this.navInactive,
    this.navBarBorder,
    this.cardBorder,
    required this.borderSubtle,
    required this.borderMedium,
    required this.borderStrong,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.cardShadow,
  });

  /// Off-White Light Theme Palette (#FCF5E3 background, #04061B ink, #FF7100 orange)
  static const OrbitPalette light = OrbitPalette(
    isDark: false,
    background: OrbitColors.offWhite,
    surface: OrbitColors.pureWhite,
    surfaceElevated: OrbitColors.pureWhite,
    surfaceMuted: Color(0xFFF2EAD2),
    surfaceHighlight: Color(0xFFE7DEC2),
    surfaceContainerLowest: OrbitColors.offWhite,
    accent: OrbitColors.orange,
    accentPressed: OrbitColors.orangePressed,
    onAccent: OrbitColors.midnightInk,
    textPrimary: OrbitColors.midnightInk,
    textSecondary: Color(0xFF565563),
    textDisabled: Color(0xFF9C9892),
    textOnDark: OrbitColors.offWhite,
    textOnDarkSecondary: Color(0xFFDAD2BE),
    navBar: OrbitColors.midnightInk,
    navInactive: Color(0xFFC2BBAA),
    navBarBorder: null,
    cardBorder: null,
    borderSubtle: Color(0xFFE8DFC6),
    borderMedium: Color(0xFFD9CEB0),
    borderStrong: Color(0xFFC2B593),
    success: Color(0xFF15803D),
    successSurface: Color(0xFFE6F4EA),
    warning: Color(0xFFB45309),
    warningSurface: Color(0xFFFEF3C7),
    danger: Color(0xFFB91C1C),
    dangerSurface: Color(0xFFFEE2E2),
    cardShadow: OrbitShadows.card,
  );

  /// Black Dark Theme Palette (#000000 background, #04061B midnight ink cards, #FCF5E3 text, #FF7100 orange)
  static const OrbitPalette dark = OrbitPalette(
    isDark: true,
    background: OrbitColors.black,
    surface: OrbitColors.midnightInk,
    surfaceElevated: Color(0xFF0C102E),
    surfaceMuted: Color(0xFF101538),
    surfaceHighlight: Color(0xFF19204A),
    surfaceContainerLowest: Color(0xFF0A0D24),
    accent: OrbitColors.orange,
    accentPressed: OrbitColors.orangePressed,
    onAccent: OrbitColors.midnightInk,
    textPrimary: OrbitColors.offWhite,
    textSecondary: Color(0xFFBFB8A7),
    textDisabled: Color(0xFF6B6870),
    textOnDark: OrbitColors.offWhite,
    textOnDarkSecondary: Color(0xFFDAD2BE),
    navBar: OrbitColors.midnightInk,
    navInactive: Color(0xFFB3AC9C),
    navBarBorder: Color(0x24FCF5E3),
    cardBorder: Color(0x16FCF5E3),
    borderSubtle: Color(0x1EFCF5E3),
    borderMedium: Color(0x33FCF5E3),
    borderStrong: Color(0x4DFCF5E3),
    success: Color(0xFF4ADE80),
    successSurface: Color(0xFF0B2A1B),
    warning: Color(0xFFFBBF24),
    warningSurface: Color(0xFF2B2009),
    danger: Color(0xFFF87171),
    dangerSurface: Color(0xFF2E1216),
    cardShadow: [],
  );

  static OrbitPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<OrbitPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  OrbitPalette copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceMuted,
    Color? surfaceHighlight,
    Color? surfaceContainerLowest,
    Color? accent,
    Color? accentPressed,
    Color? onAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? textOnDark,
    Color? textOnDarkSecondary,
    Color? navBar,
    Color? navInactive,
    Color? navBarBorder,
    Color? cardBorder,
    Color? borderSubtle,
    Color? borderMedium,
    Color? borderStrong,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? danger,
    Color? dangerSurface,
    List<BoxShadow>? cardShadow,
  }) {
    return OrbitPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceHighlight: surfaceHighlight ?? this.surfaceHighlight,
      surfaceContainerLowest: surfaceContainerLowest ?? this.surfaceContainerLowest,
      accent: accent ?? this.accent,
      accentPressed: accentPressed ?? this.accentPressed,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      textOnDark: textOnDark ?? this.textOnDark,
      textOnDarkSecondary: textOnDarkSecondary ?? this.textOnDarkSecondary,
      navBar: navBar ?? this.navBar,
      navInactive: navInactive ?? this.navInactive,
      navBarBorder: navBarBorder ?? this.navBarBorder,
      cardBorder: cardBorder ?? this.cardBorder,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderMedium: borderMedium ?? this.borderMedium,
      borderStrong: borderStrong ?? this.borderStrong,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  OrbitPalette lerp(ThemeExtension<OrbitPalette>? other, double t) {
    if (other is! OrbitPalette) return this;
    return OrbitPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceHighlight: Color.lerp(surfaceHighlight, other.surfaceHighlight, t)!,
      surfaceContainerLowest: Color.lerp(surfaceContainerLowest, other.surfaceContainerLowest, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      textOnDark: Color.lerp(textOnDark, other.textOnDark, t)!,
      textOnDarkSecondary: Color.lerp(textOnDarkSecondary, other.textOnDarkSecondary, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      navInactive: Color.lerp(navInactive, other.navInactive, t)!,
      navBarBorder: Color.lerp(navBarBorder, other.navBarBorder, t),
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t),
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderMedium: Color.lerp(borderMedium, other.borderMedium, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
    );
  }
}

/// 4 / 8 Spacing Grid
class OrbitSpacing {
  OrbitSpacing._();

  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0; // Card gap
  static const double space16 = 16.0;
  static const double space20 = 20.0; // Side padding
  static const double space24 = 24.0;
  static const double space32 = 32.0; // Section gap
  static const double space40 = 40.0;
  static const double space48 = 48.0;

  // Semantic aliases
  static const double sidePadding = space20;
  static const double sectionGap = space32;
  static const double cardGap = space12;

  // Touch target & button heights (min 48dp)
  static const double minTouchTarget = 48.0;
  static const double primaryCtaHeight = 56.0;
  static const double floatingCtaHeight = 60.0;
}

/// Corner Radii: 20 cards, 14 inputs, fully round buttons & chips
class OrbitRadius {
  OrbitRadius._();

  static const double r12 = 14.0;
  static const double r14 = 14.0;
  static const double r16 = 14.0;
  static const double r20 = 20.0;
  static const double r24 = 20.0;
  static const double r32 = 32.0;
  static const double rFull = 999.0;

  static const BorderRadius card = BorderRadius.all(Radius.circular(r20));
  static const BorderRadius input = BorderRadius.all(Radius.circular(r14));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(rFull));

  static const BorderRadius rounded12 = input;
  static const BorderRadius rounded14 = input;
  static const BorderRadius rounded16 = input;
  static const BorderRadius rounded20 = card;
  static const BorderRadius rounded24 = card;
  static const BorderRadius rounded32 = BorderRadius.all(Radius.circular(r32));
  static const BorderRadius roundedFull = pill;
}

/// Soft ambient shadows only (zero glow/neon)
class OrbitShadows {
  OrbitShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D04061B),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> floatingNav = [
    BoxShadow(
      color: Color(0x2E04061B),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Typography — Plus Jakarta Sans only
/// Strictly limited to sizes 28, 20, 15, 12 and weights 400, 600, 700.
class OrbitTypography {
  OrbitTypography._();

  static TextStyle _jakarta({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  // Primary 4-step editorial scale (default light colors; pair with OrbitPalette for dark mode)
  static final TextStyle headline = _jakarta(
    size: 28,
    weight: FontWeight.w700,
    color: OrbitColors.textPrimary,
    height: 1.18,
    letterSpacing: -0.4,
  );

  static final TextStyle sectionTitle = _jakarta(
    size: 20,
    weight: FontWeight.w700,
    color: OrbitColors.textPrimary,
    height: 1.25,
    letterSpacing: -0.2,
  );

  static final TextStyle cardTitle = _jakarta(
    size: 20,
    weight: FontWeight.w600,
    color: OrbitColors.textPrimary,
    height: 1.25,
  );

  static final TextStyle body = _jakarta(
    size: 15,
    weight: FontWeight.w400,
    color: OrbitColors.textPrimary,
    height: 1.45,
  );

  static final TextStyle bodySecondary = _jakarta(
    size: 15,
    weight: FontWeight.w400,
    color: OrbitColors.textSecondary,
    height: 1.45,
  );

  static final TextStyle bodySemiBold = _jakarta(
    size: 15,
    weight: FontWeight.w600,
    color: OrbitColors.textPrimary,
    height: 1.35,
  );

  static final TextStyle bodyBold = _jakarta(
    size: 15,
    weight: FontWeight.w700,
    color: OrbitColors.textPrimary,
    height: 1.3,
  );

  static final TextStyle caption = _jakarta(
    size: 12,
    weight: FontWeight.w400,
    color: OrbitColors.textSecondary,
    height: 1.35,
  );

  static final TextStyle captionSemiBold = _jakarta(
    size: 12,
    weight: FontWeight.w600,
    color: OrbitColors.textSecondary,
    height: 1.3,
  );

  static final TextStyle captionBold = _jakarta(
    size: 12,
    weight: FontWeight.w700,
    color: OrbitColors.textPrimary,
    height: 1.3,
  );

  // Compatibility aliases mapped cleanly to the 4-size / 3-weight scale
  static TextStyle get displayLarge => headline;
  static TextStyle get displayMedium => headline;
  static TextStyle get headingLarge => headline;
  static TextStyle get headingMedium => sectionTitle;
  static TextStyle get titleLarge => sectionTitle;
  static TextStyle get titleMedium => cardTitle;
  static TextStyle get titleSmall => bodyBold;
  static TextStyle get bodyLarge => body;
  static TextStyle get bodyMedium => bodySecondary;
  static TextStyle get bodySmall => caption;
  static TextStyle get labelLarge => bodySemiBold;
  static TextStyle get labelMedium => captionSemiBold;
  static TextStyle get labelSmall => captionBold;
}

/// Motion & Haptics
class OrbitMotion {
  OrbitMotion._();

  static const Duration micro = Duration(milliseconds: 140);
  static const Duration button = Duration(milliseconds: 200);
  static const Duration transition = Duration(milliseconds: 260);
  static const Duration bottomSheet = Duration(milliseconds: 320);
  static const Duration success = Duration(milliseconds: 500);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve enter = Curves.easeOutQuad;
  static const Curve exit = Curves.easeInQuad;
  static const Curve spring = Curves.easeOutCubic;

  static void lightTap() => HapticFeedback.lightImpact();
  static void selectionChanged() => HapticFeedback.selectionClick();
  static void mediumImpact() => HapticFeedback.mediumImpact();
  static void successHaptic() => HapticFeedback.heavyImpact();
  static void errorHaptic() => HapticFeedback.vibrate();
}

/// String & Display Formatting Helpers
class OrbitFormat {
  OrbitFormat._();

  /// Capitalises each word of a user's name properly (e.g. "utkarsh sharma" -> "Utkarsh Sharma").
  static String capitalizeName(String? raw, {String fallback = 'Guest'}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts
        .where((p) => p.isNotEmpty)
        .map((p) => p.length == 1
            ? p.toUpperCase()
            : '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Extracts up to 2 capitalised initials for profile avatars.
  static String initials(String? raw, {String fallback = 'U'}) {
    final formatted = capitalizeName(raw, fallback: '');
    if (formatted.isEmpty) return fallback;
    final parts = formatted.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Central ThemeData for ORBIT Client App (Off-White Light & Black Dark)
class OrbitTheme {
  OrbitTheme._();

  static const SystemUiOverlayStyle lightSystemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: OrbitColors.offWhite,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static const SystemUiOverlayStyle darkSystemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: OrbitColors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static SystemUiOverlayStyle systemUiFor(BuildContext context) {
    return OrbitPalette.of(context).isDark ? darkSystemUi : lightSystemUi;
  }

  static SystemUiOverlayStyle systemUiForMode(
    ThemeMode mode,
    Brightness platformBrightness,
  ) {
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system && platformBrightness == Brightness.dark);
    return isDark ? darkSystemUi : lightSystemUi;
  }

  static ThemeData get lightTheme => _buildTheme(OrbitPalette.light, lightSystemUi);
  static ThemeData get darkTheme => _buildTheme(OrbitPalette.dark, darkSystemUi);

  static ThemeData _buildTheme(OrbitPalette palette, SystemUiOverlayStyle systemUi) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = palette.isDark
        ? ColorScheme.dark(
            primary: palette.accent,
            onPrimary: palette.onAccent,
            secondary: palette.accent,
            onSecondary: palette.onAccent,
            surface: palette.surface,
            onSurface: palette.textPrimary,
            surfaceContainerHighest: palette.surfaceMuted,
            error: palette.danger,
            onError: palette.textOnDark,
            outline: palette.borderSubtle,
          )
        : ColorScheme.light(
            primary: palette.accent,
            onPrimary: palette.onAccent,
            secondary: palette.accent,
            onSecondary: palette.onAccent,
            surface: palette.surface,
            onSurface: palette.textPrimary,
            surfaceContainerHighest: palette.surfaceMuted,
            error: palette.danger,
            onError: palette.textOnDark,
            outline: palette.borderSubtle,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: palette.background,
      primaryColor: palette.accent,
      splashColor: palette.textPrimary.withValues(alpha: 0.06),
      highlightColor: palette.textPrimary.withValues(alpha: 0.04),
      colorScheme: colorScheme,
      extensions: [palette],
      textTheme: TextTheme(
        headlineLarge: OrbitTypography.headline.copyWith(color: palette.textPrimary),
        headlineMedium: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        titleLarge: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        titleMedium: OrbitTypography.cardTitle.copyWith(color: palette.textPrimary),
        titleSmall: OrbitTypography.bodyBold.copyWith(color: palette.textPrimary),
        bodyLarge: OrbitTypography.body.copyWith(color: palette.textPrimary),
        bodyMedium: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
        bodySmall: OrbitTypography.caption.copyWith(color: palette.textSecondary),
        labelLarge: OrbitTypography.bodyBold.copyWith(color: palette.textPrimary),
        labelMedium: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
        labelSmall: OrbitTypography.caption.copyWith(color: palette.textSecondary),
      ),
      iconTheme: IconThemeData(
        color: palette.textPrimary,
        size: 20,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: systemUi,
        titleTextStyle: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        iconTheme: IconThemeData(color: palette.textPrimary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(
          borderRadius: OrbitRadius.card,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceContainerLowest,
        hintStyle: OrbitTypography.body.copyWith(color: palette.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.space16,
          vertical: OrbitSpacing.space16,
        ),
        border: const OutlineInputBorder(
          borderRadius: OrbitRadius.input,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: OrbitRadius.input,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: OrbitRadius.input,
          borderSide: BorderSide(color: palette.textPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: OrbitRadius.input,
          borderSide: BorderSide(color: palette.danger, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          disabledBackgroundColor: palette.surfaceHighlight,
          disabledForegroundColor: palette.textDisabled,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(OrbitSpacing.minTouchTarget, OrbitSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.space20,
            vertical: OrbitSpacing.space12,
          ),
          shape: const StadiumBorder(),
          textStyle: OrbitTypography.bodyBold.copyWith(color: palette.onAccent),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          backgroundColor: palette.surface,
          minimumSize: const Size(OrbitSpacing.minTouchTarget, OrbitSpacing.minTouchTarget),
          side: BorderSide(color: palette.borderMedium, width: 1),
          shape: const StadiumBorder(),
          textStyle: OrbitTypography.bodySemiBold.copyWith(color: palette.textPrimary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: const Size(OrbitSpacing.minTouchTarget, OrbitSpacing.minTouchTarget),
          shape: const StadiumBorder(),
          textStyle: OrbitTypography.bodySemiBold.copyWith(color: palette.textPrimary),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.isDark ? palette.surfaceElevated : palette.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        contentTextStyle: OrbitTypography.body.copyWith(color: palette.textSecondary),
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadius.card),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: palette.surfaceMuted,
        headerForegroundColor: palette.textPrimary,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.surface,
        dialBackgroundColor: palette.surfaceMuted,
        hourMinuteColor: palette.surfaceMuted,
        hourMinuteTextColor: palette.textPrimary,
        dayPeriodColor: palette.surfaceMuted,
        dayPeriodTextColor: palette.textPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.navBar,
        contentTextStyle: OrbitTypography.body.copyWith(color: palette.textOnDark),
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadius.input),
        behavior: SnackBarBehavior.floating,
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(LucideIcons.arrowLeft, size: 20),
      ),
    );
  }
}
