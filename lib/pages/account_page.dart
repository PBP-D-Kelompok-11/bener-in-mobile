import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import 'mitra_profile_manage_page.dart';
import 'registration_page.dart';
import 'profile_page.dart';
import 'review/mitra_reviews_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({
    super.key,
    required this.api,
    required this.account,
    required this.onAccountChanged,
    this.allowRegistration = true,
    this.onProfileUpdated,
  });

  final BenerinApi api;
  final ApiAccount? account;
  final ValueChanged<ApiAccount?> onAccountChanged;
  final bool allowRegistration;
  final ValueChanged<ApiAccount>? onProfileUpdated;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  ApiJson? _profile;

  @override
  void initState() {
    super.initState();
    if (widget.account != null) _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.api.myProfile();
      if (mounted &&
          widget.account?.id == profile['id'] &&
          widget.account?.role == profile['role']) {
        setState(() => _profile = profile);
      }
    } on ApiException {
      // The account remains usable if its optional profile preview cannot load.
    }
  }

  Future<void> _editProfile() async {
    final account = widget.account;
    if (account == null) return;
    final profile = await Navigator.of(context).push<ApiJson>(
      MaterialPageRoute(
        builder: (_) => ProfilePage(api: widget.api, account: account),
      ),
    );
    if (!mounted || profile == null) return;
    setState(() => _profile = profile);
    final name = profile['nama_lengkap'];
    if (name is String) {
      widget.onProfileUpdated?.call(
        ApiAccount(id: account.id, role: account.role, name: name),
      );
    }
  }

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

  Future<void> _openMyReviews() async {
  if (widget.account?.role != 'mitra') return;

  setState(() {
    _busy = true;
    _error = null;
  });

  try {
    final profile = await widget.api.myMitraProfile();
    final mitraId = profile['id'];

    if (!mounted) return;

    if (mitraId is! int || mitraId <= 0) {
      throw const ApiException('ID Mitra tidak ditemukan.');
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MitraReviewsPage(
          api: widget.api,
          mitraId: mitraId,
        ),
      ),
    );
  } on ApiException catch (error) {
    if (mounted) {
      setState(() => _error = error.message);
    }
  } finally {
    if (mounted) {
      setState(() => _busy = false);
    }
  }
}

  Future<void> _register() async {
    final account = await Navigator.of(context).push<ApiAccount>(
      MaterialPageRoute(builder: (_) => RegistrationPage(api: widget.api)),
    );
    if (mounted && account != null) widget.onAccountChanged(account);
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photoData = _profile?['photo_base64'];
    final photo = photoData is String ? base64Decode(photoData) : null;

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
                    backgroundImage: photo == null ? null : MemoryImage(photo),
                    child: photo == null
                        ? const Icon(Icons.person_outline)
                        : null,
                  ),
                  Expanded(
                    child: Column(
                      spacing: AppSpacing.xs,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (_profile?['nama_lengkap'] as String?) ??
                              account.name,
                          style: theme.textTheme.titleLarge,
                        ),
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
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: const Text('Masuk'),
                ),
              ),
              if (widget.allowRegistration)
                TextButton(
                  onPressed: _busy ? null : _register,
                  child: const Text('Daftar'),
                ),
            ],
          )
        else ...[
          FilledButton.icon(
            onPressed: _busy ? null : _editProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profil'),
          ),
          const SizedBox(height: AppSpacing.md),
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

            OutlinedButton.icon(
              onPressed: _busy ? null : _openMyReviews,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Ulasan Masuk'),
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
