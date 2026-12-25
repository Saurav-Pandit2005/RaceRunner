import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';
import '../models/run_session.dart';
import 'auth_service.dart';
import 'sync_events.dart';

class StorageService {
  static AuthUser? _active;
  static int _generation = 0;
  static Future<void> _tail = Future<void>.value();

  static void selectAccount(AuthUser? user) {
    _active = user;
    _generation++;
  }

  static String newSessionId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  final _account = _active;
  final _epoch = _generation;
  final _prefs = SharedPreferencesAsync();
  final _dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment('API_BASE_URL'),
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  String get _key => _account == null
      ? 'racerunner_sessions'
      : 'racerunner_sessions_${_account.id}';
  String get _stateKey => '${_key}_offline_v2';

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

  Map<String, dynamic> _runJson(RunSession run) => {
    ...run.toJson(),
    'date': run.date.toUtc().toIso8601String(),
  };

  RunSession _decodeRun(Object? data) {
    final run = RunSession.fromJson(Map<String, dynamic>.from(data as Map));
    return RunSession(
      id: run.id,
      date: run.date.toLocal(),
      distance: run.distance,
      targetDistance: run.targetDistance,
      duration: run.duration,
    );
  }

  List<RunSession> _decodeRuns(Object? data) =>
      (data as List).map(_decodeRun).toList();

  Future<List<RunSession>> _legacy(String key) async {
    final raw = await _prefs.getString(key);
    return raw == null || raw.isEmpty ? [] : _decodeRuns(jsonDecode(raw));
  }

  Future<_RunState> _read() async {
    final raw = await _prefs.getString(_stateKey);
    if (raw != null) {
      final state = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return _RunState({
        for (final r in _decodeRuns(state['runs'])) r.id: r,
      }, Map<String, dynamic>.from(state['operations'] as Map));
    }
    // Migration: retain guest and each account's old cache independently.
    final cached = await _legacy(_key);
    final pending = _account == null
        ? <RunSession>[]
        : await _legacy('${_key}_pending');
    final state = _RunState(
      {
        for (final r in [...cached, ...pending]) r.id: r,
      },
      {
        for (final r in pending)
          r.id: {'kind': 'save', 'version': newSessionId(), 'run': _runJson(r)},
      },
    );
    await _write(state);
    return state;
  }

  Future<void> _write(_RunState state) async {
    _check();
    // Cache and outbox are persisted together to avoid partial queue updates.
    await _prefs.setString(
      _stateKey,
      jsonEncode({
        'runs': state.runs.values.map(_runJson).toList(),
        'operations': state.operations,
      }),
    );
  }

  List<RunSession> _sorted(_RunState state) =>
      state.runs.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  Map<String, dynamic> _visible(_RunState state) => {
    for (final r in state.runs.values) r.id: _runJson(r),
  };

  Future<List<RunSession>> getRuns() =>
      _serial(() async => _sorted(await _read()));

  Future<int> pendingCount() =>
      _serial(() async => (await _read()).operations.length);

  // False means durably queued locally. The foreground sync coordinator uploads.
  Future<bool> saveRun(RunSession session) => _serial(() async {
    final state = await _read();
    state.runs[session.id] = session;
    if (_account != null) {
      state.operations[session.id] = {
        'kind': 'save',
        'version': newSessionId(),
        'run': _runJson(session),
      };
    }
    await _write(state);
    if (_account != null && _epoch == _generation) SyncEvents.request();
    return _account == null;
  });

  void _delete(_RunState state, String id) {
    state.runs.remove(id);
    if (_account != null) {
      // Even a pending upload might have committed just before a timeout.
      state.operations[id] = {'kind': 'delete', 'version': newSessionId()};
    }
  }

  Future<void> deleteRun(String id) => _serial(() async {
    final state = await _read();
    _delete(state, id);
    await _write(state);
    if (_account != null && _epoch == _generation) SyncEvents.request();
  });

  Future<void> clearHistory() => _serial(() async {
    final state = await _read();
    // Clear the known snapshot, not unseen/new runs on another device.
    for (final id in state.runs.keys.toList()) {
      _delete(state, id);
    }
    await _write(state);
    if (_account != null && _epoch == _generation) SyncEvents.request();
  });

  Future<dynamic> _request(String method, String path, {Object? data}) async {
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
    final response = await _dio.request(
      path,
      data: data,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    _check();
    return response.data;
  }

  // Only MainScreen calls this, one attempt at a time. HTTP never holds the
  // local-write lock, so finishing a run is not blocked by network timeouts.
  Future<SyncReport> sync() async {
    if (_account == null) return const SyncReport();
    var changed = false;
    String? error;
    final snapshot = await _serial(() => _read());
    try {
      for (final entry in snapshot.operations.entries) {
        final id = entry.key;
        final op = Map<String, dynamic>.from(entry.value as Map);
        final stillCurrent = await _serial(() async {
          final current = (await _read()).operations[id];
          return current is Map && current['version'] == op['version'];
        });
        if (!stillCurrent) continue;
        try {
          if (op['kind'] == 'save') {
            await _request('POST', '/runs', data: op['run']);
          } else if (op['kind'] == 'delete') {
            await _request('DELETE', '/runs/${Uri.encodeComponent(id)}');
          } else {
            throw StateError('Invalid pending operation');
          }
          await _serial(() async {
            final state = await _read();
            final current = state.operations[id];
            if (current is Map && current['version'] == op['version']) {
              state.operations.remove(id);
              await _write(state);
            }
          });
        } on DioException catch (e) {
          // A rejected run should not block unrelated queued entries.
          if (e.response?.statusCode == 400 || e.response?.statusCode == 422) {
            error = 'A queued run was rejected. Review or delete it.';
            continue;
          }
          rethrow;
        }
      }
      final data = await _request('GET', '/runs');
      final remote = _decodeRuns(data['runs']);
      changed = await _serial(() async {
        final state = await _read();
        final before = _visible(state);
        final merged = {for (final r in remote) r.id: r};
        // Pending local edits always overlay the server snapshot, including
        // edits made while this GET was in flight.
        for (final entry in state.operations.entries) {
          final op = entry.value as Map;
          if (op['kind'] == 'delete') {
            merged.remove(entry.key);
          } else {
            merged[entry.key] = _decodeRun(op['run']);
          }
        }
        state.runs
          ..clear()
          ..addAll(merged);
        if (!SyncEvents.sameJson(before, _visible(state))) {
          await _write(state);
          return true;
        }
        return false;
      });
    } on DioException catch (e) {
      error = e.response?.statusCode == 401
          ? 'Sign in again to sync.'
          : 'Cloud unavailable. Changes stay on this device.';
    } on StateError {
      _check();
      error = 'Sign in again to sync.';
    }
    return SyncReport(
      pending: await pendingCount(),
      changed: changed,
      error: error,
    );
  }
}

class _RunState {
  final Map<String, RunSession> runs;
  final Map<String, dynamic> operations;
  _RunState(this.runs, this.operations);
}
