import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import 'mitra_profile_manage_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({
    super.key,
    required this.api,
    required this.account,
    required this.onAccountChanged,
  });

  final BenerinApi api;
  final ApiAccount? account;
  final ValueChanged<ApiAccount?> onAccountChanged;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final signedIn = widget.account != null;
    if (!signedIn && !_form.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    final onAccountChanged = widget.onAccountChanged;
    try {
      if (signedIn) {
        await widget.api.logout();
        onAccountChanged(null);
      } else {
        final account = await widget.api.login(
          _username.text.trim(),
          _password.text,
        );
        if (mounted) _password.clear();
        onAccountChanged(account);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ModulePage(
      title: account == null ? 'Masuk ke bener.in' : 'Akun saya',
      description: account == null
          ? 'Gunakan akun Customer atau Mitra Reparasi dari bener.in.'
          : null,
      children: [
        if (account == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _form,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _username,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Masukkan username.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _password,
                      decoration: const InputDecoration(
                        labelText: 'Kata sandi',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      obscureText: true,
                      validator: (value) => value == null || value.isEmpty
                          ? 'Masukkan kata sandi.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  CircleAvatar(
                    radius: AppSpacing.section,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: const Icon(Icons.person_outline),
                  ),
                  Expanded(
                    child: Column(
                      spacing: AppSpacing.xs,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(account.name, style: theme.textTheme.titleLarge),
                        Text(
                          account.role == 'customer'
                              ? 'Customer'
                              : 'Mitra Reparasi',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          ModuleState(
            icon: Icons.error_outline,
            message: _error!,
            isError: true,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (_busy) ...[
          const LinearProgressIndicator(semanticsLabel: 'Memproses akun'),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (account == null)
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: const Text('Masuk'),
          )
        else ...[
          if (account.role == 'mitra') ...[
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => MitraProfileManagePage(api: widget.api),
                      ),
                    ),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Kelola Profil Usaha'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _submit,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ),
        ],
      ],
    );
  }
}