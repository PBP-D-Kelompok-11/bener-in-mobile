import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/saved_place.dart';
import '../theme/app_spacing.dart';
import '../widgets/api_panel.dart';
import '../widgets/module_page.dart';

class SavedPlacesPage extends StatefulWidget {
  const SavedPlacesPage({super.key, required this.api});

  final BenerinApi api;

  @override
  State<SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<SavedPlacesPage> {
  late Future<List<SavedPlace>> _places = _load();

  Future<List<SavedPlace>> _load() async {
    try {
      final items = await widget.api.savedPlaces();
      return items.map(SavedPlace.fromJson).toList();
    } on ApiException catch (error) {
      if (error.statusCode == 403) {
        throw const ApiException(
          'Masuk sebagai Customer lewat tab Akun untuk melihat tempat tersimpan.',
        );
      }
      rethrow;
    }
  }

  void _reload() {
    final future = _load();
    setState(() {
      _places = future;
    });
  }

  Future<void> _edit(SavedPlace place) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<({String note, String status})>(
      context: context,
      builder: (_) => _EditDialog(place: place),
    );
    if (result == null) return;
    try {
      await widget.api.updateSavedPlace(
        place.id,
        note: result.note,
        status: result.status,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Perubahan disimpan.')),
      );
      if (mounted) _reload();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(SavedPlace place) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus tempat?'),
        content: Text('${place.name} akan dihapus dari daftar simpananmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteSavedPlace(place.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${place.name} dihapus dari simpanan.')),
      );
      if (mounted) _reload();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tempat tersimpan')),
      body: ModulePage(
        description: 'Catatan dan status tempat reparasi yang kamu simpan.',
        children: [
          ApiPanel<List<SavedPlace>>.fromFuture(
            future: _places,
            onRetry: _reload,
            isEmpty: (places) => places.isEmpty,
            emptyMessage:
                'Belum ada tempat tersimpan. Simpan mitra dari tab Jelajahi.',
            builder: (places) => Column(
              spacing: AppSpacing.md,
              children: [
                for (final place in places)
                  _SavedPlaceCard(
                    place: place,
                    onEdit: () => _edit(place),
                    onDelete: () => _delete(place),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedPlaceCard extends StatelessWidget {
  const _SavedPlaceCard({
    required this.place,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedPlace place;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(place.name, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(place.address),
            if (place.note.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('Catatan: ${place.note}'),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(label: Text(place.statusLabel)),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.place});

  final SavedPlace place;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _form = GlobalKey<FormState>();
  late final _note = TextEditingController(text: widget.place.note);
  late String _status = widget.place.status;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (note: _note.text.trim(), status: _status));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah tempat tersimpan'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  for (final entry in SavedPlace.statusLabels.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) _status = value;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Mis. buka sampai jam 5 sore',
                ),
                validator: (value) => (value ?? '').trim().length > 500
                    ? 'Catatan maksimal 500 karakter.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}
