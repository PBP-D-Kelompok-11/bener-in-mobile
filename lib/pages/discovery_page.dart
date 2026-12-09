import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_category_icon.dart';
import 'saved_places_page.dart';

class DiscoveryPage extends StatelessWidget {
  const DiscoveryPage({
    super.key,
    required this.api,
    required this.onPartnerSelected,
  });

  final BenerinApi api;
  final ValueChanged<int> onPartnerSelected;

  Future<void> _save(BuildContext context, ApiJson partner) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.savePlace(partner['id'] as int);
      messenger.showSnackBar(
        SnackBar(content: Text('${partner['name']} disimpan.')),
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 403
                ? 'Masuk sebagai Customer lewat tab Akun untuk menyimpan tempat.'
                : error.message,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ModulePage(
      title: 'Jelajahi tempat reparasi',
      description: 'Pencarian dalam radius 10 km dari titik di Depok.',
      children: [
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => SavedPlacesPage(api: api)),
          ),
          icon: const Icon(Icons.bookmarks_outlined),
          label: const Text('Tempat tersimpan'),
        ),
        const SizedBox(height: AppSpacing.section),

        Text('Mitra terdaftar', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        ApiPanel<List<ApiJson>>(
          load: api.nearby,
          isEmpty: (partners) => partners.isEmpty,
          emptyMessage: 'Belum ada mitra terdaftar dalam area pencarian Depok.',
          builder: (partners) => Column(
            spacing: AppSpacing.md,
            children: [
              for (final partner in partners)
                Card(
                  child: ListTile(
                    leading: RepairCategoryIcon(services: partner['layanan']),
                    title: Text(
                      '${partner['name']}',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: _PartnerLocation(partner: partner),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Simpan tempat',
                          icon: const Icon(Icons.bookmark_add_outlined),
                          onPressed: () => _save(context, partner),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => onPartnerSelected(partner['id'] as int),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PartnerLocation extends StatelessWidget {
  const _PartnerLocation({required this.partner});

  final ApiJson partner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final services = repairServices(partner['layanan']);
    final distance = partner['distance_km'];
    return Column(
      spacing: AppSpacing.xs,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${partner['address']}'),
        if (services.isNotEmpty)
          Text(
            services.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (distance is num)
          Text(
            '$distance km dari titik pencarian',
            style: theme.textTheme.labelMedium,
          ),
      ],
    );
  }
}
