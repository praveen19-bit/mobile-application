import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/utils/input_sanitizer.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => 'API ($statusCode): $message';
}

/// Zero-dependency REST API client connecting the Flutter frontend to the
/// Used Craft Track Node.js / PostgreSQL backend (`backend/server.js`).
///
/// NOTE: On Android emulator, use `http://10.0.2.2:8787`.
/// On Web or desktop local testing, use `http://localhost:8787`.
class BackendApiClient {
  BackendApiClient({
    this.baseUrl = 'http://localhost:8787',
    this.timeout = const Duration(seconds: 12),
  });

  final String baseUrl;
  final Duration timeout;
  final SlidingWindowRateLimiter _rateLimiter = SlidingWindowRateLimiter(
    maxRequests: 60,
    window: const Duration(seconds: 60),
  );
  String? _bearerToken;

  void setToken(String? token) => _bearerToken = token;
  String? get token => _bearerToken;

  Future<Map<String, Object?>> checkHealth() => _request('GET', '/api/health');

  Future<Map<String, Object?>> login(String email, String password) async {
    if (!InputProtection.isValidEmail(email)) {
      throw const ApiException(400, 'Enter a valid email address.');
    }
    return _request(
      'POST',
      '/api/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
  }

  Future<Map<String, Object?>> register({
    required String fullName,
    required String email,
    String phone = '',
    required String password,
  }) async {
    return _request(
      'POST',
      '/api/auth/register',
      body: {
        'full_name': InputProtection.sanitizeText(fullName, maxLength: 100),
        'email': email.trim().toLowerCase(),
        'phone': InputProtection.sanitizeIdentifier(phone, maxLength: 20),
        'password': password,
      },
    );
  }

  Future<Map<String, Object?>> fetchVehicles() => _request('GET', '/api/vehicles');
  Future<Map<String, Object?>> fetchTransfers() => _request('GET', '/api/transfers');
  Future<Map<String, Object?>> fetchAuditLogs() => _request('GET', '/api/audit-logs');

  Future<Map<String, Object?>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    if (!_rateLimiter.allow('$method:$path')) {
      throw const ApiException(429, 'Client rate limit exceeded. Slow down.');
    }

    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final uri = Uri.parse('$baseUrl$path');
      final request = await client.openUrl(method, uri).timeout(timeout);
      request.headers.contentType = ContentType.json;
      if (_bearerToken != null && _bearerToken!.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_bearerToken');
      }
      if (body != null) {
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final raw = await response.transform(utf8.decoder).join();
      final decoded = raw.isEmpty
          ? <String, Object?>{}
          : Map<String, Object?>.from(jsonDecode(raw) as Map);

      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          decoded['error']?.toString() ?? 'Request failed',
        );
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException(408, 'Request timed out.');
    } finally {
      client.close(force: true);
    }
  }
}
