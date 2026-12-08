import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/impact.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import '../widgets/review_widgets.dart';
import 'review/my_reviews_page.dart';

class ReviewImpactPage extends StatefulWidget {
  const ReviewImpactPage({
    super.key,
    required this.api,
    required this.account,
    this.onSignIn,
  });

  final BenerinApi api;
  final ApiAccount? account;
  final Future<bool> Function()? onSignIn;

  @override
  State<ReviewImpactPage> createState() => _ReviewImpactPageState();
}

class _ReviewImpactPageState extends State<ReviewImpactPage> {
  var _revision = 0;

  void _refresh() {
    if (mounted) setState(() => _revision++);
  }

  Future<void> _openReviews() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            MyReviewsPage(api: widget.api, onSignIn: widget.onSignIn),
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = widget.account;
    return ModulePage(
      title: 'Review & Impact Tracker',
      children: [
        if (account == null || account.role != 'customer')
          const ModuleState(
            icon: Icons.lock_outline,
            message:
                'Masuk sebagai Customer lewat tab Akun untuk melihat impact.',
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hai, ${account.name}.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              IconButton(
                onPressed: _refresh,
                tooltip: 'Perbarui Impact',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Text('Bikin barangmu bertahan.', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          ApiPanel<Impact>(
            key: ValueKey((account.id, _revision)),
            load: () async => Impact.fromJson(await widget.api.impact()),
            errorAction: (error) => ReviewErrorAction(
              error: error,
              onRetry: _refresh,
              onSignIn: widget.onSignIn,
            ),
            builder: (impact) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ImpactHero(impact: impact),
                const SizedBox(height: AppSpacing.lg),
                _ImpactProgress(impact: impact),
                const SizedBox(height: AppSpacing.section),
                Text('Koleksi badge', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Pencapaian bertambah dari reparasi yang selesai.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final largeText =
                        MediaQuery.textScalerOf(context).scale(14) > 21;
                    final columns = constraints.maxWidth < 280 || largeText
                        ? 1
                        : 2;
                    final width =
                        (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        for (final badge in impact.badges)
                          SizedBox(
                            width: width,
                            child: _BadgeCard(
                              badge: badge,
                              current: badge.min == impact.currentBadge?.min,
                              next: badge.min == impact.nextBadge?.min,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          Card(
            child: ListTile(
              leading: const Icon(Icons.rate_review_outlined),
              title: const Text('Ulasan Saya'),
              subtitle: const Text('Bagikan hasil reparasimu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openReviews,
            ),
          ),
        ],
      ],
    );
  }
}

class _ImpactHero extends StatelessWidget {
  const _ImpactHero({required this.impact});
  final Impact impact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimary;
    return Card(
      color: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: color),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.eco_outlined, color: color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'REPAIR BEFORE REPLACE',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${impact.savedCount} reparasi berhasil',
                style: theme.textTheme.headlineSmall?.copyWith(color: color),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                impact.savedCount == 0
                    ? 'Mulai cerita barumu dengan reparasi pertama.'
                    : 'Barangmu punya cerita baru.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Terima kasih sudah memilih reparasi!'),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImpactProgress extends StatelessWidget {
  const _ImpactProgress({required this.impact});
  final Impact impact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BADGE SAAT INI', style: text.labelMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              impact.currentBadge?.name ?? 'Belum ada badge',
              style: text.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              impact.nextBadge == null
                  ? 'Semua badge tercapai!'
                  : 'Menuju ${impact.nextBadge!.name}',
            ),
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: (impact.progressPercent / 100).clamp(0.0, 1.0),
              minHeight: AppSpacing.sm,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              children: [
                Text('${impact.progressPercent}%', style: text.labelLarge),
                if (impact.nextBadge != null)
                  Text(
                    '${impact.savedCount} / ${impact.nextBadge!.min} reparasi',
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              impact.nextBadge == null
                  ? 'Selamat! Semua badge berhasil diraih.'
                  : '${impact.remaining} reparasi lagi menuju badge berikutnya.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.badge,
    required this.current,
    required this.next,
  });
  final ImpactBadge badge;
  final bool current, next;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final icon = switch (badge.min) {
      1 => Icons.thumb_up_outlined,
      5 => Icons.delete_outline,
      10 => Icons.battery_full,
      25 => Icons.local_fire_department_outlined,
      _ => Icons.emoji_events_outlined,
    };
    final state = current
        ? 'Saat ini'
        : badge.unlocked
        ? 'Tercapai'
        : next
        ? 'Berikutnya'
        : 'Terkunci';
    return Card(
      color: current ? colors.secondaryContainer : colors.surface,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              badge.unlocked ? icon : Icons.lock_outline,
              color: badge.unlocked ? colors.primary : colors.onSurfaceVariant,
              size: 32,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(state, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.sm),
            Text(badge.name, style: theme.textTheme.titleMedium),
            Text('${badge.min} reparasi', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
