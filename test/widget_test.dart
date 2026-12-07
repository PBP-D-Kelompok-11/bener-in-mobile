import 'package:benerin/app.dart';
import 'package:benerin/data/benerin_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opens all five modules through the navigation bar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(BenerinApp(api: _FixtureApi()));
    await tester.pumpAndSettle();

    expect(find.text('bener.in'), findsOneWidget);
    expect(find.text('Peta Reparasi'), findsOneWidget);

    const destinations = {
      'Akun': 'Autentikasi & Profil',
      'Reparasi': 'Permintaan Reparasi',
      'Mitra': 'Profil Mitra',
      'Impact': 'Review & Impact Tracker',
      'Jelajahi': 'Peta Reparasi',
    };
    for (final destination in destinations.entries) {
      await tester.tap(find.text(destination.key));
      await tester.pumpAndSettle();

      expect(find.text(destination.value), findsOneWidget);
    }
  });

  testWidgets('opens a partner and reads account modules after sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(BenerinApp(api: _FixtureApi()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bengkel Uji'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Mitra'), findsOneWidget);
    expect(find.text('Layanan · gadget'), findsOneWidget);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'customer-uji');
    await tester.enterText(find.byType(TextFormField).at(1), 'sandi-uji');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Uji · Customer'), findsOneWidget);

    await tester.tap(find.text('Reparasi'));
    await tester.pumpAndSettle();
    expect(find.text('Ponsel Uji'), findsOneWidget);

    await tester.tap(find.text('Impact'));
    await tester.pumpAndSettle();
    expect(find.text('1 reparasi berhasil'), findsWidgets);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('five destinations and account remain usable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(BenerinApp(api: _FixtureApi()));
    await tester.pumpAndSettle();

    const destinations = ['Akun', 'Reparasi', 'Mitra', 'Jelajahi', 'Impact'];
    for (final label in destinations) {
      final control = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) => widget is TextButton),
      );
      expect(control, findsOneWidget);
      expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
      final labelContext = tester.element(find.text(label));
      expect(MediaQuery.textScalerOf(labelContext).scale(12), 24);
    }
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Autentikasi & Profil'), findsOneWidget);
    final formScroll = find.byType(Scrollable).first;
    final username = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Username',
    );
    final password = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Kata sandi',
    );
    await tester.scrollUntilVisible(username, 100, scrollable: formScroll);
    await tester.enterText(username, 'customer-uji');
    await tester.scrollUntilVisible(password, 100, scrollable: formScroll);
    await tester.enterText(password, 'sandi-uji');
    final submit = find.widgetWithText(FilledButton, 'Masuk');
    await tester.scrollUntilVisible(submit, 100, scrollable: formScroll);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Customer Uji · Customer'), findsOneWidget);

    await tester.tap(find.text('Reparasi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Selesai'), 100);
    expect(find.text('Ponsel Uji'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FixtureApi extends BenerinApi {
  static const ApiJson _partner = {
    'id': 1,
    'name': 'Bengkel Uji',
    'address': 'Depok',
    'layanan': ['gadget'],
    'distance_km': 0,
  };

  @override
  Future<ApiAccount> login(String username, String password) async {
    expect(username, 'customer-uji');
    expect(password, 'sandi-uji');
    return const ApiAccount(name: 'Customer Uji', role: 'customer');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<List<ApiJson>> nearby() async => [_partner];

  @override
  Future<ApiJson> partner(int id) async {
    expect(id, 1);
    return _partner;
  }

  @override
  Future<List<ApiJson>> repairs() async => [
    {
      'item_name': 'Ponsel Uji',
      'mitra_name': 'Bengkel Uji',
      'status': 'completed',
    },
  ];

  @override
  Future<ApiJson> impact() async => {
    'saved_count': 1,
    'current_badge': {'name': 'Mulai Bener', 'min': 1, 'unlocked': true},
    'next_badge': {'name': 'Makin Bener', 'min': 5, 'unlocked': false},
    'progress_percent': 20,
    'remaining': 4,
    'badges': [
      {'name': 'Mulai Bener', 'min': 1, 'unlocked': true},
      {'name': 'Makin Bener', 'min': 5, 'unlocked': false},
      {'name': 'Paham Bener', 'min': 10, 'unlocked': false},
      {'name': 'Bener Banget', 'min': 25, 'unlocked': false},
    ],
  };
}
