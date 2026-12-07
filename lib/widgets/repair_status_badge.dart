import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class RepairStatusBadge extends StatelessWidget {
  const RepairStatusBadge({super.key, required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, foreground, background) = switch (status) {
      'pending' => (
        'Menunggu',
        Icons.schedule,
        AppColors.warning,
        AppColors.warningSurface,
      ),
      'accepted' => (
        'Diterima',
        Icons.check_circle_outline,
        AppColors.deepForest,
        AppColors.softSage,
      ),
      'rejected' => (
        'Ditolak',
        Icons.block,
        AppColors.error,
        AppColors.errorSurface,
      ),
      'cancelled' => (
        'Dibatalkan',
        Icons.cancel_outlined,
        AppColors.muted,
        AppColors.mossMist,
      ),
      'in_progress' => (
        'Sedang diperbaiki',
        Icons.build_outlined,
        AppColors.info,
        AppColors.infoSurface,
      ),
      'completed' => (
        'Selesai',
        Icons.task_alt,
        AppColors.success,
        AppColors.successSurface,
      ),
      'unable_to_repair' => (
        'Tidak dapat diperbaiki',
        Icons.warning_amber_outlined,
        AppColors.warning,
        AppColors.warningSurface,
      ),
      _ => (
        'Status belum dikenal',
        Icons.help_outline,
        AppColors.muted,
        AppColors.mossMist,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppShape.controlRadius),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
