import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class ModuleState extends StatelessWidget {
  const ModuleState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String message;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = isError ? colors.onErrorContainer : colors.onSurface;

    return Semantics(
      liveRegion: true,
      child: Card(
        color: isError ? colors.errorContainer : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: foreground),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.sm),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
