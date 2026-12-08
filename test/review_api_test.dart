import 'dart:convert';
import 'dart:io';

import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Review endpoints keep session cookies, CSRF, methods and payloads',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final api = BenerinApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(() async {
        api.close();
        await server.close(force: true);
      });
      final calls = <String>[];
      final errors = <Object>[];
      final subscription = server.listen((request) async {
        try {
          final path = request.uri.path;
          calls.add('${request.method} $path');
          request.response.headers.contentType = ContentType.json;
          if (path.endsWith('/csrf/')) {
            request.response.cookies.add(Cookie('csrftoken', 'initial'));
            request.response.write(jsonEncode({'csrf_token': 'initial'}));
          } else if (path.endsWith('/login/')) {
            expect(request.headers.value('X-CSRFToken'), 'initial');
            request.response.cookies.add(Cookie('sessionid', 'review-session'));
            request.response.cookies.add(Cookie('csrftoken', 'rotated'));
            request.response.write(
              jsonEncode({
                'csrf_token': 'rotated',
                'user': {
                  'id': 7,
                  'nama_lengkap': 'Customer',
                  'role': 'customer',
                },
              }),
            );
          } else {
            expect(
              request.cookies.any(
                (c) => c.name == 'sessionid' && c.value == 'review-session',
              ),
              isTrue,
            );
            if (request.method != 'GET') {
              expect(request.headers.value('X-CSRFToken'), 'rotated');
              expect(request.headers.value('Referer'), endsWith(path));
            }
            if (request.method == 'DELETE') {
              request.response.statusCode = 204;
            } else if (request.method == 'POST' || request.method == 'PATCH') {
              final body =
                  jsonDecode(await utf8.decoder.bind(request).join()) as Map;
              expect(body['rating'], 4);
              expect(body['comment'], 'Rapi');
              if (request.method == 'POST') {
                expect(body['repair_request'], 12);
                request.response.statusCode = 201;
              } else {
                expect(body.containsKey('repair_request'), isFalse);
              }
              request.response.write(jsonEncode(_review));
            } else if (path.endsWith('/mitra/8/reviews/')) {
              request.response.write(
                jsonEncode({
                  'mitra_id': 8,
                  'mitra_name': 'Bengkel',
                  'average_rating': null,
                  'total_reviews': 0,
                  'results': [],
                }),
              );
            } else if (path.endsWith('/reviews/3/')) {
              request.response.write(jsonEncode(_review));
            } else if (path.endsWith('/impact/')) {
              request.response.write('{"saved_count":1}');
            } else {
              request.response.write('{"results":[]}');
            }
          }
        } catch (error) {
          errors.add(error);
          request.response.statusCode = 500;
        } finally {
          await request.response.close();
        }
      });
      addTearDown(subscription.cancel);
      await api.login('customer', 'password');
      expect(await api.pendingReviews(), isEmpty);
      expect(await api.reviews(), isEmpty);
      expect(Review.fromJson(await api.createReview(12, 4, 'Rapi')).id, 3);
      expect(Review.fromJson(await api.updateReview(3, 4, 'Rapi')).rating, 4);
      expect(Review.fromJson(await api.reviewDetail(3)).itemName, 'Laptop');
      await api.deleteReview(3);
      expect((await api.impact())['saved_count'], 1);
      expect(
        MitraReviewSummary.fromJson(await api.mitraReviews(8)).averageRating,
        isNull,
      );
      expect(errors, isEmpty);
      expect(
        calls,
        containsAll([
          'GET /api/v1/reviews/pending/',
          'GET /api/v1/reviews/',
          'POST /api/v1/reviews/',
          'PATCH /api/v1/reviews/3/',
          'DELETE /api/v1/reviews/3/',
          'GET /api/v1/impact/',
          'GET /api/v1/mitra/8/reviews/',
        ]),
      );
    },
  );

  test(
    'DRF field errors, expiry and forbidden roles remain distinct',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final api = BenerinApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(() async {
        api.close();
        await server.close(force: true);
      });
      var code = 400;
      Object payload = {
        'rating': ['Rating harus 1–5.'],
        'comment': ['Maksimal 1000.'],
      };
      final subscription = server.listen((request) async {
        request.response.statusCode = code;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(payload));
        await request.response.close();
      });
      addTearDown(subscription.cancel);
      await expectLater(
        api.createReview(12, 6, ''),
        throwsA(
          isA<ApiException>()
              .having(
                (e) => e.fieldErrors['rating'],
                'rating',
                'Rating harus 1–5.',
              )
              .having(
                (e) => e.fieldErrors['comment'],
                'comment',
                'Maksimal 1000.',
              ),
        ),
      );
      payload = {
        'repair_request': ['Reparasi ini sudah memiliki review.'],
      };
      await expectLater(
        api.createReview(12, 4, ''),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'duplicate',
            'Reparasi ini sudah memiliki review.',
          ),
        ),
      );
      code = 403;
      payload = {'detail': 'Authentication credentials were not provided.'};
      await expectLater(
        api.reviews(),
        throwsA(
          isA<ApiException>().having((e) => e.needsSignIn, 'expired', isTrue),
        ),
      );
      payload = {'detail': 'CSRF Failed: CSRF token incorrect.'};
      await expectLater(
        api.deleteReview(3),
        throwsA(
          isA<ApiException>().having((e) => e.needsSignIn, 'CSRF', isTrue),
        ),
      );
      payload = {
        'detail': 'You do not have permission to perform this action.',
      };
      await expectLater(
        api.impact(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.needsSignIn,
            'wrong role',
            isFalse,
          ),
        ),
      );
      code = 404;
      payload = {'detail': 'Not found.'};
      await expectLater(
        api.mitraReviews(999),
        throwsA(
          isA<ApiException>().having(
            (e) => e.statusCode,
            'missing partner',
            404,
          ),
        ),
      );
    },
  );

  test('public Mitra contract accepts both integer and decimal averages', () {
    for (final rating in [4, 4.5]) {
      final summary = MitraReviewSummary.fromJson({
        'mitra_id': 8,
        'mitra_name': 'Bengkel',
        'average_rating': rating,
        'total_reviews': 1,
        'results': [
          {
            'id': 3,
            'customer_name': 'Aufa',
            'item_name': 'Laptop',
            'rating': 4,
            'comment': '',
            'created_at': '2026-12-08T00:00:00Z',
          },
        ],
      });
      expect(summary.averageRating, rating.toDouble());
      expect(summary.reviews.single.customerName, 'Aufa');
    }
  });
}

const _review = <String, Object?>{
  'id': 3,
  'repair_request': 12,
  'item_name': 'Laptop',
  'mitra_id': 8,
  'mitra_name': 'Bengkel',
  'rating': 4,
  'comment': 'Rapi',
  'created_at': '2026-12-08T00:00:00Z',
  'updated_at': '2026-12-08T01:00:00Z',
};
