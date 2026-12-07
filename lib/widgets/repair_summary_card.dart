import 'package:flutter/material.dart';

import '../models/repair.dart';
import '../theme/app_spacing.dart';
import 'repair_category_icon.dart';
import 'repair_editorial.dart';
import 'repair_status_badge.dart';

class RepairSummaryCard extends StatelessWidget {
  const RepairSummaryCard({
    super.key,
    required this.repair,
    required this.onTap,
    this.actionHint = 'Lihat detail reparasi',
  });

  final RepairRequest repair;
  final VoidCallback onTap;
  final String actionHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = repair.updatedAt ?? repair.createdAt;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        hint: actionHint,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                RepairCategoryIcon(
                  services: [repair.category],
                  radius: AppSpacing.lg,
                ),
                Expanded(
                  child: Column(
                    spacing: AppSpacing.xs,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(repair.itemName, style: theme.textTheme.titleMedium),
                      Text(
                        repair.partnerName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          RepairStatusBadge(status: repair.statusKey),
                          if (date != null)
                            Text(
                              repairDate(date),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
