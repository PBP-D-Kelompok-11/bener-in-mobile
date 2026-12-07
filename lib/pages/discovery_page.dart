import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_category_icon.dart';

class DiscoveryPage extends StatelessWidget {
  const DiscoveryPage({
    super.key,
    required this.api,
    required this.onPartnerSelected,
  });

  final BenerinApi api;
  final ValueChanged<int> onPartnerSelected;

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Peta Reparasi',
      description: 'Daftar mitra terdaftar dalam radius 10 km dari Depok.',
      children: [
        ApiPanel<List<ApiJson>>(
          load: api.nearby,
          isEmpty: (partners) => partners.isEmpty,
          emptyMessage: 'Belum ada mitra yang ditemukan di area ini.',
          builder: (partners) => Column(
            spacing: AppSpacing.md,
            children: [
              for (final partner in partners)
                Card(
                  child: ListTile(
                    leading: RepairCategoryIcon(services: partner['layanan']),
                    title: Text('${partner['name']}'),
                    subtitle: Text(
                      '${partner['address']} · ${partner['distance_km']} km',
                    ),
                    trailing: const Icon(Icons.chevron_right),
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
