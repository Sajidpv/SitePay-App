// i18n rules: English text is the key; every literal passed to t() / context.t()
// in lib/ must have a Malayalam translation (ml_base.dart or a ml_<feature>.dart).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/l10n/l10n_registry.dart';
import 'package:sitepay/core/l10n/ml_base.dart';

import 'support/golden_support.dart';

void main() {
  setUp(() {
    registerFeatureL10n();
    freezeWorld();
  });

  test('t(): English passthrough, {var} interpolation, same var twice, missing var kept', () {
    expect(t('Save'), 'Save');
    expect(t('{n} days', {'n': 3}), '3 days');
    expect(t('{x} and {x}', {'x': 'y'}), 'y and y');
    expect(t('{a} {b}', {'a': 1}), '1 {b}');
  });

  test('Malayalam: translated text, interpolation inside the translation, unknown keys fall back to English', () {
    L10n.lang = AppLang.ml;
    expect(t('Save'), 'സേവ് ചെയ്യുക');
    expect(t('{n} days', {'n': 3}), '3 ദിവസം');
    expect(t('No such text anywhere'), 'No such text anywhere');
    L10n.lang = AppLang.en;
  });

  test('L10n.missing records untranslated keys used in ml (for tests / dev)', () {
    L10n.clearMissing();
    L10n.lang = AppLang.ml;
    t('Definitely untranslated 123');
    expect(L10n.missing, contains('Definitely untranslated 123'));
    L10n.lang = AppLang.en;
    L10n.clearMissing();
  });

  test('register() adds a feature dictionary', () {
    L10n.register(const {'Test only key': 'പരീക്ഷണം'});
    L10n.lang = AppLang.ml;
    expect(t('Test only key'), 'പരീക്ഷണം');
    L10n.lang = AppLang.en;
  });

  test('base dictionary has 1000+ entries generated from the web i18n-ml.js', () {
    expect(mlBase.length, greaterThan(1000));
  });

  test('every t(\'literal\') in lib/ has a Malayalam translation', () {
    final re = RegExp(r"""(?<![A-Za-z0-9_])t\(\s*'((?:[^'\\]|\\.)*)'""");
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      if (f.path.contains('/l10n/ml_')) continue;
      final code = f.readAsLinesSync().where((l) => !l.trimLeft().startsWith('//')).join('\n');
      for (final m in re.allMatches(code)) {
        final key = m.group(1)!.replaceAll(r"\'", "'").replaceAll(r'\n', '\n');
        if (key.contains(r'$')) continue; // dynamic
        if (!L10n.has(key)) missing.add('${f.path}: $key');
      }
    }
    expect(missing, isEmpty, reason: 'add these to lib/core/l10n/ml_<feature>.dart:\n${missing.join('\n')}');
  });
}
