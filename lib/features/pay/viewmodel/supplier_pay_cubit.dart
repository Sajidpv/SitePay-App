import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/app_state.dart';
import '../../../data/models/money.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';
import '../../../domain/suppliers.dart';

/// Picker value for "+ New supplier".
const String newSupplierValue = '__new';

/// What the confirmation shows (web `SupPayForm.save`).
class SupplierConfirm extends Equatable {
  const SupplierConfirm({required this.input, required this.amount, required this.shown, required this.over, required this.stillAfter, required this.editing});
  final SupplierPaymentInput input;
  final double amount;
  final String shown;

  /// Amount above what is owed (>0 = kept as advance).
  final double over;

  /// Still to pay after this payment (never below 0).
  final double stillAfter;
  final bool editing;
  @override
  List<Object?> get props => [input.supplier, input.amount, input.date, input.note, amount, shown, over, stillAfter, editing];
}

class SupplierPayState extends Equatable {
  const SupplierPayState({
    required this.ledger,
    required this.editing,
    required this.fixed,
    required this.sel,
    required this.name,
    required this.amount,
    required this.date,
    required this.note,
    this.error,
  });

  final List<SupplierRow> ledger;

  /// The payment being edited (null = a new one).
  final SupplierPayment? editing;

  /// Name given by the link / edit: no picker, name is a heading.
  final bool fixed;

  /// Picker: '' none, [newSupplierValue] typing a new name, else a supplier key.
  final String sel;
  final String name;
  final String amount;
  final String date;
  final String note;

  /// English i18n key (validation).
  final String? error;

  SupplierRow? get cur {
    final k = supKey(name);
    for (final x in ledger) {
      if (x.key == k) return x;
    }
    return null;
  }

  /// What is owed before this payment (an edited payment counts as unpaid).
  double get owed => cur != null ? r2(cur!.credit - cur!.paid + (editing?.amount ?? 0)) : 0;
  String get shown => cur != null
      ? cur!.name
      : (() {
          final n = jsTrim(name);
          return n.length > 60 ? n.substring(0, 60) : n;
        })();

  double get liveAmount => parseNum(amount);
  bool get liveOk => liveAmount.isFinite && liveAmount > 0;
  double get liveLeft => liveOk ? r2(owed - liveAmount) : 0;

  /// Show the due / advance card.
  bool get showSummary => (fixed || sel.isNotEmpty) && shown.isNotEmpty;

  /// Suppliers sorted by name for the picker.
  List<SupplierRow> get pickerList => [...ledger]..sort((a, b) => jsLocaleCompare(a.name, b.name));

  SupplierPayState copyWith({List<SupplierRow>? ledger, String? sel, String? name, String? amount, String? date, String? note, Object? error = _keep}) => SupplierPayState(
    ledger: ledger ?? this.ledger,
    editing: editing,
    fixed: fixed,
    sel: sel ?? this.sel,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    note: note ?? this.note,
    error: identical(error, _keep) ? this.error : error as String?,
  );

  @override
  List<Object?> get props => [ledger.length, ledger.map((e) => e.still).join(','), editing, fixed, sel, name, amount, date, note, error];
}

const Object _keep = Object();

/// Form of `/add/pay-supplier` (web `SupPayForm`): pick / name a supplier,
/// amount (extra = advance), date, note.
class SupplierPayCubit extends Cubit<SupplierPayState> {
  SupplierPayCubit(this._repo, {String? supplier, String? paymentId}) : super(_init(_repo.state, supplier, paymentId)) {
    _sub = _repo.stream.listen((s) => emit(state.copyWith(ledger: supplierLedger(s))));
  }

  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;

  static SupplierPayState _init(AppState s, String? supplier, String? paymentId) {
    final led = supplierLedger(s);
    final pay = paymentId == null ? null : s.supplierPayments.where((x) => x.id == paymentId).firstOrNull;
    final name = pay != null ? pay.supplier : (supplier ?? '');
    final cur = led.where((x) => x.key == supKey(name)).firstOrNull;
    return SupplierPayState(
      ledger: led,
      editing: pay,
      fixed: pay != null || (supplier != null && supplier.isNotEmpty),
      sel: '',
      name: name,
      amount: pay != null ? jsString(pay.amount) : (cur != null && cur.still > 0 ? jsString(cur.still) : ''),
      date: pay?.date ?? todayStr(),
      note: pay?.note ?? '',
    );
  }

  /// Supplier picker changed (web `pickSup`).
  void pick(String v) {
    if (v == newSupplierValue || v.isEmpty) {
      emit(state.copyWith(sel: v, name: '', amount: '', error: null));
      return;
    }
    final x = state.ledger.where((y) => y.key == v).firstOrNull;
    if (x != null) {
      emit(state.copyWith(sel: v, name: x.name, amount: x.still > 0 ? jsString(x.still) : '', error: null));
    } else {
      emit(state.copyWith(sel: v, error: null));
    }
  }

  void setName(String v) => emit(state.copyWith(name: v, error: null));
  void setAmount(String v) => emit(state.copyWith(amount: v, error: null));
  void setDate(String v) => emit(state.copyWith(date: v, error: null));
  void setNote(String v) => emit(state.copyWith(note: v));

  /// Validates like the web; returns what to confirm, or null with the error set.
  SupplierConfirm? prepare() {
    final s = state;
    if (s.shown.isEmpty) {
      emit(s.copyWith(error: 'Enter the shop / supplier name.'));
      return null;
    }
    final a = parseNum(s.amount);
    if (!(a > 0)) {
      emit(s.copyWith(error: 'Enter an amount greater than 0.'));
      return null;
    }
    if (s.date.isEmpty) {
      emit(s.copyWith(error: 'Pick a date.'));
      return null;
    }
    final amount = r2(a);
    final over = r2(amount - s.owed);
    final left = r2(s.owed - amount);
    return SupplierConfirm(
      input: SupplierPaymentInput(supplier: s.shown, amount: s.amount, date: s.date, note: s.note),
      amount: amount,
      shown: s.shown,
      over: over,
      stillAfter: left > 0 ? left : 0,
      editing: s.editing != null,
    );
  }

  void showError(String key) => emit(state.copyWith(error: key));

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
