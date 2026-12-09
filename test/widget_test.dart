import 'dart:async';

import 'package:benerin/app.dart';
import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/repair.dart';
import 'package:benerin/widgets/repair_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('guest opens on Beranda and can browse without protected calls', (
    tester,
  ) async {
    final api = _FixtureApi();
    await _open(tester, api);
    expect(_destinations(tester), [
      'Beranda',
      'Jelajahi',
      'Reparasi',
      'Impact',
      'Akun',
    ]);
    expect(find.text('bener.in'), findsOneWidget);
    expect(find.text('Barang rusak?\nBenerin dulu.'), findsOneWidget);
    expect(find.text('Gadget'), findsOneWidget);
    expect(api.repairCalls, 0);
    expect(api.nearbyCalls, 0);

    await tester.tap(find.text('Cari tempat reparasi'));
    await tester.pumpAndSettle();
    expect(find.text('Jelajahi tempat reparasi'), findsOneWidget);
    expect(find.text('Bengkel Uji'), findsOneWidget);
    expect(api.nearbyCalls, 1);
    await _visit(tester, 'Beranda');
    await _visit(tester, 'Jelajahi');
    expect(api.nearbyCalls, 1);
  });

  testWidgets(
    'guest repair tracking invitation returns to repairs after login',
    (tester) async {
      final api = _FixtureApi();
      await _open(tester, api);
      final track = find.text('Masuk untuk melacak');
      await tester.scrollUntilVisible(track.hitTestable(), 200);
      await tester.tap(track);
      await tester.pumpAndSettle();
      await _login(tester);
      expect(find.text('Permintaan reparasimu'), findsOneWidget);
      expect(find.text('Ponsel Uji'), findsOneWidget);
      expect(api.repairCalls, 1);
    },
  );

  testWidgets(
    'gates guest activity and restores the intended customer destination',
    (tester) async {
      final api = _FixtureApi();
      await _open(tester, api);
      await _visit(tester, 'Reparasi');
      expect(
        find.text('Masuk untuk melihat permintaan reparasi akunmu.'),
        findsOneWidget,
      );
      await _visit(tester, 'Impact');
      expect(
        find.text('Masuk sebagai Customer untuk melihat dampak reparasimu.'),
        findsOneWidget,
      );
      expect(api.repairCalls, 0);
      expect(api.impactCalls, 0);

      await tester.tap(find.text('Masuk ke akun'));
      await tester.pumpAndSettle();
      await _login(tester);
      expect(find.text('Review & Impact Tracker'), findsOneWidget);
      expect(find.text('3 reparasi berhasil'), findsOneWidget);
      expect(api.impactCalls, 1);
      await _visit(tester, 'Beranda');
      expect(find.text('Halo, Customer Uji'), findsOneWidget);
      await _visit(tester, 'Impact');
      expect(api.impactCalls, 1);
    },
  );

  testWidgets(
    'customer homepage prioritizes active work and shares one list read',
    (tester) async {
      final api = _FixtureApi();
      await _open(tester, api);
      await tester.tap(find.byTooltip('Buka halaman masuk'));
      await tester.pumpAndSettle();
      await _login(tester);
      expect(find.text('Halo, Customer Uji'), findsOneWidget);
      final all = find.text('Lihat daftar reparasi');
      await tester.scrollUntilVisible(all, 200);
      expect(
        tester.getTopLeft(find.text('Reparasi kamu')).dy,
        lessThan(tester.getTopLeft(find.text('Mau reparasi apa?')).dy),
      );
      expect(find.text('Ponsel Uji'), findsOneWidget);
      expect(find.text('Sepatu Uji'), findsOneWidget);
      expect(find.text('Laptop Lama'), findsNothing);
      expect(find.byType(RepairStatusBadge), findsNWidgets(2));
      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(find.text('Permintaan reparasimu'), findsOneWidget);
      expect(find.text('Laptop Lama'), findsOneWidget);
      expect(api.repairCalls, 1);
      await _visit(tester, 'Beranda');
      expect(api.repairCalls, 1);
    },
  );

  testWidgets(
    'Mitra sees assigned work and loses protected content after logout',
    (tester) async {
      final api = _FixtureApi()..loginRole = 'mitra';
      await _open(tester, api);
      await _visit(tester, 'Akun');
      await _login(tester);
      expect(_destinations(tester), [
        'Beranda',
        'Permintaan',
        'Jelajahi',
        'Akun',
      ]);
      expect(find.text('Halo, Rani Mitra'), findsOneWidget);
      expect(find.text('Kelola permintaan reparasi'), findsOneWidget);
      expect(find.text('Sepatu Masuk'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sepatu Masuk')).dy,
        lessThan(tester.getTopLeft(find.text('Radio Masuk')).dy),
      );
      await tester.tap(find.text('Lihat permintaan'));
      await tester.pumpAndSettle();
      expect(find.text('Permintaan yang ditugaskan'), findsOneWidget);
      expect(find.text('Radio Masuk'), findsOneWidget);
      expect(api.repairCalls, 1);
      expect(api.impactCalls, 0);
      await _visit(tester, 'Akun');
      expect(find.text('Rani Mitra'), findsOneWidget);
      await _logout(tester);
      expect(find.text('Barang rusak?\nBenerin dulu.'), findsOneWidget);
      expect(find.text('Radio Masuk', skipOffstage: false), findsNothing);
      expect(_destinations(tester), [
        'Beranda',
        'Jelajahi',
        'Reparasi',
        'Impact',
        'Akun',
      ]);
      await _visit(tester, 'Reparasi');
      expect(
        find.text('Masuk untuk melihat permintaan reparasi akunmu.'),
        findsOneWidget,
      );
      expect(api.repairCalls, 1);
    },
  );

  testWidgets(
    'partner detail is contextual and Android back retains discovery',
    (tester) async {
      final api = _FixtureApi();
      await _open(tester, api);
      await _visit(tester, 'Jelajahi');
      await tester.tap(find.text('Bengkel Uji'));
      await tester.pumpAndSettle();
      expect(api.partnerIds, [17]);
      expect(find.text('Profil Mitra'), findsOneWidget);
      expect(find.text('Layanan reparasi'), findsOneWidget);
      expect(find.text('Gadget'), findsOneWidget);
      expect(find.text('Telepon'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Jelajahi tempat reparasi'), findsOneWidget);
      expect(find.text('Bengkel Uji'), findsOneWidget);
      expect(api.nearbyCalls, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Barang rusak?\nBenerin dulu.'), findsOneWidget);
    },
  );

  testWidgets('homepage shows loading, API error, retry and empty states', (
    tester,
  ) async {
    final pending = Completer<List<ApiJson>>();
    final api = _FixtureApi()
      ..onRepairs = (call) async => call == 1 ? pending.future : <ApiJson>[];
    await _open(tester, api);
    await _visit(tester, 'Akun');
    await _login(tester, settle: false);
    final loading = find.text('Memuat data…');
    await tester.scrollUntilVisible(loading, 200);
    expect(loading, findsOneWidget);
    pending.completeError(
      const ApiException('Daftar reparasi belum tersedia.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daftar reparasi belum tersedia.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada permintaan reparasi untuk akunmu.'),
      findsOneWidget,
    );
    await _visit(tester, 'Reparasi');
    expect(
      find.text('Belum ada permintaan reparasi untuk akunmu.'),
      findsOneWidget,
    );
    expect(api.repairCalls, 2);
  });

  testWidgets(
    'late result from a logged-out account cannot populate the next session',
    (tester) async {
      final pending = Completer<List<ApiJson>>();
      final api = _FixtureApi()
        ..loginRole = 'mitra'
        ..onRepairs = (call) async =>
            call == 1 ? pending.future : [_FixtureApi._customerRepairs.first];
      await _open(tester, api);
      await _visit(tester, 'Akun');
      await _login(tester, settle: false);
      await _visit(tester, 'Akun');
      await _logout(tester);
      pending.complete(const [
        {
          'id': 8,
          'item_name': 'Permintaan sesi sebelumnya',
          'status': 'pending',
        },
      ]);
      await tester.pumpAndSettle();
      expect(
        find.text('Permintaan sesi sebelumnya', skipOffstage: false),
        findsNothing,
      );

      api.loginRole = 'customer';
      await _visit(tester, 'Akun');
      await _login(tester);
      await _visit(tester, 'Reparasi');
      expect(find.text('Laptop Lama'), findsOneWidget);
      expect(
        find.text('Permintaan sesi sebelumnya', skipOffstage: false),
        findsNothing,
      );
      expect(api.repairCalls, 2);
    },
  );

  testWidgets('320 dp and 2x text keep navigation and long content reachable', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const longItem = 'Ponsel dengan layar rusak untuk kegiatan belajar harian';
    final api = _FixtureApi()
      ..customerName = 'Customer Dengan Nama Indonesia yang Sangat Panjang'
      ..partnerName =
          'Bengkel Reparasi Perangkat Elektronik Depok dan Sekitarnya'
      ..onRepairs = (_) async => [
        {..._FixtureApi._customerRepairs[1], 'item_name': longItem},
      ];
    await _open(tester, api, size: const Size(320, 640));
    for (final label in ['Beranda', 'Jelajahi', 'Reparasi', 'Impact', 'Akun']) {
      final control = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) => widget is TextButton),
      );
      expect(control, findsOneWidget);
      expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
      final context = tester.element(find.text(label));
      expect(MediaQuery.textScalerOf(context).scale(12), 24);
    }
    final gadget = find.text('Gadget');
    final electronics = find.text('Elektronik');
    await tester.scrollUntilVisible(electronics, 150);
    expect(tester.getTopLeft(electronics).dx, tester.getTopLeft(gadget).dx);
    expect(
      tester.getTopLeft(electronics).dy,
      greaterThan(tester.getTopLeft(gadget).dy),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    await _login(tester, scroll: true);
    expect(find.text('Halo, ${api.customerName}'), findsOneWidget);
    await tester.tap(find.text('Reparasi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sedang diperbaiki'), 120);
    expect(find.text(longItem), findsOneWidget);
    await tester.tap(find.text('Jelajahi'));
    await tester.pumpAndSettle();
    final partner = find.text(api.partnerName).hitTestable();
    await tester.scrollUntilVisible(partner, 120);
    await tester.tap(partner);
    await tester.pumpAndSettle();
    expect(find.text('Profil Mitra'), findsOneWidget);
    expect(find.text(api.partnerName), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _open(
  WidgetTester tester,
  _FixtureApi api, {
  Size size = const Size(390, 900),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(BenerinApp(api: api));
  await tester.pumpAndSettle();
}

List<String> _destinations(WidgetTester tester) => tester
    .widget<NavigationBar>(find.byType(NavigationBar))
    .destinations
    .cast<NavigationDestination>()
    .map((destination) => destination.label)
    .toList();

Future<void> _visit(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(
  WidgetTester tester, {
  bool settle = true,
  bool scroll = false,
}) async {
  expect(find.text('Masuk ke bener.in'), findsOneWidget);
  final username = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.labelText == 'Username',
  );
  final password = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.labelText == 'Kata sandi',
  );
  final submit = find.widgetWithText(FilledButton, 'Masuk');
  final viewport = find.byType(Scrollable).first;
  if (scroll) {
    await tester.scrollUntilVisible(username, 100, scrollable: viewport);
  }
  await tester.enterText(username, 'akun-uji');
  if (scroll) {
    await tester.scrollUntilVisible(password, 100, scrollable: viewport);
  }
  await tester.enterText(password, 'sandi-uji');
  if (scroll) {
    await tester.scrollUntilVisible(submit, 100, scrollable: viewport);
  }
  await tester.tap(submit);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _logout(WidgetTester tester) async {
  await tester.tap(find.text('Keluar'));
  await tester.pumpAndSettle();
}

class _FixtureApi extends BenerinApi {
  static const _partner = <String, Object?>{
    'id': 17,
    'name': 'Bengkel Uji',
    'address': 'Depok, Jawa Barat',
    'layanan': ['gadget'],
    'lat': -6.36,
    'lng': 106.83,
    'phone': '',
    'distance_km': 0.35,
  };

  static const _customerRepairs = <ApiJson>[
    {
      'id': 1,
      'item_name': 'Laptop Lama',
      'mitra_name': 'Bengkel Uji',
      'category': 'gadget',
      'status': 'completed',
    },
    {
      'id': 2,
      'item_name': 'Ponsel Uji',
      'mitra_name': 'Bengkel Uji',
      'category': 'gadget',
      'status': 'in_progress',
    },
    {
      'id': 3,
      'item_name': 'Sepatu Uji',
      'mitra_name': 'Bengkel Uji',
      'category': 'sepatu',
      'status': 'pending',
    },
  ];
  static const _mitraRepairs = <ApiJson>[
    {
      'id': 4,
      'item_name': 'Radio Masuk',
      'mitra_name': 'Bengkel Uji',
      'category': 'elektronik',
      'status': 'accepted',
    },
    {
      'id': 5,
      'item_name': 'Sepatu Masuk',
      'mitra_name': 'Bengkel Uji',
      'category': 'sepatu',
      'status': 'pending',
    },
  ];

  String loginRole = 'customer';
  String customerName = 'Customer Uji';
  String partnerName = 'Bengkel Uji';
  String? _role;
  int repairCalls = 0;
  int impactCalls = 0;
  int nearbyCalls = 0;
  final partnerIds = <int>[];
  Future<List<ApiJson>> Function(int call)? onRepairs;

  @override
  Future<ApiAccount> login(String username, String password) async {
    expect(username, 'akun-uji');
    expect(password, 'sandi-uji');
    _role = loginRole;
    return ApiAccount(
      name: loginRole == 'customer' ? customerName : 'Rani Mitra',
      role: loginRole,
    );
  }

  @override
  Future<void> logout() async {
    _role = null;
  }

  @override
  Future<List<ApiJson>> nearby() async {
    nearbyCalls++;
    return [
      {..._partner, 'name': partnerName},
    ];
  }

  @override
  Future<ApiJson> partner(int id) async {
    partnerIds.add(id);
    return {..._partner, 'name': partnerName};
  }

  @override
  Future<RepairPage> repairPage(RepairScope scope, {int? before}) async =>
      RepairPage(items: await repairSummaries());

  @override
  Future<List<ApiJson>> repairs() async {
    expect(_role, isNotNull);
    repairCalls++;
    final override = onRepairs;
    if (override != null) return override(repairCalls);
    return _role == 'mitra' ? _mitraRepairs : _customerRepairs;
  }

  @override
  Future<ApiJson> impact() async {
    expect(_role, 'customer');
    impactCalls++;
    return {
      'saved_count': 3,
      'current_badge': {'name': 'Mulai Bener', 'min': 1, 'unlocked': true},
      'next_badge': {'name': 'Makin Bener', 'min': 5, 'unlocked': false},
      'progress_percent': 60,
      'remaining': 2,
      'badges': [
        {'name': 'Mulai Bener', 'min': 1, 'unlocked': true},
        {'name': 'Makin Bener', 'min': 5, 'unlocked': false},
        {'name': 'Paham Bener', 'min': 10, 'unlocked': false},
        {'name': 'Bener Banget', 'min': 25, 'unlocked': false},
      ],
    };
  }
}
