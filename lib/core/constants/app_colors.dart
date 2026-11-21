import 'package:flutter/material.dart';

/// Central colour palette. Use these instead of hardcoded colours
/// so the whole app keeps one consistent look.
class AppColors {
  AppColors._();

  // Brand / emergency
  static const Color primary = Color(0xFFD62839);
  static const Color primaryDark = Color(0xFF9B1C2B);
  static const Color primarySoft = Color(0xFFFDECEE);

  // Neutrals
  static const Color background = Color(0xFFF5F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF14213D);
  static const Color textSecondary = Color(0xFF5B6478);
  static const Color border = Color(0xFFE2E5EE);

  // Status
  static const Color success = Color(0xFF1B7F3B);
  static const Color successSoft = Color(0xFFE7F5EC);
  static const Color warning = Color(0xFF9A5B00);
  static const Color warningSoft = Color(0xFFFFF2DC);
}
