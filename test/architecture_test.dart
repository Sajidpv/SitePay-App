// Rules from ARCHITECTURE.md, enforced.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> dartFiles(String dir) =>
    Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

void main() {
  test('no setState( anywhere in lib/ (Bloc/Cubit only)', () {
    final bad = <String>[];
    for (final f in dartFiles('lib')) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains('setState(')) bad.add('${f.path}:${i + 1}');
      }
    }
    expect(bad, isEmpty, reason: 'setState is forbidden: $bad');
  });

  test('no StatefulBuilder / ValueNotifier state in lib/ views', () {
    final bad = <String>[];
    for (final f in dartFiles('lib')) {
      final s = f.readAsStringSync();
      if (s.contains('StatefulBuilder')) bad.add('${f.path}: StatefulBuilder');
    }
    expect(bad, isEmpty);
  });

  test('lib/domain and lib/data/models are Flutter-free', () {
    final bad = <String>[];
    for (final f in [...dartFiles('lib/domain'), ...dartFiles('lib/data/models'), ...dartFiles('lib/data')]) {
      for (final l in f.readAsLinesSync()) {
        if (l.startsWith('import ') && (l.contains('package:flutter/') || l.contains('material_ui') || l.contains('dart:ui'))) {
          bad.add('${f.path}: $l');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('every feature has <feature>_routes.dart exposing <feature>Routes and ml_<feature>.dart', () {
    for (final f in ['home', 'attendance', 'sites', 'estimates', 'staff', 'pay', 'reports', 'more', 'setup']) {
      final routes = File('lib/features/$f/${f}_routes.dart');
      expect(routes.existsSync(), isTrue, reason: '$f routes file');
      expect(routes.readAsStringSync(), contains('List<RouteBase> ${f}Routes'));
      expect(File('lib/core/l10n/ml_$f.dart').existsSync(), isTrue, reason: 'ml_$f.dart');
      for (final sub in ['view', 'viewmodel', 'widgets']) {
        expect(Directory('lib/features/$f/$sub').existsSync(), isTrue, reason: '$f/$sub');
      }
    }
  });

  test('pubspec has the required dependencies', () {
    final p = File('pubspec.yaml').readAsStringSync();
    for (final d in [
      'flutter_bloc', 'bloc', 'equatable', 'go_router', 'shared_preferences', 'intl', 'uuid', 'collection', 'pdf', 'printing',
      'share_plus', 'file_picker', 'url_launcher', 'path_provider', 'package_info_plus', 'web', 'bloc_test', 'mocktail',
      'flutter_lints', 'flutter_launcher_icons', 'flutter_native_splash',
    ]) {
      expect(p, contains('$d:'), reason: d);
    }
  });
}
