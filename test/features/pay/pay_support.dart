import 'dart:convert';
import 'dart:io';

import 'package:sitepay/core/constants/storage_keys.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/wages.dart';

import '../../support/golden_support.dart';

/// Repository on an in-memory store holding [state] (or the ST fixture / empty).
Future<SitePayRepository> repoFor({AppState? state, bool st = false}) async {
  final s = MemoryKeyValueStore();
  if (state != null) {
    await s.setString(StorageKeys.data, jsonEncode(state.toJson()));
  } else if (st) {
    await s.setString(StorageKeys.data, File('test/fixtures/st_state.json').readAsStringSync());
  }
  return SitePayRepository.open(s, debounce: Duration.zero);
}

/// A repository with one employee ([name]) and one unpaid day paid [wage].
Future<(SitePayRepository, String)> oneDay(double wage, {String name = 'Raju', String date = '2026-12-19'}) async {
  freezeWorld();
  final repo = await repoFor();
  final e = repo.addEmployee(EmployeeInput(name: name, wage: '$wage')).value!;
  repo.toggleAttendance(empId: e.id, date: date);
  return (repo, e.id);
}

PayGroup groupOf(SitePayRepository repo, String empId) => allUnpaidGroup(repo.state, repo.state.employeeById(empId)!);
