import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import 'repair_category_icon.dart';
import 'repair_status_badge.dart';

bool isActiveRepair(ApiJson repair) =>
    const {'pending', 'accepted', 'in_progress'}.contains(repair['status']);

class RepairSummaryCard extends StatelessWidget {
  const RepairSummaryCard({super.key, required this.repair});

  final ApiJson repair;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            RepairCategoryIcon(
              services: [repair['category']],
              radius: AppSpacing.page,
            ),
            Expanded(
              child: Column(
                spacing: AppSpacing.xs,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${repair['item_name']}',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    '${repair['mitra_name']}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  RepairStatusBadge(status: repair['status']?.toString()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
