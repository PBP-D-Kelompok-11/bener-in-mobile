import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/benerin_api.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import 'mitra_location_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.api, required this.account});

  final BenerinApi api;
  final ApiAccount account;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  ApiJson? _profile;
  MitraLocation? _location;
  Uint8List? _photo;
  bool _photoChanged = false;
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  bool get _isMitra => widget.account.role == 'mitra';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = await widget.api.myProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _name.text = (profile['nama_lengkap'] ?? '').toString();
        _email.text = (profile['email'] ?? '').toString();
        _phone.text = (profile['no_hp'] ?? '').toString();
        _address.text = (profile['alamat'] ?? '').toString();
        final encoded = profile['photo_base64'];
        _photo = encoded is String ? base64Decode(encoded) : null;
        _photoChanged = false;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
        requestFullMetadata: false,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 1048576) {
        setState(() => _error = 'Pilih foto berukuran maksimal 1 MB.');
        return;
      }
      setState(() {
        _photo = bytes;
        _photoChanged = true;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Foto belum dapat dipilih. Coba lagi.');
      }
    }
  }

  Future<void> _chooseLocation(bool useMap) async {
    final location = await Navigator.of(context).push<MitraLocation>(
      MaterialPageRoute(
        builder: (_) => MitraLocationPage(
          api: widget.api,
          useMap: useMap,
          initialAddress: _address.text,
        ),
      ),
    );
    if (!mounted || location == null) return;
    setState(() {
      _location = location;
      _address.text = location.address;
      _fieldErrors.remove('alamat');
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = {};
    });
    try {
      final updated = await widget.api.updateMyProfile({
        'nama_lengkap': _name.text.trim(),
        'email': _email.text.trim(),
        'no_hp': _phone.text.trim(),
        'alamat': _address.text.trim(),
        if (_location case final location?) ...{
          'latitude': location.lat,
          'longitude': location.lng,
        },
        if (_photoChanged)
          'photo_base64': _photo == null ? null : base64Encode(_photo!),
      });
      if (mounted) Navigator.of(context).pop(updated);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _fieldErrors = error.fieldErrors;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String key,
    String label, {
    bool required = true,
    TextInputType? keyboard,
    bool readOnly = false,
  }) => TextFormField(
    controller: controller,
    readOnly: readOnly,
    decoration: InputDecoration(labelText: label, errorText: _fieldErrors[key]),
    keyboardType: keyboard,
    validator: (value) => required && (value == null || value.trim().isEmpty)
        ? 'Isi kolom ini.'
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit profil')),
        body: ModulePage(
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error case final message?) ...[
              ModuleState(
                icon: Icons.error_outline,
                message: message,
                isError: true,
                action: _profile == null
                    ? TextButton(
                        onPressed: _load,
                        child: const Text('Coba lagi'),
                      )
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_profile != null)
              IgnorePointer(
                ignoring: _busy,
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 48,
                          backgroundImage: photo == null
                              ? null
                              : MemoryImage(photo),
                          child: photo == null
                              ? const Icon(Icons.person_outline, size: 42)
                              : null,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pilih foto profil'),
                      ),
                      if (photo != null)
                        TextButton(
                          onPressed: () => setState(() {
                            _photo = null;
                            _photoChanged = true;
                          }),
                          child: const Text('Hapus foto'),
                        ),
                      _field(_name, 'nama_lengkap', 'Nama lengkap'),
                      _field(
                        _email,
                        'email',
                        'Email (opsional)',
                        required: false,
                        keyboard: TextInputType.emailAddress,
                      ),
                      _field(
                        _phone,
                        'no_hp',
                        'Nomor HP',
                        keyboard: TextInputType.phone,
                      ),
                      _field(
                        _address,
                        'alamat',
                        _isMitra ? 'Alamat usaha' : 'Alamat (opsional)',
                        required: _isMitra,
                        readOnly: _isMitra,
                      ),
                      if (_isMitra) ...[
                        OutlinedButton.icon(
                          onPressed: () => _chooseLocation(true),
                          icon: const Icon(Icons.place_outlined),
                          label: const Text('Ubah lokasi di peta'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _chooseLocation(false),
                          icon: const Icon(Icons.search),
                          label: const Text('Cari alamat usaha'),
                        ),
                      ],
                      FilledButton(
                        onPressed: _save,
                        child: const Text('Simpan profil'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
