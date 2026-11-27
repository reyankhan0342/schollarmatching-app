import 'package:flutter/material.dart';

/// Single palette for ScholarMatch. Inspired by the supplied IVS colors,
/// without importing code from the unrelated ivs_chat_app package.
abstract final class AppColors {
  static const primary = Color(0xFF8D244B);
  static const primaryDark = Color(0xFF591A39);
  static const crimson = Color(0xFFB3263B);
  static const blue = Color(0xFF2563EB);
  static const teal = Color(0xFF14B8A6);
  static const violet = Color(0xFF8B5CF6);
  static const amber = Color(0xFFF59E0B);
  static const green = Color(0xFF10B981);
  static const background = Color(0xFFF8F9FC);
  static const darkBackground = Color(0xFF19161F);
  static const darkSurface = Color(0xFF29232D);
  static const border = Color(0xFFE9E1E6);
  static const text = Color(0xFF252235);
  static const muted = Color(0xFF77717D);
  static const mint = Color(0xFFE8F7F0);
  static const peach = Color(0xFFFFEBDD);
  static const lavender = Color(0xFFEDE7FF);
  static const sky = Color(0xFFE4F1FF);
  static const pink = Color(0xFFFFE6F0);
  static const gradient = LinearGradient(colors: [primary, primaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight);
  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color card(BuildContext c) => isDark(c) ? darkSurface : Colors.white;
}
