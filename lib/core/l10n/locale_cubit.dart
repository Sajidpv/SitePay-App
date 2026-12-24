import 'package:flutter_bloc/flutter_bloc.dart';

import '../constants/storage_keys.dart';
import '../storage/key_value_store.dart';
import 'l10n.dart';

/// Holds the UI language (`en` | `ml`), persisted under `sitepay_lang`.
/// Initial value: stored value, else Malayalam when the device language starts
/// with `ml` (web: `navigator.language`).
class LocaleCubit extends Cubit<AppLang> {
  LocaleCubit(this._store, {String deviceLanguage = 'en'}) : super(_initial(_store, deviceLanguage)) {
    L10n.lang = state;
  }

  final KeyValueStore _store;

  static AppLang _initial(KeyValueStore s, String device) {
    final v = s.getString(StorageKeys.lang);
    if (v == 'en') return AppLang.en;
    if (v == 'ml') return AppLang.ml;
    return device.toLowerCase().startsWith('ml') ? AppLang.ml : AppLang.en;
  }

  Future<void> setLang(AppLang l) async {
    L10n.lang = l;
    await _store.setString(StorageKeys.lang, l.name);
    emit(l);
  }
}
