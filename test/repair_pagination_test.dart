import 'dart:async';

import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/repair.dart';
import 'package:benerin/pages/home_page.dart';
import 'package:benerin/pages/repair_requests_page.dart';
import 'package:benerin/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _newer = RepairRequest(
  id: 70,
  category: 'mobil',
  itemName: 'Riwayat pertama QA',
  partnerName: 'Bengkel QA',
  statusKey: 'completed',
);
const _older = RepairRequest(
  id: 20,
  category: 'mobil',
  itemName: 'Riwayat lama QA',
  partnerName: 'Bengkel QA',
  statusKey: 'completed',
);
const _pending = RepairRequest(
  id: 10,
  category: 'mobil',
  itemName: 'Permintaan menunggu lama QA',
  partnerName: 'Bengkel QA',
  statusKey: 'pending',
);
const _overview = RepairPage(
  items: [_newer],
  counts: (pending: 1, active: 0, history: 106),
  hasPagination: true,
);
const _history = RepairPage(items: [_newer], nextBefore: 70);

Future<void> _mount(
  WidgetTester tester,
  Future<RepairPage> Function(RepairScope scope, {int? before}) loadPage,
) async {
  await tester.binding.setSurfaceSize(const Size(420, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: RepairRequestsPage(
          repairs: Future.value(_overview),
          loadPage: loadPage,
          onRefresh: () async {},
          onSignIn: () async => false,
          isMitra: true,
          onDetail: (_) {},
          onApply: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Mitra homepage shows pending work outside the first page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: HomePage(
            account: const ApiAccount(name: 'Bengkel QA', role: 'mitra'),
            repairs: Future.value(
              const RepairPage(
                items: [_newer],
                preview: [_pending, _newer],
                hasPagination: true,
              ),
            ),
            onRetry: () {},
            onExplore: () {},
            onRepairs: () {},
            onAccount: () {},
            onRepairDetail: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_pending.itemName), findsOneWidget);
    expect(find.text(_newer.itemName), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(_pending.itemName)).dy,
      lessThan(tester.getTopLeft(find.text(_newer.itemName)).dy),
    );
  });

  testWidgets('pending filter uses the scoped page and exact overview totals', (
    tester,
  ) async {
    await _mount(tester, (scope, {before}) async {
      expect(scope, RepairScope.pending);
      expect(before, isNull);
      return const RepairPage(items: [_pending]);
    });

    expect(find.text('1 menunggu'), findsOneWidget);
    expect(find.text('106 riwayat'), findsOneWidget);
    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text(_pending.itemName), findsOneWidget);
    expect(find.text(_newer.itemName), findsNothing);
  });

  testWidgets('retry keeps the loaded rows and reuses the filter and cursor', (
    tester,
  ) async {
    var calls = 0;
    await _mount(tester, (scope, {before}) async {
      expect(scope, RepairScope.history);
      if (before == null) return _history;
      expect(before, 70);
      if (calls++ == 0) {
        throw const ApiException('Gagal memuat halaman berikutnya.');
      }
      return const RepairPage(items: [_newer, _older]);
    });

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat lagi'));
    await tester.pumpAndSettle();
    expect(find.text(_newer.itemName), findsOneWidget);
    expect(find.text('Gagal memuat halaman berikutnya.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text(_newer.itemName), findsOneWidget);
    expect(find.text(_older.itemName), findsOneWidget);
    expect(find.text('Muat lagi'), findsNothing);
  });

  testWidgets('an old continuation cannot add rows after switching filters', (
    tester,
  ) async {
    final latePage = Completer<RepairPage>();
    await _mount(tester, (scope, {before}) async {
      if (scope == RepairScope.pending) {
        return const RepairPage(items: [_pending]);
      }
      return before == null ? _history : latePage.future;
    });

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat lagi'));
    await tester.pump();
    expect(find.text('Memuat…'), findsOneWidget);
    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    latePage.complete(const RepairPage(items: [_older], nextBefore: 20));
    await tester.pumpAndSettle();
    expect(find.text(_pending.itemName), findsOneWidget);
    expect(find.text(_older.itemName), findsNothing);
    expect(find.text('Muat lagi'), findsNothing);
  });
}
