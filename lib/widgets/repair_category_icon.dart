import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

const repairCategoryLabels = {
  'gadget': 'Gadget',
  'elektronik': 'Elektronik',
  'mobil': 'Mobil',
  'motor': 'Motor',
  'sepeda': 'Sepeda',
  'furnitur': 'Furnitur',
  'sepatu': 'Sepatu & tas',
  'pakaian': 'Pakaian & jahitan',
  'jam': 'Jam tangan & jam dinding',
  'perhiasan': 'Perhiasan',
  'lainnya': 'Reparasi umum',
};

List<String> repairServices(Object? services) {
  if (services is! List) return const [];
  return [
    for (final key in services.whereType<String>())
      if (key.trim().isNotEmpty) repairCategoryLabels[key] ?? key,
  ];
}

class RepairCategoryIcon extends StatelessWidget {
  const RepairCategoryIcon({
    super.key,
    required this.services,
    this.radius = AppSpacing.section,
  });

  final Object? services;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const illustrated = {'gadget', 'elektronik', 'furnitur', 'sepatu'};
    final values = services;
    final category = values is List && values.isNotEmpty ? values.first : null;
    final colors = Theme.of(context).colorScheme;

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      foregroundColor: colors.onPrimaryContainer,
      child: category is String && illustrated.contains(category)
          ? Image.asset(
              'assets/brand/categories/$category.png',
              width: radius,
              height: radius,
              excludeFromSemantics: true,
            )
          : Icon(Icons.storefront_outlined, size: radius),
    );
  }
}
