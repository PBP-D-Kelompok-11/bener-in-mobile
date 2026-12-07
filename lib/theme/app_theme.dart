import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final light = _buildLight();

  static ThemeData _buildLight() {
    const colors = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.mossMist,
      onPrimaryContainer: AppColors.deepForest,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.selected,
      onSecondaryContainer: AppColors.onSelected,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLow: AppColors.background,
      surfaceContainer: AppColors.mossMist,
      outline: AppColors.naturalMoss,
      outlineVariant: AppColors.divider,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: AppColors.errorSurface,
      onErrorContainer: AppColors.error,
      inverseSurface: AppColors.deepForest,
      onInverseSurface: Colors.white,
    );
    const controlRadius = BorderRadius.all(
      Radius.circular(AppShape.controlRadius),
    );
    const cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppShape.cardRadius)),
    );
    const controlShape = RoundedRectangleBorder(borderRadius: controlRadius);
    const controlSize = Size(AppShape.touchTarget, AppShape.touchTarget);
    const controlPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    );
    const fieldBorder = OutlineInputBorder(borderRadius: controlRadius);
    final base = ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: AppTypography.family,
      textTheme: AppTypography.textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      focusColor: AppColors.focus.withValues(alpha: 0.14),
    );
    final text = base.textTheme;

    return base.copyWith(
      appBarTheme: AppBarThemeData(
        backgroundColor: AppColors.background,
        foregroundColor: colors.primary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleSpacing: AppSpacing.page,
        titleTextStyle: text.titleLarge?.copyWith(color: colors.primary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.selected,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium?.copyWith(
            color: selected ? AppColors.onSelected : AppColors.unselected,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.onSelected
                : AppColors.unselected,
            size: 24,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: AppColors.disabledSurface,
          disabledForegroundColor: AppColors.disabled,
          minimumSize: controlSize,
          padding: controlPadding,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: colors.primary,
              disabledForegroundColor: AppColors.disabled,
              minimumSize: controlSize,
              padding: controlPadding,
              shape: controlShape,
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? const BorderSide(color: AppColors.focus, width: 2)
                    : BorderSide(color: colors.outline),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          disabledForegroundColor: AppColors.disabled,
          minimumSize: controlSize,
          padding: controlPadding,
          shape: controlShape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        contentPadding: controlPadding,
        labelStyle: text.bodyLarge?.copyWith(color: AppColors.muted),
        helperStyle: text.bodySmall?.copyWith(color: AppColors.muted),
        errorStyle: text.bodySmall?.copyWith(color: colors.error),
        errorMaxLines: 3,
        border: fieldBorder,
        enabledBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.outline),
        ),
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.focus, width: 2),
        ),
        disabledBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.disabled),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        minTileHeight: AppShape.touchTarget,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.background,
        selectedColor: AppColors.selected,
        disabledColor: AppColors.disabledSurface,
        labelStyle: text.labelLarge?.copyWith(color: colors.primary),
        shape: controlShape,
        side: BorderSide(color: colors.outline),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: colors.onInverseSurface,
        ),
        actionTextColor: AppColors.softSage,
        behavior: SnackBarBehavior.floating,
        shape: controlShape,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.secondary,
        linearTrackColor: AppColors.mossMist,
        linearMinHeight: 4,
        borderRadius: BorderRadius.all(Radius.circular(AppSpacing.sm)),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.focus,
        selectionColor: AppColors.selected,
        selectionHandleColor: AppColors.focus,
      ),
    );
  }
}
