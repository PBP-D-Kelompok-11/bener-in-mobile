import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/pages/account_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Customer edits profile and account card updates', (
    tester,
  ) async {
    final api = _ProfileApi();
    addTearDown(api.close);
    ApiAccount? updatedAccount;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AccountPage(
            api: api,
            account: const ApiAccount(id: 7, name: 'Lama', role: 'customer'),
            onAccountChanged: (_) {},
            onProfileUpdated: (value) => updatedAccount = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lama'), findsOneWidget);
    await tester.tap(find.text('Edit profil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama lengkap'),
      'Nama Baru',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email (opsional)'),
      'baru@example.com',
    );
    await tester.ensureVisible(find.text('Simpan profil'));
    await tester.tap(find.text('Simpan profil'));
    await tester.pumpAndSettle();
    expect(api.saved?['nama_lengkap'], 'Nama Baru');
    expect(api.saved?['email'], 'baru@example.com');
    expect(updatedAccount?.name, 'Nama Baru');
    expect(find.text('Nama Baru'), findsOneWidget);
  });
}

class _ProfileApi extends BenerinApi {
  ApiJson? saved;

  @override
  Future<ApiJson> myProfile() async => {
    'id': 7,
    'role': 'customer',
    'nama_lengkap': 'Lama',
    'email': '',
    'no_hp': '08123',
    'alamat': 'Depok',
    'photo_base64': null,
  };

  @override
  Future<ApiJson> updateMyProfile(ApiJson changes) async {
    saved = changes;
    return {'id': 7, 'role': 'customer', ...changes};
  }
}
