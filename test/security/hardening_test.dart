import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/data/backup_codec.dart';

/// Security regression tests: a restore file is untrusted input; release configs must stay hardened.
void main() {
  group('backup restore: untrusted input never throws', () {
    final rnd = Random(42);
    String junk(int n) => String.fromCharCodes(List.generate(n, (_) => rnd.nextInt(0x2fff)));

    test('random text / truncated json / wrong types', () {
      final cases = <String>[
        '', ' ', 'null', 'true', '12', '"x"', '[]', '{}', '{"version":1}', '{"version":"1","sites":"no"}',
        '{"version":1,"sites":[null,1,"a",[],{"id":{}}]}', '{"version":1,"sites":[{"id":"s1","name":${jsonEncode(junk(500))}}]}',
        '{"version":1,"employees":[{"id":"e1","dailyWage":"1e999","name":"x"}]}',
        '{"version":1,"attendance":[{"id":"a","date":"2026-02-31","employeeId":"e1","otHours":-5}]}',
        '{"version":1,"expenses":[{"id":"x","amount":"NaN"},{"id":"y","amount":1e308}]}',
        '{"__proto__":{"polluted":true},"constructor":{"x":1},"version":1}',
        '{"version":1,"sites":[{"id":"<script>alert(1)</script>","name":"<img src=x onerror=alert(1)>"}]}',
        '{' * 5000, '[' * 5000, '{"a":' * 2000,
      ];
      for (final c in cases) {
        expect(() => decodeBackup(c), returnsNormally, reason: c.length > 80 ? c.substring(0, 80) : c);
      }
      for (var i = 0; i < 300; i++) {
        expect(() => decodeBackup(junk(rnd.nextInt(2000))), returnsNormally);
      }
    });

    test('oversized file is refused', () {
      final r = decodeBackup('{"version":1,"x":"${'a' * 20 * 1024 * 1024}"}');
      expect(r.isOk, isFalse);
    });

    test('huge arrays are capped, not loaded whole', () {
      final sites = List.generate(60000, (i) => {'id': 's$i', 'name': 'S$i'});
      final r = decodeBackup(jsonEncode({'version': 1, 'sites': sites}));
      if (r.isOk) expect(r.state!.sites.length, lessThan(60000));
    });
  });

  group('release configuration', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    test('android: no backup, no cleartext, minimal permissions, no debuggable', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(manifest, isNot(contains('android:debuggable="true"')));
      final perms = RegExp(r'uses-permission android:name="([^"]+)"').allMatches(manifest).map((m) => m.group(1)).toList();
      expect(perms, ['android.permission.INTERNET']);
    });
    test('android: R8 minify + shrink on for release', () {
      final g = File('android/app/build.gradle.kts').readAsStringSync();
      expect(g, contains('isMinifyEnabled = true'));
      expect(g, contains('isShrinkResources = true'));
    });
    test('android: only system CAs, no cleartext', () {
      final n = File('android/app/src/main/res/xml/network_security_config.xml').readAsStringSync();
      expect(n, contains('cleartextTrafficPermitted="false"'));
      expect(n, isNot(contains('src="user"')));
    });
    test('ios: no ATS exceptions, no file sharing', () {
      final p = File('ios/Runner/Info.plist').readAsStringSync();
      expect(p, isNot(contains('NSAllowsArbitraryLoads')));
      expect(p, isNot(contains('UIFileSharingEnabled')));
    });
    test('no secrets or http:// endpoints in sources', () {
      final bad = RegExp(r'(api[_-]?key|secret|passwd|password)\s*[:=]\s*["' "'" r'][^"' "'" r']{6,}|http://(?!localhost|127\.0\.0\.1)', caseSensitive: false);
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final s = f.readAsStringSync();
        expect(bad.hasMatch(s), isFalse, reason: f.path);
      }
    });
    test('web CSP has framing, object and base protections', () {
      final h = File('web/_headers').readAsStringSync();
      for (final d in ["frame-ancestors 'none'", "base-uri 'self'", "form-action 'self'", "default-src 'self'"]) {
        expect(h, contains(d));
      }
    });
  });
}
