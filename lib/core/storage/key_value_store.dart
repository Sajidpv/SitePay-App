/// Synchronous-read key/value storage with the web app's raw-string semantics.
///
/// * Web: the browser `localStorage` itself (same keys/format as the old web
///   app, so a Flutter build served from the same origin reads the old data).
/// * Android/iOS: `shared_preferences` (values are plain strings).
///
/// Use [openKeyValueStore] once at startup; tests use [MemoryKeyValueStore].
library;

import 'key_value_store_stub.dart'
    if (dart.library.js_interop) 'key_value_store_web.dart'
    if (dart.library.io) 'key_value_store_io.dart' as impl;

abstract class KeyValueStore {
  /// Raw string value or null. Never throws.
  String? getString(String key);

  /// Returns false when the write failed (quota exceeded, storage blocked).
  Future<bool> setString(String key, String value);

  Future<void> remove(String key);
}

/// Opens the platform store (browser localStorage / shared_preferences).
Future<KeyValueStore> openKeyValueStore() => impl.openPlatformStore();

/// In-memory store for tests. [failWrites] simulates a full disk.
class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, String>? initial]) : data = {...?initial};

  final Map<String, String> data;
  bool failWrites = false;
  int writes = 0;

  @override
  String? getString(String key) => data[key];

  @override
  Future<bool> setString(String key, String value) async {
    if (failWrites) return false;
    writes++;
    data[key] = value;
    return true;
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }
}
