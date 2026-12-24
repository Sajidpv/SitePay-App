import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/storage_keys.dart';
import '../storage/key_value_store.dart';

/// Theme mode: `system` (default) | `light` | `dark`, persisted under
/// `sitepay_theme` (key removed for `system`, like the web app).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._store) : super(_initial(_store));
  final KeyValueStore _store;

  static ThemeMode _initial(KeyValueStore s) {
    final v = s.getString(StorageKeys.theme);
    if (v == 'light') return ThemeMode.light;
    if (v == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  Future<void> setMode(ThemeMode m) async {
    if (m == ThemeMode.system) {
      await _store.remove(StorageKeys.theme);
    } else {
      await _store.setString(StorageKeys.theme, m == ThemeMode.dark ? 'dark' : 'light');
    }
    emit(m);
  }
}
