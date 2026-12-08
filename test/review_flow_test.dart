import 'dart:async';

import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/review.dart';
import 'package:benerin/pages/partner_page.dart';
import 'package:benerin/pages/review/my_reviews_page.dart';
import 'package:benerin/pages/review/mitra_reviews_page.dart';
import 'package:benerin/pages/review/review_form_page.dart';
import 'package:benerin/pages/review_impact_page.dart';
import 'package:benerin/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('create, edit and delete refresh both pending and history', (
    tester,
  ) async {
    final api = _ReviewApi();
    await _open(tester, MyReviewsPage(api: api));
    expect(find.text('Laptop Uji'), findsOneWidget);
    await tester.tap(find.text('Tulis Ulasan'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Kirim Ulasan'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('5 bintang'));
    await tester.enterText(find.byType(TextFormField), 'Bagus sekali');
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();
    expect(api.created, 1);
    expect(api.pendingCalls, 2);
    expect(api.historyCalls, 2);
    expect(find.text('Bagus sekali'), findsOneWidget);
    await _tapVisible(tester, find.text('Edit'));
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Bagus sekali',
    );
    await tester.tap(find.byTooltip('3 bintang'));
    await tester.enterText(find.byType(TextFormField), 'Sudah diperbarui');
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    expect(api.updated, 1);
    expect(find.text('Sudah diperbarui'), findsOneWidget);
    await _tapVisible(tester, find.text('Hapus'));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(api.deleted, 0);
    await _tapVisible(tester, find.text('Hapus'));
    await tester.tap(find.text('Hapus Ulasan'));
    await tester.pumpAndSettle();
    expect(api.deleted, 1);
    expect(api.pendingCalls, 4);
    expect(api.historyCalls, 4);
    expect(find.textContaining('Belum ada ulasan.'), findsOneWidget);
    await tester.tap(find.text('Belum Diulas'));
    await tester.pumpAndSettle();
    expect(find.text('Tulis Ulasan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'form rejects overlong comments, allows empty and blocks double submit',
    (tester) async {
      final api = _ReviewApi()..submit = Completer<ApiJson>();
      await _open(
        tester,
        ReviewFormPage(
          api: api,
          repairId: 12,
          itemName: 'Laptop',
          mitraName: 'Bengkel',
        ),
      );
      await tester.tap(find.byTooltip('4 bintang'));
      await tester.enterText(find.byType(TextFormField), 'a' * 1001);
      await tester.tap(find.text('Kirim Ulasan'));
      await tester.pump();
      expect(find.text('Komentar maksimal 1.000 karakter.'), findsOneWidget);
      expect(api.created, 0);
      await tester.enterText(find.byType(TextFormField), '');
      await tester.tap(find.text('Kirim Ulasan'));
      await tester.pump();
      expect(find.text('Menyimpan…'), findsOneWidget);
      await tester.tap(find.text('Menyimpan…'));
      await tester.pump();
      expect(api.created, 1);
      expect(api.savedComment, '');
      api.submit!.completeError(const ApiException('Server sedang sibuk.'));
      await tester.pumpAndSettle();
      expect(find.text('Server sedang sibuk.'), findsOneWidget);
      expect(find.text('Kirim Ulasan'), findsOneWidget);
    },
  );

  testWidgets('failed save keeps draft and permits an explicit retry', (
    tester,
  ) async {
    final api = _ReviewApi()
      ..saveError = const ApiException(
        'Periksa rating.',
        fieldErrors: {'rating': 'Rating tidak valid.'},
      );
    await _open(
      tester,
      ReviewFormPage(
        api: api,
        repairId: 12,
        itemName: 'Laptop',
        mitraName: 'Bengkel',
      ),
    );
    await tester.tap(find.byTooltip('2 bintang'));
    await tester.enterText(find.byType(TextFormField), 'Draft saya');
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('Rating tidak valid.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Draft saya',
    );
    expect(api.created, 1);
  });

  testWidgets('loading, error, retry and empty tabs use backend results', (
    tester,
  ) async {
    final api = _ReviewApi()..pending = Completer<List<ApiJson>>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MyReviewsPage(api: api),
      ),
    );
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    api.pending!.completeError(const ApiException('Tidak ada koneksi.'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada koneksi.'), findsOneWidget);
    api.pending = null;
    api.hasPending = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Semua sudah diulas!'), findsOneWidget);
    await tester.tap(find.text('Riwayat Ulasan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada ulasan.'), findsOneWidget);
  });

  testWidgets('expired review session invokes existing login flow', (
    tester,
  ) async {
    final api = _ReviewApi()
      ..loadError = const ApiException('Masuk kembali.', needsSignIn: true);
    var signIns = 0;
    await _open(
      tester,
      MyReviewsPage(
        api: api,
        onSignIn: () async {
          signIns++;
          api.loadError = null;
          return true;
        },
      ),
    );
    await tester.tap(find.text('Masuk kembali'));
    await tester.pumpAndSettle();
    expect(signIns, 1);
    expect(find.text('Laptop Uji'), findsOneWidget);
  });

  testWidgets(
    'Impact zero, all badges and login gate have no fabricated data',
    (tester) async {
      final api = _ReviewApi();
      await _open(tester, ReviewImpactPage(api: api, account: null));
      expect(api.impactCalls, 0);
      expect(find.textContaining('Masuk sebagai Customer'), findsOneWidget);
      await _open(tester, ReviewImpactPage(api: api, account: _account));
      expect(find.text('Hai, Aufa.'), findsOneWidget);
      expect(find.text('0 reparasi berhasil'), findsOneWidget);
      expect(find.text('Belum ada badge'), findsOneWidget);
      await tester.tap(find.byTooltip('Perbarui Impact'));
      await tester.pumpAndSettle();
      expect(api.impactCalls, 2);
      api.savedCount = 25;
      await tester.tap(find.byTooltip('Perbarui Impact'));
      await tester.pumpAndSettle();
      expect(find.text('25 reparasi berhasil'), findsOneWidget);
      expect(find.text('Semua badge tercapai!'), findsOneWidget);
    },
  );

  testWidgets(
    'public Mitra reviews accept empty average and show actual customers',
    (tester) async {
      final api = _ReviewApi();
      await _open(tester, MitraReviewsPage(api: api, mitraId: 8));
      expect(find.text('Belum ada rating'), findsOneWidget);
      expect(find.text('Mitra ini belum memiliki ulasan.'), findsOneWidget);
      api.review = Review.fromJson(_review);
      await tester.tap(find.byTooltip('Perbarui ulasan Mitra'));
      await tester.pumpAndSettle();
      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('Dina'), findsOneWidget);
      expect(find.text('Dari 1 ulasan Customer'), findsOneWidget);
    },
  );

  testWidgets('partner entry opens public reviews with the selected Mitra ID', (
    tester,
  ) async {
    final api = _ReviewApi();
    await _open(tester, Scaffold(body: PartnerPage(api: api, partnerId: 8)));
    await tester.tap(find.text('Lihat Ulasan Mitra'));
    await tester.pumpAndSettle();
    expect(api.mitraId, 8);
    expect(find.text('Ulasan Mitra'), findsOneWidget);
  });

  testWidgets('Module E stays usable at 320px and large Android text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _ReviewApi()..review = Review.fromJson(_review);
    for (final page in <Widget>[
      ReviewImpactPage(api: api, account: _account),
      MyReviewsPage(api: api),
      ReviewFormPage(
        api: api,
        repairId: 12,
        itemName: 'Laptop Uji dengan nama barang panjang',
        mitraName: 'Bengkel Uji dengan nama Mitra panjang',
      ),
      ReviewFormPage(
        api: api,
        repairId: 12,
        itemName: 'Laptop',
        mitraName: 'Bengkel',
        review: api.review,
      ),
      MitraReviewsPage(api: api, mitraId: 8),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(body: page),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final scrollable in find.byType(Scrollable).evaluate().toList()) {
        final widget = scrollable.widget as Scrollable;
        if (widget.axisDirection == AxisDirection.down) {
          await tester.drag(find.byWidget(widget), const Offset(0, -700));
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}

Future<void> _open(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: page),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _account = ApiAccount(id: 7, name: 'Aufa', role: 'customer');
const _review = <String, Object?>{
  'id': 3,
  'repair_request': 12,
  'item_name': 'Laptop Uji',
  'mitra_id': 8,
  'mitra_name': 'Bengkel Uji',
  'rating': 4,
  'comment': 'Rapi',
  'created_at': '2026-12-08T00:00:00Z',
  'updated_at': '2026-12-08T01:00:00Z',
};

class _ReviewApi extends BenerinApi {
  int created = 0,
      updated = 0,
      deleted = 0,
      pendingCalls = 0,
      historyCalls = 0,
      impactCalls = 0;
  int savedCount = 0;
  int? mitraId;
  bool hasPending = true;
  String? savedComment;
  Review? review;
  Completer<ApiJson>? submit;
  Completer<List<ApiJson>>? pending;
  ApiException? saveError, loadError;

  @override
  Future<List<ApiJson>> pendingReviews() async {
    pendingCalls++;
    if (loadError != null) throw loadError!;
    if (pending != null) return pending!.future;
    return hasPending && review == null
        ? [
            {
              'id': 12,
              'category': 'gadget',
              'item_name': 'Laptop Uji',
              'mitra_id': 8,
              'mitra_name': 'Bengkel Uji',
              'status': 'completed',
              'updated_at': '2026-12-08T00:00:00Z',
            },
          ]
        : [];
  }

  @override
  Future<List<ApiJson>> reviews() async {
    historyCalls++;
    final current = review;
    return current == null
        ? []
        : [
            {..._review, 'rating': current.rating, 'comment': current.comment},
          ];
  }

  @override
  Future<ApiJson> createReview(int repairId, int rating, String comment) async {
    created++;
    expect(repairId, 12);
    savedComment = comment;
    if (submit != null) return submit!.future;
    if (saveError != null) throw saveError!;
    final json = {..._review, 'rating': rating, 'comment': comment};
    review = Review.fromJson(json);
    return json;
  }

  @override
  Future<ApiJson> updateReview(int reviewId, int rating, String comment) async {
    updated++;
    expect(reviewId, 3);
    final json = {..._review, 'rating': rating, 'comment': comment};
    review = Review.fromJson(json);
    return json;
  }

  @override
  Future<void> deleteReview(int reviewId) async {
    deleted++;
    review = null;
  }

  @override
  Future<ApiJson> impact() async {
    impactCalls++;
    const thresholds = [1, 5, 10, 25];
    const names = ['Mulai Bener', 'Makin Bener', 'Paham Bener', 'Bener Banget'];
    final badges = [
      for (var i = 0; i < 4; i++)
        {
          'name': names[i],
          'min': thresholds[i],
          'unlocked': savedCount >= thresholds[i],
        },
    ];
    final unlocked = badges.where((b) => b['unlocked'] == true).toList();
    final locked = badges.where((b) => b['unlocked'] == false).toList();
    final next = locked.isEmpty ? null : locked.first;
    final threshold = next?['min'] as int?;
    return {
      'saved_count': savedCount,
      'badges': badges,
      'current_badge': unlocked.isEmpty ? null : unlocked.last,
      'next_badge': next,
      'progress_percent': threshold == null
          ? 100
          : savedCount * 100 ~/ threshold,
      'remaining': threshold == null ? 0 : threshold - savedCount,
    };
  }

  @override
  Future<ApiJson> mitraReviews(int id) async {
    mitraId = id;
    final current = review;
    return {
      'mitra_id': id,
      'mitra_name': 'Bengkel Uji',
      'average_rating': current?.rating,
      'total_reviews': current == null ? 0 : 1,
      'results': [
        if (current != null)
          {
            'id': current.id,
            'customer_name': 'Dina',
            'item_name': current.itemName,
            'rating': current.rating,
            'comment': current.comment,
            'created_at': current.createdAt,
          },
      ],
    };
  }

  @override
  Future<ApiJson> partner(int id) async => {
    'id': id,
    'name': 'Bengkel Uji',
    'address': 'Depok',
    'layanan': ['gadget'],
    'phone': '',
  };
}
