import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../pages/account_page.dart';
import '../pages/discovery_page.dart';
import '../pages/home_page.dart';
import '../pages/partner_page.dart';
import '../pages/repair_requests_page.dart';
import '../pages/review_impact_page.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';

enum _Module {
  home('Beranda', Icons.home_outlined, Icons.home),
  discovery('Jelajahi', Icons.place_outlined, Icons.place),
  repairs('Reparasi', Icons.assignment_outlined, Icons.assignment),
  impact('Impact', Icons.eco_outlined, Icons.eco),
  account('Akun', Icons.person_outline, Icons.person);

  const _Module(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class ModuleNavigation extends StatefulWidget {
  const ModuleNavigation({super.key, this.api});

  final BenerinApi? api;

  @override
  State<ModuleNavigation> createState() => _ModuleNavigationState();
}

class _ModuleNavigationState extends State<ModuleNavigation> {
  static const _mitraModules = [
    _Module.home,
    _Module.repairs,
    _Module.discovery,
    _Module.account,
  ];

  late final _api = widget.api ?? BenerinApi();
  var _selected = _Module.home;
  var _visited = {_Module.home};
  var _session = 0;
  ApiAccount? _account;
  _Module? _afterLogin;
  Future<List<ApiJson>>? _repairs;

  bool get _isMitra => _account?.role == 'mitra';
  List<_Module> get _modules => _isMitra ? _mitraModules : _Module.values;

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  void _select(_Module module, {_Module? afterLogin}) {
    if (!_modules.contains(module)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _selected = module;
      _afterLogin = afterLogin;
      _visited.add(module);
    });
  }

  void _accountChanged(ApiAccount? account) {
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _account = account;
      final target = _afterLogin;
      _selected = account != null && target != null && _modules.contains(target)
          ? target
          : _Module.home;
      _afterLogin = null;
      // Discard retained data and requests whenever the signed-in identity changes.
      _session++;
      _repairs = null;
      _visited = {_selected};
    });
  }

  void _retryRepairs() {
    if (_account == null) return;
    final result = _fetchRepairs();
    setState(() {
      _repairs = result;
    });
  }

  Future<List<ApiJson>> _fetchRepairs() {
    final result = _api.repairs();
    // Beranda's preview can be below the fold when the request completes.
    // The original Future still delivers its error to either panel.
    unawaited(result.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
    return result;
  }

  void _openPartner(int id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Profil Mitra')),
          body: PartnerPage(api: _api, partnerId: id),
        ),
      ),
    );
  }

  Widget _signInGate(_Module module) {
    final isImpact = module == _Module.impact;
    return ModulePage(
      title: isImpact ? 'Impact' : 'Reparasi',
      children: [
        ModuleState(
          icon: Icons.lock_outline,
          message: isImpact
              ? 'Masuk sebagai Customer untuk melihat dampak reparasimu.'
              : 'Masuk untuk melihat permintaan reparasi akunmu.',
          action: FilledButton(
            onPressed: () => _select(_Module.account, afterLogin: module),
            child: const Text('Masuk ke akun'),
          ),
        ),
      ],
    );
  }

  Widget _buildModule(_Module module) {
    return switch (module) {
      _Module.home => HomePage(
        account: _account,
        repairs: _repairs,
        onRetry: _retryRepairs,
        onExplore: () => _select(_Module.discovery),
        onRepairs: () => _account == null
            ? _select(_Module.account, afterLogin: _Module.repairs)
            : _select(_Module.repairs),
        onAccount: () => _select(_Module.account),
      ),
      _Module.discovery => DiscoveryPage(
        api: _api,
        onPartnerSelected: _openPartner,
      ),
      _Module.repairs =>
        _repairs == null
            ? _signInGate(_Module.repairs)
            : RepairRequestsPage(
                repairs: _repairs!,
                onRetry: _retryRepairs,
                isMitra: _isMitra,
              ),
      _Module.impact =>
        _account?.role == 'customer'
            ? ReviewImpactPage(api: _api, account: _account)
            : _signInGate(_Module.impact),
      _Module.account => AccountPage(
        api: _api,
        account: _account,
        onAccountChanged: _accountChanged,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_account != null &&
        (_visited.contains(_Module.home) ||
            _visited.contains(_Module.repairs))) {
      _repairs ??= _fetchRepairs();
    }
    return PopScope(
      canPop: _selected == _Module.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != _Module.home) _select(_Module.home);
      },
      child: Scaffold(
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
          actions: [
            if (_selected != _Module.account)
              IconButton(
                tooltip: _account == null
                    ? 'Buka halaman masuk'
                    : 'Buka akun saya',
                onPressed: () => _select(_Module.account),
                icon: const Icon(Icons.account_circle_outlined),
              ),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: IndexedStack(
          index: _modules.indexOf(_selected),
          children: [
            for (final module in _modules)
              TickerMode(
                key: ValueKey((_session, module)),
                enabled: module == _selected,
                child: _visited.contains(module)
                    ? _buildModule(module)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
        bottomNavigationBar: _ModuleBar(
          modules: _modules,
          selected: _selected,
          onSelected: _select,
          repairLabel: _isMitra ? 'Permintaan' : 'Reparasi',
        ),
      ),
    );
  }
}

class _ModuleBar extends StatelessWidget {
  const _ModuleBar({
    required this.modules,
    required this.selected,
    required this.onSelected,
    required this.repairLabel,
  });

  final List<_Module> modules;
  final _Module selected;
  final ValueChanged<_Module> onSelected;
  final String repairLabel;

  String _label(_Module module) =>
      module == _Module.repairs ? repairLabel : module.label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Material NavigationBar caps label scaling. Wrap full-size text controls
    // when the user needs larger labels.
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
                      for (final module in modules)
                        Semantics(
                          role: SemanticsRole.tab,
                          label: _label(module),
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
                              icon: Icon(
                                module == selected
                                    ? module.selectedIcon
                                    : module.icon,
                                size: 20,
                              ),
                              label: Text(_label(module)),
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
              selectedIndex: modules.indexOf(selected),
              onDestinationSelected: (index) => onSelected(modules[index]),
              destinations: [
                for (final module in modules)
                  NavigationDestination(
                    icon: Icon(module.icon),
                    selectedIcon: Icon(module.selectedIcon),
                    label: _label(module),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
