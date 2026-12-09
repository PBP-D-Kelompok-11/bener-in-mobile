import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/repair.dart';
import '../pages/account_page.dart';
import '../pages/discovery_page.dart';
import '../pages/home_page.dart';
import '../pages/partner_page.dart';
import '../pages/repair_detail_page.dart';
import '../pages/repair_form_page.dart';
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
  Future<RepairPage>? _repairs;
  RegisteredRepairPartner? _pendingPartner;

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
      if (module != _Module.account) _pendingPartner = null;
      _visited.add(module);
    });
  }

  void _accountChanged(ApiAccount? account) {
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final pendingPartner = _pendingPartner;
    setState(() {
      _account = account;
      final target = _afterLogin;
      _selected = account != null && target != null && _modules.contains(target)
          ? target
          : _Module.home;
      _afterLogin = null;
      _pendingPartner = null;
      // Discard retained data and requests whenever the signed-in identity changes.
      _session++;
      _repairs = null;
      _visited = {_selected};
    });
    if (account?.role == 'customer' && pendingPartner != null) {
      final session = _session;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && session == _session) _openSubmission(pendingPartner);
      });
    }
  }

  Future<void> _retryRepairs() async {
    if (_account == null) return;
    final result = _fetchRepairs();
    setState(() {
      _repairs = result;
    });
    try {
      await result;
    } on ApiException {
      // The list panel displays the failure; mutations keep their own result.
    }
  }

  Future<RepairPage> _fetchRepairs() {
    final result = _api.repairPage(RepairScope.all);
    // Beranda's preview can be below the fold when the request completes.
    // The original Future still delivers its error to either panel.
    unawaited(result.then<void>((_) {}, onError: (Object _, StackTrace _) {}));
    return result;
  }

  Future<void> _openPartner(int id, {bool allowSubmission = true}) async {
    if (id <= 0) return;
    final session = _session;
    final selected = await Navigator.of(context).push<RegisteredRepairPartner>(
      MaterialPageRoute<RegisteredRepairPartner>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Profil Mitra')),
          body: PartnerPage(
            api: _api,
            partnerId: id,
            onApplyRepair:
                allowSubmission &&
                    (_account == null || _account?.role == 'customer')
                ? (partner) => Navigator.pop(context, partner)
                : null,
          ),
        ),
      ),
    );
    if (!mounted || session != _session || selected == null) return;
    if (_account == null) {
      _pendingPartner = selected;
      _select(_Module.account, afterLogin: _Module.repairs);
    } else if (_account?.role == 'customer') {
      await _openSubmission(selected);
    }
  }

  Future<void> _openSubmission(RegisteredRepairPartner partner) async {
    if (_account?.role != 'customer') return;
    final session = _session;
    var created = false;
    final detail = await Navigator.of(context).push<RepairDetail>(
      MaterialPageRoute(
        builder: (context) => RepairFormPage(
          api: _api,
          partner: partner,
          onRefresh: _retryRepairs,
          onSignIn: _renewRepairSession,
          onCreated: () => created = true,
        ),
      ),
    );
    if (!mounted || session != _session || !created) return;
    _select(_Module.repairs);
    if (detail != null) _openRepairDetail(detail.request.id, initial: detail);
  }

  void _openRepairDetail(int id, {RepairDetail? initial}) {
    if (id <= 0 || _account == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => RepairDetailPage(
          api: _api,
          id: id,
          isMitra: _isMitra,
          initial: initial,
          onRefresh: _retryRepairs,
          onSignIn: _renewRepairSession,
          onPartner: (partnerId) =>
              _openPartner(partnerId, allowSubmission: false),
        ),
      ),
    );
  }

  Future<bool> _renewRepairSession() async {
    final previous = _account;
    final account = await Navigator.of(context).push<ApiAccount>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Perbarui sesi')),
          body: AccountPage(
            allowRegistration: false,
            api: _api,
            account: null,
            onAccountChanged: (account) {
              if (context.mounted && account != null) {
                Navigator.pop(context, account);
              }
            },
          ),
        ),
      ),
    );
    if (!mounted || account == null) return false;
    if (previous?.id != null &&
        previous?.id == account.id &&
        previous?.role == account.role) {
      return true;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    _accountChanged(account);
    return false;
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
        onRepairDetail: _openRepairDetail,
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
                loadPage: _api.repairPage,
                onRefresh: _retryRepairs,
                onSignIn: _renewRepairSession,
                isMitra: _isMitra,
                onDetail: _openRepairDetail,
                onApply: () => _select(_Module.discovery),
              ),
      _Module.impact =>
        _account?.role == 'customer'
            ? ReviewImpactPage(
                api: _api,
                account: _account,
                onSignIn: _renewRepairSession,
              )
            : _signInGate(_Module.impact),
      _Module.account => AccountPage(
        api: _api,
        account: _account,
        onAccountChanged: _accountChanged,
        onProfileUpdated: (account) => setState(() => _account = account),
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
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppSpacing.section),
          ),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: narrow || largeLabels
            ? Padding(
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
              )
            : NavigationBar(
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
      ),
    );
  }
}
