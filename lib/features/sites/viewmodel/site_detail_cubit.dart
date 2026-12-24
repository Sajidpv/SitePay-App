import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/js_compat.dart';
import '../../../core/utils/collections.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/calc.dart';
import '../../../domain/filters.dart';
import 'site_data.dart';

/// Attendance booked on the site (days, people, last day).
class AttendanceSummary extends Equatable {
  const AttendanceSummary({required this.days, required this.workers, required this.lastDate, required this.unpaidDays});
  final int days;
  final int workers;
  final String lastDate;
  final int unpaidDays;

  @override
  List<Object?> get props => [days, workers, lastDate, unpaidDays];
}

class SiteDetailState extends Equatable {
  const SiteDetailState({
    required this.site,
    required this.money,
    this.receipts = const [],
    this.allReceipts = 0,
    this.receiptsTotal = 0,
    this.expenses = const [],
    this.allExpenses = 0,
    this.expensesTotal = 0,
    this.receiptFilter = const Filters(),
    this.expenseFilter = const Filters(),
    this.estimates = 0,
    this.attendance = const AttendanceSummary(days: 0, workers: 0, lastDate: '', unpaidDays: 0),
    this.gone = false,
  });

  final Site site;
  final SiteMoney money;
  final List<SiteReceipt> receipts;
  final int allReceipts;
  final double receiptsTotal;
  final List<Expense> expenses;
  final int allExpenses;
  final double expensesTotal;
  final Filters receiptFilter;
  final Filters expenseFilter;
  final int estimates;
  final AttendanceSummary attendance;

  /// The site no longer exists (deleted) – the page leaves.
  final bool gone;

  bool get receiptsFiltered => receiptFilter.period != 'all';
  bool get expensesFiltered => expenseFilter.period != 'all' || expenseFilter.catIds.isNotEmpty || expenseFilter.payBy != 'all';

  factory SiteDetailState.from(AppState s, String siteId, Filters rf, Filters ef) {
    final site = s.siteById(siteId);
    if (site == null) {
      return SiteDetailState(
        site: Site(id: siteId, name: ''),
        money: SiteMoney.of(s, Site(id: siteId, name: '')),
        gone: true,
        receiptFilter: rf,
        expenseFilter: ef,
      );
    }
    final books = Books(s);
    final allR = sortedStable(s.siteReceipts.where((x) => x.siteId == siteId).toList().reversed, (a, b) => b.date.compareTo(a.date)).toList();
    final rr = periodRange(rf);
    final rs = allR.where((x) => rr.contains(x.date)).toList();
    final allE = sortedStable(s.expenses.where((x) => x.siteId == siteId).toList().reversed, (a, b) => b.date.compareTo(a.date)).toList();
    final er = periodRange(ef);
    final es = allE.where((x) => expMatch(x, ef.copyWith(siteIds: const []), er, {siteId})).toList();
    final recs = s.attendance.where((a) => a.siteId == siteId).toList();
    var last = '';
    for (final a in recs) {
      if (a.date.compareTo(last) > 0) last = a.date;
    }
    return SiteDetailState(
      site: site,
      money: SiteMoney.of(s, site, books: books),
      receipts: rs,
      allReceipts: allR.length,
      receiptsTotal: r2(rs.fold<double>(0, (t, x) => t + x.amount)),
      expenses: es,
      allExpenses: allE.length,
      expensesTotal: r2(es.fold<double>(0, (t, x) => t + x.amount)),
      receiptFilter: rf,
      expenseFilter: ef,
      estimates: s.estimates.where((e) => e.siteId == siteId).length,
      attendance: AttendanceSummary(days: recs.length, workers: {for (final a in recs) a.employeeId}.length, lastDate: last, unpaidDays: recs.where((a) => !a.isPaid).length),
    );
  }

  @override
  List<Object?> get props => [site, money, receipts, allReceipts, receiptsTotal, expenses, allExpenses, expensesTotal, receiptFilter, expenseFilter, estimates, attendance, gone];
}

/// View-model of one site's page: figures, receipts / expenses (with their own
/// period / category / paid-by filters) and the row actions.
class SiteDetailCubit extends Cubit<SiteDetailState> {
  SiteDetailCubit(this._repo, this.siteId) : super(SiteDetailState.from(_repo.state, siteId, const Filters(), const Filters())) {
    _sub = _repo.stream.listen((s) => emit(SiteDetailState.from(s, siteId, state.receiptFilter, state.expenseFilter)));
  }

  final SitePayRepository _repo;
  final String siteId;
  late final StreamSubscription<AppState> _sub;

  void _refresh({Filters? rf, Filters? ef}) => emit(SiteDetailState.from(_repo.state, siteId, rf ?? state.receiptFilter, ef ?? state.expenseFilter));

  void setReceiptPeriod(String period, {String from = '', String to = ''}) => _refresh(
    rf: state.receiptFilter.copyWith(period: period, from: from, to: to),
  );

  void setExpensePeriod(String period, {String from = '', String to = ''}) => _refresh(
    ef: state.expenseFilter.copyWith(period: period, from: from, to: to),
  );

  void toggleCategory(String cat) {
    final cur = [...state.expenseFilter.catIds];
    cur.contains(cat) ? cur.remove(cat) : cur.add(cat);
    _refresh(ef: state.expenseFilter.copyWith(catIds: cur));
  }

  void setPayBy(String v) => _refresh(ef: state.expenseFilter.copyWith(payBy: v));
  void clearExpenseFilters() => _refresh(ef: const Filters());
  void clearReceiptFilters() => _refresh(rf: const Filters());

  void deleteReceipt(String id) => _repo.deleteReceipt(id);
  void deleteExpense(String id) => _repo.deleteExpense(id);
  void toggleBillable(String id) => _repo.toggleExpenseBillable(id);
  void reopen() => _repo.reopenSite(siteId);
  void deleteSite() => _repo.deleteSite(siteId);

  SiteDeletePlan? deletePlan() {
    final s = _repo.state.siteById(siteId);
    return s == null ? null : SiteDeletePlan.of(_repo.state, s);
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
