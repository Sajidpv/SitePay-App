/// i18n, web scheme: **English text is the key**.
///
/// ```dart
/// t('Mark absent?');                                  // global (static language)
/// t('{name} will be marked absent', {'name': x});     // {var} interpolation
/// context.t('Save');                                  // rebuilds on language change
/// ```
/// Malayalam strings live in [mlBase] (generated from the web dictionary) plus
/// per-feature maps added with [L10n.register] (`lib/core/l10n/ml_<feature>.dart`).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../utils/dates.dart';
import '../utils/js_compat.dart';
import 'locale_cubit.dart';
import 'ml_base.dart';

enum AppLang { en, ml }

class L10n {
  L10n._();

  /// Current language (kept in sync by [LocaleCubit]).
  static AppLang lang = AppLang.en;

  static final Map<String, String> _extra = <String, String>{};
  static final Set<String> _missing = <String>{};

  /// Merge a feature dictionary (English -> Malayalam). Later registrations
  /// override earlier ones for the same key.
  static void register(Map<String, String> map) => _extra.addAll(map);

  /// Keys that were looked up in Malayalam mode but have no (non-empty)
  /// translation. Tests assert this stays empty (web: `window.__missingML`).
  static List<String> get missing => List.unmodifiable(_missing);
  static void clearMissing() => _missing.clear();

  /// Does a Malayalam translation exist for [en]?
  static bool has(String en) => (_extra[en] ?? mlBase[en] ?? '').isNotEmpty;

  /// Translate without touching the global language (used by tests / PDFs).
  static String translate(AppLang l, String en, [Map<String, Object?>? vars]) {
    var s = en;
    if (l == AppLang.ml) {
      final v = _extra[en] ?? mlBase[en];
      if (v != null && v.isNotEmpty) {
        s = v;
      } else {
        _missing.add(en);
      }
    }
    if (vars != null) {
      s = s.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
        final v = vars[m[1]];
        return v != null ? jsString(v) : m[0]!;
      });
    }
    return s;
  }
}

/// Global translate with `{var}` interpolation (web `t()`).
String t(String en, [Map<String, Object?>? vars]) => L10n.translate(L10n.lang, en, vars);

extension TranslateContext on BuildContext {
  /// Translate and subscribe to language changes (rebuilds the widget).
  ///
  /// Safe in callbacks too (`onTap`, listeners, async handlers): outside of a
  /// build it cannot subscribe, so it just reads the current language.
  String t(String en, [Map<String, Object?>? vars]) {
    final AppLang l;
    final self = this;
    if (self is Element && !self.debugDoingBuild && self.owner?.debugBuilding != true && !_inLayoutBuilder(self)) {
      l = read<LocaleCubit>().state;
    } else {
      l = select<LocaleCubit, AppLang>((c) => c.state);
    }
    return L10n.translate(l, en, vars);
  }

  static bool _inLayoutBuilder(Element e) => e.widget is LayoutBuilder;
}

const List<String> _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const List<String> _monthsMl = ['ജനു', 'ഫെബ്', 'മാർ', 'ഏപ്രി', 'മേയ്', 'ജൂൺ', 'ജൂലൈ', 'ഓഗ', 'സെപ്റ്റം', 'ഒക്ടോ', 'നവം', 'ഡിസം'];
const List<String> _weekdaysEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const List<String> _weekdaysMl = ['ഞായർ', 'തിങ്കൾ', 'ചൊവ്വ', 'ബുധൻ', 'വ്യാഴം', 'വെള്ളി', 'ശനി'];

/// Short month names for the language (`Jan`/`ജനു` ...).
List<String> monthNames([AppLang? l]) => (l ?? L10n.lang) == AppLang.ml ? _monthsMl : _monthsEn;

/// The ONE date formatter (web `fmtDate`): `25 Feb 2026` / `Wed, 25 Feb 2026`
/// (ml: `25 ഫെബ് 2026` / `ബുധൻ, 25 ഫെബ് 2026`). Empty input -> ''.
/// Unparseable input is returned unchanged.
String fmtDate(String? s, {bool weekday = false, AppLang? lang}) {
  if (s == null || s.isEmpty) return '';
  final p = s.split('-');
  final nums = p.map((e) => int.tryParse(e.trim())).toList();
  if (p.length != 3 || nums.any((e) => e == null)) return s;
  final d = DateTime(nums[0]!, nums[1]!, nums[2]!);
  final l = lang ?? L10n.lang;
  final months = l == AppLang.ml ? _monthsMl : _monthsEn;
  final wd = l == AppLang.ml ? _weekdaysMl : _weekdaysEn;
  final base = '${d.day} ${months[d.month - 1]} ${d.year}';
  return weekday ? '${wd[jsWeekday(d)]}, $base' : base;
}
