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
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final titleStyle = largeText
        ? theme.textTheme.titleLarge
        : theme.textTheme.headlineSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: theme.colorScheme.primary,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeaderContours(foreground.withValues(alpha: 0.08)),
                ),
              ),
              _EditorialWidth(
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
                      Row(
                        spacing: AppSpacing.sm,
                        children: [
                          ?icon,
                          Expanded(
                            child: Text(
                              eyebrow,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.softSage,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: titleStyle?.copyWith(color: foreground),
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
            ],
          ),
        ),
        Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: theme.colorScheme.primary,
                child: FractionallySizedBox(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 0.58,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppShape.cardRadius),
                      ),
                    ),
                  ),
                ),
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

class _HeaderContours extends CustomPainter {
  const _HeaderContours(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var ring = 0; ring < 6; ring++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width + 8 - ring * 5, 16.0 + ring * 3),
          width: 50.0 + ring * 24,
          height: 42.0 + ring * 19,
        ),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_HeaderContours oldDelegate) => oldDelegate.color != color;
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
    this.onPrimarySurface = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool onPrimarySurface;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: onPrimarySurface ? colors.primary : colors.surface,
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
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                backgroundColor: onPrimarySurface
                    ? colors.primaryContainer
                    : null,
                foregroundColor: onPrimarySurface
                    ? colors.onPrimaryContainer
                    : null,
              ),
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
