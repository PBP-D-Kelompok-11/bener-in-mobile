import 'package:benerin/app.dart';
import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/registration_terms.dart';
import 'package:benerin/models/repair.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('review validates with Django before showing terms', (
    tester,
  ) async {
    final api = _RegistrationApi();
    addTearDown(api.close);
    await tester.pumpWidget(BenerinApp(api: api));
    await _tap(tester, 'Akun');
    await _tap(tester, 'Daftar');
    await _fill(tester, 'Username', 'sudah-dipakai');
    await _fill(tester, 'Nama lengkap', 'Customer Uji');
    await _fill(tester, 'Nomor HP', '08000000001');
    await _fill(tester, 'Kata sandi', 'kata sandi untuk uji');
    await _fill(tester, 'Ulangi kata sandi', 'kata sandi untuk uji');
    await _tap(tester, 'Tinjau syarat penggunaan');

    expect(find.text('Username ini sudah dipakai.'), findsOneWidget);
    expect(find.text('Syarat Penggunaan bener.in'), findsNothing);
    expect(api.details, isNull);

    await _fill(tester, 'Username', 'tersedia');
    await _tap(tester, 'Tinjau syarat penggunaan');
    expect(find.text('Syarat Penggunaan bener.in'), findsOneWidget);
    expect(api.details, isNull);
  });

  testWidgets(
    'registration waits for consent and resumes the protected destination',
    (tester) async {
      final api = _RegistrationApi();
      addTearDown(api.close);
      await tester.pumpWidget(BenerinApp(api: api));
      await tester.tap(find.text('Reparasi'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Masuk ke akun');
      await _tap(tester, 'Daftar');

      await _fill(tester, 'Username', 'customer-uji');
      await _fill(tester, 'Nama lengkap', 'Customer Uji');
      await _fill(tester, 'Nomor HP', '08000000001');
      await _fill(tester, 'Kata sandi', 'kata sandi untuk uji');
      await _fill(tester, 'Ulangi kata sandi', 'kata sandi untuk uji');
      await _tap(tester, 'Tinjau syarat penggunaan');
      expect(find.text('Ketentuan Akun'), findsOneWidget);
      final confirm = find.widgetWithText(FilledButton, 'Setujui dan daftar');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(api.details, isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      final username = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Username'),
      );
      expect(username.controller!.text, 'customer-uji');
      await _tap(tester, 'Tinjau syarat penggunaan');
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await _tap(tester, 'Setujui dan daftar');
      expect(api.details?['role'], 'customer');
      expect(api.acceptedVersion, '1');
      expect(find.text('Permintaan reparasimu'), findsOneWidget);
    },
  );

  testWidgets('updated terms require a fresh agreement', (tester) async {
    final api = _RegistrationApi()..changeTerms = true;
    addTearDown(api.close);
    await tester.pumpWidget(BenerinApp(api: api));
    await _tap(tester, 'Akun');
    await _tap(tester, 'Daftar');
    await _fill(tester, 'Username', 'customer-uji');
    await _fill(tester, 'Nama lengkap', 'Customer Uji');
    await _fill(tester, 'Nomor HP', '08000000001');
    await _fill(tester, 'Kata sandi', 'kata sandi untuk uji');
    await _fill(tester, 'Ulangi kata sandi', 'kata sandi untuk uji');
    await _tap(tester, 'Tinjau syarat penggunaan');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await _tap(tester, 'Setujui dan daftar');
    expect(find.text('Syarat Penggunaan diperbarui.'), findsOneWidget);
    expect(api.acceptedVersion, '1');

    await _tap(tester, 'Tinjau syarat penggunaan');
    final confirm = find.widgetWithText(FilledButton, 'Setujui dan daftar');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await _tap(tester, 'Setujui dan daftar');
    expect(api.acceptedVersion, '2');
  });

  testWidgets('Mitra registration uses a map pin for the business address', (
    tester,
  ) async {
    final api = _RegistrationApi();
    addTearDown(api.close);
    await tester.pumpWidget(BenerinApp(api: api));
    await _tap(tester, 'Akun');
    await _tap(tester, 'Daftar');
    await _tap(tester, 'Customer');
    await _tap(tester, 'Mitra Reparasi');
    await _fill(tester, 'Username', 'mitra-uji');
    await _fill(tester, 'Nama penanggung jawab', 'Mitra Uji');
    await _fill(tester, 'Kontak usaha', '08000000001');
    await _fill(tester, 'Kata sandi', 'kata sandi untuk uji');
    await _fill(tester, 'Ulangi kata sandi', 'kata sandi untuk uji');
    await _fill(tester, 'Nama usaha', 'Bengkel Uji');
    expect(find.widgetWithText(TextFormField, 'Alamat usaha'), findsNothing);
    expect(find.text('Cari alamat dan konfirmasi'), findsNothing);
    expect(find.text('Pilih titik di peta'), findsOneWidget);
    await _tap(tester, 'Gadget');
    await _tap(tester, 'Tinjau syarat penggunaan');
    expect(find.text('Pilih dan konfirmasi lokasi usaha.'), findsOneWidget);
    expect(find.text('Syarat Penggunaan bener.in'), findsNothing);
    expect(api.details, isNull);
  });
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label).hitTestable();
  if (target.evaluate().isEmpty) {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

class _RegistrationApi extends BenerinApi {
  ApiJson? details;
  String? acceptedVersion;
  String version = '1';
  bool changeTerms = false;

  @override
  Future<RegistrationTerms> registrationTerms() async => RegistrationTerms(
    version: version,
    sections: const [
      (title: 'Ketentuan Akun', body: 'Gunakan data yang benar.'),
    ],
    services: const {'gadget': 'Gadget'},
  );

  @override
  Future<void> validateRegistration(ApiJson details) async {
    if (details['username'] == 'sudah-dipakai') {
      throw const ApiException(
        'Periksa kembali data pendaftaran.',
        statusCode: 400,
        fieldErrors: {'username': 'Username ini sudah dipakai.'},
      );
    }
  }

  @override
  Future<ApiAccount> register(ApiJson details, RegistrationTerms terms) async {
    this.details = details;
    acceptedVersion = terms.version;
    if (changeTerms && terms.version == '1') {
      version = '2';
      throw const ApiException(
        'Syarat Penggunaan diperbarui.',
        statusCode: 409,
        fieldErrors: {'terms_version': 'Syarat Penggunaan diperbarui.'},
      );
    }
    return ApiAccount(
      name: details['nama_lengkap']! as String,
      role: details['role']! as String,
      id: 1,
    );
  }

  @override
  Future<RepairPage> repairPage(RepairScope scope, {int? before}) async =>
      const RepairPage(items: []);
}
