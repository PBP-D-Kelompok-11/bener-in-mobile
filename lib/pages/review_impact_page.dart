import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/impact.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';

class ReviewImpactPage extends StatelessWidget {
  const ReviewImpactPage({
    super.key,
    required this.api,
    required this.account,
  });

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
            builder: (impact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildImpactCard(context, impact),
                  const SizedBox(height: 16),
                  buildProgressCard(context, impact),
                  const SizedBox(height: 24),
                  const Text(
                    'Badge Pencapaian',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...impact.badges.map((badge) {
                    return buildBadgeCard(context, badge);
                  }),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget buildImpactCard(BuildContext context, Impact impact) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.primary,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.eco,
              size: 48,
              color: colors.onPrimary,
            ),
            const SizedBox(height: 12),
            Text(
              '${impact.savedCount}',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: colors.onPrimary,
              ),
            ),
            Text(
              '${impact.savedCount} reparasi berhasil',
              style: TextStyle(
                fontSize: 16,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Terima kasih sudah memilih reparasi!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProgressCard(
    BuildContext context,
    Impact impact,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Badge Saat Ini',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  size: 40,
                  color: colors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    impact.currentBadge?.name ??
                        'Belum ada badge',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              impact.nextBadge != null
                  ? 'Menuju ${impact.nextBadge!.name}'
                  : 'Semua badge tercapai!',
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: impact.progressPercent / 100,
              minHeight: 10,
            ),
            const SizedBox(height: 8),
            Text(
              '${impact.progressPercent}%',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

  Widget buildBadgeCard(
    BuildContext context,
    ImpactBadge badge,
  ) {
    final colors = Theme.of(context).colorScheme;

    IconData badgeIcon;

    switch (badge.min) {
      case 1:
        badgeIcon = Icons.thumb_up;
        break;
      case 5:
        badgeIcon = Icons.recycling;
        break;
      case 10:
        badgeIcon = Icons.battery_full;
        break;
      case 25:
        badgeIcon = Icons.local_fire_department;
        break;
      default:
        badgeIcon = Icons.emoji_events;
    }

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: badge.unlocked
              ? colors.primaryContainer
              : Colors.grey.shade200,
          child: Icon(
            badge.unlocked ? badgeIcon : Icons.lock_outline,
            color: badge.unlocked
                ? colors.onPrimaryContainer
                : Colors.grey,
          ),
        ),
        title: Text(
          badge.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text('${badge.min} reparasi berhasil'),
        trailing: Icon(
          badge.unlocked
              ? Icons.check_circle
              : Icons.lock_outline,
          color: badge.unlocked
              ? colors.primary
              : Colors.grey,
        ),
      ),
    );
  }
}