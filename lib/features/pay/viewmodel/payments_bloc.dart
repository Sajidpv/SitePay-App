import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/inputs.dart';
import '../../../domain/wages.dart';

sealed class PaymentsEvent extends Equatable {
  const PaymentsEvent();
  @override
  List<Object?> get props => [];
}

/// Record a wage payment of [amount] for the days of [group] (web `PayDialog.markPaid`).
class WagePayRequested extends PaymentsEvent {
  const WagePayRequested(this.group, this.amount, {this.siteIds = const [], this.note = '', this.bonus = 0, this.bonusNote = '', this.bonusSiteId});
  final PayGroup group;
  final double amount;
  final List<String> siteIds;
  final String note;

  /// Bonus on top of [amount] and the site it is a cost of (null = general).
  final double bonus;
  final String bonusNote;
  final String? bonusSiteId;
  @override
  List<Object?> get props => [group, amount, siteIds, note, bonus, bonusNote, bonusSiteId];
}

/// Undo one wage payment (days become unpaid again).
class PayoutUndoRequested extends PaymentsEvent {
  const PayoutUndoRequested(this.payoutId);
  final String payoutId;
  @override
  List<Object?> get props => [payoutId];
}

/// Pay a supplier (or save changes to [editId]).
class SupplierPayRequested extends PaymentsEvent {
  const SupplierPayRequested(this.input, {this.editId});
  final SupplierPaymentInput input;
  final String? editId;
  @override
  List<Object?> get props => [input.supplier, input.amount, input.date, input.note, editId];
}

class SupplierPaymentDeleteRequested extends PaymentsEvent {
  const SupplierPaymentDeleteRequested(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

enum PaymentsKind { wagePaid, undone, supplierPaid, supplierEdited, supplierDeleted }

/// Outcome of the last write: [seq] changes on every outcome so listeners fire
/// even for two equal results in a row.
class PaymentsState extends Equatable {
  const PaymentsState({this.seq = 0, this.kind, this.error, this.errorVars});
  final int seq;
  final PaymentsKind? kind;

  /// English i18n key of the validation error (null = success).
  final String? error;
  final Map<String, Object?>? errorVars;

  bool get ok => kind != null && error == null;
  bool get failed => error != null;

  @override
  List<Object?> get props => [seq, kind, error];
}

/// All payment writes of the Pay feature (wages, undo, suppliers). Every write
/// goes through the repository use-cases, so validation texts and accounting
/// equal the web app.
class PaymentsBloc extends Bloc<PaymentsEvent, PaymentsState> {
  PaymentsBloc(this._repo) : super(const PaymentsState()) {
    on<WagePayRequested>((e, emit) {
      final r = _repo.markPaid(e.group, e.amount, siteIds: e.siteIds, note: e.note, bonus: e.bonus, bonusNote: e.bonusNote, bonusSiteId: e.bonusSiteId);
      emit(_out(PaymentsKind.wagePaid, r.error, r.errorVars));
    });
    on<PayoutUndoRequested>((e, emit) {
      _repo.undoPayout(e.payoutId);
      emit(_out(PaymentsKind.undone, null, null));
    });
    on<SupplierPayRequested>((e, emit) {
      final r = e.editId == null ? _repo.addSupplierPayment(e.input) : _repo.editSupplierPayment(e.editId!, e.input);
      emit(_out(e.editId == null ? PaymentsKind.supplierPaid : PaymentsKind.supplierEdited, r.error, r.errorVars));
    });
    on<SupplierPaymentDeleteRequested>((e, emit) {
      _repo.deleteSupplierPayment(e.id);
      emit(_out(PaymentsKind.supplierDeleted, null, null));
    });
  }

  final SitePayRepository _repo;

  PaymentsState _out(PaymentsKind k, String? err, Map<String, Object?>? vars) => PaymentsState(seq: state.seq + 1, kind: k, error: err, errorVars: vars);
}
