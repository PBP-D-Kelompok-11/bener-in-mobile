import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import '../widgets/repair_editorial.dart';
import '../widgets/repair_summary_card.dart';

const _scopeLabels = {
  RepairScope.all: 'Semua',
  RepairScope.pending: 'Menunggu',
  RepairScope.active: 'Aktif',
  RepairScope.history: 'Riwayat',
};

class RepairRequestsPage extends StatefulWidget {
  const RepairRequestsPage({
    super.key,
    required this.repairs,
    required this.loadPage,
    required this.onRefresh,
    required this.onSignIn,
    required this.isMitra,
    required this.onDetail,
    required this.onApply,
  });

  final Future<RepairPage> repairs;
  final Future<RepairPage> Function(RepairScope, {int? before}) loadPage;
  final Future<void> Function() onRefresh;
  final Future<bool> Function() onSignIn;
  final bool isMitra;
  final ValueChanged<int> onDetail;
  final VoidCallback onApply;

  @override
  State<RepairRequestsPage> createState() => _RepairRequestsPageState();
}

class _RepairRequestsPageState extends State<RepairRequestsPage> {
  var _scope = RepairScope.all;
  var _revision = 0;
  RepairPage? _additionalPage;
  var _loadingMore = false;
  ApiException? _loadError;

  @override
  void didUpdateWidget(covariant RepairRequestsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repairs != widget.repairs) _resetPages();
  }

  void _resetPages() {
    _revision++;
    _additionalPage = null;
    _loadingMore = false;
    _loadError = null;
  }

  void _selectScope(RepairScope scope) {
    if (_scope == scope) return;
    setState(() {
      _scope = scope;
      _resetPages();
    });
  }

  Future<void> _loadMore(RepairPage first, int before) async {
    if (_loadingMore) return;
    final revision = _revision;
    setState(() {
      _loadingMore = true;
      _loadError = null;
    });
    try {
      final next = await widget.loadPage(_scope, before: before);
      if (!mounted || revision != _revision) return;
      if (next.nextBefore == before) {
        throw const ApiException('Daftar reparasi dari server tidak sesuai.');
      }

      final previous = _additionalPage?.items ?? <RepairRequest>[];
      final seen = {
        ...first.items.map((item) => item.id),
        ...previous.map((item) => item.id),
      };
      setState(() {
        _additionalPage = RepairPage(
          items: [
            ...previous,
            ...next.items.where((item) => seen.add(item.id)),
          ],
          nextBefore: next.nextBefore,
        );
        _loadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted || revision != _revision) return;
      setState(() {
        _loadingMore = false;
        _loadError = error;
      });
    }
  }

  Widget? _signInAction(ApiException error) => error.needsSignIn
      ? OutlinedButton(
          onPressed: () async {
            if (await widget.onSignIn() && mounted) await widget.onRefresh();
          },
          child: const Text('Masuk kembali'),
        )
      : null;

  @override
  Widget build(BuildContext context) {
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
        ApiPanel<RepairPage>.fromFuture(
          future: widget.repairs,
          onRetry: widget.onRefresh,
          errorAction: _signInAction,
          builder: (overview) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              if (isMitra)
                _mitraHeader(context, overview)
              else if (!overview.hasPagination)
                Text(
                  'Hingga 50 permintaan terbaru.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final entry in _scopeLabels.entries)
                    if (entry.key != RepairScope.pending || isMitra)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: entry.key == _scope,
                        onSelected: (_) => _selectScope(entry.key),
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
              if (_scope == RepairScope.all)
                _results(
                  context,
                  overview,
                  hasRepairs: overview.items.isNotEmpty,
                )
              else
                ApiPanel<RepairPage>(
                  key: ValueKey((_scope, widget.repairs)),
                  load: () => widget.loadPage(_scope),
                  errorAction: _signInAction,
                  builder: (page) => _results(
                    context,
                    page,
                    hasRepairs: overview.items.isNotEmpty,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mitraHeader(BuildContext context, RepairPage overview) {
    final theme = Theme.of(context);
    final items = overview.items;
    final counts =
        overview.counts ??
        (
          pending: items
              .where((item) => item.status == RepairStatus.pending)
              .length,
          active: items
              .where(
                (item) =>
                    item.status.active && item.status != RepairStatus.pending,
              )
              .length,
          history: items.where((item) => !item.status.active).length,
        );
    return ClipRRect(
      borderRadius: const BorderRadius.all(
        Radius.circular(AppShape.cardRadius),
      ),
      child: RepairEditorialHeader(
        eyebrow: 'Mitra reparasi',
        title: 'Permintaan yang ditugaskan',
        subtitle: 'Tinjau permintaan masuk dan kelola pengerjaan.',
        card: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            if (!overview.hasPagination)
              Text(
                'Hingga 50 permintaan terbaru.',
                style: theme.textTheme.bodySmall,
              ),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  '${counts.pending} menunggu',
                  style: theme.textTheme.titleMedium,
                ),
                Text('${counts.active} aktif'),
                Text('${counts.history} riwayat'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _results(
    BuildContext context,
    RepairPage first, {
    required bool hasRepairs,
  }) {
    final isMitra = widget.isMitra;
    final additional = _additionalPage;
    final items = [...first.items, ...?additional?.items];
    final before = additional == null
        ? first.nextBefore
        : additional.nextBefore;
    final error = _loadError;
    final groups = [
      if (isMitra &&
          (_scope == RepairScope.all || _scope == RepairScope.pending))
        (
          title: 'Perlu keputusan',
          items: items.where((item) => item.status == RepairStatus.pending),
        ),
      if (_scope == RepairScope.all || _scope == RepairScope.active)
        (
          title: 'Dalam proses',
          items: items.where(
            (item) =>
                item.status.active &&
                (!isMitra || item.status != RepairStatus.pending),
          ),
        ),
      if (_scope == RepairScope.all || _scope == RepairScope.history)
        (
          title: 'Riwayat dan status lain',
          items: items.where((item) => !item.status.active),
        ),
    ].where((group) => group.items.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        if (groups.isEmpty)
          ModuleState(
            icon: Icons.inbox_outlined,
            message: hasRepairs
                ? 'Belum ada permintaan untuk pilihan ini.'
                : isMitra
                ? 'Belum ada permintaan yang ditugaskan kepadamu.'
                : 'Belum ada permintaan reparasi untuk akunmu.',
            action: !hasRepairs && !isMitra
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
                  style: Theme.of(context).textTheme.titleLarge,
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
        if (before != null)
          if (error != null)
            ModuleState(
              icon: Icons.error_outline,
              message: error.message,
              isError: true,
              action:
                  _signInAction(error) ??
                  OutlinedButton(
                    onPressed: () => _loadMore(first, before),
                    child: const Text('Coba lagi'),
                  ),
            )
          else
            OutlinedButton(
              onPressed: _loadingMore ? null : () => _loadMore(first, before),
              child: Text(_loadingMore ? 'Memuat…' : 'Muat lagi'),
            ),
      ],
    );
  }
}
