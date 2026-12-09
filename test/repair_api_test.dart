import 'dart:convert';
import 'dart:io';

import 'package:benerin/data/benerin_api.dart';
import 'package:benerin/models/repair.dart';
import 'package:flutter_test/flutter_test.dart';

const _json = <String, Object?>{
  'id': 12,
  'category': 'gadget',
  'item_name': 'Ponsel uji',
  'description': 'Layar mati.',
  'mitra_id': 17,
  'mitra_name': 'Bengkel uji',
  'status': 'pending',
  'created_at': '2026-12-07T14:08:08.742804Z',
  'updated_at': '2026-12-07T14:08:08.742818Z',
  'allowed_actions': ['edit', 'cancel', 'future_action'],
  'allowed_transitions': ['cancelled', 'future_status'],
  'status_history': [
    {
      'from_status': null,
      'to_status': 'pending',
      'occurred_at': '2026-12-07T14:08:08.743786Z',
      'actor_role': 'customer',
      'reason': '',
    },
  ],
};

void main() {
  test(
    'repair pages send scope and cursor and read overview metadata',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final api = BenerinApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(api.close);
      final queries = <Map<String, String>>[];
      server.listen((request) async {
        expect(request.uri.path, '/api/v1/repairs/');
        final query = request.uri.queryParameters;
        queries.add(query);
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'results': [_json],
            if (query['scope'] != 'pending')
              'next_before': query.containsKey('before') ? null : 12,
            if (query['scope'] == 'all') ...{
              'preview': [_json],
              'counts': {'pending': 1, 'active': 0, 'history': 108},
            },
          }),
        );
        await request.response.close();
      });

      final overview = await api.repairPage(RepairScope.all);
      expect(overview.nextBefore, 12);
      expect(overview.preview?.single.id, 12);
      expect(overview.counts?.history, 108);
      expect(overview.hasPagination, isTrue);

      final next = await api.repairPage(RepairScope.history, before: 12);
      expect(next.nextBefore, isNull);
      expect(next.items.single.id, 12);
      expect(next.hasPagination, isTrue);

      final legacy = await api.repairPage(RepairScope.pending);
      expect(legacy.items.single.id, 12);
      expect(legacy.hasPagination, isFalse);
      expect(queries, [
        {'scope': 'all'},
        {'scope': 'history', 'before': '12'},
        {'scope': 'pending'},
      ]);
    },
  );

  test('decodes M3 detail, unknown wire statuses and optional legacy data', () {
    final detail = RepairDetail.fromJson(_json);
    expect(detail.request.partnerId, 17);
    expect(detail.request.updatedAt!.isUtc, isTrue);
    expect(detail.actions, {RepairAction.edit, RepairAction.cancel});
    expect(detail.transitions, [RepairStatus.cancelled]);
    expect(detail.history.single.fromStatus, isNull);
    expect(detail.history.single.actorRole, 'customer');
    final legacy = RepairDetail.fromJson({
      ..._json,
      'status': 'future_status',
      'status_history': null,
      'updated_at': null,
    });
    expect(legacy.request.status, RepairStatus.unknown);
    expect(legacy.request.statusKey, 'future_status');
    expect(legacy.request.updatedAt, isNull);
    expect(legacy.history, isEmpty);
    expect(
      () => RepairDetail.fromJson({..._json, 'id': 0}),
      throwsFormatException,
    );
    expect(
      () => RepairDetail.fromJson({..._json, 'updated_at': 'not ISO'}),
      throwsFormatException,
    );
    expect(
      () => RegisteredRepairPartner.fromDetail({'id': 17, 'name': 'Uji'}, 18),
      throwsFormatException,
    );
  });

  test(
    'sends the verified M3 payloads with session CSRF and idempotency',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final api = BenerinApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(api.close);
      final received =
          <
            ({
              String path,
              String method,
              Object? data,
              String? key,
              String? csrf,
              String? referer,
              Set<String> cookies,
            })
          >[];
      server.listen((request) async {
        final raw = await utf8.decoder.bind(request).join();
        final path = request.uri.path;
        received.add((
          path: path,
          method: request.method,
          data: raw.isEmpty ? null : jsonDecode(raw),
          key: request.headers.value('Idempotency-Key'),
          csrf: request.headers.value('X-CSRFToken'),
          referer: request.headers.value('Referer'),
          cookies: {for (final cookie in request.cookies) cookie.name},
        ));
        final response = request.response;
        response.headers.contentType = ContentType.json;
        final Object body;
        switch (path) {
          case '/api/v1/auth/csrf/':
            response.cookies.add(Cookie('csrftoken', 'csrf-initial'));
            body = {'csrf_token': 'csrf-initial'};
          case '/api/v1/auth/login/':
            response.cookies.addAll([
              Cookie('sessionid', 'test-session'),
              Cookie('csrftoken', 'csrf-rotated'),
            ]);
            body = {
              'user': {
                'id': 1,
                'nama_lengkap': 'Customer Uji',
                'role': 'customer',
              },
              'csrf_token': 'csrf-rotated',
            };
          case '/api/v1/repairs/':
            if (request.method == 'POST') response.statusCode = 201;
            body = request.method == 'POST'
                ? _json
                : {
                    'results': [_json],
                  };
          default:
            body = _json;
        }
        response.write(jsonEncode(body));
        await response.close();
      });

      await api.login('customer', 'synthetic-password');
      expect((await api.repairSummaries()).single.id, 12);
      await api.repairDetail(12);
      await api.createRepair(
        category: 'gadget',
        itemName: 'Ponsel uji',
        description: 'Layar mati.',
        partner: const RegisteredRepairPartner(
          id: 17,
          name: 'Bengkel uji',
          services: ['gadget'],
        ),
        idempotencyKey: '2ba2e203-2f4b-4c19-93da-ee4a9243f50c',
      );
      await api.editRepair(12, description: 'Sudah diganti.');
      await api.cancelRepair(12);
      await api.transitionRepair(
        12,
        expectedStatus: 'pending',
        target: RepairStatus.rejected,
        reason: 'Suku cadang habis.',
      );

      final writes = received.skip(4).toList();
      expect(writes.map((write) => write.method), [
        'POST',
        'PATCH',
        'POST',
        'POST',
      ]);
      expect(writes.map((write) => write.path), [
        '/api/v1/repairs/',
        '/api/v1/repairs/12/',
        '/api/v1/repairs/12/cancel/',
        '/api/v1/repairs/12/transition/',
      ]);
      expect(writes.first.key, '2ba2e203-2f4b-4c19-93da-ee4a9243f50c');
      expect(writes.first.data, {
        'category': 'gadget',
        'item_name': 'Ponsel uji',
        'description': 'Layar mati.',
        'mitra_id': 17,
      });
      expect(writes[1].data, {'description': 'Sudah diganti.'});
      expect(writes[2].data, {});
      expect(writes[3].data, {
        'expected_status': 'pending',
        'target_status': 'rejected',
        'reason': 'Suku cadang habis.',
      });
      for (final write in writes) {
        expect(write.csrf, 'csrf-rotated');
        expect(write.cookies, {'sessionid', 'csrftoken'});
        expect(Uri.parse(write.referer!).port, server.port);
      }
    },
  );

  test('handles validation, session failures, conflicts, HTML and malformed success', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final api = BenerinApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);
    final responses = [
      (400, '{"reason":["Required reason"],"traceback":"sensitive"}'),
      (403, '{"detail":"Authentication credentials were not provided."}'),
      (403, '{"detail":"You do not have permission to perform this action."}'),
      (409, '{"detail":"Changed","current_status":"accepted"}'),
      (503, '<html>private backend information</html>'),
      (200, '{"id":12}'),
    ].iterator;
    server.listen((request) async {
      await request.drain<void>();
      responses.moveNext();
      request.response.statusCode = responses.current.$1;
      request.response.write(responses.current.$2);
      await request.response.close();
    });
    final validation = isA<ApiException>()
        .having((e) => e.statusCode, 'status', 400)
        .having((e) => e.fieldErrors.keys, 'known fields', contains('reason'))
        .having(
          (e) => e.toString(),
          'display message',
          isNot(contains('sensitive')),
        );
    await expectLater(api.repairDetail(12), throwsA(validation));
    await expectLater(
      api.repairDetail(12),
      throwsA(
        isA<ApiException>().having((e) => e.needsSignIn, 'needs sign in', true),
      ),
    );
    await expectLater(
      api.repairDetail(12),
      throwsA(
        isA<ApiException>().having(
          (e) => e.needsSignIn,
          'needs sign in',
          false,
        ),
      ),
    );
    await expectLater(
      api.repairDetail(12),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
    );
    await expectLater(
      api.repairDetail(12),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          isNot(contains('private')),
        ),
      ),
    );
    await expectLater(
      api.repairDetail(12),
      throwsA(
        isA<ApiException>().having(
          (e) => e.statusCode,
          'malformed success',
          isNull,
        ),
      ),
    );
  });
}
