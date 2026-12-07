import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_summary_card.dart';

class RepairRequestsPage extends StatelessWidget {
  const RepairRequestsPage({
    super.key,
    required this.repairs,
    required this.onRetry,
    required this.isMitra,
  });

  final Future<List<ApiJson>> repairs;
  final VoidCallback onRetry;
  final bool isMitra;

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: isMitra ? 'Permintaan yang ditugaskan' : 'Permintaan reparasimu',
      description: isMitra
          ? 'Pantau permintaan reparasi untuk usahamu.'
          : 'Pantau status barang yang kamu ajukan untuk diperbaiki.',
      children: [
        ApiPanel<List<ApiJson>>.fromFuture(
          future: repairs,
          onRetry: onRetry,
          isEmpty: (items) => items.isEmpty,
          emptyMessage: isMitra
              ? 'Belum ada permintaan yang ditugaskan kepadamu.'
              : 'Belum ada permintaan reparasi untuk akunmu.',
          builder: (items) {
            final active = items.where(isActiveRepair).toList();
            final other = items.where((item) => !isActiveRepair(item)).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.section,
              children: [
                if (active.isNotEmpty)
                  _RepairGroup(title: 'Dalam proses', items: active),
                if (other.isNotEmpty)
                  _RepairGroup(title: 'Riwayat dan status lain', items: other),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RepairGroup extends StatelessWidget {
  const _RepairGroup({required this.title, required this.items});

  final String title;
  final List<ApiJson> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        for (final item in items) RepairSummaryCard(repair: item),
      ],
    );
  }
}
