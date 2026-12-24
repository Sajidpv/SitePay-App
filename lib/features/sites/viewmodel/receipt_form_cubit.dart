import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';
import 'site_data.dart';

class ReceiptFormState extends Equatable {
  const ReceiptFormState({
    this.siteId = '',
    this.kind = 'contract',
    this.amount = '',
    this.date = '',
    this.note = '',
    this.error,
    this.saved = false,
    this.sites = const [],
    this.pendNote = '',
    this.pendTone = 0,
    this.isContractSite = false,
    this.siteLocked = false,
  });

  final String siteId;

  /// `contract` | `extra`
  final String kind;
  final String amount;
  final String date;
  final String note;
  final String? error;
  final bool saved;
  final List<(String, String)> sites;

  /// "Contract balance still to receive: ₹…" (already translated).
  final String pendNote;

  /// 0 info, 1 warning (still to receive / recover), 2 good (fully received)
  final int pendTone;
  final bool isContractSite;
  final bool siteLocked;

  ReceiptFormState copyWith({
    String? siteId,
    String? kind,
    String? amount,
    String? date,
    String? note,
    Object? error = _k,
    bool? saved,
    String? pendNote,
    int? pendTone,
    bool? isContractSite,
  }) => ReceiptFormState(
    siteId: siteId ?? this.siteId,
    kind: kind ?? this.kind,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    note: note ?? this.note,
    error: error == _k ? this.error : error as String?,
    saved: saved ?? this.saved,
    sites: sites,
    pendNote: pendNote ?? this.pendNote,
    pendTone: pendTone ?? this.pendTone,
    isContractSite: isContractSite ?? this.isContractSite,
    siteLocked: siteLocked,
  );

  @override
  List<Object?> get props => [siteId, kind, amount, date, note, error, saved, sites, pendNote, pendTone, isContractSite, siteLocked];
}

const Object _k = Object();

/// "Payment received" sheet (web `ReceiptForm`): choose site (unless fixed),
/// contract vs extra payment, amount, date, note. Add and edit.
class ReceiptFormCubit extends Cubit<ReceiptFormState> {
  ReceiptFormCubit._(this._repo, this.editing, ReceiptFormState s) : super(s);

  /// [siteId] pre-selects a site (and locks the picker when given by a site page).
  factory ReceiptFormCubit(SitePayRepository repo, {String? siteId, String? receiptId, bool lockSite = false}) {
    final s = repo.state;
    SiteReceipt? rec;
    if (receiptId != null) {
      for (final r in s.siteReceipts) {
        if (r.id == receiptId) rec = r;
      }
    }
    final sid = rec?.siteId ?? ((siteId != null && s.siteById(siteId) != null) ? siteId : '');
    final c = ReceiptFormCubit._(
      repo,
      rec,
      ReceiptFormState(
        siteId: sid,
        kind: rec?.kind == 'extra' ? 'extra' : 'contract',
        amount: rec != null ? plainNum(rec.amount) : '',
        date: rec?.date ?? todayStr(),
        note: rec?.note ?? '',
        sites: [for (final x in s.sites) (x.id, siteTag(x))],
        siteLocked: rec != null || lockSite,
      ),
    );
    c._refreshNote();
    return c;
  }

  final SitePayRepository _repo;

  /// The receipt being edited (null = new).
  final SiteReceipt? editing;

  void setSite(String id) {
    emit(state.copyWith(siteId: id, error: null));
    _refreshNote();
  }

  void setKind(String k) {
    emit(state.copyWith(kind: k, error: null));
    _refreshNote();
  }

  void setAmount(String v) => emit(state.copyWith(amount: v, error: null));
  void setDate(String v) => emit(state.copyWith(date: v, error: null));
  void setNote(String v) => emit(state.copyWith(note: v));

  void _refreshNote() {
    final Site? st = state.siteId.isEmpty ? null : _repo.state.siteById(state.siteId);
    if (st == null) {
      emit(state.copyWith(pendNote: '', pendTone: 0, isContractSite: false));
      return;
    }
    final m = SiteMoney.of(_repo.state, st);
    final rec = editing;
    final back = rec != null && (rec.kind == 'extra' ? 'extra' : 'contract') == state.kind ? rec.amount : 0.0;
    String note;
    int tone;
    if (state.kind == 'extra') {
      // recoverRaw = recover - over
      final v = r2((m.recover - m.over) + back);
      note = v > 0
          ? t('Still to recover from client: {amt}', {'amt': inr(v)})
          : v < 0
          ? t('Client has paid {amt} more than recoverable', {'amt': inr(-v)})
          : t('Nothing pending to recover from client.');
      tone = v > 0 ? 1 : 2;
    } else if (st.isContract) {
      final v = r2((m.balance ?? 0) + back);
      note = v > 0
          ? t('Contract balance still to receive: {amt}', {'amt': inr(v)})
          : v < 0
          ? t('Received {amt} more than the contract amount', {'amt': inr(-v)})
          : t('Contract fully received.');
      tone = v > 0 ? 1 : 2;
    } else {
      note = t('This site has no fixed contract amount.');
      tone = 0;
    }
    emit(state.copyWith(pendNote: note, pendTone: tone, isContractSite: st.isContract));
  }

  bool save() {
    final input = ReceiptInput(siteId: state.siteId, amount: state.amount, date: state.date, note: state.note, kind: state.kind);
    final r = editing != null ? _repo.editReceipt(editing!.id, input) : _repo.addReceipt(input);
    if (!r.isOk) {
      emit(state.copyWith(error: r.error));
      return false;
    }
    emit(state.copyWith(saved: true, error: null));
    return true;
  }
}
