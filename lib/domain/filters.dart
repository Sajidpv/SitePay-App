/// Filters, period ranges and record matchers (web `periodRange`, `recMatch`,
/// `expMatch`, `filterSummary`, ...).
library;

import 'package:equatable/equatable.dart';

import '../core/l10n/l10n.dart';
import '../core/utils/dates.dart';
import '../data/models/app_state.dart';
import '../data/models/attendance.dart';
import '../data/models/money.dart';
import 'suppliers.dart';

/// `{from,to}` of a period; nulls = no limit; custom may hold '' (incomplete).
class DateRange extends Equatable {
  const DateRange(this.from, this.to);
  static const DateRange none = DateRange(null, null);
  final String? from;
  final String? to;

  bool get hasFrom => from != null && from!.isNotEmpty;
  bool get hasTo => to != null && to!.isNotEmpty;

  /// web `validRange`
  bool get valid => (from == null && to == null) || (hasFrom && hasTo && from!.compareTo(to!) <= 0);

  /// `(!r.from || d >= r.from) && (!r.to || d <= r.to)`
  bool contains(String d) => (!hasFrom || d.compareTo(from!) >= 0) && (!hasTo || d.compareTo(to!) <= 0);

  @override
  List<Object?> get props => [from, to];
}

/// Screen filter state (web `defaultF(key)`): the common fields plus the
/// per-screen extras. Use [Filters.forKey] for the web defaults of a screen.
class Filters extends Equatable {
  const Filters({
    this.period = 'all',
    this.from = '',
    this.to = '',
    this.siteIds = const [],
    this.empIds = const [],
    this.catIds = const [],
    this.payBy = 'all',
    this.supKeys = const [],
    this.status = 'all',
    this.q = '',
    this.show = 'all',
    this.hasUnpaid = false,
    this.sort = 'name',
    this.type = 'all',
    this.due = false,
    this.range = 'month',
    this.collapsed = false,
  });

  /// Web defaults per screen key: att, staff, sites, cal, sexp, pay, rpt,
  /// receipts, hist, phist, sview, home, empd.
  factory Filters.forKey(String key) {
    switch (key) {
      case 'staff':
        return const Filters();
      case 'sites':
        return const Filters(status: 'active');
      case 'pay':
        return const Filters(period: 'month', status: 'unpaid');
      default:
        return const Filters();
    }
  }

  final String period;
  final String from;
  final String to;
  final List<String> siteIds;
  final List<String> empIds;
  final List<String> catIds;
  final String payBy;
  final List<String> supKeys;
  final String status;
  final String q;

  /// att: `all|unmarked|present|absent`; staff: `all|active|inactive` (web default `all`).
  final String show;
  final bool hasUnpaid;

  /// staff: `name|unpaid`
  final String sort;

  /// sites / phist type filter.
  final String type;
  final bool due;

  /// home: `month|all`
  final String range;
  final bool collapsed;

  Filters copyWith({
    String? period,
    String? from,
    String? to,
    List<String>? siteIds,
    List<String>? empIds,
    List<String>? catIds,
    String? payBy,
    List<String>? supKeys,
    String? status,
    String? q,
    String? show,
    bool? hasUnpaid,
    String? sort,
    String? type,
    bool? due,
    String? range,
    bool? collapsed,
  }) =>
      Filters(
        period: period ?? this.period,
        from: from ?? this.from,
        to: to ?? this.to,
        siteIds: siteIds ?? this.siteIds,
        empIds: empIds ?? this.empIds,
        catIds: catIds ?? this.catIds,
        payBy: payBy ?? this.payBy,
        supKeys: supKeys ?? this.supKeys,
        status: status ?? this.status,
        q: q ?? this.q,
        show: show ?? this.show,
        hasUnpaid: hasUnpaid ?? this.hasUnpaid,
        sort: sort ?? this.sort,
        type: type ?? this.type,
        due: due ?? this.due,
        range: range ?? this.range,
        collapsed: collapsed ?? this.collapsed,
      );

  @override
  List<Object?> get props => [
        period, from, to, siteIds, empIds, catIds, payBy, supKeys, status, q, show, hasUnpaid, sort,
        type, due, range, collapsed,
      ];
}

const List<String> periodOrder = ['all', 'today', 'week', 'lastweek', 'month', 'lastmonth', 'custom'];
const Map<String, String> periodLabelEn = {
  'all': 'All time',
  'today': 'Today',
  'week': 'This week',
  'lastweek': 'Last week',
  'month': 'This month',
  'lastmonth': 'Last month',
  'custom': 'Custom',
};

/// `{from,to}` for a filter's period (weeks run Monday..Sunday).
DateRange periodRange(Filters f, {String? today}) {
  final t0 = today ?? todayStr();
  final d = parseDate(t0);
  final dow = (jsWeekday(d) + 6) % 7;
  switch (f.period) {
    case 'today':
      return DateRange(t0, t0);
    case 'week':
      return DateRange(addDays(t0, -dow), addDays(t0, 6 - dow));
    case 'lastweek':
      return DateRange(addDays(t0, -dow - 7), addDays(t0, -dow - 1));
    case 'month':
      return DateRange(dstr(DateTime(d.year, d.month, 1)), dstr(DateTime(d.year, d.month + 1, 0)));
    case 'lastmonth':
      return DateRange(dstr(DateTime(d.year, d.month - 1, 1)), dstr(DateTime(d.year, d.month, 0)));
    case 'custom':
      return DateRange(f.from, f.to);
    default:
      return DateRange.none;
  }
}

/// Site key of a record: 'none' when it has no site or its site was deleted.
String recSite(String? siteId, Set<String>? siteSet) =>
    (siteId == null || siteId.isEmpty || (siteSet != null && !siteSet.contains(siteId))) ? 'none' : siteId;

bool siteOk(String? siteId, Filters f, Set<String>? siteSet) =>
    f.siteIds.isEmpty || f.siteIds.contains(recSite(siteId, siteSet));

/// Does an attendance record match the filters? ([r] = periodRange(f)).
bool recMatch(AttendanceRecord rec, Filters f, DateRange r, Set<String>? siteSet) {
  if (r.hasFrom && rec.date.compareTo(r.from!) < 0) return false;
  if (r.hasTo && rec.date.compareTo(r.to!) > 0) return false;
  if (!siteOk(rec.siteId, f, siteSet)) return false;
  if (f.empIds.isNotEmpty && !f.empIds.contains(rec.employeeId)) return false;
  if (f.status == 'paid' && !rec.isPaid) return false;
  if (f.status == 'unpaid' && rec.isPaid) return false;
  return true;
}

/// Does an expense match the filters (period by date, site incl. 'none', category, pay mode, supplier)?
bool expMatch(Expense exp, Filters f, DateRange r, Set<String>? siteSet) {
  if (r.hasFrom && exp.date.compareTo(r.from!) < 0) return false;
  if (r.hasTo && exp.date.compareTo(r.to!) > 0) return false;
  if (!siteOk(exp.siteId, f, siteSet)) return false;
  if (f.catIds.isNotEmpty && !f.catIds.contains(exp.category)) return false;
  if (f.payBy != 'all' && expPay(exp) != f.payBy) return false;
  if (f.supKeys.isNotEmpty && !f.supKeys.contains(supKey(exp.supplier))) return false;
  return true;
}

String periodLabel(Filters f) => f.period == 'custom'
    ? (f.from.isNotEmpty && f.to.isNotEmpty ? '${fmtDate(f.from)} – ${fmtDate(f.to)}' : t('Custom'))
    : t(periodLabelEn[f.period] ?? 'All time');

List<String> siteNames(List<String> ids, AppState state) {
  final m = {for (final s in state.sites) s.id: s.name};
  return [
    for (final id in ids)
      if (id == 'none') t('No site') else if ((m[id] ?? '').isNotEmpty) m[id]!,
  ];
}

List<String> empNames(List<String> ids, AppState state) {
  final m = {for (final e in state.employees) e.id: e.name};
  return [
    for (final id in ids)
      if ((m[id] ?? '').isNotEmpty) m[id]!,
  ];
}

/// Human summary of the active filters (web `filterSummary`).
String filterSummary(Filters f, AppState state, {bool withCat = false, bool withPay = false}) {
  final parts = <String>[];
  if (f.period != 'all') parts.add(periodLabel(f));
  final sn = siteNames(f.siteIds, state);
  if (sn.isNotEmpty) parts.add(t('Sites: {list}', {'list': sn.join(', ')}));
  final en = empNames(f.empIds, state);
  if (en.isNotEmpty) parts.add(t('Staff: {list}', {'list': en.join(', ')}));
  if (withCat && f.catIds.isNotEmpty) {
    parts.add(t('Category: {list}', {'list': f.catIds.map(catLabel).join(', ')}));
  }
  if (withPay && f.payBy != 'all') {
    parts.add(t('Paid by: {v}', {'v': f.payBy == 'credit' ? t('Credit') : t('Cash')}));
  }
  if (withPay && f.supKeys.isNotEmpty) {
    final dn = supDisplay(state);
    parts.add(t('Supplier: {list}', {'list': f.supKeys.map((k) => k.isEmpty ? t('No supplier') : (dn[k] ?? k)).join(', ')}));
  }
  if (f.status == 'unpaid') {
    parts.add(t('Unpaid only'));
  } else if (f.status == 'paid') {
    parts.add(t('Paid only'));
  }
  if (f.q.trim().isNotEmpty) parts.add(t('Search: "{q}"', {'q': f.q.trim()}));
  return parts.isNotEmpty ? parts.join(' · ') : t('All sites · All staff · All time');
}

/// Translated expense category label (web `catLabel`).
String catLabel(String c) => t(ExpCat.labelEn[c] ?? 'Other');
