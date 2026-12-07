import 'package:flutter/material.dart';

import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import '../widgets/repair_editorial.dart';
import '../widgets/repair_summary_card.dart';

enum _RepairFilter {
  all('Semua'),
  pending('Menunggu'),
  active('Aktif'),
  history('Riwayat');

  const _RepairFilter(this.label);
  final String label;
}

class RepairRequestsPage extends StatefulWidget {
  const RepairRequestsPage({
    super.key,
    required this.repairs,
    required this.onRefresh,
    required this.onSignIn,
    required this.isMitra,
    required this.onDetail,
    required this.onApply,
  });

  final Future<List<RepairRequest>> repairs;
  final Future<void> Function() onRefresh;
  final Future<bool> Function() onSignIn;
  final bool isMitra;
  final ValueChanged<int> onDetail;
  final VoidCallback onApply;

  @override
  State<RepairRequestsPage> createState() => _RepairRequestsPageState();
}

class _RepairRequestsPageState extends State<RepairRequestsPage> {
  var _filter = _RepairFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMitra = widget.isMitra;
    return ModulePage(
      title: isMitra ? null : 'Permintaan reparasimu',
      description: isMitra ? null : 'Pantau dan kelola permintaan reparasimu.',
      children: [
        if (!isMitra) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              icon: const Icon(Icons.add),
              onPressed: widget.onApply,
              label: const Text('Ajukan reparasi'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        ApiPanel<List<RepairRequest>>.fromFuture(
          future: widget.repairs,
          onRetry: widget.onRefresh,
          errorAction: (error) => error.needsSignIn
              ? OutlinedButton(
                  onPressed: () async {
                    if (await widget.onSignIn() && mounted) {
                      await widget.onRefresh();
                    }
                  },
                  child: const Text('Masuk kembali'),
                )
              : null,
          builder: (items) {
            final pending = items
                .where((item) => item.status == RepairStatus.pending)
                .toList();
            final active = items
                .where(
                  (item) =>
                      item.status.active &&
                      (!isMitra || item.status != RepairStatus.pending),
                )
                .toList();
            final history = items.where((item) => !item.status.active).toList();
            final groups = [
              if (isMitra &&
                  (_filter == _RepairFilter.all ||
                      _filter == _RepairFilter.pending))
                (title: 'Perlu keputusan', items: pending),
              if (_filter == _RepairFilter.all ||
                  _filter == _RepairFilter.active)
                (title: 'Dalam proses', items: active),
              if (_filter == _RepairFilter.all ||
                  _filter == _RepairFilter.history)
                (title: 'Riwayat dan status lain', items: history),
            ].where((group) => group.items.isNotEmpty);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                if (isMitra)
                  ClipRRect(
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppShape.cardRadius),
                    ),
                    child: RepairEditorialHeader(
                      eyebrow: 'Mitra reparasi',
                      title: 'Permintaan yang ditugaskan',
                      subtitle:
                          'Tinjau permintaan masuk dan kelola pengerjaan.',
                      card: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.sm,
                        children: [
                          Text(
                            'Hingga 50 permintaan terbaru.',
                            style: theme.textTheme.bodySmall,
                          ),
                          Wrap(
                            spacing: AppSpacing.lg,
                            runSpacing: AppSpacing.sm,
                            children: [
                              Text(
                                '${pending.length} menunggu',
                                style: theme.textTheme.titleMedium,
                              ),
                              Text('${active.length} aktif'),
                              Text('${history.length} riwayat'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!isMitra)
                  Text(
                    'Hingga 50 permintaan terbaru.',
                    style: theme.textTheme.bodySmall,
                  ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final filter in _RepairFilter.values)
                      if (filter != _RepairFilter.pending || isMitra)
                        ChoiceChip(
                          label: Text(filter.label),
                          selected: filter == _filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    onPressed: widget.onRefresh,
                    label: const Text('Muat ulang daftar'),
                  ),
                ),
                if (groups.isEmpty)
                  ModuleState(
                    icon: Icons.inbox_outlined,
                    message: items.isEmpty
                        ? isMitra
                              ? 'Belum ada permintaan yang ditugaskan kepadamu.'
                              : 'Belum ada permintaan reparasi untuk akunmu.'
                        : 'Belum ada permintaan untuk pilihan ini.',
                    action: items.isEmpty && !isMitra
                        ? TextButton(
                            onPressed: widget.onApply,
                            child: const Text('Cari mitra reparasi'),
                          )
                        : null,
                  ),
                for (final group in groups)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          group.title,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      for (final item in group.items)
                        RepairSummaryCard(
                          repair: item,
                          onTap: () => widget.onDetail(item.id),
                          actionHint: isMitra
                              ? 'Tinjau permintaan'
                              : 'Lihat detail reparasi',
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
