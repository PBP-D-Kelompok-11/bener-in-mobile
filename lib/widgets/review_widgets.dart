import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

String reviewDate(String? value) {
  final date = value == null ? null : DateTime.tryParse(value)?.toLocal();
  if (date == null) return 'Tanggal tidak tersedia';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class ReviewStars extends StatelessWidget {
  const ReviewStars({super.key, required this.rating, this.onChanged});

  final int rating;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    if (onChanged == null) {
      return Semantics(
        label: 'Rating $rating dari 5',
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: color,
                  size: 20,
                ),
            ],
          ),
        ),
      );
    }
    return Wrap(
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            selected: rating == i,
            child: IconButton(
              tooltip: '$i bintang',
              onPressed: () => onChanged!(i),
              color: color,
              icon: Icon(
                i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              ),
              iconSize: 32,
            ),
          ),
      ],
    );
  }
}

class ReviewRepairSummary extends StatelessWidget {
  const ReviewRepairSummary({
    super.key,
    required this.itemName,
    required this.mitraName,
    this.date,
  });

  final String itemName, mitraName;
  final String? date;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.home_repair_service_outlined),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(itemName, style: text.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(mitraName),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    date == null
                        ? 'Reparasi selesai'
                        : 'Reparasi selesai · ${reviewDate(date)}',
                    style: text.bodySmall?.copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reuses the global account flow. A mutation is never retried automatically.
class ReviewErrorAction extends StatelessWidget {
  const ReviewErrorAction({
    super.key,
    required this.error,
    required this.onRetry,
    this.onSignIn,
  });

  final ApiException error;
  final VoidCallback onRetry;
  final Future<bool> Function()? onSignIn;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: error.needsSignIn && onSignIn != null
          ? () async {
              if (await onSignIn!()) onRetry();
            }
          : onRetry,
      icon: Icon(error.needsSignIn ? Icons.login : Icons.refresh),
      label: Text(
        error.needsSignIn && onSignIn != null ? 'Masuk kembali' : 'Coba lagi',
      ),
    );
  }
}
