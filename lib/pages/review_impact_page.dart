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
    final theme = Theme.of(context);
    final canView = account?.role == 'customer';
    return ModulePage(
      title: 'Dampak reparasimu',
      description: canView
          ? null
          : 'Masuk sebagai Customer untuk melihat dampak reparasimu.',
      children: [
        if (canView)
          ApiPanel<Impact>(
            load: fetchImpact,
            builder: (impact) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _impactCard(context, impact),
                const SizedBox(height: AppSpacing.section),
                _progressCard(context, impact),
                const SizedBox(height: AppSpacing.section),
                if (impact.badges.isNotEmpty) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      'Badge pencapaian',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Column(
                      children: [
                        for (final (index, badge) in impact.badges.indexed) ...[
                          if (index > 0)
                            const Divider(
                              height: 1,
                              indent: AppSpacing.lg,
                              endIndent: AppSpacing.lg,
                            ),
                          _badgeTile(badge),
                        ],
                      ],
                    ),
                  ),
                ],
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
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.section),
        child: Row(
          spacing: AppSpacing.md,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/brand/leaf.png',
              width: AppSpacing.xl,
              height: AppSpacing.xl,
              excludeFromSemantics: true,
            ),
            Expanded(
              child: Text(
                '${impact.savedCount} reparasi berhasil',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressCard(BuildContext context, Impact impact) {
    final text = Theme.of(context).textTheme;
    final current = impact.currentBadge;
    final next = impact.nextBadge;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progres badge', style: text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            Text(
              current == null
                  ? 'Belum ada badge'
                  : 'Badge saat ini: ${current.name}',
              style: text.bodyMedium,
            ),
            Text(
              next == null ? 'Semua badge tercapai!' : 'Menuju ${next.name}',
              style: text.labelLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: impact.progressPercent / 100,
              minHeight: AppSpacing.sm,
              semanticsLabel: 'Progres badge',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              impact.remaining > 0
                  ? '${impact.progressPercent}% · ${impact.remaining} reparasi lagi'
                  : '${impact.progressPercent}% · Semua badge diraih',
            ),
          ],
        ),
      ),
    );
  }

  Widget _badgeTile(ImpactBadge badge) {
    final icon = switch (badge.min) {
      1 => Icons.thumb_up_outlined,
      5 => Icons.recycling,
      10 => Icons.battery_full,
      25 => Icons.local_fire_department_outlined,
      _ => Icons.emoji_events_outlined,
    };
    final foreground = badge.unlocked ? AppColors.success : AppColors.muted;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: badge.unlocked
            ? AppColors.successSurface
            : AppColors.mossMist,
        child: Icon(icon, color: foreground),
      ),
      title: Text(badge.name),
      subtitle: Text('${badge.min} reparasi berhasil'),
      trailing: Icon(
        badge.unlocked ? Icons.check_circle_outline : Icons.lock_outline,
        color: foreground,
        semanticLabel: badge.unlocked ? 'Tercapai' : 'Terkunci',
      ),
    );
  }
}
