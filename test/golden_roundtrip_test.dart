// Backup interchange: a backup written by the web app restores in Dart and the
// Dart export is BYTE-IDENTICAL to the web export (so Dart -> web works too).
// The live "load the Dart export back into the web app" half runs in
// tool/golden/roundtrip.py (needs Chrome); results are in ARCHITECTURE.md.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/backup_codec.dart';
import 'package:sitepay/data/sanitizer.dart';

import 'support/golden_support.dart';

// Duplicate ids get a random uuid suffix (web and Dart each draw their own).
final RegExp _rnd = RegExp(r'(?<=-)[0-9a-f]{8}(-[0-9a-f]{1,4}){0,3}(-[0-9a-f]{1,12})?');
String _norm(String s) => s.replaceAll(_rnd, '<rnd>');

void main() {
  setUpAll(freezeWorld);
  final names = Directory('test/golden/roundtrip')
      .listSync()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.web.json'))
      .map((n) => n.replaceAll('.web.json', ''))
      .toList()
    ..sort();

  test('round-trip fixtures exist (ST + stress sets)', () => expect(names.length, greaterThanOrEqualTo(3)));

  for (final n in names) {
    test('web backup -> Dart restore -> Dart export is identical: $n', () {
      final web = File('test/golden/roundtrip/$n.web.json').readAsStringSync();
      final plan = decodeBackup(web);
      expect(plan.isOk, isTrue);
      eq(plan.dropped, 0, '$n dropped');
      eq(encodeBackup(plan.state!), web, '$n bytes');
      // and again from the Dart export (stable)
      eq(encodeBackup(decodeBackup(encodeBackup(plan.state!)).state!), web, '$n second pass');
    });

    test('raw dataset (even dirty) sanitised by Dart == web export: $n', () {
      final input = jsonDecode(File('test/golden/roundtrip/$n.input.json').readAsStringSync());
      final web = File('test/golden/roundtrip/$n.web.json').readAsStringSync();
      final dart = encodeBackup(sanitizeState(input).state);
      eq(_norm(dart), _norm(web), '$n sanitize+export bytes');
    });
  }
}
