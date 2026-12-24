import 'dart:convert';
import 'dart:io';

import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';

import '../support/fakes.dart';
import '../support/golden_support.dart';

/// Repository on the ST fixture (the same data the web seed has).
Future<SitePayRepository> stRepo({Map<String, String> extra = const {}}) async {
  freezeWorld();
  final store = MemoryKeyValueStore();
  await store.setString('sitepay_v1', File('test/fixtures/st_state.json').readAsStringSync());
  await store.setString('sitepay_setup_done', '1');
  for (final e in extra.entries) {
    await store.setString(e.key, e.value);
  }
  return SitePayRepository.open(store, debounce: Duration.zero);
}

/// Repository on a golden dataset's sanitised state (`test/golden/<name>.json`).
Future<SitePayRepository> goldenRepo(String name) async {
  freezeWorld();
  final g = loadGolden(name);
  final san = (g['web'] as Map<String, dynamic>)['san'];
  final store = MemoryKeyValueStore();
  await store.setString('sitepay_v1', jsonEncode(san));
  await store.setString('sitepay_setup_done', '1');
  return SitePayRepository.open(store, debounce: Duration.zero);
}

/// Empty repository.
Future<SitePayRepository> emptyRepo() async {
  freezeWorld();
  final store = MemoryKeyValueStore();
  await store.setString('sitepay_setup_done', '1');
  return SitePayRepository.open(store, debounce: Duration.zero);
}

FakeClipboard newClipboard() => FakeClipboard();
FakeShare newShare() => FakeShare();
