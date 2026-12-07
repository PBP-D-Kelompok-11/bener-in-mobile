import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_category_icon.dart';
import '../widgets/repair_summary_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.account,
    required this.repairs,
    required this.onRetry,
    required this.onExplore,
    required this.onRepairs,
    required this.onAccount,
    required this.onRepairDetail,
  });

  final ApiAccount? account;
  final Future<List<RepairRequest>>? repairs;
  final VoidCallback onRetry;
  final VoidCallback onExplore;
  final VoidCallback onRepairs;
  final VoidCallback onAccount;
  final ValueChanged<int> onRepairDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = this.account;
    final repairs = this.repairs;
    final isMitra = account?.role == 'mitra';
    return ModulePage(
      children: [
        if (account != null) ...[
          Text('Halo, ${account.name}', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
        ],
        _HomeHero(isMitra: isMitra, onStart: isMitra ? onRepairs : onExplore),
        const SizedBox(height: AppSpacing.section),
        if (!isMitra) ...[
          const _HomeHeading('Mau reparasi apa?'),
          const SizedBox(height: AppSpacing.md),
          const _CategoryGrid(),
          const SizedBox(height: AppSpacing.section),
        ],
        _HomeHeading(isMitra ? 'Permintaan untukmu' : 'Reparasi kamu'),
        const SizedBox(height: AppSpacing.md),
        if (repairs == null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: const Text('Masuk untuk melacak'),
              subtitle: const Text('Pantau permintaan reparasimu.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onRepairs,
            ),
          )
        else ...[
          ApiPanel<List<RepairRequest>>.fromFuture(
            future: repairs,
            onRetry: onRetry,
            isEmpty: (items) => items.isEmpty,
            emptyMessage: isMitra
                ? 'Belum ada permintaan yang ditugaskan kepadamu.'
                : 'Belum ada permintaan reparasi untuk akunmu.',
            builder: (items) {
              final active = items.where((item) => item.status.active);
              final recent = [
                if (isMitra)
                  ...active.where(
                    (item) => item.status == RepairStatus.pending,
                  ),
                ...active.where(
                  (item) => !isMitra || item.status != RepairStatus.pending,
                ),
                ...items.where((item) => !item.status.active),
              ].take(2);
              return Column(
                spacing: AppSpacing.sm,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in recent)
                    RepairSummaryCard(
                      repair: item,
                      onTap: () => onRepairDetail(item.id),
                    ),
                ],
              );
            },
          ),
          if (!isMitra)
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    onPressed: onRepairs,
                    child: const Text('Lihat daftar reparasi'),
                  ),
                  TextButton(
                    onPressed: onExplore,
                    child: const Text('Ajukan reparasi'),
                  ),
                ],
              ),
            ),
        ],
        if (isMitra) ...[
          const SizedBox(height: AppSpacing.section),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton.icon(
                onPressed: onAccount,
                icon: const Icon(Icons.person_outline),
                label: const Text('Akun saya'),
              ),
              OutlinedButton.icon(
                onPressed: onExplore,
                icon: const Icon(Icons.place_outlined),
                label: const Text('Jelajahi mitra'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.isMitra, required this.onStart});

  final bool isMitra;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      color: colors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: AppSpacing.md,
                  children: [
                    Expanded(
                      child: Text(
                        isMitra ? 'Mitra Reparasi' : 'Repair before replace',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.secondaryContainer,
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: AppSpacing.section,
                      backgroundColor: colors.secondaryContainer,
                      foregroundColor: colors.onSecondaryContainer,
                      child: Icon(
                        isMitra
                            ? Icons.storefront_outlined
                            : Icons.handyman_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  header: true,
                  child: Text(
                    isMitra
                        ? 'Kelola permintaan reparasi'
                        : 'Barang rusak?\nBenerin dulu.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isMitra
                      ? 'Pantau pekerjaan yang ditugaskan ke usahamu.'
                      : 'Beri barangmu kesempatan kedua.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                  ),
                  icon: Icon(
                    isMitra ? Icons.assignment_outlined : Icons.place_outlined,
                  ),
                  label: Text(
                    isMitra ? 'Lihat permintaan' : 'Cari tempat reparasi',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelLarge!;
    final largeLabels =
        MediaQuery.textScalerOf(context).scale(labelStyle.fontSize!) > 18;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = largeLabels
            ? constraints.maxWidth
            : (constraints.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in const [
              'gadget',
              'elektronik',
              'furnitur',
              'sepatu',
            ])
              SizedBox(
                width: width,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      spacing: AppSpacing.sm,
                      children: [
                        RepairCategoryIcon(
                          services: [category],
                          radius: AppSpacing.lg,
                        ),
                        Expanded(
                          child: Text(
                            repairCategoryLabels[category]!,
                            style: labelStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HomeHeading extends StatelessWidget {
  const _HomeHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}
