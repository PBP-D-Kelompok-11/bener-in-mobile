import 'dart:async';

import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import '../widgets/repair_category_icon.dart';
import '../widgets/repair_editorial.dart';
import '../widgets/repair_status_badge.dart';
import 'repair_form_page.dart';
import '../models/review.dart';
import 'review/review_form_page.dart';

class RepairDetailPage extends StatefulWidget {
  const RepairDetailPage({
    super.key,
    required this.api,
    required this.id,
    required this.isMitra,
    required this.onRefresh,
    required this.onSignIn,
    required this.onPartner,
    this.initial,
  });

  final BenerinApi api;
  final int id;
  final bool isMitra;
  final RepairDetail? initial;
  final Future<void> Function() onRefresh;
  final Future<bool> Function() onSignIn;
  final ValueChanged<int> onPartner;

  @override
  State<RepairDetailPage> createState() => _RepairDetailPageState();
}

class _RepairDetailPageState extends State<RepairDetailPage> {
  late Future<RepairDetail> _result = widget.initial == null
      ? widget.api.repairDetail(widget.id)
      : Future.value(widget.initial);
  bool _actionOpen = false;

  Future<void> _reload({bool refreshOverviewOnError = false}) async {
    if (!mounted) return;
    final result = widget.api.repairDetail(widget.id);
    setState(() {
      _result = result;
    });
    try {
      await result;
    } on ApiException {
      // FutureBuilder presents the error and a manual retry.
      if (!refreshOverviewOnError) return;
    }
    if (mounted && identical(_result, result)) {
      await widget.onRefresh();
    }
  }

  void _apply(RepairDetail detail, String message) {
    setState(() {
      _result = Future.value(detail);
    });
    unawaited(widget.onRefresh());
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _conflict() {
    unawaited(_reload(refreshOverviewOnError: true));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Permintaan berubah atau belum tersimpan. Detail dimuat ulang.',
        ),
      ),
    );
  }

  Future<void> _openReview(RepairRequest repair) async {
  if (_actionOpen ||
      widget.isMitra ||
      repair.status != RepairStatus.completed) {
    return;
  }

  setState(() {
    _actionOpen = true;
  });

  try {
    final reviews = await widget.api.reviews();

    Review? existingReview;

    for (final json in reviews) {
      final review = Review.fromJson(json);

      if (review.repairRequest == repair.id) {
        existingReview = review;
        break;
      }
    }

    if (!mounted) return;

    if (existingReview == null) {
      final pending = await widget.api.pendingReviews();

      final canReview = pending.any(
        (json) => json['id'] == repair.id,
      );

      if (!mounted) return;

      if (!canReview) {
        throw const ApiException(
          'Reparasi ini belum dapat diulas.',
        );
      }
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          api: widget.api,
          repairId: repair.id,
          itemName: repair.itemName,
          mitraName: repair.partnerName,
          completedAt: repair.updatedAt?.toIso8601String(),
          review: existingReview,
          onSignIn: widget.onSignIn,
        ),
      ),
    );

    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existingReview == null
              ? 'Ulasan berhasil dikirim.'
              : 'Ulasan berhasil diperbarui.',
        ),
      ),
    );
  } on ApiException catch (error) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.message)),
    );
  } finally {
    if (mounted) {
      setState(() {
        _actionOpen = false;
      });
    }
  }
}

  Future<void> _edit(RepairDetail detail) async {
    if (_actionOpen) return;
    _actionOpen = true;
    var conflict = false;
    final updated = await Navigator.push<RepairDetail>(
      context,
      MaterialPageRoute(
        builder: (context) => RepairFormPage(
          api: widget.api,
          editing: detail,
          onRefresh: widget.onRefresh,
          onSignIn: widget.onSignIn,
          onConflict: () => conflict = true,
        ),
      ),
    );
    _actionOpen = false;
    if (!mounted) return;
    if (updated != null) {
      // The form refreshed the shared list after saving.
      setState(() {
        _result = Future.value(updated);
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Perubahan disimpan.')));
    } else if (conflict) {
      _conflict();
    }
  }

  Future<void> _decide(RepairDetail detail, RepairStatus target) async {
    if (_actionOpen) return;
    _actionOpen = true;
    var conflict = false;
    final updated = await showDialog<RepairDetail>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _RepairDecision(
        target: target,
        onSignIn: widget.onSignIn,
        onConflict: () => conflict = true,
        submit: (reason) => target == RepairStatus.cancelled
            ? widget.api.cancelRepair(widget.id)
            : widget.api.transitionRepair(
                widget.id,
                expectedStatus: detail.request.statusKey,
                target: target,
                reason: reason,
              ),
      ),
    );
    _actionOpen = false;
    if (!mounted) return;
    if (updated != null) {
      _apply(
        updated,
        target == RepairStatus.cancelled
            ? 'Permintaan dibatalkan.'
            : 'Status reparasi diperbarui.',
      );
    } else if (conflict) {
      _conflict();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final title = widget.isMitra
        ? (largeText ? 'Permintaan' : 'Detail permintaan')
        : (largeText ? 'Reparasi' : 'Detail reparasi');
    return FutureBuilder<RepairDetail>(
      future: _result,
      builder: (context, snapshot) {
        final detail = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        final error = snapshot.error;
        if (detail == null) {
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: ModulePage(
              children: [
                if (error != null)
                  ModuleState(
                    icon: Icons.error_outline,
                    isError: true,
                    message: error is ApiException
                        ? error.message
                        : 'Detail reparasi belum dapat dimuat.',
                    action: OutlinedButton(
                      onPressed: () async {
                        if (error is ApiException &&
                            error.needsSignIn &&
                            !await widget.onSignIn()) {
                          return;
                        }
                        if (mounted) await _reload();
                      },
                      child: Text(
                        error is ApiException && error.needsSignIn
                            ? 'Masuk kembali'
                            : 'Coba lagi',
                      ),
                    ),
                  )
                else
                  Semantics(
                    liveRegion: true,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.sm,
                      children: [
                        Text('Memuat detail reparasi…'),
                        LinearProgressIndicator(),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }
        final repair = detail.request;
        final active = repair.status.active;
        final canEdit =
            !widget.isMitra &&
            active &&
            detail.actions.contains(RepairAction.edit);
        final canCancel =
            !widget.isMitra &&
            active &&
            detail.actions.contains(RepairAction.cancel) &&
            detail.transitions.contains(RepairStatus.cancelled);
        final transitions =
            widget.isMitra &&
                active &&
                detail.actions.contains(RepairAction.transition)
            ? detail.transitions
                  .where(
                    (target) => const {
                      RepairStatus.accepted,
                      RepairStatus.rejected,
                      RepairStatus.inProgress,
                      RepairStatus.completed,
                      RepairStatus.unableToRepair,
                    }.contains(target),
                  )
                  .toList()
            : <RepairStatus>[];
        final primary = transitions
            .where((target) => !target.needsReason)
            .firstOrNull;
        final secondary = transitions.where((target) => target != primary);
        return Scaffold(
          appBar: AppBar(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle
                ?.copyWith(color: colors.onPrimary),
            surfaceTintColor: Colors.transparent,
            title: Text(title),
            actions: [
              IconButton(
                tooltip: 'Muat ulang detail',
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: !canEdit && primary == null,
            child: RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  RepairEditorialHeader(
                    eyebrow:
                        repairCategoryLabels[repair.category] ??
                        repair.category,
                    title: repair.itemName,
                    subtitle: 'Permintaan #${repair.id}',
                    icon: RepairCategoryIcon(
                      services: [repair.category],
                      radius: AppSpacing.lg,
                    ),
                    card: _StatusSummary(detail: detail),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.page),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.section,
                          children: [
                            if (!widget.isMitra &&
                              repair.status == RepairStatus.completed)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Bagaimana hasil reparasinya?',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    const Text(
                                      'Bagikan pengalamanmu untuk membantu pengguna lainnya.',
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    FilledButton.icon(
                                      onPressed: _actionOpen
                                          ? null
                                          : () => _openReview(repair),
                                      icon: const Icon(Icons.rate_review_outlined),
                                      label: Text(
                                        _actionOpen
                                            ? 'Memuat ulasan...'
                                            : 'Tulis / Edit Ulasan',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.storefront_outlined,
                                color: colors.primary,
                              ),
                              title: Text(repair.partnerName),
                              subtitle: const Text('Mitra reparasi'),
                              trailing: repair.partnerId == null
                                  ? null
                                  : const Icon(Icons.chevron_right),
                              onTap: repair.partnerId == null
                                  ? null
                                  : () => widget.onPartner(repair.partnerId!),
                            ),
                            if (canCancel || secondary.isNotEmpty)
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  if (canCancel)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: colors.error,
                                      ),
                                      onPressed: () => _decide(
                                        detail,
                                        RepairStatus.cancelled,
                                      ),
                                      child: const Text('Batalkan permintaan'),
                                    ),
                                  for (final target in secondary)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: colors.error,
                                      ),
                                      onPressed: () => _decide(detail, target),
                                      child: Text(_actionLabel(target)),
                                    ),
                                ],
                              ),
                            _DetailSection(
                              title: 'Kerusakan barang',
                              content: Text(
                                repair.description ??
                                    'Deskripsi belum tersedia.',
                              ),
                            ),
                            _DetailSection(
                              title: 'Riwayat status',
                              content: _RepairTimeline(entries: detail.history),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: canEdit
              ? RepairActionBar(
                  label: 'Edit permintaan',
                  onPressed: () => _edit(detail),
                )
              : primary == null
              ? null
              : RepairActionBar(
                  label: _actionLabel(primary),
                  onPressed: () => _decide(detail, primary),
                ),
        );
      },
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.content});

  final String title;
  final Widget content;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      content,
    ],
  );
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.detail});

  final RepairDetail detail;

  @override
  Widget build(BuildContext context) {
    final repair = detail.request;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          label: 'Status reparasi',
          child: RepairStatusBadge(status: repair.statusKey),
        ),
        Text(switch (repair.status) {
          RepairStatus.pending => 'Permintaan menunggu keputusan Mitra.',
          RepairStatus.accepted => 'Mitra sudah menerima permintaan ini.',
          RepairStatus.inProgress => 'Barang sedang dalam proses reparasi.',
          RepairStatus.completed => 'Mitra menandai reparasi selesai.',
          RepairStatus.rejected => 'Mitra menolak permintaan ini.',
          RepairStatus.cancelled => 'Permintaan sudah dibatalkan.',
          RepairStatus.unableToRepair =>
            'Mitra tidak dapat menyelesaikan reparasi.',
          RepairStatus.unknown => 'Status ini belum dikenali aplikasi.',
        }),
        if (repair.updatedAt case final updated?)
          Text(
            'Diperbarui ${repairDate(updated, includeTime: true)}',
            style: theme.textTheme.bodySmall,
          ),
        if (repair.status.active || repair.status == RepairStatus.completed)
          _RepairStages(detail: detail),
      ],
    );
  }
}

class _RepairStages extends StatelessWidget {
  const _RepairStages({required this.detail});

  final RepairDetail detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recorded = detail.history.map((event) => event.statusKey).toSet();
    const stages = {
      RepairStatus.pending: 'Pengajuan',
      RepairStatus.accepted: 'Diterima',
      RepairStatus.inProgress: 'Pengerjaan',
      RepairStatus.completed: 'Selesai',
    };
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        for (final entry in stages.entries)
          _Stage(
            label: entry.value,
            current: entry.key == detail.request.status,
            recorded: recorded.contains(entry.key.key),
            color: colors.primary,
          ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.label,
    required this.current,
    required this.recorded,
    required this.color,
  });

  final String label;
  final bool current, recorded;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '$label, ${current
            ? 'tahap saat ini'
            : recorded
            ? 'tercatat'
            : 'belum tercatat'}',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        Icon(
          current
              ? Icons.radio_button_checked
              : recorded
              ? Icons.check_circle_outline
              : Icons.radio_button_unchecked,
          size: 16,
          color: color,
        ),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: current ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    ),
  );
}

class _RepairTimeline extends StatelessWidget {
  const _RepairTimeline({required this.entries});

  final List<RepairHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Text('Belum ada riwayat status tercatat.');
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, event) in entries.reversed.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                Column(
                  children: [
                    Icon(
                      index == 0
                          ? Icons.radio_button_checked
                          : Icons.circle_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    if (index < entries.length - 1)
                      Expanded(
                        child: VerticalDivider(
                          color: theme.colorScheme.outlineVariant,
                          width: 16,
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xs,
                      children: [
                        RepairStatusBadge(status: event.statusKey),
                        if (index == 0) const Text('Peristiwa terakhir'),
                        if (event.occurredAt != null ||
                            event.actorRole == 'customer' ||
                            event.actorRole == 'mitra')
                          Text(
                            [
                              if (event.occurredAt case final date?)
                                repairDate(date, includeTime: true),
                              if (event.actorRole == 'customer') 'Customer',
                              if (event.actorRole == 'mitra') 'Mitra reparasi',
                            ].join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        if (event.reason?.trim().isNotEmpty == true)
                          Text(event.reason!),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _actionLabel(RepairStatus status) => switch (status) {
  RepairStatus.accepted => 'Terima permintaan',
  RepairStatus.rejected => 'Tolak permintaan',
  RepairStatus.inProgress => 'Mulai pengerjaan',
  RepairStatus.completed => 'Tandai selesai',
  RepairStatus.unableToRepair => 'Tidak dapat diperbaiki',
  RepairStatus.cancelled => 'Batalkan permintaan',
  _ => throw ArgumentError.value(status),
};

class _RepairDecision extends StatefulWidget {
  const _RepairDecision({
    required this.target,
    required this.submit,
    required this.onConflict,
    required this.onSignIn,
  });

  final RepairStatus target;
  final Future<RepairDetail> Function(String reason) submit;
  final VoidCallback onConflict;
  final Future<bool> Function() onSignIn;

  @override
  State<_RepairDecision> createState() => _RepairDecisionState();
}

class _RepairDecisionState extends State<_RepairDecision> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final detail = await widget.submit(_reason.text.trim());
      if (mounted) Navigator.pop(context, detail);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 409) {
        widget.onConflict();
        Navigator.pop(context);
        return;
      }
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final label = _actionLabel(target);
    final colors = Theme.of(context).colorScheme;
    final destructive = target.needsReason || target == RepairStatus.cancelled;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text('$label?'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(switch (target) {
                RepairStatus.cancelled => 'Mitra tidak dapat melanjutkan permintaan ini. Riwayatnya tetap tersimpan.',
                RepairStatus.completed => 'Tindakan ini menandai reparasi selesai dan tidak dapat diubah kembali.',
                RepairStatus.rejected || RepairStatus.unableToRepair =>
                  'Alasan ini akan terlihat oleh Customer di riwayat.',
                _ => 'Status terbaru akan terlihat oleh Customer.',
              }),
              if (target.needsReason)
                TextFormField(
                  controller: _reason,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: 'Alasan',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    errorText: _error?.fieldErrors['reason'],
                  ),
                  minLines: 2,
                  maxLines: 4,
                  validator: (value) {
                    final reason = value?.trim() ?? '';
                    if (reason.isEmpty) return 'Isi alasan untuk Customer.';
                    return reason.runes.length > 2000
                        ? 'Maksimal 2.000 karakter.'
                        : null;
                  },
                  onChanged: (_) {
                    if (_error?.fieldErrors.containsKey('reason') == true) {
                      setState(() => _error = null);
                    }
                  },
                ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!.message,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              if (_error?.needsSignIn == true)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          final renewed = await widget.onSignIn();
                          if (mounted) {
                            setState(() {
                              _busy = false;
                              if (renewed) _error = null;
                            });
                          }
                        },
                  child: const Text('Masuk kembali'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: _busy || _error?.needsSignIn == true ? null : _submit,
            child: Text(_busy ? 'Memproses…' : label),
          ),
        ],
      ),
    );
  }
}
