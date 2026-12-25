import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user_profile.dart';
import '../models/app_settings.dart';
import '../models/auth_user.dart';
import 'auth_service.dart';
import 'storage_service.dart';
import 'sync_events.dart';

class SettingsService {
  static AuthUser? _active;
  static int _generation = 0;
  static Future<void> _tail = Future<void>.value();

  static void selectAccount(AuthUser? user) {
    _active = user;
    _generation++;
  }

  final _prefs = SharedPreferencesAsync();
  final _account = _active;
  final _epoch = _generation;
  final _dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment('API_BASE_URL'),
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  static const _deviceKey = 'racerunner_settings';
  String get _profileKey => _account == null
      ? 'racerunner_profile'
      : 'racerunner_profile_${_account.id}';
  String get _settingsKey =>
      _account == null ? _deviceKey : 'racerunner_settings_${_account.id}';
  String get _stateKey => 'racerunner_account_preferences_${_account?.id}_v2';

  void _check() {
    if (_epoch != _generation) throw StateError('Session changed');
  }

  Future<T> _serial<T>(Future<T> Function() work) {
    final result = _tail.then((_) {
      _check();
      return work();
    });
    _tail = result.then<void>((_) {}, onError: (Object e, StackTrace s) {});
    return result;
  }

  Future<Map<String, dynamic>> _read(String key) async {
    final raw = await _prefs.getString(key);
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _write(String key, Map<String, dynamic> data) async {
    _check();
    await _prefs.setString(key, jsonEncode(data));
  }

  Future<Map<String, dynamic>> _state() async {
    final data = await _read(_stateKey);
    if (data.isNotEmpty) return data;
    // Preserve existing profile and preferences for this account only.
    final initial = <String, dynamic>{
      'profile': await _read(_profileKey),
      'settings': await _read(_settingsKey),
      'profileVersion': null,
      'settingsVersion': null,
    };
    await _write(_stateKey, initial);
    return initial;
  }

  Map<String, dynamic> _field(Map<String, dynamic> state, String field) =>
      Map<String, dynamic>.from(state[field] as Map);

  Future<UserProfile> getProfile() => _serial(() async {
    final data = _account == null
        ? await _read(_profileKey)
        : _field(await _state(), 'profile');
    return data.isEmpty
        ? UserProfile(name: _account?.name ?? 'Guest Runner')
        : UserProfile.fromJson(data);
  });

  Future<AppSettings> getSettings() => _serial(() async {
    final device = await _read(_deviceKey);
    final data = _account == null ? device : _field(await _state(), 'settings');
    return AppSettings.fromJson({
      ...data,
      'keepAwake': device['keepAwake'],
      'backgroundTracking': device['backgroundTracking'],
    });
  });

  Future<void> saveProfile(UserProfile profile) => _serial(() async {
    if (_account == null) {
      await _write(_profileKey, profile.toJson());
      return;
    }
    final state = await _state();
    state['profile'] = profile.toJson();
    state['profileVersion'] = StorageService.newSessionId();
    await _write(_stateKey, state);
    if (_epoch == _generation) SyncEvents.request();
  });

  Future<void> saveSettings(AppSettings settings) => _serial(() async {
    final data = <String, dynamic>{
      'defaultTarget': settings.defaultTarget,
      'useMiles': settings.useMiles,
    };
    if (!settings.defaultTarget.isFinite ||
        settings.defaultTarget <= 0 ||
        settings.defaultTarget > 1000) {
      throw ArgumentError('Default target must be between 0 and 1000 km.');
    }

    final device = await _read(_deviceKey);
    await _write(_deviceKey, {
      ...device,
      if (_account == null) ...data,
      'keepAwake': settings.keepAwake,
      'backgroundTracking': settings.backgroundTracking,
    });
    if (_account != null) {
      final state = await _state();
      final old = AppSettings.fromJson(_field(state, 'settings'));
      if (old.defaultTarget != settings.defaultTarget ||
          old.useMiles != settings.useMiles) {
        state['settings'] = data;
        state['settingsVersion'] = StorageService.newSessionId();
        await _write(_stateKey, state);
        if (_epoch == _generation) SyncEvents.request();
      }
    }
  });

  Future<Map<String, dynamic>> _request(
    String field, {
    Map<String, dynamic>? data,
  }) async {
    _check();
    final token = await const FlutterSecureStorage().read(
      key: 'racerunner_auth_token',
    );
    _check();
    if (_account == null ||
        token == null ||
        !AuthService.tokenMatches(token, _account.id)) {
      throw StateError('Sign in again');
    }
    final options = Options(headers: {'Authorization': 'Bearer $token'});
    final path = '/users/$field';
    final response = data == null
        ? await _dio.get(path, options: options)
        : await _dio.put(path, data: data, options: options);
    _check();
    return Map<String, dynamic>.from(response.data[field] as Map);
  }

  Future<int> pendingCount() => _serial(() async {
    if (_account == null) return 0;
    final state = await _state();
    return (state['profileVersion'] == null ? 0 : 1) +
        (state['settingsVersion'] == null ? 0 : 1);
  });

  // Compatibility for the existing profile refresh action.
  Future<void> refreshCloud() async {
    _check();
    if (_account != null) SyncEvents.request();
  }

  Future<SyncReport> sync() async {
    if (_account == null) return const SyncReport();
    var changed = false;
    String? error;
    for (final field in ['profile', 'settings']) {
      try {
        final snapshot = await _serial(() => _state());
        final versionKey = '${field}Version';
        final version = snapshot[versionKey];
        final data = await _request(
          field,
          data: version == null ? null : _field(snapshot, field),
        );
        final updated = await _serial(() async {
          final state = await _state();
          // A newer local edit must never be overwritten by an older response.
          if (state[versionKey] != version) return false;
          final different = !SyncEvents.sameJson(state[field], data);
          if (different || version != null) {
            state[field] = data;
            state[versionKey] = null;
            await _write(_stateKey, state);
          }
          return different;
        });
        changed = changed || updated;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 400 || status == 422) {
          error = 'A profile or settings change was rejected. Edit and retry.';
          continue;
        }
        error = status == 401
            ? 'Sign in again to sync.'
            : 'Cloud unavailable. Changes stay on this device.';
        break;
      } on StateError {
        _check();
        error = 'Sign in again to sync.';
        break;
      }
    }
    return SyncReport(
      pending: await pendingCount(),
      changed: changed,
      error: error,
    );
  }
}
