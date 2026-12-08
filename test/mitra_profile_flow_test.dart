import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/pages/mitra_profile_manage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Mitra profile limits phone length to the backend model', (
    tester,
  ) async {
    final api = _MitraProfileApi();
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(home: MitraProfileManagePage(api: api)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profil Usaha'));
    await tester.pumpAndSettle();
    final phone = find.widgetWithText(TextFormField, 'Kontak / Nomor Telepon');
    await tester.enterText(phone, '123456789012345678901');
    await tester.scrollUntilVisible(
      find.text('Simpan Perubahan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Kontak maksimal 20 karakter.'), findsOneWidget);
    expect(api.saved, isNull);
  });
}

class _MitraProfileApi extends BenerinApi {
  ApiJson? saved;

  @override
  Future<ApiJson> myMitraProfile() async => {
    'id': 7,
    'name': 'Bengkel Lama',
    'address': 'Depok',
    'phone': '08123',
    'layanan': ['gadget'],
    'lat': -6.36,
    'lng': 106.83,
  };

  @override
  Future<ApiJson> updateMyMitraProfile({
    required String name,
    required String address,
    required List<String> layanan,
    required String phone,
  }) async {
    saved = {
      'name': name,
      'address': address,
      'phone': phone,
      'layanan': layanan,
    };
    return {'id': 7, ...saved!, 'lat': -6.36, 'lng': 106.83};
  }
}
