import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/money.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/figures.dart';
import '../../../domain/inputs.dart';
import '../../../domain/suppliers.dart';
import 'site_data.dart';

class ExpenseFormState extends Equatable {
  const ExpenseFormState({
    this.siteId = '',
    this.category = 'material',
    this.amount = '',
    this.date = '',
    this.note = '',
    this.supplier = '',
    this.payMode = 'cash',
    this.manualBillable,
    this.error,
    this.saved = false,
    this.sites = const [],
    this.suppliers = const [],
    this.hasSite = false,
    this.billable = false,
    this.hint = '',
    this.siteLocked = false,
  });

  /// '' = General (no site).
  final String siteId;
  final String category;
  final String amount;
  final String date;
  final String note;
  final String supplier;

  /// `cash` | `credit`
  final String payMode;

  /// The user's own choice of "Charge to client" (null = follow the default).
  final bool? manualBillable;
  final String? error;
  final bool saved;
  final List<(String, String)> sites;

  /// Known shop names (sorted) for the picker.
  final List<String> suppliers;
  final bool hasSite;

  /// Effective "Charge to client" (manual choice or the default).
  final bool billable;
  final String hint;
  final bool siteLocked;

  /// Known shops that match what was typed (all when empty), max 8.
  List<String> get supplierSuggestions {
    final q = supKey(supplier);
    final l = suppliers.where((n) => q.isEmpty || supKey(n).contains(q)).where((n) => supKey(n) != q).take(8);
    return l.toList();
  }

  ExpenseFormState copyWith({
    String? siteId,
    String? category,
    String? amount,
    String? date,
    String? note,
    String? supplier,
    String? payMode,
    Object? manualBillable = _k,
    Object? error = _k,
    bool? saved,
    bool? hasSite,
    bool? billable,
    String? hint,
  }) => ExpenseFormState(
    siteId: siteId ?? this.siteId,
    category: category ?? this.category,
    amount: amount ?? this.amount,
    date: date ?? this.date,
    note: note ?? this.note,
    supplier: supplier ?? this.supplier,
    payMode: payMode ?? this.payMode,
    manualBillable: manualBillable == _k ? this.manualBillable : manualBillable as bool?,
    error: error == _k ? this.error : error as String?,
    saved: saved ?? this.saved,
    sites: sites,
    suppliers: suppliers,
    hasSite: hasSite ?? this.hasSite,
    billable: billable ?? this.billable,
    hint: hint ?? this.hint,
    siteLocked: siteLocked,
  );

  @override
  List<Object?> get props => [siteId, category, amount, date, note, supplier, payMode, manualBillable, error, saved, sites, suppliers, hasSite, billable, hint, siteLocked];
}

const Object _k = Object();

/// "Add expense" sheet (web `ExpenseForm`): site (or General), category,
/// amount, date, note, shop / supplier, cash vs credit, and whether the client
/// pays it back ("Charge to client"). Add and edit.
class ExpenseFormCubit extends Cubit<ExpenseFormState> {
  ExpenseFormCubit._(this._repo, this.editing, ExpenseFormState s) : super(s);

  factory ExpenseFormCubit(SitePayRepository repo, {String? siteId, String? expenseId, bool lockSite = false}) {
    final s = repo.state;
    Expense? exp;
    if (expenseId != null) {
      for (final e in s.expenses) {
        if (e.id == expenseId) exp = e;
      }
    }
    final sid = exp != null ? (exp.siteId ?? '') : ((siteId != null && s.siteById(siteId) != null) ? siteId : '');
    final names = supplierLedger(s).map((x) => x.name).toList()..sort(jsLocaleCompare);
    final c = ExpenseFormCubit._(
      repo,
      exp,
      ExpenseFormState(
        siteId: sid,
        category: exp?.category ?? 'material',
        amount: exp != null ? plainNum(exp.amount) : '',
        date: exp?.date ?? todayStr(),
        note: exp?.note ?? '',
        supplier: exp?.supplier ?? '',
        payMode: exp != null ? expPay(exp) : 'cash',
        manualBillable: exp?.billable,
        sites: [for (final x in s.sites) (x.id, siteTag(x))],
        suppliers: names,
        siteLocked: lockSite && exp == null,
      ),
    );
    c._derive();
    return c;
  }

  final SitePayRepository _repo;
  final Expense? editing;

  /// Web: changing site or category forgets a manual billable choice (new expense only).
  void _reset(ExpenseFormState s) => emit(editing == null ? s.copyWith(manualBillable: null) : s);

  void setSite(String id) {
    _reset(state.copyWith(siteId: id, error: null));
    _derive();
  }

  void setCategory(String c) {
    _reset(state.copyWith(category: c, error: null));
    _derive();
  }

  void setAmount(String v) => emit(state.copyWith(amount: v, error: null));
  void setDate(String v) => emit(state.copyWith(date: v, error: null));
  void setNote(String v) => emit(state.copyWith(note: v));
  void setSupplier(String v) => emit(state.copyWith(supplier: v, error: null));
  void setPayMode(String m) => emit(state.copyWith(payMode: m, error: null));

  void setBillable(bool v) {
    emit(state.copyWith(manualBillable: v));
    _derive();
  }

  void _derive() {
    final st = state.siteId.isEmpty ? null : _repo.state.siteById(state.siteId);
    final auto = defaultBillable(state.category, st);
    final bill = st == null ? false : (state.manualBillable ?? auto);
    final String hint;
    if (st == null) {
      hint = t('General expenses (no site) are always your cost.');
    } else if (state.category == 'material') {
      hint = st.matIncluded
          ? t("Materials are included in this site's contract price, so the default is Included in contract (our cost).")
          : t("Materials are not included in this site's contract price, so the default is Charge to client.");
    } else {
      hint = t('Default for {cat} is Included in contract (our cost). Switch it if the client should pay.', {'cat': t(ExpCat.labelEn[state.category] ?? 'Other').toLowerCase()});
    }
    emit(state.copyWith(hasSite: st != null, billable: bill, hint: hint));
  }

  bool save() {
    final input = ExpenseInput(
      siteId: state.siteId.isEmpty ? null : state.siteId,
      category: state.category,
      amount: state.amount,
      date: state.date,
      note: state.note,
      billable: state.billable,
      supplier: state.supplier,
      payMode: state.payMode,
    );
    final r = editing != null ? _repo.editExpense(editing!.id, input) : _repo.addExpense(input);
    if (!r.isOk) {
      emit(state.copyWith(error: r.error));
      return false;
    }
    emit(state.copyWith(saved: true, error: null));
    return true;
  }
}
