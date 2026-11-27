import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';

/// Material 3 light/dark themes shared by the complete app.
abstract final class AppTheme {
  static ThemeData light() => _theme(Brightness.light);
  static ThemeData dark() => _theme(Brightness.dark);
  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: brightness);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
    return base.copyWith(
      scaffoldBackgroundColor: dark ? AppColors.darkBackground : AppColors.background,
      appBarTheme: AppBarTheme(backgroundColor: dark ? AppColors.darkBackground : AppColors.background,
        foregroundColor: scheme.onSurface, centerTitle: false, elevation: 0, scrolledUnderElevation: 0),
      cardTheme: CardThemeData(color: dark ? AppColors.darkSurface : Colors.white,
        elevation: dark ? 0 : 1, shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusLg))),
      inputDecorationTheme: InputDecorationTheme(filled: true,
        fillColor: dark ? AppColors.darkSurface : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusMd)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16,vertical: 15)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(100,50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusMd)))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(100,50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusMd)))),
      navigationBarTheme: NavigationBarThemeData(indicatorColor: scheme.primaryContainer, elevation: 0,
        backgroundColor: dark ? AppColors.darkSurface : Colors.white),
      textTheme: base.textTheme.copyWith(headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}
