/// Shared attendance rules used by the Attendance tab Bloc, the daily-prompt
/// Bloc and the add-attendance sheet (web `requestToggle`, `markLeave`,
/// `clearLeave`). Pure Dart: no Flutter.
library;

import 'package:equatable/equatable.dart';

import '../../../data/models/app_state.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/calc.dart';

enum ConfirmKind {
  /// "Mark absent?" – a present record would be replaced by an Absent mark.
  absent,

  /// "Remove attendance?" – un-ticking Present.
  remove,
}

/// A question the UI must ask before the Bloc changes anything.
class AttConfirm extends Equatable {
  const AttConfirm({required this.kind, required this.empId, required this.date, required this.name, this.siteId, this.ot, this.allow});
  final ConfirmKind kind;
  final String empId;
  final String date;
  final String name;

  /// Site the card would use for a later tick (kept for the re-tick hint).
  final String? siteId;

  /// OT rupees / allowance rupees that are lost, when the record has any.
  final double? ot;
  final double? allow;

  bool get hasExtras => ot != null || allow != null;

  @override
  List<Object?> get props => [kind, empId, date, name, siteId, ot, allow];
}

/// Site-aware wrapper around the repository use-cases of one screen.
class AttendanceOps {
  AttendanceOps(this.repo);
  final SitePayRepository repo;

  static AttendanceRecord? recFor(AppState s, String empId, String date) {
    for (final r in s.attendance) {
      if (r.date == date && r.employeeId == empId) return r;
    }
    return null;
  }

  /// Tap on the Present control / the card. Returns a confirmation request
  /// when removing an existing record, otherwise acts at once.
  AttConfirm? tapPresent({required String empId, required String date, String? siteId}) {
    final s = repo.state;
    final emp = s.employeeById(empId);
    if (emp == null) return null;
    final rec = recFor(s, empId, date);
    if ((rec != null && rec.isPaid) || !emp.active) return null;
    if (rec == null) {
      repo.toggleAttendance(empId: empId, date: date, siteId: siteId);
      return null;
    }
    return _confirm(ConfirmKind.remove, s, emp.name, rec, siteId);
  }

  /// Tap on the Absent (X) control.
  AttConfirm? tapAbsent({required String empId, required String date, String? siteId}) {
    final s = repo.state;
    final emp = s.employeeById(empId);
    if (emp == null) return null;
    final rec = recFor(s, empId, date);
    if ((rec != null && rec.isPaid) || !emp.active) return null;
    if (rec == null && s.hasLeave(empId, date)) {
      repo.clearLeave(empId: empId, date: date);
      return null;
    }
    if (rec == null) {
      repo.markLeave(empId: empId, date: date);
      return null;
    }
    return _confirm(ConfirmKind.absent, s, emp.name, rec, siteId);
  }

  AttConfirm _confirm(ConfirmKind kind, AppState s, String name, AttendanceRecord rec, String? siteId) {
    double? ot, allow;
    if (SitePayRepository.attendanceHasExtras(rec)) {
      final a = Books(s).calc(rec);
      ot = a.ot;
      allow = a.allowTotal;
    }
    return AttConfirm(kind: kind, empId: rec.employeeId, date: rec.date, name: name, siteId: siteId, ot: ot, allow: allow);
  }

  /// The user said yes.
  void apply(AttConfirm c) {
    if (c.kind == ConfirmKind.absent) {
      repo.markLeave(empId: c.empId, date: c.date);
    } else {
      repo.toggleAttendance(empId: c.empId, date: c.date, siteId: c.siteId);
    }
  }
}

/// What the OT / allowance boxes accept (web `OtInput.commit`).
double clampAttInput(String text, {required bool amount}) => SitePayRepository.clampOt(text, amount: amount);

/// JS `String(n)` for the numbers shown in the boxes (`150`, `2.5`).
String numText(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
