import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/repair_category_icon.dart';
import '../widgets/repair_editorial.dart';
import '../widgets/repair_status_badge.dart';

class RepairFormPage extends StatefulWidget {
  const RepairFormPage({
    super.key,
    required this.api,
    required this.onRefresh,
    required this.onSignIn,
    this.partner,
    this.editing,
    this.onConflict,
    this.onCreated,
  }) : assert((partner == null) != (editing == null));

  final BenerinApi api;
  final RegisteredRepairPartner? partner;
  final RepairDetail? editing;
  final Future<void> Function() onRefresh;
  final Future<bool> Function() onSignIn;
  final VoidCallback? onConflict;
  final VoidCallback? onCreated;

  @override
  State<RepairFormPage> createState() => _RepairFormPageState();
}

class _RepairFormPageState extends State<RepairFormPage> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final _item = TextEditingController(
    text: widget.editing?.request.itemName,
  );
  late final _description = TextEditingController(
    text: widget.editing?.request.description,
  );
  String? _category;
  String? _key;
  bool _confirming = false;
  bool _busy = false;
  bool _uncertain = false;
  bool _asking = false;
  ApiException? _error;
  final _fieldErrors = <String, String>{};
  RepairDetail? _created;

  bool get _editing => widget.editing != null;
  bool get _dirty =>
      _item.text != (widget.editing?.request.itemName ?? '') ||
      _description.text != (widget.editing?.request.description ?? '') ||
      _category != null;
  bool get _hasErrors => _fieldErrors.isNotEmpty;

  @override
  void dispose() {
    _item.dispose();
    _description.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _goToFields() {
    setState(() => _confirming = false);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _back() async {
    if (_busy || _asking) return;
    if (_confirming && !_uncertain && _created == null) {
      _goToFields();
      return;
    }
    if (_created == null && _dirty) {
      _asking = true;
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tutup formulir?'),
          content: Text(
            _uncertain
                ? 'Pengajuan mungkin sudah tersimpan. Periksa daftar reparasi sebelum membuat pengajuan baru.'
                : 'Isian yang belum dikirim akan hilang.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Lanjut mengisi'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tutup formulir'),
            ),
          ],
        ),
      );
      _asking = false;
      if (!mounted || discard != true) return;
    }
    Navigator.pop(context);
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_confirming) {
      if (!_form.currentState!.validate() || _hasErrors) return;
      FocusScope.of(context).unfocus();
      if (!_editing) {
        setState(() {
          _error = null;
          _confirming = true;
        });
        if (_scroll.hasClients) _scroll.jumpTo(0);
        return;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final name = _item.text.trim();
    final description = _description.text.trim();
    try {
      final original = widget.editing?.request;
      final detail = original == null
          ? await widget.api.createRepair(
              category: _category!,
              itemName: name,
              description: description,
              partner: widget.partner!,
              idempotencyKey: _key ??= _newSubmissionKey(),
            )
          : await widget.api.editRepair(
              original.id,
              itemName: name != original.itemName ? name : null,
              description: description != original.description
                  ? description
                  : null,
            );
      if (!mounted) return;
      unawaited(widget.onRefresh());
      if (_editing) {
        Navigator.pop(context, detail);
      } else {
        widget.onCreated?.call();
        setState(() => _created = detail);
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_editing && error.statusCode == 409) {
        widget.onConflict?.call();
        Navigator.pop(context);
        return;
      }
      final code = error.statusCode;
      final uncertain =
          !_editing && (code == null || code >= 500 || code == 409);
      if (uncertain) unawaited(widget.onRefresh());
      setState(() {
        _uncertain = _uncertain || uncertain;
        _error = error;
        _fieldErrors.addAll(error.fieldErrors);
      });
      if (_hasErrors && !_uncertain) _goToFields();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _renewSession() async {
    setState(() => _busy = true);
    final signedIn = await widget.onSignIn();
    if (mounted) {
      setState(() {
        _busy = false;
        if (signedIn) _error = null;
      });
    }
  }

  void _changed(String field) => setState(() {
    _fieldErrors.remove(field);
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final created = _created;
    final canClose = !_busy && (created != null || !_dirty);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final title = created != null
        ? (largeText ? 'Terkirim' : 'Pengajuan terkirim')
        : _editing
        ? (largeText ? 'Edit' : 'Edit permintaan')
        : (largeText ? 'Pengajuan' : 'Ajukan reparasi');
    return PopScope<RepairDetail>(
      canPop: canClose,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: created == null ? null : colors.primary,
        appBar: AppBar(
          title: Text(title),
          backgroundColor: created == null ? null : colors.primary,
          foregroundColor: created == null ? null : colors.onPrimary,
          titleTextStyle: created == null
              ? null
              : theme.appBarTheme.titleTextStyle?.copyWith(
                  color: colors.onPrimary,
                ),
          systemOverlayStyle: created == null
              ? null
              : SystemUiOverlayStyle.light.copyWith(
                  systemNavigationBarColor: colors.primary,
                  systemNavigationBarIconBrightness: Brightness.light,
                ),
          leading: BackButton(onPressed: _busy ? null : _back),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: created != null
                        ? _Success(detail: created)
                        : ListView(
                            controller: _scroll,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(AppSpacing.page),
                            children: [
                              Text(
                                _editing
                                    ? 'Barang dan kerusakan'
                                    : _confirming
                                    ? '2 dari 2 · Konfirmasi'
                                    : '1 dari 2 · Detail barang',
                                style: theme.textTheme.labelLarge,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Semantics(
                                header: true,
                                child: Text(
                                  _editing
                                      ? widget.editing!.request.itemName
                                      : _confirming
                                      ? 'Periksa pengajuanmu'
                                      : 'Apa yang ingin kamu perbaiki?',
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.section),
                              if (_error != null) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    _uncertain
                                        ? 'Hasil pengajuan belum diketahui. Daftar reparasi diperbarui. Jika perlu, kirim ulang pengajuan yang sama.'
                                        : _error!.message,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                                if (_error!.needsSignIn)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: _busy ? null : _renewSession,
                                      child: const Text('Masuk kembali'),
                                    ),
                                  ),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                              if (_confirming) ...[
                                _Preview(
                                  label:
                                      repairCategoryLabels[_category] ??
                                      _category!,
                                  name: _item.text.trim(),
                                  description: _description.text.trim(),
                                  partner: widget.partner!.name,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                const Text(
                                  'Mitra yang dipilih akan meninjau permintaanmu. Mitra tidak dapat diganti setelah pengajuan dikirim.',
                                ),
                                if (!_uncertain)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                      onPressed: _busy ? null : _goToFields,
                                      child: const Text('Ubah isian'),
                                    ),
                                  ),
                              ] else
                                _fields(context),
                            ],
                          ),
                  ),
                ),
              ),
              RepairActionBar(
                onPrimarySurface: created != null,
                label: created != null
                    ? 'Lihat detail reparasi'
                    : _editing
                    ? 'Simpan perubahan'
                    : _confirming
                    ? _uncertain
                          ? 'Kirim ulang pengajuan'
                          : 'Kirim permintaan'
                    : 'Tinjau pengajuan',
                busy: _busy,
                onPressed: created != null
                    ? () => Navigator.pop(context, created)
                    : _error?.needsSignIn == true
                    ? null
                    : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context) {
    final partner = widget.partner;
    return Form(
      key: _form,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          if (partner != null) ...[
            _PartnerSummary(partner: partner),
            if (_fieldErrors['mitra_id'] case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              isDense: false,
              itemHeight: null,
              decoration: InputDecoration(
                labelText: 'Kategori barang',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                errorText: _fieldErrors['category'],
              ),
              selectedItemBuilder: (context) => [
                for (final label in repairCategoryLabels.values)
                  Align(alignment: Alignment.centerLeft, child: Text(label)),
              ],
              items: [
                for (final entry in repairCategoryLabels.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        spacing: AppSpacing.sm,
                        children: [
                          Expanded(child: Text(entry.value)),
                          if (entry.key == _category)
                            const Icon(Icons.check, size: 18),
                        ],
                      ),
                    ),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (category) {
                      _category = category;
                      _changed('category');
                    },
              validator: (value) =>
                  value == null ? 'Pilih kategori barang.' : null,
            ),
            if (_category != null && !partner.services.contains(_category))
              const Text(
                'Kategori ini tidak tercantum pada layanan Mitra. Kamu tetap bisa mengajukan ke Mitra aktif ini.',
              ),
          ],
          TextFormField(
            controller: _item,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: 'Nama barang',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: _fieldErrors['item_name'],
            ),
            textInputAction: TextInputAction.next,
            validator: (value) =>
                _requiredLength(value, 'Isi nama barang.', 150),
            onChanged: (_) => _changed('item_name'),
          ),
          TextFormField(
            controller: _description,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: 'Deskripsi kerusakan',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: _fieldErrors['description'],
            ),
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            validator: (value) =>
                _requiredLength(value, 'Jelaskan kerusakan barang.'),
            onChanged: (_) => _changed('description'),
          ),
        ],
      ),
    );
  }
}

String? _requiredLength(String? value, String missing, [int? limit]) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return missing;
  return limit != null && trimmed.runes.length > limit
      ? 'Maksimal $limit karakter.'
      : null;
}

String _newSubmissionKey() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class _PartnerSummary extends StatelessWidget {
  const _PartnerSummary({required this.partner});

  final RegisteredRepairPartner partner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final services = repairServices(partner.services);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text('Dikirim ke Mitra', style: theme.textTheme.labelMedium),
            Text(partner.name, style: theme.textTheme.titleMedium),
            if (services.isNotEmpty)
              Text(services.join(' · '), style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.label,
    required this.name,
    required this.description,
    required this.partner,
  });

  final String label, name, description, partner;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dikirim ke Mitra', style: type.labelMedium),
            Text(partner, style: type.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Text(label, style: type.labelMedium),
            Text(name, style: type.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(description),
          ],
        ),
      ),
    );
  }
}

class _Success extends StatelessWidget {
  const _Success({required this.detail});

  final RepairDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: colors.onPrimary),
              textAlign: TextAlign.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.md,
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: colors.surface,
                    foregroundColor: colors.primary,
                    child: const Icon(Icons.check_rounded, size: 48),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      'Permintaan berhasil dikirim',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  Text(
                    detail.request.status == RepairStatus.pending
                        ? 'Mitra akan meninjau permintaan reparasimu.'
                        : 'Detail menampilkan status terbaru dari Mitra.',
                  ),
                  Text(
                    detail.request.itemName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onPrimary,
                    ),
                  ),
                  Text(detail.request.partnerName),
                  RepairStatusBadge(status: detail.request.statusKey),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Kembali ke daftar reparasi',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
