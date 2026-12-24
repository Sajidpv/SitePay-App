import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

Future<KeyValueStore> openPlatformStore() async =>
    _PrefsStore(await SharedPreferences.getInstance());

class _PrefsStore implements KeyValueStore {
  _PrefsStore(this._p);
  final SharedPreferences _p;

  @override
  String? getString(String key) {
    try {
      return _p.getString(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> setString(String key, String value) async {
    try {
      return await _p.setString(key, value);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> remove(String key) async {
    try {
      await _p.remove(key);
    } catch (_) {/* ignore */}
  }
}
