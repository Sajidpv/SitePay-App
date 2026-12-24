import 'package:web/web.dart' as web;

import 'key_value_store.dart';

Future<KeyValueStore> openPlatformStore() async => _LocalStorageStore();

/// Raw browser localStorage (same keys and string values as the web app).
class _LocalStorageStore implements KeyValueStore {
  @override
  String? getString(String key) {
    try {
      return web.window.localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> setString(String key, String value) async {
    try {
      web.window.localStorage.setItem(key, value);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> remove(String key) async {
    try {
      web.window.localStorage.removeItem(key);
    } catch (_) {/* ignore */}
  }
}
