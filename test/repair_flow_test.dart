import 'dart:async';

import 'package:benerin/app.dart';
import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/repair.dart';
import 'package:benerin/pages/repair_detail_page.dart';
import 'package:benerin/pages/repair_form_page.dart';
import 'package:benerin/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _partner = RegisteredRepairPartner(
  id: 17,
  name: 'Bengkel QA',
  services: ['gadget'],
);

void main() {
  testWidgets(
    'guest preserves a registered partner after login and opens a confirmed repair',
    (tester) async {
      final api = _RepairFixture();
      await tester.pumpWidget(BenerinApp(api: api));
      await _tap(tester, 'Cari tempat reparasi');
      await _tap(tester, 'Bengkel QA');
      await _tap(tester, 'Ajukan reparasi');
      expect(api.partnerIds, [17]);
      expect(api.listCalls, 0);
      await _login(tester);
      expect(find.text('Apa yang ingin kamu perbaiki?'), findsOneWidget);
      expect(find.text('Bengkel QA'), findsOneWidget);
      await _tap(tester, 'Tinjau pengajuan');
      expect(find.text('Isi nama barang.'), findsOneWidget);
      expect(api.submissionKeys, isEmpty);
      await _fill(tester);
      expect(find.text('Pilih kategori barang.'), findsNothing);
      expect(find.text('Isi nama barang.'), findsNothing);
      expect(find.text('Jelaskan kerusakan barang.'), findsNothing);
      await _tap(tester, 'Tinjau pengajuan');
      expect(find.text('Periksa pengajuanmu'), findsOneWidget);
      await _tap(tester, 'Kirim permintaan');
      expect(find.text('Permintaan berhasil dikirim'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      final successPage = tester.widget<Scaffold>(
        find.ancestor(
          of: find.text('Permintaan berhasil dikirim'),
          matching: find.byType(Scaffold),
        ),
      );
      expect(successPage.backgroundColor, AppTheme.light.colorScheme.primary);
      expect(find.text('Menunggu'), findsOneWidget);
      expect(api.createdPartner, 17);
      expect(api.listCalls, 2);
      await _tap(tester, 'Lihat detail reparasi');
      expect(find.text('Permintaan #22'), findsOneWidget);
      expect(find.text('Peristiwa terakhir'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Permintaan reparasimu'), findsOneWidget);
      expect(find.text('Ponsel baru'), findsOneWidget);
      await _tap(tester, 'Beranda');
      await tester.scrollUntilVisible(find.text('Ponsel baru'), 140);
      expect(find.text('Ponsel baru'), findsOneWidget);
    },
  );

  testWidgets(
    'ambiguous submit keeps the draft and the same UUID, and blocks double tap',
    (tester) async {
      final api = _RepairFixture();
      final pending = Completer<RepairDetail>();
      api.firstCreate = pending.future;
      var refreshed = 0;
      await _surface(
        tester,
        RepairFormPage(
          api: api,
          partner: _partner,
          onRefresh: () async => refreshed++,
          onSignIn: () async => false,
        ),
      );
      await _fill(tester);
      await _tap(tester, 'Tinjau pengajuan');
      await tester.tap(find.text('Kirim permintaan'));
      await tester.pump();
      expect(find.text('Sedang memproses…'), findsOneWidget);
      final disabled = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sedang memproses…'),
      );
      expect(disabled.onPressed, isNull);
      pending.completeError(const ApiException('Timeout'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Hasil pengajuan belum diketahui'),
        findsOneWidget,
      );
      expect(find.text('Ponsel baru'), findsOneWidget);
      await _tap(tester, 'Kirim ulang pengajuan');
      expect(api.submissionKeys.length, 2);
      expect(api.submissionKeys.toSet().length, 1);
      expect(
        api.submissionKeys.first,
        matches(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      );
      expect(refreshed, 2);
      expect(find.text('Permintaan berhasil dikirim'), findsOneWidget);
    },
  );

  testWidgets(
    'field errors from a failed submission retain the draft for correction',
    (tester) async {
      final api = _RepairFixture();
      api.firstCreate = Future<RepairDetail>.sync(
        () => throw const ApiException(
          'Periksa data.',
          statusCode: 400,
          fieldErrors: {'item_name': 'Nama perlu diperbaiki.'},
        ),
      );
      // Keep the fixture's initial Future observed until the form submits.
      unawaited(
        api.firstCreate!.then<void>(
          (_) {},
          onError: (Object _, StackTrace _) {},
        ),
      );
      await _surface(
        tester,
        RepairFormPage(
          api: api,
          partner: _partner,
          onRefresh: () async {},
          onSignIn: () async => false,
        ),
      );
      await _fill(tester);
      await _tap(tester, 'Tinjau pengajuan');
      await _tap(tester, 'Kirim permintaan');
      expect(find.text('Nama perlu diperbaiki.'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Ponsel baru',
      );
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).last)
            .controller!
            .text,
        'Layar rusak.',
      );
    },
  );

  testWidgets(
    'Customer filters returned records and can find an unknown status',
    (tester) async {
      final api = _RepairFixture()..includeUnknown = true;
      await tester.pumpWidget(BenerinApp(api: api));
      await _tap(tester, 'Akun');
      await _login(tester);
      await _tap(tester, 'Reparasi');
      expect(find.text('Hingga 50 permintaan terbaru.'), findsOneWidget);
      await _tap(tester, 'Aktif');
      expect(find.text('Ponsel QA'), findsOneWidget);
      expect(find.text('Status belum dikenal'), findsNothing);
      await _tap(tester, 'Riwayat');
      expect(find.text('Ponsel QA'), findsNothing);
      expect(find.text('Status belum dikenal'), findsOneWidget);
    },
  );

  testWidgets(
    'pending Customer edit and cancel confirm then refresh every surface',
    (tester) async {
      final api = _RepairFixture();
      await tester.pumpWidget(BenerinApp(api: api));
      await _tap(tester, 'Akun');
      await _login(tester);
      await _tap(tester, 'Ponsel QA');
      await _tap(tester, 'Edit permintaan');
      expect(find.text('Ponsel QA'), findsWidgets);
      await _input(tester, 'Nama barang', 'Ponsel diperbarui');
      await _tap(tester, 'Simpan perubahan');
      expect(api.itemName, 'Ponsel diperbarui');
      await _tap(tester, 'Batalkan permintaan');
      expect(find.text('Batalkan permintaan?'), findsOneWidget);
      expect(api.status, 'pending');
      await _tap(tester, 'Batalkan permintaan', last: true);
      expect(api.status, 'cancelled');
      expect(find.text('Edit permintaan'), findsNothing);
      expect(find.text('Dibatalkan'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Ponsel diperbarui'), findsOneWidget);
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(api.listCalls, 3);
    },
  );

  testWidgets(
    'reloading detail after a web transition refreshes Beranda and Reparasi',
    (tester) async {
      final api = _RepairFixture();
      await tester.pumpWidget(BenerinApp(api: api));
      await _tap(tester, 'Akun');
      await _login(tester);
      await _tap(tester, 'Ponsel QA');
      expect(find.text('Edit permintaan'), findsOneWidget);
      expect(api.listCalls, 1);

      api.status = 'accepted';
      await tester.tap(find.byTooltip('Muat ulang detail'));
      await tester.pumpAndSettle();
      expect(find.text('Mitra sudah menerima permintaan ini.'), findsOneWidget);
      expect(find.text('Edit permintaan'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Ponsel QA'), 140);
      expect(find.text('Diterima'), findsOneWidget);
      expect(find.text('Menunggu'), findsNothing);
      await _tap(tester, 'Reparasi');
      expect(find.text('Diterima'), findsOneWidget);
      expect(api.listCalls, 2);
    },
  );

  testWidgets(
    'Mitra confirms acceptance, starts work and completes the request',
    (tester) async {
      final api = _RepairFixture()..role = 'mitra';
      await tester.pumpWidget(BenerinApp(api: api));
      await _tap(tester, 'Akun');
      await _login(tester);
      await _tap(tester, 'Permintaan');
      expect(find.text('1 menunggu'), findsOneWidget);
      await _tap(tester, 'Ponsel QA');
      expect(find.text('Edit permintaan'), findsNothing);
      for (final label in [
        'Terima permintaan',
        'Mulai pengerjaan',
        'Tandai selesai',
      ]) {
        await _tap(tester, label);
        expect(find.text('$label?'), findsOneWidget);
        await _tap(tester, label, last: true);
      }
      expect(api.expectations, ['pending', 'accepted', 'in_progress']);
      expect(api.status, 'completed');
      expect(find.text('Tandai selesai'), findsNothing);
      expect(find.text('Mitra menandai reparasi selesai.'), findsOneWidget);
    },
  );

  for (final (start, label, result) in [
    ('pending', 'Tolak permintaan', 'rejected'),
    ('in_progress', 'Tidak dapat diperbaiki', 'unable_to_repair'),
  ]) {
    testWidgets(
      'Mitra outcome $result requires a reason and renders terminal state',
      (tester) async {
        final api = _RepairFixture()
          ..role = 'mitra'
          ..status = start;
        await _surface(
          tester,
          RepairDetailPage(
            api: api,
            id: 10,
            isMitra: true,
            onRefresh: () async {},
            onSignIn: () async => false,
            onPartner: (_) {},
          ),
        );
        await _tap(tester, label);
        await _tap(tester, label, last: true);
        expect(find.text('Isi alasan untuk Customer.'), findsOneWidget);
        expect(api.expectations, isEmpty);
        await _input(tester, 'Alasan', 'Komponen tidak tersedia.');
        await _tap(tester, label, last: true);
        expect(api.reason, 'Komponen tidak tersedia.');
        expect(api.status, result);
        expect(find.text('$label?'), findsNothing);
        expect(find.byType(FilledButton), findsNothing);
      },
    );
  }

  testWidgets('409 replaces stale actions with the latest server detail', (
    tester,
  ) async {
    final api = _RepairFixture()
      ..role = 'mitra'
      ..conflict = true;
    await _surface(
      tester,
      RepairDetailPage(
        api: api,
        id: 10,
        isMitra: true,
        onRefresh: () async {},
        onSignIn: () async => false,
        onPartner: (_) {},
      ),
    );
    await _tap(tester, 'Terima permintaan');
    await _tap(tester, 'Terima permintaan', last: true);
    expect(api.detailCalls, 2);
    expect(find.text('Terima permintaan'), findsNothing);
    expect(find.text('Mitra sudah menerima permintaan ini.'), findsOneWidget);
    expect(find.text('Mulai pengerjaan'), findsOneWidget);
  });

  testWidgets(
    'large text keeps long detail and its final timeline reachable at 320 dp',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = _RepairFixture()
        ..status = 'completed'
        ..itemName = 'Perangkat elektronik dengan nama panjang untuk simulasi';
      await _surface(
        tester,
        RepairDetailPage(
          api: api,
          id: 10,
          isMitra: false,
          onRefresh: () async {},
          onSignIn: () async => false,
          onPartner: (_) {},
        ),
      );
      expect(find.text('Reparasi'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(api.itemName)).style?.fontSize,
        AppTheme.light.textTheme.titleLarge?.fontSize,
      );
      final status = find.text('Mitra menandai reparasi selesai.');
      await tester.scrollUntilVisible(status, 180);
      expect(status, findsOneWidget);
      await tester.scrollUntilVisible(find.text('Riwayat status'), 180);
      await tester.pumpAndSettle();
      expect(find.text('Peristiwa terakhir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('320 dp submission keeps its action above the keyboard at 2x', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _surface(
      tester,
      RepairFormPage(
        api: _RepairFixture(),
        partner: _partner,
        onRefresh: () async {},
        onSignIn: () async => false,
      ),
    );
    final field = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Nama barang',
    );
    await tester.scrollUntilVisible(
      field,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      field,
      'Perangkat elektronik dengan nama barang yang panjang',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    final action = find.widgetWithText(FilledButton, 'Tinjau pengajuan');
    expect(tester.getBottomLeft(action).dy, lessThanOrEqualTo(400));
    expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _surface(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: page));
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> _tap(
  WidgetTester tester,
  String label, {
  bool last = false,
}) async {
  final matches = find.text(label);
  if (matches.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    if (scrollable.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(matches, 140, scrollable: scrollable);
    }
  }
  final target = last ? matches.last : matches.first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _input(WidgetTester tester, String label, String value) async {
  final field = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await _input(tester, 'Username', 'qa');
  await _input(tester, 'Kata sandi', 'password');
  await _tap(tester, 'Masuk');
}

Future<void> _fill(WidgetTester tester) async {
  final category = find.byType(DropdownButtonFormField<String>);
  await tester.ensureVisible(category);
  await tester.tap(category);
  await tester.pumpAndSettle();
  await _tap(tester, 'Gadget', last: true);
  await _input(tester, 'Nama barang', 'Ponsel baru');
  await _input(tester, 'Deskripsi kerusakan', 'Layar rusak.');
}

class _RepairFixture extends BenerinApi {
  var role = 'customer';
  var status = 'pending';
  var itemName = 'Ponsel QA';
  var description = 'Kondisi barang sudah dicatat untuk perbaikan.';
  var includeUnknown = false;
  var conflict = false;
  var listCalls = 0;
  var detailCalls = 0;
  int? createdPartner;
  String? reason;
  Future<RepairDetail>? firstCreate;
  final submissionKeys = <String>[];
  final partnerIds = <int>[];
  final expectations = <String>[];

  ApiJson _row(int id, String name, String state) => {
    'id': id,
    'item_name': name,
    'mitra_name': _partner.name,
    'mitra_id': _partner.id,
    'category': 'gadget',
    'description': description,
    'status': state,
    'updated_at': '2026-12-07T14:08:08.742818Z',
  };

  RepairDetail _detail(int id, String name) {
    final pending = status == 'pending';
    final actions = role == 'customer'
        ? (pending ? ['edit', 'cancel'] : [])
        : switch (status) {
            'pending' || 'accepted' || 'in_progress' => ['transition'],
            _ => [],
          };
    final targets = role == 'customer'
        ? (pending ? ['cancelled'] : [])
        : switch (status) {
            'pending' => ['accepted', 'rejected'],
            'accepted' => ['in_progress', 'unable_to_repair'],
            'in_progress' => ['completed', 'unable_to_repair'],
            _ => [],
          };
    return RepairDetail.fromJson({
      ..._row(id, name, status),
      'allowed_actions': actions,
      'allowed_transitions': targets,
      'status_history': [
        {
          'from_status': null,
          'to_status': 'pending',
          'actor_role': 'customer',
          'reason': '',
          'occurred_at': '2026-12-07T14:08:08.743786Z',
        },
        if (!pending)
          {
            'from_status': 'pending',
            'to_status': status,
            'actor_role': 'mitra',
            'reason': reason,
          },
      ],
    });
  }

  @override
  Future<ApiAccount> login(String username, String password) async =>
      ApiAccount(name: 'Uji', role: role, id: 1);

  @override
  Future<List<ApiJson>> nearby() async => [await partnerJson()];

  Future<ApiJson> partnerJson() async => {
    'id': _partner.id,
    'name': _partner.name,
    'address': 'Depok',
    'layanan': _partner.services,
    'distance_km': 0.2,
  };

  @override
  Future<ApiJson> partner(int id) async {
    partnerIds.add(id);
    return partnerJson();
  }

  @override
  Future<RepairPage> repairPage(RepairScope scope, {int? before}) async =>
      RepairPage(items: await repairSummaries());

  @override
  Future<List<ApiJson>> repairs() async {
    listCalls++;
    return [
      if (createdPartner != null) _row(22, 'Ponsel baru', 'pending'),
      _row(10, itemName, status),
      if (includeUnknown) _row(11, 'Barang lama', 'new_server_status'),
    ];
  }

  @override
  Future<RepairDetail> repairDetail(int id) async {
    detailCalls++;
    return _detail(id, itemName);
  }

  @override
  Future<RepairDetail> createRepair({
    required String category,
    required String itemName,
    required String description,
    required RegisteredRepairPartner partner,
    required String idempotencyKey,
  }) async {
    submissionKeys.add(idempotencyKey);
    if (firstCreate != null && submissionKeys.length == 1) return firstCreate!;
    createdPartner = partner.id;
    return _detail(22, itemName);
  }

  @override
  Future<RepairDetail> editRepair(
    int id, {
    String? itemName,
    String? description,
  }) async {
    this.itemName = itemName ?? this.itemName;
    this.description = description ?? this.description;
    return _detail(id, this.itemName);
  }

  @override
  Future<RepairDetail> cancelRepair(int id) async {
    status = 'cancelled';
    return _detail(id, itemName);
  }

  @override
  Future<RepairDetail> transitionRepair(
    int id, {
    required String expectedStatus,
    required RepairStatus target,
    String? reason,
  }) async {
    expectations.add(expectedStatus);
    if (conflict) {
      status = 'accepted';
      throw const ApiException('Status sudah berubah', statusCode: 409);
    }
    this.reason = reason;
    status = target.key;
    return _detail(id, itemName);
  }
}
