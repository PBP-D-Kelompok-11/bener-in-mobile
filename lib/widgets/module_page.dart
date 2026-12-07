import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class ModulePage extends StatelessWidget {
  const ModulePage({
    super.key,
    required this.title,
    required this.description,
    this.children = const [],
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 360 ? AppSpacing.lg : AppSpacing.page,
                AppSpacing.section,
                constraints.maxWidth < 360 ? AppSpacing.lg : AppSpacing.page,
                AppSpacing.xl,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.headlineSmall),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  description,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (children.isNotEmpty)
                  const SizedBox(height: AppSpacing.section),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
