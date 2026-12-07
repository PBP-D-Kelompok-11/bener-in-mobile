import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const family = 'Space Grotesk';
  static const navigationLabelSize = 12.0;

  static const textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 36,
      height: 44 / 36,
      fontWeight: FontWeight.w700,
    ),
    headlineSmall: TextStyle(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w700,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 24 / 16),
    bodyMedium: TextStyle(fontSize: 14, height: 20 / 14),
    bodySmall: TextStyle(fontSize: 12, height: 16 / 12),
    labelLarge: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: TextStyle(
      fontSize: navigationLabelSize,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
    ),
  );
}
