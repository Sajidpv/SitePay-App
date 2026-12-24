import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/motion/motion.dart';

/// Runs once per test file:
///  * endless ambient animations (hero glow) are off so `pumpAndSettle` ends;
///  * the REAL bundled fonts are loaded (the default test font "Ahem" has huge
///    square glyphs and would report overflows that do not exist on a phone).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Motion.ambientEnabled = false;
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(rootBundle.load('assets/fonts/$f'));
    }
    await l.load();
  }

  await load('Manrope', ['Manrope-400.ttf', 'Manrope-500.ttf', 'Manrope-600.ttf', 'Manrope-700.ttf', 'Manrope-800.ttf']);
  await load('NotoSansMalayalam', ['NotoSansMalayalam-400.ttf', 'NotoSansMalayalam-500.ttf', 'NotoSansMalayalam-600.ttf', 'NotoSansMalayalam-700.ttf']);
  await testMain();
}
