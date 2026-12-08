import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_category_icon.dart';
import 'review/mitra_reviews_page.dart';

class PartnerPage extends StatelessWidget {
  const PartnerPage({
    super.key,
    required this.api,
    required this.partnerId,
    this.onApplyRepair,
  });

  final BenerinApi api;
  final int partnerId;
  final ValueChanged<RegisteredRepairPartner>? onApplyRepair;

  RegisteredRepairPartner? _registeredPartner(ApiJson partner) {
    if (onApplyRepair == null) return null;
    try {
      return RegisteredRepairPartner.fromDetail(partner, partnerId);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ModulePage(
      children: [
        ApiPanel<ApiJson>(
          key: ValueKey(partnerId),
          load: () => api.partner(partnerId),
          builder: (partner) {
            final registered = _registeredPartner(partner);
            final services = repairServices(partner['layanan']);
            final phone = switch (partner['phone']) {
              final String number when number.trim().isNotEmpty => number,
              _ => null,
            };
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepairCategoryIcon(services: partner['layanan']),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  header: true,
                  child: Text(
                    '${partner['name']}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          MitraReviewsPage(api: api, mitraId: partnerId),
                    ),
                  ),
                  icon: const Icon(Icons.star_outline),
                  label: const Text('Lihat Ulasan Mitra'),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (registered != null) ...[
                  FilledButton.icon(
                    onPressed: () => onApplyRepair!(registered),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajukan reparasi'),
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
                if (services.isNotEmpty) ...[
                  Text('Layanan reparasi', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final service in services)
                        Chip(label: Text(service)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
                Text(
                  phone == null ? 'Lokasi' : 'Lokasi dan kontak',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.place_outlined),
                        title: const Text('Alamat'),
                        subtitle: Text('${partner['address']}'),
                      ),
                      if (phone != null) ...[
                        const Divider(
                          height: 1,
                          indent: AppSpacing.lg,
                          endIndent: AppSpacing.lg,
                        ),
                        ListTile(
                          leading: const Icon(Icons.phone_outlined),
                          title: const Text('Telepon'),
                          subtitle: Text(phone),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
