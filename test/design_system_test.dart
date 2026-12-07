import 'dart:async';

import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/theme/app_colors.dart';
import 'package:benerin/theme/app_theme.dart';
import 'package:benerin/widgets/api_panel.dart';
import 'package:benerin/widgets/repair_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return a >= b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

void main() {
  test('approved text and control color pairings meet contrast targets', () {
    for (final (foreground, background) in [
      (AppColors.onPrimary, AppColors.primary),
      (AppColors.onSecondary, AppColors.secondary),
      (AppColors.onSurface, AppColors.surface),
      (AppColors.muted, AppColors.background),
      (AppColors.onSelected, AppColors.selected),
      (AppColors.deepForest, AppColors.mossMist),
      (AppColors.unselected, AppColors.surface),
      (AppColors.disabled, AppColors.disabledSurface),
    ]) {
      expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5));
    }
    expect(_contrast(AppColors.focus, AppColors.surface), greaterThan(3));
    expect(_contrast(AppColors.secondary, AppColors.mossMist), greaterThan(3));
  });

  const statuses = <String?, (String, IconData)>{
    'pending': ('Menunggu', Icons.schedule),
    'accepted': ('Diterima', Icons.check_circle_outline),
    'rejected': ('Ditolak', Icons.block),
    'cancelled': ('Dibatalkan', Icons.cancel_outlined),
    'in_progress': ('Sedang diperbaiki', Icons.build_outlined),
    'completed': ('Selesai', Icons.task_alt),
    'unable_to_repair': (
      'Tidak dapat diperbaiki',
      Icons.warning_amber_outlined,
    ),
    'new_status': ('Status belum dikenal', Icons.help_outline),
    null: ('Status belum dikenal', Icons.help_outline),
  };

  for (final MapEntry(key: status, value: (label, icon)) in statuses.entries) {
    testWidgets('repair badge renders ${status ?? 'missing status'}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 176,
                child: MediaQuery(
                  data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                  child: RepairStatusBadge(status: status),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text(label), findsOneWidget);
      expect(find.byIcon(icon), findsOneWidget);
      final background = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(RepairStatusBadge),
          matching: find.byType(DecoratedBox),
        ),
      );
      final text = tester.widget<Text>(find.text(label));
      expect(
        _contrast(
          text.style!.color!,
          (background.decoration as BoxDecoration).color!,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('API panel shows loading, an error, then empty after retry', (
    tester,
  ) async {
    final initial = Completer<List<String>>();
    final retry = Completer<List<String>>();
    var attempts = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ApiPanel<List<String>>(
            load: () => ++attempts == 1 ? initial.future : retry.future,
            isEmpty: (data) => data.isEmpty,
            emptyMessage: 'Belum ada permintaan reparasi.',
            builder: (data) => Text(data.single),
          ),
        ),
      ),
    );
    expect(find.text('Memuat data…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    initial.completeError(const ApiException('Gagal terhubung.'));
    await tester.pump();
    expect(find.text('Gagal terhubung.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    expect(attempts, 2);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    retry.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada permintaan reparasi.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
  });
}
