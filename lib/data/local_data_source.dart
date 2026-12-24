/// Reads / writes the persisted app data and the small bookkeeping keys, on top
/// of a [KeyValueStore]. Keys and formats are the web app's.
library;

import 'dart:convert';

import '../core/constants/storage_keys.dart';
import '../core/storage/key_value_store.dart';
import 'models/app_state.dart';
import 'sanitizer.dart';

class LoadResult {
  const LoadResult(this.state, {this.corrupt = false, this.dropped = 0});
  final AppState state;

  /// The stored value could not be read (a copy was kept under `sitepay_v1_corrupt`).
  final bool corrupt;
  final int dropped;
}

class LocalDataSource {
  LocalDataSource(this.store);
  final KeyValueStore store;

  /// web `load()`: missing => empty; unreadable => empty + keep a copy of the
  /// raw text under the corrupt key; otherwise sanitised.
  LoadResult load() {
    String? raw;
    try {
      raw = store.getString(StorageKeys.data);
      if (raw == null || raw.isEmpty) return const LoadResult(AppState.empty);
      final o = jsonDecode(raw);
      if (!validState(o)) {
        _saveCorrupt(raw);
        return const LoadResult(AppState.empty, corrupt: true);
      }
      final r = sanitizeState(o);
      return LoadResult(r.state, dropped: r.dropped);
    } catch (_) {
      _saveCorrupt(raw);
      return const LoadResult(AppState.empty, corrupt: true);
    }
  }

  void _saveCorrupt(String? raw) {
    if (raw != null && raw.isNotEmpty) {
      store.setString(StorageKeys.corrupt, raw);
    }
  }

  /// Writes the whole state as one string (atomic). Returns false on failure.
  Future<bool> save(AppState s) => store.setString(StorageKeys.data, jsonEncode(s.toJson()));

  /// The stored raw text (data, else the corrupt copy) for the crash screen.
  String readRaw() => store.getString(StorageKeys.data) ?? store.getString(StorageKeys.corrupt) ?? '';

  // ---- small keys ----
  int getInt(String key) => int.tryParse((store.getString(key) ?? '0').trim()) ?? 0;
  String getStr(String key) => store.getString(key) ?? '';
  Future<bool> setStr(String key, String v) => store.setString(key, v);
  Future<void> remove(String key) => store.remove(key);
}
