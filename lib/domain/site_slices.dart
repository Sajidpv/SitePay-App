/// The per-site "Labour" and "Materials / Other costs" views (web `SiteLabour`
/// and `SiteCosts`). Pure functions of the state.
library;

import '../core/l10n/l10n.dart';
import '../core/utils/collections.dart';
import '../core/utils/js_compat.dart';
import '../data/models/app_state.dart';
import '../data/models/money.dart';
import '../data/models/site.dart';
import 'calc.dart';
import 'filters.dart';
import 'reports.dart' show WorkRow;
import 'suppliers.dart';
import 'wages.dart';

/// Labour of one site: per worker and total.
class SiteLabourData {
  const SiteLabourData({required this.rows, required this.tot, required this.unpaid});
  final List<WorkRow> rows;
  final WorkRow tot;

  /// Wages still to pay (records without a payout).
  final double unpaid;
}

SiteLabourData siteLabour(AppState state, Site site, Filters f, DateRange r) {
  final books = Books(state);
  final siteSet = books.siteSet;
  final f2 = f.copyWith(siteIds: const [], payBy: 'all', supKeys: const []);
  final m = <String, WorkRow>{};
  final tot = WorkRow('', '');
  var unpaid = 0.0;
  WorkRow rowOf(String empId) => m.putIfAbsent(empId, () {
        final e = books.empMap[empId];
        return WorkRow(empId, e != null ? (e.active ? e.name : t('{name} (Inactive)', {'name': e.name})) : t('Unknown'));
      });
  for (final rec in state.attendance) {
    if (rec.siteId != site.id || !recMatch(rec, f2, r, siteSet)) continue;
    final a = books.calc(rec);
    final x = rowOf(rec.employeeId);
    for (final o in [x, tot]) {
      o.days++;
      o.wages += a.wage;
      o.allow += a.allowTotal;
      o.ot += a.ot;
      o.total += a.total;
    }
    if (rec.payoutId == null || rec.payoutId!.isEmpty) unpaid += a.total;
  }
  for (final p in bonusesFor(state, f2, r, siteSet)) {
    if (p.bonusSiteId != site.id) continue;
    rowOf(p.employeeId).addBonus(p.bonus);
    tot.addBonus(p.bonus);
  }
  final rows = sortedStable(m.values.map((x) => x.finish()), (a, b) {
    final c = cmpNum(b.total, a.total);
    return c != 0 ? c : jsLocaleCompare(a.label, b.label);
  });
  return SiteLabourData(rows: rows, tot: tot.finish(), unpaid: r2(unpaid));
}

class CostGroup {
  CostGroup(this.key, this.label);
  final String key;
  final String label;
  double total = 0;
  int n = 0;
}

/// Materials (`material`) or Other costs (every other category) of one site.
class SiteCostsData {
  const SiteCostsData({required this.list, required this.groups, required this.total, required this.rec, required this.our});
  final List<Expense> list;
  final List<CostGroup> groups;
  final double total;

  /// Billable ("to recover from client") part.
  final double rec;
  final double our;
}

SiteCostsData siteCosts(AppState state, Site site, String kind, Filters f, DateRange r) {
  final isMat = kind == 'material';
  final books = Books(state);
  final siteSet = books.siteSet;
  final f2 = f.copyWith(siteIds: const [], payBy: 'all', supKeys: const []);
  final list = sortedStable(
    state.expenses.where((e) => e.siteId == site.id && (isMat ? e.category == 'material' : e.category != 'material') && expMatch(e, f2, r, siteSet)),
    (a, b) => b.date.compareTo(a.date),
  );
  final dn = supDisplay(state);
  final gm = <String, CostGroup>{};
  var total = 0.0, rec = 0.0;
  for (final e in list) {
    final a = num0(e.amount);
    total += a;
    if (e.billable) rec += a;
    final key = isMat ? supKey(e.supplier) : e.category;
    final label = isMat ? (key.isNotEmpty ? (dn[key] ?? e.supplier) : t('No supplier')) : catLabel(e.category);
    final x = gm.putIfAbsent(key, () => CostGroup(key, label));
    x.total += a;
    x.n++;
  }
  for (final x in gm.values) {
    x.total = r2(x.total);
  }
  final groups = sortedStable(gm.values, (a, b) => cmpNum(b.total, a.total));
  return SiteCostsData(list: list, groups: groups, total: r2(total), rec: r2(rec), our: r2(total - rec));
}
