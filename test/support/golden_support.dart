import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/utils/dates.dart';
import 'package:sitepay/core/utils/ids.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/domain/filters.dart';

/// Frozen clock used when the web fixtures were produced (2026-12-20 10:30 IST).
final DateTime goldenNow = DateTime(2026, 12, 20, 10, 30);
const String goldenToday = '2026-12-20';

int assertions = 0;

/// Datasets that have fixtures; extract_web.py writes one `<name>.json` each.
List<String> goldenNames() {
  final d = Directory('test/golden');
  return d
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.json') && !n.startsWith('_'))
      .map((n) => n.substring(0, n.length - 5))
      .toList()
    ..sort();
}

Map<String, dynamic> loadGolden(String name) =>
    jsonDecode(File('test/golden/$name.json').readAsStringSync()) as Map<String, dynamic>;

void freezeWorld() {
  AppClock.now = () => goldenNow;
  L10n.lang = AppLang.en;
}

AppState goldenState(Map<String, dynamic> g) =>
    AppState.fromJson((g['web'] as Map<String, dynamic>)['san'] as Map<String, dynamic>);

Filters filtersFrom(Map<String, dynamic> m, {String base = 'rpt'}) {
  List<String> l(String k) => ((m[k] as List?) ?? const []).cast<String>();
  final d = Filters.forKey(base);
  return d.copyWith(
    period: m['period'] as String?,
    from: m['from'] as String?,
    to: m['to'] as String?,
    siteIds: m.containsKey('siteIds') ? l('siteIds') : null,
    empIds: m.containsKey('empIds') ? l('empIds') : null,
    catIds: m.containsKey('catIds') ? l('catIds') : null,
    payBy: m['payBy'] as String?,
    supKeys: m.containsKey('supKeys') ? l('supKeys') : null,
    status: m['status'] as String?,
    q: m['q'] as String?,
    type: m['type'] as String?,
    show: m['show'] as String?,
    sort: m['sort'] as String?,
    due: m['due'] as bool?,
    hasUnpaid: m['hasUnpaid'] as bool?,
    range: m['range'] as String?,
  );
}

/// Exact (2-decimal) equality of two numbers, reporting [what] on mismatch.
void near(Object? actual, Object? expected, String what) {
  assertions++;
  if (expected == null || actual == null) {
    expect(actual, expected, reason: what);
    return;
  }
  final a = (actual as num).toDouble();
  final e = (expected as num).toDouble();
  if ((a - e).abs() >= 0.005 && (a - e).abs() > 1e-9 * e.abs()) {
    fail('$what: expected $e got $a');
  }
}

void eq(Object? actual, Object? expected, String what) {
  assertions++;
  expect(actual, expected, reason: what);
}

/// Deep compare of decoded JSON values, numbers by [near]-style tolerance.
void deepSame(Object? actual, Object? expected, String path) {
  if (expected is Map) {
    assertions++;
    expect(actual, isA<Map<dynamic, dynamic>>(), reason: path);
    final a = actual! as Map<dynamic, dynamic>;
    expect(a.keys.toSet(), expected.keys.toSet(), reason: '$path keys');
    for (final k in expected.keys) {
      deepSame(a[k], expected[k], '$path.$k');
    }
  } else if (expected is List) {
    assertions++;
    expect(actual, isA<List<dynamic>>(), reason: path);
    final a = actual! as List<dynamic>;
    expect(a.length, expected.length, reason: '$path length');
    for (var i = 0; i < expected.length; i++) {
      deepSame(a[i], expected[i], '$path[$i]');
    }
  } else if (expected is num && actual is num) {
    near(actual, expected, path);
  } else {
    eq(actual, expected, path);
  }
}

void useFixedIds() {
  var n = 0;
  Ids.next = () => 'id${n++}';
}
