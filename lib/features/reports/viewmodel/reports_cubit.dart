import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/reports.dart';
import '../../pay/viewmodel/filter_cubit.dart';
import 'report_models.dart';

/// State of the Reports tab: which section, how it is grouped / sorted, the
/// filters and the computed data.
class ReportsState extends Equatable {
  const ReportsState({
    required this.section,
    required this.filters,
    required this.workGroup,
    required this.expGroup,
    required this.sort,
    required this.range,
    required this.rangeValid,
    required this.data,
    required this.today,
  });

  final ReportSection section;
  final Filters filters;
  final String workGroup;
  final String expGroup;
  final String sort;
  final DateRange range;
  final bool rangeValid;
  final ReportData? data;
  final String today;

  @override
  List<Object?> get props => [section, filters, workGroup, expGroup, sort, range, rangeValid, today, _sig];

  // ReportData objects are not Equatable: compare by identity of the inputs
  // (a new computation always means "changed").
  Object get _sig => identityHashCode(data);
}

/// Deep-link query keys of `/reports/:section?…`.
class ReportLink {
  ReportLink._();

  /// Parses `site`, `staff`, `supplier`, `cat`, `period`, `from`, `to`, `status`,
  /// `paidBy`, `group`, `sort`. Comma separated lists. Returns `null` when the
  /// query has no filter at all (current filters stay).
  static Filters? filtersOf(Map<String, String> q) {
    List<String> list(String k) => (q[k] ?? '').split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final hasAny = const ['site', 'staff', 'emp', 'supplier', 'cat', 'period', 'from', 'to', 'status', 'paidBy'].any((k) => (q[k] ?? '').isNotEmpty);
    if (!hasAny) return null;
    var period = (q['period'] ?? '').trim();
    final from = (q['from'] ?? '').trim(), to = (q['to'] ?? '').trim();
    if (!periodOrder.contains(period)) period = '';
    if (period.isEmpty) period = (from.isNotEmpty || to.isNotEmpty) ? 'custom' : 'all';
    final supKeysRaw = q['supplier'];
    return Filters(
      period: period,
      from: period == 'custom' ? from : '',
      to: period == 'custom' ? to : '',
      siteIds: list('site'),
      empIds: [...list('staff'), ...list('emp')],
      catIds: list('cat'),
      supKeys: supKeysRaw == null || supKeysRaw.isEmpty ? const [] : supKeysRaw.split(',').map((e) => e.trim().toLowerCase()).toList(),
      status: const ['paid', 'unpaid'].contains(q['status']) ? q['status']! : 'all',
      payBy: const ['cash', 'credit'].contains(q['paidBy']) ? q['paidBy']! : 'all',
    );
  }
}

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit(this._repo, this.filters, {ReportSection section = ReportSection.overview, String Function()? today})
    : _today = today ?? todayStr,
      super(_compute(_repo, filters.state.filters, section, 'emp', 'cat', 'worst', (today ?? todayStr)())) {
    _repoSub = _repo.stream.listen((_) => _recompute());
    _filterSub = filters.stream.listen((_) => _recompute());
  }

  final SitePayRepository _repo;

  /// The combinable filters (`rpt`).
  final FilterCubit filters;
  final String Function() _today;
  late final StreamSubscription<Object?> _repoSub;
  late final StreamSubscription<Object?> _filterSub;

  static ReportsState _compute(SitePayRepository repo, Filters f, ReportSection s, String wg, String eg, String sort, String today) {
    final res = computeReport(repo.state, ReportQuery(section: s, filters: f, workGroup: wg, expGroup: eg, sort: sort, today: today));
    return ReportsState(section: s, filters: f, workGroup: wg, expGroup: eg, sort: sort, range: res.range, rangeValid: res.rangeValid, data: res.data, today: today);
  }

  void _recompute() {
    if (isClosed) return;
    final s = state;
    emit(_compute(_repo, filters.state.filters, s.section, s.workGroup, s.expGroup, s.sort, _today()));
  }

  /// Switches section; like the web the paid-by / supplier filters belong to
  /// Materials & costs only, so they are reset when the section changes.
  void setSection(ReportSection s) {
    if (s == state.section) return;
    final f = filters.state.filters;
    if (f.payBy != 'all' || f.supKeys.isNotEmpty) {
      filters.apply(f.copyWith(payBy: 'all', supKeys: const []));
    }
    emit(_compute(_repo, filters.state.filters, s, state.workGroup, state.expGroup, state.sort, _today()));
  }

  void setWorkGroup(String g) => emit(_compute(_repo, filters.state.filters, state.section, g, state.expGroup, state.sort, _today()));
  void setExpGroup(String g) => emit(_compute(_repo, filters.state.filters, state.section, state.workGroup, g, state.sort, _today()));
  void setSort(String s) => emit(_compute(_repo, filters.state.filters, state.section, state.workGroup, state.expGroup, s, _today()));

  /// URL → state: section + optional filters / grouping (deep link).
  void applyRoute(ReportSection section, Map<String, String> query) {
    final f = ReportLink.filtersOf(query);
    if (f != null) filters.apply(f);
    var wg = state.workGroup, eg = state.expGroup, sort = state.sort;
    final g = query['group'];
    if (g != null) {
      if (const ['emp', 'site', 'day'].contains(g)) wg = g;
      if (const ['cat', 'site', 'month', 'supplier'].contains(g)) eg = g;
    }
    if (const ['worst', 'best', 'name'].contains(query['sort'])) sort = query['sort']!;
    emit(_compute(_repo, filters.state.filters, section, wg, eg, sort, _today()));
  }

  // ---- drill-down: tapping a row filters by it (web `tap`) ---------------------

  /// Labour row tap.
  void drillLabour(WorkRow x) {
    final f = filters.state.filters;
    filters.apply(switch (state.workGroup) {
      'emp' => f.copyWith(empIds: [x.key]),
      'site' => f.copyWith(siteIds: [x.key]),
      _ => f.copyWith(period: 'custom', from: x.key, to: x.key),
    });
  }

  /// Materials row tap.
  void drillMaterials(ExpRow x) {
    final f = filters.state.filters;
    filters.apply(switch (state.expGroup) {
      'cat' => f.copyWith(catIds: [x.key]),
      'site' => f.copyWith(siteIds: [x.key]),
      'supplier' => f.copyWith(supKeys: [x.key]),
      _ => f.copyWith(period: 'custom', from: '${x.key}-01', to: dstr(DateTime(int.parse(x.key.substring(0, 4)), int.parse(x.key.substring(5, 7)) + 1, 0))),
    });
  }

  /// Weekly row tap → Labour for that week.
  ReportSection drillWeek(WeekRow w) {
    filters.apply(filters.state.filters.copyWith(period: 'custom', from: w.range.from, to: w.range.to));
    emit(_compute(_repo, filters.state.filters, ReportSection.labour, state.workGroup, state.expGroup, state.sort, _today()));
    return ReportSection.labour;
  }

  @override
  Future<void> close() async {
    await _repoSub.cancel();
    await _filterSub.cancel();
    return super.close();
  }
}
