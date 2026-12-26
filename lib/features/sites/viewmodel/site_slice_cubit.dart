import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/money.dart' show Expense;
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/site_slices.dart';
import '../../../domain/suppliers.dart' show expPay;
import '../../../domain/wages.dart' show dayText;
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import 'site_report_cubit.dart' show ReportNotice;

/// `labour` | `material` | `other` (the "Overall" view shows the normal page).
enum SiteSliceKind { labour, material, other }

class SiteSliceState extends Equatable {
  const SiteSliceState({required this.kind, required this.filters, this.siteName = '', this.labour, this.costs, this.rangeError = false, this.text = '', this.notice, this.copyFallback});
  final SiteSliceKind kind;
  final Filters filters;
  final String siteName;
  final SiteLabourData? labour;
  final SiteCostsData? costs;
  final bool rangeError;

  /// WhatsApp / Copy text.
  final String text;
  final ReportNotice? notice;
  final String? copyFallback;

  SiteSliceState copyWith({ReportNotice? notice, Object? copyFallback = _k}) => SiteSliceState(
    kind: kind,
    filters: filters,
    siteName: siteName,
    labour: labour,
    costs: costs,
    rangeError: rangeError,
    text: text,
    notice: notice ?? this.notice,
    copyFallback: copyFallback == _k ? this.copyFallback : copyFallback as String?,
  );

  @override
  List<Object?> get props => [kind, filters, siteName, labour, costs, rangeError, text, notice, copyFallback];
}

const Object _k = Object();

/// View-model of the Labour / Materials / Other costs views of one site (web
/// `SiteLabour` / `SiteCosts`): own period filter + WhatsApp / Copy text.
class SiteSliceCubit extends Cubit<SiteSliceState> {
  SiteSliceCubit(this._repo, this.siteId, SiteSliceKind kind, this._clipboard, this._share, {Filters? filters})
    : super(_build(_repo.state, siteId, kind, filters ?? const Filters())) {
    _sub = _repo.stream.listen((s) => emit(_build(s, siteId, state.kind, state.filters).copyWith(notice: state.notice)));
  }

  final SitePayRepository _repo;
  final String siteId;
  final ClipboardService _clipboard;
  final ShareService _share;
  late final StreamSubscription<AppState> _sub;
  int _n = 0;

  static String _siteFt(Site site, Filters f, AppState s) {
    final fs = filterSummary(f.copyWith(siteIds: const []), s, withCat: true);
    return t('Site: {name} · {rest}', {'name': site.name, 'rest': fs == t('All sites · All staff · All time') ? t('All staff · All time') : fs});
  }

  static SiteSliceState _build(AppState s, String id, SiteSliceKind kind, Filters f) {
    final site = s.siteById(id);
    if (site == null) return SiteSliceState(kind: kind, filters: f);
    final r = periodRange(f);
    if (!r.valid) return SiteSliceState(kind: kind, filters: f, siteName: site.name, rangeError: true);
    final ft = _siteFt(site, f, s);
    if (kind == SiteSliceKind.labour) {
      final d = siteLabour(s, site, f, r);
      final text = [
        t('SitePay – Labour: {name}', {'name': site.name}),
        ft,
        t('Generated {date}', {'date': fmtDate(todayStr())}),
        '',
        t('Days worked {days}, Wages {wages}, Allowances {allow}, Overtime {ot}', {'days': d.tot.days, 'wages': inr(d.tot.wages), 'allow': inr(d.tot.allow), 'ot': inr(d.tot.ot)}),
        if (d.tot.bonus > 0) t('Bonus {amt}', {'amt': inr(d.tot.bonus)}),
        t('Total labour cost {total}, Wages to pay {unpaid}', {'total': inr(d.tot.total), 'unpaid': inr(d.unpaid)}),
        '',
        for (final x in d.rows) t('{label}: {days}, {amt}', {'label': x.label, 'days': dayText(x.days), 'amt': inr(x.total)}),
      ].join('\n');
      return SiteSliceState(kind: kind, filters: f, siteName: site.name, labour: d, text: text);
    }
    final isMat = kind == SiteSliceKind.material;
    final d = siteCosts(s, site, isMat ? 'material' : 'other', f, r);
    final name = isMat ? t('Materials') : t('Other costs');
    String line(Expense x) =>
        '${fmtDate(x.date)} ${catLabel(x.category)} ${inr(x.amount)}${x.supplier.isNotEmpty ? ' ${t('from {sup}', {'sup': x.supplier})}' : ''}'
        '${expPay(x) == 'credit' ? ' [${t('credit')}]' : ''}${x.billable ? ' [${t('recover')}]' : ''}';
    final text = [
      t('SitePay – {name}: {site}', {'name': name, 'site': site.name}),
      ft,
      t('Generated {date}', {'date': fmtDate(todayStr())}),
      '',
      t('Total {total}, Our cost {our}, To recover from client {rec}', {'total': inr(d.total), 'our': inr(d.our), 'rec': inr(d.rec)}),
      '',
      for (final x in d.groups) '${x.label}: ${inr(x.total)}',
      if (d.list.isNotEmpty) ...['', t('Entries:'), for (final x in d.list.take(12)) line(x)],
    ].join('\n');
    return SiteSliceState(kind: kind, filters: f, siteName: site.name, costs: d, text: text);
  }

  void setPeriod(String period, {String from = '', String to = ''}) =>
      emit(_build(_repo.state, siteId, state.kind, state.filters.copyWith(period: period, from: from, to: to)).copyWith(notice: state.notice));

  Future<void> whatsApp() async {
    final ok = await _share.whatsApp(state.text);
    if (!ok) emit(state.copyWith(notice: ReportNotice(++_n, 'Could not open WhatsApp', error: true)));
  }

  Future<void> copy() async {
    final ok = await _clipboard.copy(state.text);
    if (ok) {
      emit(state.copyWith(notice: ReportNotice(++_n, 'Copied')));
    } else {
      emit(state.copyWith(copyFallback: state.text));
    }
  }

  void clearCopyFallback() => emit(state.copyWith(copyFallback: null));

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
