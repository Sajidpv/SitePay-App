import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';
import 'site_data.dart';

/// Closing summary shown when marking a site Completed.
class ClosingSummary extends Equatable {
  const ClosingSummary({required this.balance, required this.recover, required this.profit});
  final double? balance;
  final double recover;
  final double profit;

  bool get pending => (balance != null && balance! > 0) || recover > 0;

  @override
  List<Object?> get props => [balance, recover, profit];
}

/// What the confirm dialog shows before the status is written.
class StatusPlan extends Equatable {
  const StatusPlan({required this.title, required this.label, required this.danger, required this.lines, this.closing, required this.input, required this.noChange});
  final String title;
  final String label;
  final bool danger;
  final List<String> lines;
  final ClosingSummary? closing;
  final SiteStatusInput input;

  /// Nothing changed: just close.
  final bool noChange;

  @override
  List<Object?> get props => [title, label, danger, lines, closing, input, noChange];
}

class SiteStatusState extends Equatable {
  const SiteStatusState({required this.selected, required this.date, required this.reason, this.error, this.saved = false});
  final String selected;
  final String date;
  final String reason;
  final String? error;
  final bool saved;

  SiteStatusState copyWith({String? selected, String? date, String? reason, Object? error = _k, bool? saved}) => SiteStatusState(
    selected: selected ?? this.selected,
    date: date ?? this.date,
    reason: reason ?? this.reason,
    error: error == _k ? this.error : error as String?,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [selected, date, reason, error, saved];
}

const Object _k = Object();

/// "Site status" sheet: pick a status + date + reason, then confirm.
/// Same rules as the web `StatusSheet` (reuse rules: picking the current
/// status keeps its date / note, picking another starts with today / empty).
class SiteStatusCubit extends Cubit<SiteStatusState> {
  SiteStatusCubit(this._repo, this.site)
    : super(SiteStatusState(selected: site.effectiveStatus, date: site.statusDate.isNotEmpty ? site.statusDate : todayStr(), reason: site.statusReason));

  final SitePayRepository _repo;
  final Site site;

  String get current => site.effectiveStatus;

  void pick(String status) {
    if (status == current) {
      emit(SiteStatusState(selected: status, date: site.statusDate.isNotEmpty ? site.statusDate : todayStr(), reason: site.statusReason));
    } else {
      emit(SiteStatusState(selected: status, date: todayStr(), reason: ''));
    }
  }

  void setDate(String d) => emit(state.copyWith(date: d, error: null));
  void setReason(String r) => emit(state.copyWith(reason: r));

  /// Validate and build the confirm dialog content. Null = invalid (error set).
  StatusPlan? plan() {
    if (state.date.isEmpty) {
      emit(state.copyWith(error: 'Pick a date.'));
      return null;
    }
    final rs = _cut(jsTrim(state.reason), 500);
    final sel = state.selected;
    final cur = current;
    final input = SiteStatusInput(status: sel, date: state.date, reason: rs);
    if (sel == cur && state.date == site.statusDate && rs == site.statusReason) {
      return StatusPlan(title: '', label: '', danger: false, lines: const [], input: input, noChange: true);
    }
    final lines = <String>[
      sel == cur
          ? t('"{name}": {status} on {date}.', {'name': site.name, 'status': statusLabel(sel), 'date': fmtDate(state.date)})
          : t('"{name}": {from} → {to} on {date}.', {'name': site.name, 'from': statusLabel(cur), 'to': statusLabel(sel), 'date': fmtDate(state.date)}),
      if (rs.isNotEmpty) t('Note: {note}', {'note': rs}),
      if (sel != SiteStatus.active)
        t(
          'This site will no longer be offered for new attendance. Existing attendance, expenses, payments and reports are not changed, and you can still add expenses and payments.',
        ),
      if (sel == SiteStatus.active && cur != SiteStatus.active) t('The site becomes available for new attendance again.'),
    ];
    ClosingSummary? closing;
    if (sel == SiteStatus.completed) {
      final m = SiteMoney.of(_repo.state, site);
      closing = ClosingSummary(balance: m.balance, recover: m.recover, profit: m.profit);
    }
    return StatusPlan(
      title: sel == cur ? t('Update status details?') : t('Change status to {status}?', {'status': statusLabel(sel)}),
      label: sel == SiteStatus.completed
          ? t('Mark completed')
          : sel == cur
          ? t('Save changes')
          : t('Change to {status}', {'status': statusLabel(sel)}),
      danger: sel == SiteStatus.cancelled,
      lines: lines,
      closing: closing,
      input: input,
      noChange: false,
    );
  }

  /// Write the status (after the user confirmed [StatusPlan]).
  bool commit(StatusPlan p) {
    if (p.noChange) {
      emit(state.copyWith(saved: true));
      return true;
    }
    final r = _repo.setSiteStatus(site.id, p.input);
    if (!r.isOk) {
      emit(state.copyWith(error: r.error));
      return false;
    }
    emit(state.copyWith(saved: true));
    return true;
  }
}

String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;

/// Re-open (status back to Active, date today, no note).
void reopenSite(SitePayRepository repo, String id) => repo.reopenSite(id);

/// Plain rupee text for the closing summary rows.
String closingMoney(double v) => inr(v);
