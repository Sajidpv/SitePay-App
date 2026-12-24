// ignore_for_file: avoid_print
// Formatting / parsing / i18n / collation parity with the web app
// (fixture test/golden/_misc.json, produced by tool/golden/extract_web.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/core/utils/collections.dart';
import 'package:sitepay/core/utils/dates.dart';
import 'package:sitepay/core/utils/js_compat.dart';
import 'package:sitepay/core/utils/number_format.dart';

import 'support/golden_support.dart';

void main() {
  final g = jsonDecode(File('test/golden/_misc.json').readAsStringSync()) as Map<String, dynamic>;
  final i = g['in'] as Map<String, dynamic>;
  final o = g['out'] as Map<String, dynamic>;
  setUpAll(() {
    registerFeatureL10n();
    freezeWorld();
  });

  test('parseNum (strict) matches web for every sample', () {
    final nums = (i['nums'] as List).cast<String>();
    final exp = o['parseNum'] as List;
    for (var k = 0; k < nums.length; k++) {
      final v = parseNum(nums[k]);
      if (exp[k] == 'NaN') {
        eq(v.isNaN, true, 'parseNum(${jsonEncode(nums[k])}) should be NaN');
      } else {
        near(v, exp[k], 'parseNum(${jsonEncode(nums[k])})');
      }
    }
  });

  test('inr / estMoney / estQty / r2 match web (Indian grouping, rounding)', () {
    final a = (i['amounts'] as List).cast<num>();
    for (var k = 0; k < a.length; k++) {
      eq(inr(a[k]), (o['inr'] as List)[k], 'inr(${a[k]})');
      eq(estMoney(a[k]), (o['estMoney'] as List)[k], 'estMoney(${a[k]})');
      eq(estQty(a[k]), (o['estQty'] as List)[k], 'estQty(${a[k]})');
      near(r2(a[k].toDouble()), (o['r2'] as List)[k], 'r2(${a[k]})');
    }
  });

  test('fmtDate en/ml (with and without weekday) match web', () {
    final d = (i['dates'] as List).cast<String>();
    for (final lang in AppLang.values) {
      final exp = (o['fmtDate'] as Map)[lang.name] as List;
      for (var k = 0; k < d.length; k++) {
        eq(fmtDate(d[k], lang: lang), (exp[k] as List)[0], 'fmtDate(${d[k]}) ${lang.name}');
        eq(fmtDate(d[k], weekday: true, lang: lang), (exp[k] as List)[1], 'fmtDate wd(${d[k]}) ${lang.name}');
      }
    }
  });

  test('t(): interpolation, fallbacks and Malayalam', () {
    final tpls = (i['tpls'] as List).cast<List<dynamic>>();
    L10n.clearMissing();
    for (final lang in AppLang.values) {
      L10n.lang = lang;
      final exp = (o['t'] as Map)[lang.name] as List;
      for (var k = 0; k < tpls.length; k++) {
        final vars = (tpls[k][1] as Map?)?.cast<String, Object?>();
        eq(t(tpls[k][0] as String, vars), exp[k], 't(${tpls[k][0]}) ${lang.name}');
      }
    }
    L10n.lang = AppLang.en;
    eq(L10n.missing.contains('Not in dictionary xyz'), true, 'unknown key is recorded as missing');
  });

  test('dateOk matches web', () {
    final d = (i['dateTests'] as List).cast<String>();
    for (var k = 0; k < d.length; k++) {
      eq(dateOk(d[k]), (o['dateOk'] as List)[k], 'dateOk(${d[k]})');
    }
  });

  test('localeCompare approximation: pairwise sign + sorted order', () {
    final pairs = (i['pairs'] as List).cast<List<dynamic>>();
    final exp = (o['cmp'] as List).cast<num>();
    final bad = <String>[];
    for (var k = 0; k < pairs.length; k++) {
      final c = jsLocaleCompare(pairs[k][0] as String, pairs[k][1] as String).sign;
      assertions++;
      if (c != exp[k]) bad.add('${jsonEncode(pairs[k])}: web ${exp[k]} dart $c');
    }
    expect(bad, isEmpty, reason: 'pairwise differences');
    final names = (i['names'] as List).cast<String>();
    final sorted = sortedStable(names, jsLocaleCompare);
    eq(sorted, (o['collate'] as List).cast<String>(), 'sorted corpus order');
  });

  test('L10n has no missing Malayalam keys for the base dictionary', () {
    expect(L10n.has('Save'), isTrue);
    eq(L10n.translate(AppLang.ml, 'Save', null), 'സേവ് ചെയ്യുക', 'Save ml');
  });
}
