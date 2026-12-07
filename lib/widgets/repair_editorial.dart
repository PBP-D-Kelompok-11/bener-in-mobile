import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A context panel linked to a content-sized card by the same forest surface.
class RepairEditorialHeader extends StatelessWidget {
  const RepairEditorialHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.icon,
    required this.card,
  });

  final String eyebrow, title;
  final String? subtitle;
  final Widget? icon;
  final Widget card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: theme.colorScheme.primary,
          child: _EditorialWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.page,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  ?icon,
                  Text(
                    eyebrow,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.softSage,
                    ),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.topCenter,
                heightFactor: 0.42,
                child: ColoredBox(color: theme.colorScheme.primary),
              ),
            ),
            _EditorialWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Card(
                  elevation: 2,
                  shadowColor: AppColors.deepForest.withValues(alpha: 0.13),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: card,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EditorialWidth extends StatelessWidget {
  const _EditorialWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class RepairActionBar extends StatelessWidget {
  const RepairActionBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      child: _EditorialWidth(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: FilledButton(
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
            onPressed: busy ? null : onPressed,
            child: Text(
              busy ? 'Sedang memproses…' : label,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}

String repairDate(DateTime timestamp, {bool includeTime = false}) {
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
  final date = timestamp.toLocal();
  final day = '${date.day} ${months[date.month - 1]} ${date.year}';
  if (!includeTime) return day;
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day · $hour:$minute';
}
