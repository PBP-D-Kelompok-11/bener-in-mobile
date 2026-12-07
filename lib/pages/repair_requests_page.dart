import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';
import '../widgets/repair_status_badge.dart';

class RepairRequestsPage extends StatelessWidget {
  const RepairRequestsPage({
    super.key,
    required this.api,
    required this.signedIn,
  });

  final BenerinApi api;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return ModulePage(
      title: 'Permintaan Reparasi',
      description: signedIn
          ? 'Lihat permintaan yang terkait dengan akunmu.'
          : 'Masuk lewat tab Akun untuk melihat permintaan reparasi.',
      children: [
        if (signedIn)
          ApiPanel<List<ApiJson>>(
            load: api.repairs,
            isEmpty: (repairs) => repairs.isEmpty,
            emptyMessage: 'Belum ada permintaan reparasi.',
            builder: (repairs) => Column(
              spacing: AppSpacing.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final repair in repairs)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        spacing: AppSpacing.sm,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${repair['item_name']}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text('${repair['mitra_name']}'),
                          RepairStatusBadge(
                            status: repair['status']?.toString(),
                          ),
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
