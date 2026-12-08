import 'package:flutter/material.dart';

import '../../data/benerin_api.dart';
import '../../models/review.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/api_panel.dart';
import '../../widgets/module_page.dart';
import '../../widgets/module_state.dart';
import '../../widgets/review_widgets.dart';

class MitraReviewsPage extends StatefulWidget {
  const MitraReviewsPage({super.key, required this.api, required this.mitraId});
  final BenerinApi api;
  final int mitraId;

  @override
  State<MitraReviewsPage> createState() => _MitraReviewsPageState();
}

class _MitraReviewsPageState extends State<MitraReviewsPage> {
  var _revision = 0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ulasan Mitra'),
        actions: [
          IconButton(
            tooltip: 'Perbarui ulasan Mitra',
            onPressed: () => setState(() => _revision++),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ModulePage(
        children: [
          ApiPanel<MitraReviewSummary>(
            key: ValueKey((widget.mitraId, _revision)),
            load: () async => MitraReviewSummary.fromJson(
              await widget.api.mitraReviews(widget.mitraId),
            ),
            builder: (summary) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.mitraName, style: text.titleLarge),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          summary.averageRating?.toStringAsFixed(1) ??
                              'Belum ada rating',
                          style: text.displaySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Dari ${summary.totalReviews} ulasan Customer',
                          style: text.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Pengalaman reparasi, langsung dari pengguna.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                Text('Semua ulasan', style: text.titleLarge),
                const SizedBox(height: AppSpacing.lg),
                if (summary.reviews.isEmpty)
                  const ModuleState(
                    icon: Icons.rate_review_outlined,
                    message: 'Mitra ini belum memiliki ulasan.',
                  ),
                for (final review in summary.reviews) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            review.customerName.trim().isEmpty
                                ? 'Customer'
                                : review.customerName,
                            style: text.titleMedium,
                          ),
                          Text(review.itemName, style: text.bodySmall),
                          Text(
                            reviewDate(review.createdAt),
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ReviewStars(rating: review.rating),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            review.comment.isEmpty
                                ? 'Tanpa komentar.'
                                : review.comment,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
