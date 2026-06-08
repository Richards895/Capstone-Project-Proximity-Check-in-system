import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class Api {
  Api({required String baseUrl})
      : baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  final String baseUrl;
  final _storage = const FlutterSecureStorage();

  Future<void> saveToken(String token) =>
      _storage.write(key: 'access_token', value: token);

  Future<String?> getToken() => _storage.read(key: 'access_token');

  Future<void> logout() => _storage.delete(key: 'access_token');

  String _extractDetail(String body, {required String fallback}) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];

        if (detail is String && detail.trim().isNotEmpty) {
          return detail;
        }

        if (detail is List && detail.isNotEmpty) {
          return detail.map((item) => item.toString()).join('\n');
        }
      }
    } catch (_) {}

    return fallback;
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Not logged in. Please log in first.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  void _checkResponse(
    http.Response res, {
    int expected = 200,
    String fallback = 'Request failed',
  }) {
    if (res.statusCode == 401) {
      logout();

      throw Exception(
        _extractDetail(
          res.body,
          fallback: 'Session expired. Please log in again.',
        ),
      );
    }

    if (res.statusCode == 403) {
      throw Exception(
        _extractDetail(
          res.body,
          fallback: 'You are not allowed to perform this action.',
        ),
      );
    }

    if (res.statusCode == 404) {
      throw Exception(
        _extractDetail(
          res.body,
          fallback: 'The requested record was not found.',
        ),
      );
    }

    if (res.statusCode == 409) {
      throw Exception(
        _extractDetail(
          res.body,
          fallback: 'Duplicate entry.',
        ),
      );
    }

    if (res.statusCode == 429) {
      throw Exception(
        _extractDetail(
          res.body,
          fallback: 'Too many attempts. Please wait.',
        ),
      );
    }

    if (res.statusCode != expected) {
      throw Exception(
        _extractDetail(
          res.body,
          fallback: '$fallback (${res.statusCode})',
        ),
      );
    }
  }

  // ── Auth ────────────────────────────────────────

  Future<void> login({
    required String username,
    required String password,
  }) async {
    await logout();

    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': username.trim().toLowerCase(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(res, fallback: 'Login failed');

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = data['access_token'];

    if (token is! String || token.isEmpty) {
      throw Exception('Login failed: access token missing from response.');
    }

    await saveToken(token);
  }

  Future<void> register({
    required String fullName,
    required String username,
    required String password,
    required String role,
    String? idNumber,
  }) async {
    final body = <String, dynamic>{
      'full_name': fullName.trim(),
      'username': username.trim().toLowerCase(),
      'password': password,
      'role': role.trim().toLowerCase(),
    };

    if (idNumber != null && idNumber.trim().isNotEmpty) {
      body['id_number'] = idNumber.trim().toUpperCase();
    }

    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      expected: 201,
      fallback: 'Registration failed',
    );
  }

  Future<Map<String, dynamic>> me() async {
    final headers = await _authHeaders();

    final res = await http
        .get(
          Uri.parse('$baseUrl/auth/me'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(res, fallback: 'Unable to load user profile');

    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Subscription System ─────────────────────────

  Future<Map<String, dynamic>> getAvailableSessions() async {
    final headers = await _authHeaders();

    final res = await http
        .get(
          Uri.parse('$baseUrl/available-sessions'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      fallback: 'Unable to load available sessions',
    );

    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<List<dynamic>> getMySubscriptions() async {
    final headers = await _authHeaders();

    final res = await http
        .get(
          Uri.parse('$baseUrl/my-subscriptions'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      fallback: 'Unable to load subscriptions',
    );

    final decoded = jsonDecode(res.body);

    if (decoded is List) {
      return decoded;
    }

    throw Exception('Invalid subscriptions response from server.');
  }

  Future<void> subscribeToSession({
    required String scheduleId,
    required String scheduleType,
  }) async {
    final headers = await _authHeaders();

    final res = await http
        .post(
          Uri.parse('$baseUrl/my-subscriptions'),
          headers: headers,
          body: jsonEncode({
            'schedule_id': scheduleId,
            'schedule_type': scheduleType,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      expected: 201,
      fallback: 'Unable to subscribe to session',
    );
  }

  Future<void> unsubscribeFromSession({
    required String scheduleId,
    required String scheduleType,
  }) async {
    final headers = await _authHeaders();

    final res = await http
        .delete(
          Uri.parse('$baseUrl/my-subscriptions/$scheduleType/$scheduleId'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      fallback: 'Unable to unsubscribe from session',
    );
  }

  Future<bool> hasActiveSubscriptions() async {
    final subscriptions = await getMySubscriptions();
    return subscriptions.isNotEmpty;
  }



  // ── User Check-in History ───────────────────────

  Future<List<dynamic>> getMyCheckins({int limit = 100}) async {
    final headers = await _authHeaders();

    final res = await http
        .get(
          Uri.parse('$baseUrl/my-checkins?limit=$limit'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      fallback: 'Unable to load check-in history',
    );

    final decoded = jsonDecode(res.body);

    if (decoded is List) {
      return decoded;
    }

    throw Exception('Invalid check-in history response from server.');
  }

  // ── Check-in Session Resolver ───────────────────

  Future<Map<String, dynamic>> resolveCheckInSession({
    required int beaconId,
  }) async {
    final headers = await _authHeaders();

    final res = await http
        .post(
          Uri.parse('$baseUrl/checkin-sessions/resolve'),
          headers: headers,
          body: jsonEncode({
            'beacon_id': beaconId.toString(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      fallback: 'Unable to resolve check-in session',
    );

    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> resolveSession({
    required int beaconId,
  }) {
    return resolveCheckInSession(beaconId: beaconId);
  }

  // ── Check-in ───────────────────────────────────

  Future<Map<String, dynamic>> sendCheckIn({
    required int beaconId,
  }) async {
    final headers = await _authHeaders();

    final res = await http
        .post(
          Uri.parse('$baseUrl/checkins'),
          headers: headers,
          body: jsonEncode({
            'beacon_id': beaconId.toString(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    _checkResponse(
      res,
      expected: 201,
      fallback: 'Check-in failed',
    );

    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
