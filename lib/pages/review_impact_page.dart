import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/impact.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';

class ReviewImpactPage extends StatelessWidget {
  const ReviewImpactPage({super.key, required this.api, required this.account});

  final BenerinApi api;
  final ApiAccount? account;

  Future<Impact> fetchImpact() async {
    final response = await api.impact();
    return Impact.fromJson(response);
  }

  @override
  Widget build(BuildContext context) {
    final canView = account?.role == 'customer';

    return ModulePage(
      title: 'Review & Impact Tracker',
      description: canView
          ? 'Lihat dampak positif dari barang yang kamu reparasi.'
          : 'Masuk sebagai Customer lewat tab Akun untuk melihat impact.',
      children: [
        if (canView)
          ApiPanel<Impact>(
            load: fetchImpact,
            builder: (impact) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _impactCard(context, impact),
                const SizedBox(height: AppSpacing.lg),
                _progressCard(context, impact),
                const SizedBox(height: AppSpacing.section),
                Semantics(
                  header: true,
                  child: Text(
                    'Badge Pencapaian',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Column(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final badge in impact.badges) _badgeCard(badge),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _impactCard(BuildContext context, Impact impact) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primary,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.section),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Icon(
              Icons.eco_outlined,
              size: AppSpacing.xl,
              color: colors.onPrimary,
            ),
            Text(
              '${impact.savedCount} reparasi berhasil',
              style: theme.textTheme.displaySmall?.copyWith(
                color: colors.onPrimary,
              ),
            ),
            Text(
              'Terima kasih sudah memilih reparasi!',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressCard(BuildContext context, Impact impact) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Badge Saat Ini', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: AppSpacing.xl,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    impact.currentBadge?.name ?? 'Belum ada badge',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.page),
            Text(
              impact.nextBadge != null
                  ? 'Menuju ${impact.nextBadge!.name}'
                  : 'Semua badge tercapai!',
            ),
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: impact.progressPercent / 100,
              minHeight: AppSpacing.sm,
              semanticsLabel: 'Progres badge',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${impact.progressPercent}%',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              impact.remaining > 0
                  ? '${impact.remaining} reparasi lagi '
                        'untuk mencapai badge berikutnya.'
                  : 'Selamat! Semua badge berhasil diraih.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _badgeCard(ImpactBadge badge) {
    final badgeIcon = switch (badge.min) {
      1 => Icons.thumb_up_outlined,
      5 => Icons.recycling,
      10 => Icons.battery_full,
      25 => Icons.local_fire_department_outlined,
      _ => Icons.emoji_events_outlined,
    };
    final foreground = badge.unlocked ? AppColors.success : AppColors.muted;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: badge.unlocked
              ? AppColors.successSurface
              : AppColors.mossMist,
          child: Icon(
            badge.unlocked ? badgeIcon : Icons.lock_outline,
            color: foreground,
          ),
        ),
        title: Text(badge.name),
        subtitle: Text('${badge.min} reparasi berhasil'),
        trailing: Icon(
          badge.unlocked ? Icons.check_circle_outline : Icons.lock_outline,
          color: foreground,
          semanticLabel: badge.unlocked ? 'Tercapai' : 'Terkunci',
        ),
      ),
    );
  }
}
