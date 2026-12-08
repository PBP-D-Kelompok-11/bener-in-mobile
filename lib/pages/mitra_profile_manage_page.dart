import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/mitra_profile.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import '../widgets/repair_category_icon.dart';

class MitraProfileManagePage extends StatefulWidget {
  const MitraProfileManagePage({super.key, required this.api});

  final BenerinApi api;

  @override
  State<MitraProfileManagePage> createState() => _MitraProfileManagePageState();
}

class _MitraProfileManagePageState extends State<MitraProfileManagePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  final Set<String> _selectedServices = {};
  bool _loading = true;
  bool _saving = false;
  bool _editing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await widget.api.myMitraProfile();
      final profile = MitraProfile.fromJson(json);
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.name;
        _addressController.text = profile.address;
        _phoneController.text = profile.phone;
        _selectedServices
          ..clear()
          ..addAll(profile.layanan);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu layanan reparasi.')),
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final json = await widget.api.updateMyMitraProfile(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        layanan: _selectedServices.toList(),
        phone: _phoneController.text.trim(),
      );
      final updated = MitraProfile.fromJson(json);
      if (!mounted) return;
      setState(() {
        _nameController.text = updated.name;
        _addressController.text = updated.address;
        _phoneController.text = updated.phone;
        _selectedServices
          ..clear()
          ..addAll(updated.layanan);
        _saving = false;
        _editing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil usaha berhasil diperbarui.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Usaha Mitra'),
        actions: [
          if (!_loading && !_editing)
            IconButton(
              tooltip: 'Edit profil usaha',
              onPressed: () => setState(() => _editing = true),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && !_editing
          ? ModulePage(
              children: [
                ModuleState(
                  icon: Icons.error_outline,
                  message: _error!,
                  isError: true,
                  action: FilledButton(
                    onPressed: _loadProfile,
                    child: const Text('Coba lagi'),
                  ),
                ),
              ],
            )
          : ModulePage(
              title: _editing ? 'Edit Profil Usaha' : _nameController.text,
              description: _editing
                  ? 'Perbarui informasi usaha yang akan dilihat Customer.'
                  : 'Informasi usaha, layanan, alamat, dan kontak aktif.',
              children: [
                if (_error != null) ...[
                  ModuleState(
                    icon: Icons.error_outline,
                    message: _error!,
                    isError: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (!_editing) ...[
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.storefront_outlined),
                          title: const Text('Nama Usaha'),
                          subtitle: Text(_nameController.text),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.place_outlined),
                          title: const Text('Alamat'),
                          subtitle: Text(_addressController.text),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.phone_outlined),
                          title: const Text('Kontak / No. HP'),
                          subtitle: Text(
                            _phoneController.text.isEmpty
                                ? '-'
                                : _phoneController.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Layanan Reparasi', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final service in _selectedServices)
                        Chip(
                          label: Text(repairCategoryLabels[service] ?? service),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                  FilledButton.icon(
                    onPressed: () => setState(() => _editing = true),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Profil Usaha'),
                  ),
                ] else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nama Usaha',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                              ),
                              validator: (value) {
                                final name = value?.trim() ?? '';
                                if (name.isEmpty) {
                                  return 'Nama usaha wajib diisi.';
                                }
                                if (name.length > 150) {
                                  return 'Nama usaha maksimal 150 karakter.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _addressController,
                              decoration: const InputDecoration(
                                labelText: 'Alamat Lengkap',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                              ),
                              maxLines: 2,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Alamat wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                labelText: 'Kontak / Nomor Telepon',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                final phone = value?.trim() ?? '';
                                if (phone.isEmpty) {
                                  return 'Kontak wajib diisi.';
                                }
                                if (phone.length > 20) {
                                  return 'Kontak maksimal 20 karakter.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Layanan yang Tersedia',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              children: [
                                for (final service
                                    in repairCategoryLabels.entries)
                                  FilterChip(
                                    label: Text(service.value),
                                    selected: _selectedServices.contains(
                                      service.key,
                                    ),
                                    onSelected: _saving
                                        ? null
                                        : (selected) {
                                            setState(() {
                                              if (selected) {
                                                _selectedServices.add(
                                                  service.key,
                                                );
                                              } else {
                                                _selectedServices.remove(
                                                  service.key,
                                                );
                                              }
                                            });
                                          },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_saving) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () {
                                  setState(() => _editing = false);
                                  _loadProfile();
                                },
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton(
                          onPressed: _saving ? null : _saveProfile,
                          child: const Text('Simpan Perubahan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}
