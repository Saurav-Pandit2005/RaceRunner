import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_user.dart';

class AuthService {
  static const _key = 'racerunner_auth_token';
  static const _cacheKey = 'racerunner_verified_account_v1';
  static const _url = String.fromEnvironment('API_BASE_URL');
  final _storage = const FlutterSecureStorage();
  final _dio = Dio(
    BaseOptions(
      baseUrl: _url,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  void _checkUrl() {
    final uri = Uri.tryParse(_url);
    if (uri == null ||
        !uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme)) {
      throw StateError('API_BASE_URL is not configured');
    }
  }

  static Map<String, dynamic>? _claims(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      return Map<String, dynamic>.from(
        jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
            as Map,
      );
    } catch (_) {
      return null;
    }
  }

  // This is only a local consistency/expiry check, not JWT signature validation.
  // The server still verifies every authenticated API request.
  static bool tokenMatches(String token, String userId) {
    final claims = _claims(token);
    final exp = claims?['exp'];
    return claims?['sub'] == userId &&
        exp is num &&
        exp > DateTime.now().millisecondsSinceEpoch / 1000;
  }

  Future<void> _remember(String token, AuthUser user) async {
    await _storage.write(
      key: _cacheKey,
      value: jsonEncode({
        'url': _url,
        'token': token,
        'user': {'id': user.id, 'name': user.name, 'email': user.email},
      }),
    );
  }

  Future<AuthUser?> _cached(String token) async {
    final raw = await _storage.read(key: _cacheKey);
    if (raw == null) return null;
    try {
      final record = jsonDecode(raw) as Map;
      if (record['url'] != _url || record['token'] != token) return null;
      final user = AuthUser.fromJson(
        Map<String, dynamic>.from(record['user'] as Map),
      );
      return tokenMatches(token, user.id) ? user : null;
    } catch (_) {
      return null;
    }
  }

  static bool _unavailable(DioException e) {
    final code = e.response?.statusCode;
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        (code != null && code >= 500 && code <= 599);
  }

  Future<AuthUser?> restore() async {
    final token = await _storage.read(key: _key);
    if (token == null) return null;
    _checkUrl();
    try {
      final response = await _dio.get(
        '/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final user = AuthUser.fromJson(
        Map<String, dynamic>.from(response.data['user'] as Map),
      );
      await _remember(token, user);
      return user;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await logout();
        return null;
      }
      if (_unavailable(e)) {
        final user = await _cached(token);
        if (user != null) return user;
      }
      rethrow;
    }
  }

  Future<AuthUser> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    _checkUrl();
    final response = await _dio.post(
      name == null ? '/auth/login' : '/auth/register',
      data: {'email': email, 'password': password, 'name': ?name},
    );
    final user = AuthUser.fromJson(
      Map<String, dynamic>.from(response.data['user'] as Map),
    );
    final token = response.data['token'] as String;
    await _remember(token, user);
    await _storage.write(key: _key, value: token);
    return user;
  }

  Future<void> logout() async {
    await _storage.delete(key: _cacheKey);
    await _storage.delete(key: _key);
  }

  static String message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      return 'Unable to reach the server. Check your connection and try again.';
    }
    if (error is StateError) return 'API configuration or session error.';
    return 'Unable to complete authentication. Please try again.';
  }
}
