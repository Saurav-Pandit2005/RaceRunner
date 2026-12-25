import 'package:flutter/foundation.dart';

/// Local writes request a sync; only server-confirmed visual changes refresh tabs.
class SyncEvents {
  SyncEvents._();
  static final requested = ValueNotifier<int>(0);
  static void request() => requested.value++;

  static bool sameJson(Object? a, Object? b) => _equal(a, b);
  static bool _equal(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((key) => b.containsKey(key) && _equal(a[key], b[key]));
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_equal(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }
}

class SyncReport {
  final int pending;
  final bool changed;
  final String? error;
  const SyncReport({this.pending = 0, this.changed = false, this.error});
}
