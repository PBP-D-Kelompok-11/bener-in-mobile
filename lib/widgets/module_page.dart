import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class ModulePage extends StatelessWidget {
  const ModulePage({
    super.key,
    this.title,
    this.description,
    this.controller,
    this.children = const [],
  });

  final String? title;
  final String? description;
  final ScrollController? controller;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = this.title;
    final description = this.description;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              controller: controller,
              primary: false,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 360 ? AppSpacing.lg : AppSpacing.page,
                AppSpacing.section,
                constraints.maxWidth < 360 ? AppSpacing.lg : AppSpacing.page,
                AppSpacing.xl,
              ),
              children: [
                if (title != null)
                  Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.headlineSmall),
                  ),
                if (title != null && description != null)
                  const SizedBox(height: AppSpacing.sm),
                if (description != null)
                  Text(
                    description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (children.isNotEmpty &&
                    (title != null || description != null))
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
