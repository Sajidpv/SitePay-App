// Sanitizer parity: malformed inputs must be cleaned exactly like the web
// `sanitizeState` (fixture test/golden/_corpus.json).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/sanitizer.dart';

import 'support/golden_support.dart';

final RegExp _uuid = RegExp(r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}');

/// Random ids (uuid v4) differ per run; replace them by a stable token.
Object? _norm(Object? v) {
  if (v is String) return v.replaceAll(_uuid, '<uuid>');
  if (v is List) return v.map(_norm).toList();
  if (v is Map) return {for (final e in v.entries) e.key: _norm(e.value)};
  return v;
}

/// DOCUMENTED DIVERGENCE: the web `siteStatus` lets Object.prototype names
/// (`constructor`, `toString`, ...) through as a status by accident; Dart maps
/// every unknown status to `active`. Everything else must be identical.
Object? _protoStatusFix(Object? state) {
  const protoNames = {'constructor', 'toString', 'valueOf', 'hasOwnProperty', '__proto__', 'isPrototypeOf', 'toLocaleString', 'propertyIsEnumerable'};
  if (state is Map && state['sites'] is List) {
    for (final s in state['sites'] as List) {
      if (s is Map && protoNames.contains(s['status'])) s['status'] = 'active';
    }
  }
  return state;
}

void main() {
  setUpAll(freezeWorld);
  final cases = (jsonDecode(File('test/golden/_corpus.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  test('corpus has the expected breadth', () {
    expect(cases.length, greaterThanOrEqualTo(15));
  });

  for (final c in cases) {
    test('sanitize ${c['name']}', () {
      final web = c['web'] as Map<String, dynamic>;
      if (c['gen'] == 'over_cap') {
        // 20,100 expenses: only the first 20,000 are kept (web MAX_ROWS), the rest are counted as dropped.
        final base = jsonDecode(File('test/fixtures/st_state.json').readAsStringSync()) as Map<String, dynamic>;
        base['expenses'] = [
          for (var i = 0; i < 20100; i++) {'id': 'x$i', 'siteId': 's1', 'category': 'material', 'amount': 1, 'date': '2026-12-01'},
        ];
        final r = sanitizeState(base);
        final sm = web['summary'] as Map<String, dynamic>;
        eq(r.state.expenses.length, sm['expensesLen'], 'over_cap length');
        eq(r.state.expenses.first.id, sm['first'], 'over_cap first');
        eq(r.state.expenses.last.id, sm['last'], 'over_cap last');
        near(r.state.expenses.fold<double>(0, (s, e) => s + e.amount), sm['sum'], 'over_cap sum');
        eq(r.state.sites.length, sm['sites'], 'over_cap sites');
        eq(r.dropped, web['dropped'], 'over_cap dropped');
        return;
      }
      Object? parsed;
      var parseError = false;
      try {
        parsed = jsonDecode(c['raw'] as String);
      } on FormatException {
        parseError = true;
      }
      if (web['parseError'] == true) {
        eq(parseError, true, 'parse error expected');
        return;
      }
      eq(parseError, false, 'must parse');
      if (web['invalid'] == true) {
        eq(validState(parsed), false, 'validState false');
        return;
      }
      eq(validState(parsed), true, 'validState true');
      final r = sanitizeState(parsed);
      deepSame(_norm(r.state.toJson()), _norm(_protoStatusFix(web['state'])), '${c['name']}.state');
      eq(r.dropped, web['dropped'], '${c['name']} dropped count');
    });
  }

  test('sanitizing is idempotent for every valid corpus case', () {
    for (final c in cases) {
      final web = c['web'] as Map<String, dynamic>;
      if (web['state'] == null || c['gen'] != null) continue;
      final once = sanitizeState(web['state']).state.toJson();
      final twice = sanitizeState(jsonDecode(jsonEncode(once))).state.toJson();
      deepSame(_norm(twice), _norm(once), '${c['name']} idempotent');
    }
  });
}
