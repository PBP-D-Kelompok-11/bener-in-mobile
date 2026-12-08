import 'package:flutter/material.dart';

import '../../data/benerin_api.dart';
import '../../models/repair.dart';
import '../../models/review.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/api_panel.dart';
import '../../widgets/module_page.dart';
import '../../widgets/module_state.dart';
import '../../widgets/review_widgets.dart';
import 'mitra_reviews_page.dart';
import 'review_form_page.dart';

class MyReviewsPage extends StatefulWidget {
  const MyReviewsPage({super.key, required this.api, this.onSignIn});
  final BenerinApi api;
  final Future<bool> Function()? onSignIn;

  @override
  State<MyReviewsPage> createState() => _MyReviewsPageState();
}

class _ReviewData {
  const _ReviewData(this.pending, this.history);
  final List<RepairRequest> pending;
  final List<Review> history;
}

class _MyReviewsPageState extends State<MyReviewsPage> {
  late Future<_ReviewData> _data = _fetch();
  var _history = false;
  int? _deleting;
  ApiException? _error;

  Future<_ReviewData> _fetch() async {
    final responses = await Future.wait([
      widget.api.pendingReviews(),
      widget.api.reviews(),
    ]);
    return _ReviewData(
      responses[0].map(RepairRequest.fromJson).toList(),
      responses[1].map(Review.fromJson).toList(),
    );
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _data = _fetch();
      _error = null;
    });
  }

  Future<void> _write(RepairRequest repair) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          api: widget.api,
          repairId: repair.id,
          itemName: repair.itemName,
          mitraName: repair.partnerName,
          completedAt: repair.updatedAt?.toIso8601String(),
          onSignIn: widget.onSignIn,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    setState(() => _history = true);
    _reload();
    _success('Ulasan berhasil dikirim.');
  }

  Future<void> _edit(Review review) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          api: widget.api,
          repairId: review.repairRequest,
          itemName: review.itemName,
          mitraName: review.mitraName,
          review: review,
          onSignIn: widget.onSignIn,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    _reload();
    _success('Ulasan berhasil diperbarui.');
  }

  Future<void> _delete(Review review) async {
    if (_deleting != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus ulasan?'),
        content: Text(
          'Ulasan untuk ${review.itemName} akan dihapus. '
          'Reparasi ini kembali ke Belum Diulas. Jumlah Impact dan badge tetap sama.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus Ulasan'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _deleting = review.id;
      _error = null;
    });
    var deleted = false;
    try {
      await widget.api.deleteReview(review.id);
      deleted = true;
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _deleting = null);
    }
    if (!mounted || !deleted) return;
    _reload();
    _success('Ulasan dihapus. Reparasi dapat diulas kembali.');
  }

  void _success(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openMitra(Review review) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            MitraReviewsPage(api: widget.api, mitraId: review.mitraId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _deleting == null,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ulasan Saya'),
          actions: [
            IconButton(
              onPressed: _deleting == null ? _reload : null,
              tooltip: 'Perbarui ulasan',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ModulePage(
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('Belum Diulas'),
                  selected: !_history,
                  onSelected: _deleting != null
                      ? null
                      : (_) => setState(() => _history = false),
                ),
                ChoiceChip(
                  label: const Text('Riwayat Ulasan'),
                  selected: _history,
                  onSelected: _deleting != null
                      ? null
                      : (_) => setState(() => _history = true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.section),
            if (_error != null) ...[
              ModuleState(
                icon: Icons.error_outline,
                message: _error!.message,
                isError: true,
                action: ReviewErrorAction(
                  error: _error!,
                  onRetry: _reload,
                  onSignIn: widget.onSignIn,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            ApiPanel<_ReviewData>.fromFuture(
              future: _data,
              onRetry: _reload,
              errorAction: (error) => ReviewErrorAction(
                error: error,
                onRetry: _reload,
                onSignIn: widget.onSignIn,
              ),
              builder: (data) => _history
                  ? _buildHistory(data.history)
                  : _buildPending(data.pending),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPending(List<RepairRequest> repairs) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bagaimana hasil reparasinya?', style: text.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text('Ada ${repairs.length} reparasi yang siap kamu ulas.'),
        const SizedBox(height: AppSpacing.lg),
        if (repairs.isEmpty)
          const ModuleState(
            icon: Icons.task_alt,
            message: 'Semua sudah diulas! Reparasi yang selesai dan belum diulas akan muncul di sini.',
          ),
        for (final repair in repairs) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(repair.itemName, style: text.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(repair.partnerName),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    children: [
                      const Text(
                        'Selesai',
                        style: TextStyle(color: AppColors.success),
                      ),
                      Text(
                        reviewDate(repair.updatedAt?.toIso8601String()),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: () => _write(repair),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Tulis Ulasan'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Ulasan hanya tersedia untuk reparasi yang selesai.',
          style: text.bodySmall,
        ),
      ],
    );
  }

  Widget _buildHistory(List<Review> reviews) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pengalamanmu berarti.', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text('${reviews.length} ulasan untuk membantu sesama.'),
        const SizedBox(height: AppSpacing.lg),
        if (reviews.isEmpty)
          const ModuleState(
            icon: Icons.rate_review_outlined,
            message: 'Belum ada ulasan. Bagikan pengalamanmu lewat tab Belum Diulas.',
          ),
        for (final review in reviews) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(review.itemName, style: theme.textTheme.titleMedium),
                  Text(
                    reviewDate(review.createdAt),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _deleting == null
                        ? () => _openMitra(review)
                        : null,
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(review.mitraName),
                  ),
                  ReviewStars(rating: review.rating),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    review.comment.isEmpty ? 'Tanpa komentar.' : review.comment,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_deleting == review.id)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Menghapus ulasan',
                    ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      TextButton.icon(
                        onPressed: _deleting == null
                            ? () => _edit(review)
                            : null,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                      TextButton.icon(
                        onPressed: _deleting == null
                            ? () => _delete(review)
                            : null,
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}
