import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../pages/account_page.dart';
import '../pages/discovery_page.dart';
import '../pages/partner_page.dart';
import '../pages/repair_requests_page.dart';
import '../pages/review_impact_page.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum _Module {
  account('Akun', Icons.person_outline),
  repairs('Reparasi', Icons.assignment_outlined),
  partner('Mitra', Icons.storefront_outlined),
  discovery('Jelajahi', Icons.map_outlined),
  impact('Impact', Icons.eco_outlined);

  const _Module(this.label, this.icon);

  final String label;
  final IconData icon;
}

class ModuleNavigation extends StatefulWidget {
  const ModuleNavigation({super.key, this.api});

  final BenerinApi? api;

  @override
  State<ModuleNavigation> createState() => _ModuleNavigationState();
}

class _ModuleNavigationState extends State<ModuleNavigation> {
  late final _api = widget.api ?? BenerinApi();
  var _selectedModule = _Module.discovery;
  ApiAccount? _account;
  int? _partnerId;

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/brand/leaf.png',
              width: AppSpacing.xl,
              height: AppSpacing.xl,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Flexible(child: Text('bener.in')),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: switch (_selectedModule) {
        _Module.account => AccountPage(
          api: _api,
          account: _account,
          onAccountChanged: (account) {
            if (mounted) setState(() => _account = account);
          },
        ),
        _Module.repairs => RepairRequestsPage(
          api: _api,
          signedIn: _account != null,
        ),
        _Module.partner => PartnerPage(api: _api, partnerId: _partnerId),
        _Module.discovery => DiscoveryPage(
          api: _api,
          onPartnerSelected: (id) {
            setState(() {
              _partnerId = id;
              _selectedModule = _Module.partner;
            });
          },
        ),
        _Module.impact => ReviewImpactPage(api: _api, account: _account),
      },
      bottomNavigationBar: _ModuleBar(
        selected: _selectedModule,
        onSelected: (module) => setState(() => _selectedModule = module),
      ),
    );
  }
}

class _ModuleBar extends StatelessWidget {
  const _ModuleBar({required this.selected, required this.onSelected});

  final _Module selected;
  final ValueChanged<_Module> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Material NavigationBar caps label scaling. Wrap destinations when the
    // user needs larger labels, keeping the same order and tap handlers.
    final largeLabels =
        MediaQuery.textScalerOf(context)
            .scale(AppTypography.navigationLabelSize) >
        14;
    final narrow = MediaQuery.sizeOf(context).width < 320;

    return Material(
      color: colors.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          if (narrow || largeLabels)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Semantics(
                  role: SemanticsRole.tabBar,
                  container: true,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.xs,
                    children: [
                      for (final module in _Module.values)
                        Semantics(
                          role: SemanticsRole.tab,
                          label: module.label,
                          selected: module == selected,
                          onTap: () => onSelected(module),
                          child: ExcludeSemantics(
                            child: TextButton.icon(
                              onPressed: () => onSelected(module),
                              style: TextButton.styleFrom(
                                backgroundColor: module == selected
                                    ? colors.secondaryContainer
                                    : null,
                                foregroundColor: module == selected
                                    ? colors.onSecondaryContainer
                                    : colors.onSurfaceVariant,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                textStyle: theme.textTheme.labelMedium,
                              ),
                              icon: Icon(module.icon, size: 20),
                              label: Text(module.label),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            )
          else
            NavigationBar(
              selectedIndex: selected.index,
              onDestinationSelected: (index) =>
                  onSelected(_Module.values[index]),
              destinations: [
                for (final module in _Module.values)
                  NavigationDestination(
                    icon: Icon(module.icon),
                    label: module.label,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
