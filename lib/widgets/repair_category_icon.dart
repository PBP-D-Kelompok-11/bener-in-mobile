import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class RepairCategoryIcon extends StatelessWidget {
  const RepairCategoryIcon({super.key, required this.services});

  final Object? services;

  @override
  Widget build(BuildContext context) {
    const illustrated = {'gadget', 'elektronik', 'furnitur', 'sepatu'};
    final values = services;
    final category = values is List && values.isNotEmpty ? values.first : null;
    final colors = Theme.of(context).colorScheme;

    return CircleAvatar(
      radius: AppSpacing.section,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: category is String && illustrated.contains(category)
          ? Image.asset(
              'assets/brand/categories/$category.png',
              width: AppSpacing.section,
              height: AppSpacing.section,
              excludeFromSemantics: true,
            )
          : const Icon(Icons.storefront_outlined),
    );
  }
}
