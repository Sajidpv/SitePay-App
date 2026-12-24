import 'dart:convert';
import 'dart:io';

import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/models/app_state.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/inputs.dart';
import 'package:sitepay/domain/wages.dart';

AppState stState() => AppState.fromJson(jsonDecode(File('test/fixtures/st_state.json').readAsStringSync()) as Map<String, dynamic>);

/// A repository holding exactly [s] (default: the ST seed).
Future<SitePayRepository> repoOf([AppState? s]) async {
  final store = MemoryKeyValueStore();
  await store.setString('sitepay_v1', jsonEncode((s ?? stState()).toJson()));
  return SitePayRepository.open(store, debounce: Duration.zero);
}

/// `EmployeeInput` with the usual defaults.
class EmployeeInputForTest {
  const EmployeeInputForTest();
  EmployeeInput make(String name, String wage) => EmployeeInput(name: name, wage: wage);
}

/// The Pay screen's "all unpaid days" group of one employee.
PayGroup allUnpaidGroupOf(SitePayRepository repo, String empId) => allUnpaidGroup(repo.state, repo.state.employeeById(empId)!);

/// ST + a lived-in history for UI tests:
/// * Raju (e1): Food ₹50/day (ticked on 14 Dec), Mason, partly paid (₹1,000 of ₹1,650 → balance ₹650), then made inactive (left note)
/// * Biju (e2): 3 days + 40 older days (more than one page), 2 absent days, nothing paid
Future<SitePayRepository> richRepo() async {
  final repo = await repoOf();
  final e1 = repo.state.employeeById('e1')!;
  repo.editEmployee(
    'e1',
    EmployeeInput(
      name: e1.name,
      wage: '800',
      role: 'Mason',
      phone: '98470 12345',
      allowances: const [AllowanceInput(id: 'al1', label: 'Food', amount: '50')],
    ),
  );
  repo.toggleAllowance('2026-12-14_e1', 'al1');
  repo.markPaid(allUnpaidGroupOf(repo, 'e1'), 1000);
  repo.setEmployeeActive('e1', false);
  repo.editEmployee(
    'e1',
    const EmployeeInput(name: 'Raju', wage: '800', role: 'Mason', phone: '98470 12345', active: false, leftOn: '2026-12-19', leftNote: 'Went home', allowances: [AllowanceInput(id: 'al1', label: 'Food', amount: '50')]),
  );
  repo.markLeave(empId: 'e2', date: '2026-12-18');
  repo.markLeave(empId: 'e2', date: '2026-12-19');
  for (var i = 1; i <= 40; i++) {
    repo.toggleAttendance(empId: 'e2', date: '2026-11-${i <= 30 ? i.toString().padLeft(2, '0') : '30'}', siteId: 's1');
    if (i > 30) repo.toggleAttendance(empId: 'e2', date: '2026-10-${(i - 30).toString().padLeft(2, '0')}', siteId: 's2');
  }
  return repo;
}

/// JSON text of [richRepo] for `pumpApp(raw: …)`.
Future<String> richRaw() async => jsonEncode((await richRepo()).state.toJson());
