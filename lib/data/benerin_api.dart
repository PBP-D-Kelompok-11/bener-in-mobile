import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/repair.dart';
import '../models/registration_terms.dart';

typedef ApiJson = Map<String, Object?>;

class ApiAccount {
  const ApiAccount({required this.name, required this.role, this.id});

  final String name;
  final String role;
  final int? id;
}

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this.needsSignIn = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  final bool needsSignIn;

  @override
  String toString() => message;
}

class BenerinApi {
  BenerinApi({Uri? baseUri})
    : _baseUri =
          baseUri ??
          Uri.tryParse(
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'https://hisyam-prasetyo-benerin.pws.cs.ui.ac.id',
            ),
          ) ??
          Uri();

  static const _timeout = Duration(seconds: 12);

  final Uri _baseUri;
  late final _client = HttpClient()..connectionTimeout = _timeout;
  final _cookies = <String, Cookie>{};
  String? _csrfToken;
  bool _changingSession = false;
  int _sessionVersion = 0;

  Future<ApiAccount> login(String username, String password) async {
    _beginSessionChange();
    try {
      final csrf = await _request('auth/csrf/');
      final response = await _request(
        'auth/login/',
        body: {'username': username, 'password': password},
        csrfToken: _string(csrf, 'csrf_token'),
      );
      return _acceptSession(response);
    } on ApiException catch (error) {
      if (error.statusCode == 400) {
        throw const ApiException('Username atau kata sandi salah.');
      }
      rethrow;
    } finally {
      _changingSession = false;
    }
  }

  Future<RegistrationTerms> registrationTerms() async {
    try {
      return RegistrationTerms.fromJson(await _request('auth/terms/'));
    } on FormatException {
      throw const ApiException(
        'Syarat Penggunaan dari server tidak dapat dibaca.',
      );
    }
  }

  Future<List<ApiJson>> searchRegistrationAddress(String address) async {
    return _results(
      await _request('auth/address-search/', query: {'q': address}),
    );
  }

  Future<ApiJson> registrationPinAddress(double lat, double lng) => _request(
    'auth/pin-address/',
    query: {'lat': lat.toString(), 'lng': lng.toString()},
  );

  Future<ApiJson> myProfile() => _request('auth/me/profile/');

  Future<ApiJson> updateMyProfile(ApiJson changes) => _request(
    'auth/me/profile/',
    method: 'PATCH',
    body: changes,
    csrfToken: _csrfToken,
    registrationFailureMessage: 'Profil belum dapat disimpan. Coba lagi.',
  );

  Future<void> validateRegistration(ApiJson details) async {
    await _postRegistration(
      'auth/register/validate/',
      details,
      failureMessage: 'Data pendaftaran belum dapat diperiksa. Coba lagi.',
    );
  }

  Future<ApiAccount> register(ApiJson details, RegistrationTerms terms) async {
    _beginSessionChange();
    try {
      final response = await _postRegistration(
        'auth/register/',
        {...details, 'accepted_terms': true, 'terms_version': terms.version},
        failureMessage: 'Pendaftaran belum dapat dikonfirmasi. Periksa koneksi atau coba masuk dengan akunmu.',
      );
      return _acceptSession(response);
    } finally {
      _changingSession = false;
    }
  }

  Future<ApiJson> _postRegistration(
    String path,
    ApiJson details, {
    required String failureMessage,
  }) async {
    final csrf = await _request('auth/csrf/');
    return _request(
      path,
      body: details,
      csrfToken: _string(csrf, 'csrf_token'),
      registrationFailureMessage: failureMessage,
    );
  }

  ApiAccount _acceptSession(ApiJson response) {
    final user = _object(response['user']);
    final role = _string(user, 'role');
    final id = user['id'];
    if ((role != 'customer' && role != 'mitra') || id is! int || id <= 0) {
      _cookies.clear();
      _csrfToken = null;
      throw const ApiException('Identitas akun dari server tidak sesuai.');
    }
    final name = _string(user, 'nama_lengkap');
    _csrfToken = _string(response, 'csrf_token');
    return ApiAccount(name: name, role: role, id: id);
  }

  Future<void> logout() async {
    _beginSessionChange();
    try {
      try {
        await _request('auth/logout/', body: const {}, csrfToken: _csrfToken);
      } on ApiException catch (error) {
        if (error.statusCode != 403) rethrow;
      }
      _cookies.clear();
      _csrfToken = null;
    } finally {
      _changingSession = false;
    }
  }

  Future<List<ApiJson>> repairs() async {
    return _results(await _request('repairs/', repairErrors: true));
  }

  Future<List<RepairRequest>> repairSummaries() async {
    final rows = await repairs();
    try {
      return rows.map(RepairRequest.fromJson).toList();
    } on FormatException {
      throw const ApiException('Daftar reparasi dari server tidak sesuai.');
    }
  }

  Future<RepairPage> repairPage(RepairScope scope, {int? before}) async {
    final response = await _request(
      'repairs/',
      query: {'scope': scope.name, if (before != null) 'before': '$before'},
      repairErrors: true,
    );
    try {
      return RepairPage.fromJson(response);
    } on FormatException {
      throw const ApiException('Daftar reparasi dari server tidak sesuai.');
    }
  }

  Future<RepairDetail> repairDetail(int id) =>
      _repairDetail('repairs/$id/', expectedId: id);

  Future<RepairDetail> createRepair({
    required String category,
    required String itemName,
    required String description,
    required RegisteredRepairPartner partner,
    required String idempotencyKey,
  }) => _repairDetail(
    'repairs/',
    body: {
      'category': category,
      'item_name': itemName,
      'description': description,
      'mitra_id': partner.id,
    },
    idempotencyKey: idempotencyKey,
  );

  Future<RepairDetail> editRepair(
    int id, {
    String? itemName,
    String? description,
  }) => _repairDetail(
    'repairs/$id/',
    method: 'PATCH',
    expectedId: id,
    body: {'item_name': ?itemName, 'description': ?description},
  );

  Future<RepairDetail> cancelRepair(int id) =>
      _repairDetail('repairs/$id/cancel/', expectedId: id, body: const {});

  Future<RepairDetail> transitionRepair(
    int id, {
    required String expectedStatus,
    required RepairStatus target,
    String? reason,
  }) => _repairDetail(
    'repairs/$id/transition/',
    expectedId: id,
    body: {
      'expected_status': expectedStatus,
      'target_status': target.key,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    },
  );

  Future<RepairDetail> _repairDetail(
    String path, {
    int? expectedId,
    String? method,
    ApiJson? body,
    String? idempotencyKey,
  }) async {
    final json = await _request(
      path,
      method: method,
      body: body,
      idempotencyKey: idempotencyKey,
      csrfToken: body == null ? null : _csrfToken,
      repairErrors: true,
    );
    try {
      final detail = RepairDetail.fromJson(json);
      if (expectedId != null && detail.request.id != expectedId) {
        throw const FormatException('Repair ID mismatch');
      }
      return detail;
    } on FormatException {
      throw const ApiException('Detail reparasi dari server tidak sesuai.');
    }
  }

  Future<ApiJson> partner(int id) => _request('mitra/$id/');

  Future<ApiJson> myMitraProfile() => _request('mitra/me/');

  Future<ApiJson> updateMyMitraProfile({
    required String name,
    required String address,
    required List<String> layanan,
    required String phone,
  }) {
    return _request(
      'mitra/me/',
      method: 'PATCH',
      body: {
        'name': name,
        'address': address,
        'layanan': layanan,
        'phone': phone,
      },
      csrfToken: _csrfToken,
    );
  }

  Future<List<ApiJson>> nearby() async {
    return _results(
      await _request(
        'locations/mitra/',
        query: {'lat': '-6.36', 'lng': '106.83'},
      ),
    );
  }

  Future<ApiJson> impact() => _request('impact/', reviewErrors: true);

  Future<List<ApiJson>> reviews() async {
    return _results(await _request('reviews/', reviewErrors: true));
  }

  Future<ApiJson> reviewDetail(int id) {
    return _request('reviews/$id/', reviewErrors: true);
  }

  Future<List<ApiJson>> pendingReviews() async {
    return _results(await _request('reviews/pending/', reviewErrors: true));
  }

  Future<ApiJson> createReview(int repairId, int rating, String comment) async {
    return _request(
      'reviews/',
      reviewErrors: true,
      method: 'POST',
      body: {'repair_request': repairId, 'rating': rating, 'comment': comment},
      csrfToken: _csrfToken,
    );
  }

  Future<ApiJson> updateReview(int reviewId, int rating, String comment) async {
    return _request(
      'reviews/$reviewId/',
      reviewErrors: true,
      method: 'PATCH',
      body: {'rating': rating, 'comment': comment},
      csrfToken: _csrfToken,
    );
  }

  Future<void> deleteReview(int reviewId) async {
    await _request(
      'reviews/$reviewId/',
      reviewErrors: true,
      method: 'DELETE',
      csrfToken: _csrfToken,
    );
  }

  Future<ApiJson> mitraReviews(int mitraId) {
    return _request('mitra/$mitraId/reviews/', reviewErrors: true);
  }

  Future<List<ApiJson>> savedPlaces() async {
    return _results(await _request('saved-places/'));
  }

  Future<ApiJson> savePlace(
    int mitraId, {
    String note = '',
    String status = 'want',
  }) {
    return _request(
      'saved-places/',
      method: 'POST',
      body: {'mitra_id': mitraId, 'note': note, 'status': status},
      csrfToken: _csrfToken,
    );
  }

  Future<ApiJson> updateSavedPlace(
    int id, {
    required String note,
    required String status,
  }) {
    return _request(
      'saved-places/$id/',
      method: 'PATCH',
      body: {'note': note, 'status': status},
      csrfToken: _csrfToken,
    );
  }

  Future<void> deleteSavedPlace(int id) async {
    await _request(
      'saved-places/$id/',
      method: 'DELETE',
      csrfToken: _csrfToken,
    );
  }

  void close() => _client.close(force: true);

  void _beginSessionChange() {
    if (_changingSession) {
      throw const ApiException('Tunggu proses akun yang sedang berjalan.');
    }
    _changingSession = true;
    _sessionVersion++;
  }

  Future<ApiJson> _request(
    String path, {
    String? method,
    ApiJson? body,
    Map<String, String>? query,
    String? csrfToken,
    String? idempotencyKey,
    bool repairErrors = false,
    bool reviewErrors = false,
    String? registrationFailureMessage,
  }) async {
    if ((!_baseUri.isScheme('https') && !_baseUri.isScheme('http')) ||
        _baseUri.host.isEmpty) {
      throw const ApiException('Alamat backend bener.in tidak valid.');
    }
    final uri = _baseUri
        .resolve('/api/v1/$path')
        .replace(queryParameters: query);
    final session = _sessionVersion;

    try {
      final request = await _client.openUrl(
        method ?? (body == null ? 'GET' : 'POST'),
        uri,
      );
      if (session != _sessionVersion) {
        request.abort();
        throw const ApiException('Sesi akun berubah. Coba lagi.');
      }
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.cookies.addAll(_cookies.values);

      if (csrfToken != null) {
        request.headers.set('X-CSRFToken', csrfToken);
        request.headers.set('Referer', uri.toString());
      }
      if (idempotencyKey != null) {
        request.headers.set('Idempotency-Key', idempotencyKey);
      }

      if (body != null) {
        final payload = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      }

      final response = await request.close().timeout(_timeout);
      final text = await utf8.decoder.bind(response).join().timeout(_timeout);
      if (session != _sessionVersion) {
        throw const ApiException('Sesi akun berubah. Coba lagi.');
      }
      for (final cookie in response.cookies) {
        if (cookie.name == 'sessionid' || cookie.name == 'csrftoken') {
          if (cookie.maxAge == 0 || cookie.value.isEmpty) {
            _cookies.remove(cookie.name);
          } else {
            _cookies[cookie.name] = cookie;
          }
        }
      }

      if (response.statusCode == 204) return const {};
      if (response.statusCode != 200 && response.statusCode != 201) {
        if (repairErrors) throw _repairError(response.statusCode, text);
        if (reviewErrors) throw _reviewError(response.statusCode, text);
        if (registrationFailureMessage != null) {
          throw _registrationError(
            response.statusCode,
            text,
            registrationFailureMessage,
          );
        }
        throw ApiException(
          'API mengembalikan HTTP ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      return _object(jsonDecode(text));
    } on TimeoutException {
      throw const ApiException('API tidak merespons tepat waktu.');
    } on IOException {
      throw const ApiException('Gagal terhubung ke backend bener.in.');
    } on FormatException {
      throw const ApiException('Respons backend bukan JSON yang valid.');
    }
  }

  static ApiException _registrationError(
    int status,
    String text,
    String failureMessage,
  ) {
    final errors = <String, String>{};
    if (status == 400 || status == 409) {
      try {
        final payload = jsonDecode(text);
        if (payload is ApiJson) {
          for (final entry in payload.entries) {
            final value = entry.value;
            final message = value is List && value.isNotEmpty
                ? value.first
                : value;
            if (message is String && message.length <= 300) {
              errors[entry.key] = message;
            }
          }
        }
      } on FormatException {
        // An upstream server may return HTML instead of field errors.
      }
    }
    return ApiException(
      errors['non_field_errors'] ??
          errors['terms_version'] ??
          errors['accepted_terms'] ??
          (status == 400 && failureMessage.startsWith('Pendaftaran')
              ? 'Periksa kembali data pendaftaran.'
              : failureMessage),
      statusCode: status,
      fieldErrors: errors,
    );
  }

  static ApiException _reviewError(int code, String text) {
    ApiJson body = const {};
    try {
      final payload = jsonDecode(text);
      if (payload is ApiJson) body = payload;
    } on FormatException {
      // A proxy may return HTML rather than a DRF validation response.
    }
    final detail = body['detail'];
    final needsSignIn =
        code == 401 ||
        (code == 403 &&
            detail is String &&
            (detail.contains('Authentication credentials') ||
                detail.startsWith('CSRF Failed')));
    final errors = <String, String>{};
    if (code == 400) {
      for (final key in [
        'rating',
        'comment',
        'repair_request',
        'non_field_errors',
      ]) {
        final value = body[key];
        final message = value is List && value.isNotEmpty ? value.first : value;
        if (message is String && message.length <= 300) errors[key] = message;
      }
    }
    return ApiException(
      needsSignIn
          ? 'Sesi perlu diperbarui. Masuk kembali.'
          : switch (code) {
              400 =>
                errors['repair_request'] ??
                    errors['non_field_errors'] ??
                    'Periksa kembali rating dan komentar ulasanmu.',
              403 => 'Akun ini tidak diizinkan mengakses data tersebut.',
              404 => 'Ulasan, reparasi, atau Mitra tidak ditemukan. Muat ulang daftar.',
              _ => 'Data ulasan dan Impact belum dapat diproses. Coba lagi.',
            },
      statusCode: code,
      fieldErrors: errors,
      needsSignIn: needsSignIn,
    );
  }

  static ApiException _repairError(int code, String text) {
    ApiJson body = const {};
    try {
      final payload = jsonDecode(text);
      if (payload is ApiJson) body = payload;
    } on FormatException {
      // Proxies can send HTML; only known JSON field messages are displayed.
    }
    final detail = body['detail'];
    final needsSignIn =
        code == 401 ||
        (code == 403 &&
            detail is String &&
            (detail.contains('Authentication credentials') ||
                detail.startsWith('CSRF Failed')));
    final errors = <String, String>{};
    if (code == 400) {
      for (final key in [
        'category',
        'item_name',
        'description',
        'mitra_id',
        'reason',
      ]) {
        final value = body[key];
        final message = value is List && value.isNotEmpty ? value.first : value;
        if (message is String && message.length <= 200) {
          errors[key] = switch (key) {
            'reason' => 'Isi alasan yang valid (maksimal 2.000 karakter).',
            'mitra_id' => 'Mitra tidak tersedia. Pilih mitra aktif.',
            'category' => 'Pilih kategori reparasi yang tersedia.',
            'item_name' => 'Isi nama barang (maksimal 150 karakter).',
            _ => 'Jelaskan kerusakan barang.',
          };
        }
      }
    }
    return ApiException(
      needsSignIn
          ? 'Sesi perlu diperbarui. Masuk kembali.'
          : switch (code) {
              400 => 'Periksa kembali data reparasi.',
              403 => 'Akun ini tidak diizinkan mengakses reparasi tersebut.',
              404 => 'Reparasi tidak ditemukan atau tidak dapat diakses.',
              409 => 'Permintaan berubah atau belum bisa disimpan. Muat ulang detail.',
              _ => 'Layanan reparasi belum dapat merespons. Coba lagi.',
            },
      statusCode: code,
      fieldErrors: errors,
      needsSignIn: needsSignIn,
    );
  }

  static ApiJson _object(Object? value) {
    if (value is ApiJson) return value;
    throw const ApiException('Format data backend tidak sesuai.');
  }

  static String _string(ApiJson data, String key) {
    final value = data[key];
    if (value is String) return value;
    throw const ApiException('Format data akun dari backend tidak sesuai.');
  }

  static List<ApiJson> _results(ApiJson data) {
    final results = data['results'];
    if (results is List<Object?>) return results.map(_object).toList();
    throw const ApiException('Format daftar dari backend tidak sesuai.');
  }
}
