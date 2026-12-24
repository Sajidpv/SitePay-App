/// Per-record wage maths: exact port of the web `calcRec` / `recordOt`.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/js_compat.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/employee.dart';

/// One allowance line of a record (`extra` = ad-hoc allowance typed that day).
class AllowLine {
  const AllowLine({required this.id, required this.label, required this.amount, this.extra = false});
  final String id;
  final String label;
  final double amount;
  final bool extra;
}

class CalcResult {
  const CalcResult({
    required this.wage,
    required this.rate,
    required this.allow,
    required this.allowTotal,
    required this.ot,
    required this.total,
  });
  final double wage;
  final double rate;
  final List<AllowLine> allow;
  final double allowTotal;
  final double ot;
  final double total;
}

/// Stored allowance labels `Food`/`Vehicle`/`Other` are shown translated;
/// custom labels stay as typed (web `alLabel`).
String alLabel(String l) => (l == 'Food' || l == 'Vehicle' || l == 'Other') ? t(l) : l;

/// OT rupees for one record: `amount` mode = typed amount, otherwise
/// hours x rate (web `recordOt`).
double recordOt(AttendanceRecord rec, Employee? emp) {
  if (rec.otMode == 'amount') return r2(rec.otAmount);
  final paid = rec.isPaid;
  final rate = (paid && rec.otRateUsed != null) ? rec.otRateUsed! : (emp != null ? emp.effOt : 0.0);
  return r2(rec.otHours * rate);
}

/// Amounts for one attendance record (paid => snapshot, unpaid => current
/// employee data).
CalcResult calcRec(AttendanceRecord rec, Employee? emp) {
  final paid = rec.isPaid;
  final wage = (paid && rec.wage != null) ? rec.wage! : (emp != null ? emp.dailyWage : 0.0);
  final rate = (paid && rec.otRateUsed != null) ? rec.otRateUsed! : (emp != null ? emp.effOt : 0.0);
  final allow = <AllowLine>[];
  for (final id in rec.allowanceIds) {
    final def = emp?.allowance(id);
    double? amt;
    if (paid && rec.allowanceAmts[id] != null) {
      amt = rec.allowanceAmts[id];
    } else if (!paid && def != null) {
      amt = rec.allowanceAmounts[id] ?? def.amount;
    }
    if (amt != null) {
      allow.add(AllowLine(id: id, label: def != null ? alLabel(def.label) : t('Allowance'), amount: amt));
    }
  }
  for (var i = 0; i < rec.extraAllowances.length; i++) {
    final x = rec.extraAllowances[i];
    allow.add(AllowLine(id: 'x$i', label: alLabel(x.label), amount: x.amount, extra: true));
  }
  var sum = 0.0;
  for (final a in allow) {
    sum += a.amount;
  }
  final allowTotal = r2(sum);
  final ot = recordOt(rec, emp);
  return CalcResult(wage: wage, rate: rate, allow: allow, allowTotal: allowTotal, ot: ot, total: r2(wage + allowTotal + ot));
}

typedef CalcFn = CalcResult Function(AttendanceRecord rec);

/// Lookup tables derived from a state (web `empMap`, `calc`).
class Books {
  Books(this.state)
      : empMap = {for (final e in state.employees) e.id: e},
        siteSet = {for (final s in state.sites) s.id};

  final AppState state;
  final Map<String, Employee> empMap;
  final Set<String> siteSet;

  CalcResult calc(AttendanceRecord rec) => calcRec(rec, empMap[rec.employeeId]);
}
