import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/pages/saved_places_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ApiJson _item(int id, String name, String note) => {
  'id': id,
  'place': {'id': id, 'name': name, 'address': 'Depok'},
  'note': note,
  'status': 'want',
};

class _FakeApi extends BenerinApi {
  _FakeApi({List<ApiJson>? places, this.failWith})
    : places = places ?? [_item(1, 'Bengkel Uji', 'bagus')];

  List<ApiJson> places;
  final ApiException? failWith;
  final deleted = <int>[];
  final updates = <String>[];

  @override
  Future<List<ApiJson>> savedPlaces() async {
    final error = failWith;
    if (error != null) throw error;
    return places;
  }

  @override
  Future<ApiJson> updateSavedPlace(
    int id, {
    required String note,
    required String status,
  }) async {
    updates.add('$id|$note|$status');
    places = [_item(id, 'Bengkel Uji', note)];
    return places.first;
  }

  @override
  Future<void> deleteSavedPlace(int id) async {
    deleted.add(id);
    places = [];
  }
}

Future<void> _open(WidgetTester tester, BenerinApi api) async {
  await tester.pumpWidget(MaterialApp(home: SavedPlacesPage(api: api)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows saved places with note and status', (tester) async {
    await _open(tester, _FakeApi());

    expect(find.text('Bengkel Uji'), findsOneWidget);
    expect(find.text('Catatan: bagus'), findsOneWidget);
    expect(find.text('Ingin dikunjungi'), findsOneWidget);
  });

  testWidgets('shows an empty state', (tester) async {
    await _open(tester, _FakeApi(places: []));

    expect(find.textContaining('Belum ada tempat tersimpan'), findsOneWidget);
  });

  testWidgets('explains that only customers can see saved places', (
    tester,
  ) async {
    await _open(
      tester,
      _FakeApi(failWith: const ApiException('x', statusCode: 403)),
    );

    expect(find.textContaining('Masuk sebagai Customer'), findsOneWidget);
  });

  testWidgets('deletes a place after confirmation', (tester) async {
    final api = _FakeApi();
    await _open(tester, api);

    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(api.deleted, [1]);
    expect(find.textContaining('Belum ada tempat tersimpan'), findsOneWidget);
  });

  testWidgets('validates the note before updating', (tester) async {
    final api = _FakeApi();
    await _open(tester, api);

    await tester.tap(find.widgetWithText(TextButton, 'Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'a' * 501);
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan maksimal 500 karakter.'), findsOneWidget);
    expect(api.updates, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'baru');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(api.updates, ['1|baru|want']);
    expect(find.text('Catatan: baru'), findsOneWidget);
  });
}
