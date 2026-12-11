import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'orbit_colors.dart';
import 'orbit_typography.dart';

export 'orbit_colors.dart';
export 'orbit_typography.dart';
export 'orbit_spacing.dart';
export 'orbit_motion.dart';
export 'orbit_radii.dart';
export 'orbit_shadows.dart';
export 'theme_provider.dart';

/// ORBIT Central Theme for Partner App
class OrbitTheme {
  OrbitTheme._();

  static SystemUiOverlayStyle systemUiFor(BuildContext context) {
    final isDark = OrbitPartnerPalette.of(context).isDark;
    return isDark ? darkSystemUi : lightSystemUi;
  }

  static SystemUiOverlayStyle systemUiForMode(
    ThemeMode mode,
    Brightness platformBrightness,
  ) {
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system && platformBrightness == Brightness.dark);
    return isDark ? darkSystemUi : lightSystemUi;
  }

  static const SystemUiOverlayStyle lightSystemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFFCF5E3),
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static const SystemUiOverlayStyle darkSystemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF000000),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData get lightTheme => _buildTheme(OrbitPartnerPalette.light);
  static ThemeData get darkTheme => _buildTheme(OrbitPartnerPalette.dark);

  static ThemeData _buildTheme(OrbitPartnerPalette palette) {
    return ThemeData(
      useMaterial3: true,
      brightness: palette.isDark ? Brightness.dark : Brightness.light,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: palette.background,
      primaryColor: palette.primary,
      extensions: [palette],
      colorScheme: ColorScheme(
        brightness: palette.isDark ? Brightness.dark : Brightness.light,
        primary: palette.primary,
        onPrimary: palette.onPrimary,
        secondary: palette.brandOrange,
        onSecondary: palette.onPrimary,
        surface: palette.surface,
        onSurface: palette.textPrimary,
        error: palette.danger,
        onError: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.navBar,
        contentTextStyle: OrbitTypography.bodyMedium.copyWith(
          color: OrbitColors.offWhite,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: palette.isDark ? darkSystemUi : lightSystemUi,
        iconTheme: IconThemeData(color: palette.textPrimary),
        titleTextStyle: OrbitTypography.titleLarge.copyWith(color: palette.textPrimary),
      ),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: OrbitTypography.titleLarge.copyWith(color: palette.textPrimary),
        contentTextStyle: OrbitTypography.bodyMedium.copyWith(color: palette.textSecondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: palette.surfaceElevated,
        headerForegroundColor: palette.textPrimary,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.surface,
        dialBackgroundColor: palette.surfaceElevated,
        hourMinuteColor: palette.surfaceElevated,
        hourMinuteTextColor: palette.textPrimary,
        dayPeriodColor: palette.surfaceElevated,
        dayPeriodTextColor: palette.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        hintStyle: OrbitTypography.bodyMedium.copyWith(color: palette.textMuted),
      ),
    );
  }
}
