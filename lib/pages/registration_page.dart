import 'package:flutter/material.dart';

import '../data/benerin_api.dart';
import '../models/registration_terms.dart';
import '../theme/app_spacing.dart';
import '../widgets/module_page.dart';
import '../widgets/module_state.dart';
import 'mitra_location_page.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key, required this.api});

  final BenerinApi api;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _details = <String, TextEditingController>{
    for (final key in [
      'username',
      'nama_lengkap',
      'email',
      'no_hp',
      'alamat',
      'password1',
      'password2',
      'nama_usaha',
      'latitude',
      'longitude',
    ])
      key: TextEditingController(),
  };
  final _services = <String>{};
  final _errors = <String, String>{};
  String _role = 'customer';
  RegistrationTerms? _terms;
  String? _error;
  bool _loading = true;
  bool _validating = false;
  bool _submitting = false;
  MitraLocation? _location;

  bool get _isMitra => _role == 'mitra';

  @override
  void initState() {
    super.initState();
    _loadTerms();
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final field in _details.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _loadTerms({String? message}) async {
    setState(() {
      _loading = true;
      _error = message;
      _terms = null;
    });
    try {
      final terms = await widget.api.registrationTerms();
      if (!mounted) return;
      setState(() {
        _terms = terms;
        _services.retainAll(terms.services.keys);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reviewTerms() async {
    final terms = _terms;
    if (terms == null || _loading || _validating || _submitting) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _errors.clear();
      _error = null;
      if (_isMitra && _services.isEmpty) {
        _errors['layanan'] = 'Pilih minimal satu layanan.';
      }
      if (_isMitra && _location == null) {
        _errors['location'] = 'Pilih dan konfirmasi lokasi usaha.';
      }
    });
    if (!_form.currentState!.validate() || _errors.isNotEmpty) {
      return;
    }

    final details = _payload();
    setState(() => _validating = true);
    try {
      await widget.api.validateRegistration(details);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _showError(error));
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }
      return;
    } finally {
      if (mounted) setState(() => _validating = false);
    }
    if (!mounted) return;

    final accepted = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => _TermsPage(terms: terms)));
    if (!mounted || accepted != true) return;

    setState(() => _submitting = true);
    try {
      final account = await widget.api.register(details, terms);
      if (!mounted) return;
      setState(() => _submitting = false);
      Navigator.of(context).pop(account);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _showError(error);
      });
      if (error.fieldErrors.containsKey('terms_version')) {
        await _loadTerms(message: error.message);
      }
    }
  }

  void _showError(ApiException error) {
    _errors.addAll(error.fieldErrors);
    _error = error.message;
  }

  Future<void> _chooseLocation() async {
    final location = await Navigator.of(context).push<MitraLocation>(
      MaterialPageRoute(
        builder: (_) => MitraLocationPage(
          api: widget.api,
          useMap: true,
          initialAddress: '',
        ),
      ),
    );
    if (!mounted || location == null) return;
    setState(() {
      _location = location;
      _details['alamat']!.text = location.address;
      _details['latitude']!.text = location.lat.toStringAsFixed(6);
      _details['longitude']!.text = location.lng.toStringAsFixed(6);
      _errors.remove('location');
      _errors.remove('alamat');
    });
  }

  ApiJson _payload() {
    String value(String key) => _details[key]!.text.trim();
    return {
      'role': _role,
      'username': value('username'),
      'nama_lengkap': value('nama_lengkap'),
      'email': value('email'),
      'no_hp': value('no_hp'),
      'alamat': value('alamat'),
      'password1': _details['password1']!.text,
      'password2': _details['password2']!.text,
      if (_isMitra) ...{
        'nama_usaha': value('nama_usaha'),
        'latitude': value('latitude').replaceAll(',', '.'),
        'longitude': value('longitude').replaceAll(',', '.'),
        'layanan': _services.toList(),
      },
    };
  }

  Widget _field(
    String key,
    String label, {
    bool required = true,
    bool password = false,
    TextInputType? keyboard,
    String? helper,
    int? coordinateLimit,
  }) {
    return TextFormField(
      controller: _details[key],
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        errorText: _errors[key],
      ),
      obscureText: password,
      autocorrect: !password,
      enableSuggestions: !password,
      keyboardType: keyboard,
      onChanged: (_) {
        if (_errors.containsKey(key)) setState(() => _errors.remove(key));
      },
      validator: (value) {
        final text = password ? value! : value!.trim();
        if (required && text.isEmpty) return 'Isi kolom ini.';
        if (key == 'password2' && text != _details['password1']!.text) {
          return 'Kata sandi tidak sama.';
        }
        if (coordinateLimit != null) {
          final number = double.tryParse(text.replaceAll(',', '.'));
          if (number == null ||
              !number.isFinite ||
              number.abs() > coordinateLimit) {
            return 'Masukkan angka dari -$coordinateLimit sampai $coordinateLimit.';
          }
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final terms = _terms;
    final busy = _loading || _validating || _submitting;
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Daftar')),
        body: ModulePage(
          title: 'Buat akun bener.in',
          controller: _scroll,
          children: [
            if (_error case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: ModuleState(
                  icon: Icons.error_outline,
                  message: message,
                  isError: true,
                  action: terms == null && !_loading
                      ? OutlinedButton(
                          onPressed: _loadTerms,
                          child: const Text('Coba lagi'),
                        )
                      : null,
                ),
              ),
            if (busy) ...[
              LinearProgressIndicator(
                semanticsLabel: _validating
                    ? 'Memeriksa data pendaftaran'
                    : 'Memproses pendaftaran',
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (terms != null)
              IgnorePointer(
                ignoring: busy,
                child: Form(
                  key: _form,
                  child: Column(
                    spacing: AppSpacing.md,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _role,
                        decoration: const InputDecoration(
                          labelText: 'Jenis akun',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'customer',
                            child: Text('Customer'),
                          ),
                          DropdownMenuItem(
                            value: 'mitra',
                            child: Text('Mitra Reparasi'),
                          ),
                        ],
                        onChanged: (role) {
                          if (role == null) return;
                          setState(() {
                            _role = role;
                            _location = null;
                            _details['alamat']!.clear();
                            _details['latitude']!.clear();
                            _details['longitude']!.clear();
                            _errors.clear();
                            _error = null;
                          });
                        },
                      ),
                      _field('username', 'Username'),
                      _field(
                        'nama_lengkap',
                        _isMitra ? 'Nama penanggung jawab' : 'Nama lengkap',
                      ),
                      _field(
                        'email',
                        'Email (opsional)',
                        required: false,
                        keyboard: TextInputType.emailAddress,
                      ),
                      _field(
                        'no_hp',
                        _isMitra ? 'Kontak usaha' : 'Nomor HP',
                        keyboard: TextInputType.phone,
                      ),
                      _field('password1', 'Kata sandi', password: true),
                      _field('password2', 'Ulangi kata sandi', password: true),
                      if (_isMitra) _field('nama_usaha', 'Nama usaha'),
                      if (!_isMitra)
                        _field('alamat', 'Alamat (opsional)', required: false),
                      if (_isMitra) ...[
                        OutlinedButton.icon(
                          onPressed: _chooseLocation,
                          icon: const Icon(Icons.place_outlined),
                          label: const Text('Pilih titik di peta'),
                        ),
                        if (_location case final location?)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Alamat usaha',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(location.address),
                              Text(
                                'Lokasi terkonfirmasi: ${location.lat.toStringAsFixed(6)}, ${location.lng.toStringAsFixed(6)}',
                              ),
                            ],
                          ),
                        if (_errors['location'] case final message?)
                          Text(
                            message,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        Text(
                          'Layanan reparasi',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (_errors['layanan'] case final message?)
                          Text(
                            message,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final service in terms.services.entries)
                              FilterChip(
                                label: Text(service.value),
                                selected: _services.contains(service.key),
                                onSelected: (selected) => setState(() {
                                  if (selected) {
                                    _services.add(service.key);
                                  } else {
                                    _services.remove(service.key);
                                  }
                                  _errors.remove('layanan');
                                }),
                              ),
                          ],
                        ),
                      ],
                      FilledButton(
                        onPressed: busy ? null : _reviewTerms,
                        child: const Text('Tinjau syarat penggunaan'),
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

class _TermsPage extends StatefulWidget {
  const _TermsPage({required this.terms});

  final RegistrationTerms terms;

  @override
  State<_TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<_TermsPage> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Syarat Penggunaan')),
      body: ModulePage(
        title: 'Syarat Penggunaan bener.in',
        children: [
          for (final section in widget.terms.sections) ...[
            Semantics(
              header: true,
              child: Text(section.title, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(section.body, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _accepted,
            onChanged: (value) => setState(() => _accepted = value == true),
            title: const Text(
              'Saya telah membaca dan menyetujui Syarat Penggunaan bener.in.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: _accepted ? () => Navigator.of(context).pop(true) : null,
            child: const Text('Setujui dan daftar'),
          ),
        ],
      ),
    );
  }
}
