import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../domain/wages.dart';
import 'to_pay_cubit.dart';

/// What the confirmation shows (web `PayDialog.go`).
class PayConfirm extends Equatable {
  const PayConfirm({required this.paid, required this.rest});
  final double paid;

  /// `due - paid`: >0 stays due, <0 kept as advance, 0 clears everything.
  final double rest;
  @override
  List<Object?> get props => [paid, rest];
}

class PayDialogState extends Equatable {
  const PayDialogState({required this.target, required this.amount, this.error});
  final PayTarget target;
  final String amount;

  /// English i18n key.
  final String? error;

  PayGroup get g => target.group;
  double get toPay => math.max(0, g.due);
  double get value => parseNum(amount);
  bool get ok => payAmountOk(g, value);

  /// Balance after paying (`due - v`), null while the amount is invalid.
  double? get left => ok ? r2(g.due - value) : null;

  /// The amount equals the full due ("Full" chip on).
  bool get isFull => ok && r2(value) == toPay;

  PayDialogState copyWith({String? amount, Object? error = _keep}) =>
      PayDialogState(target: target, amount: amount ?? this.amount, error: identical(error, _keep) ? this.error : error as String?);

  @override
  List<Object?> get props => [target, amount, error];
}

const Object _keep = Object();

/// State of the "Mark as paid?" amount form (full / partial / extra).
class PayDialogCubit extends Cubit<PayDialogState> {
  PayDialogCubit(PayTarget target) : super(PayDialogState(target: target, amount: target.partial ? '' : jsString(math.max(0.0, target.group.due))));

  void setAmount(String v) => emit(state.copyWith(amount: v, error: null));
  void full() => emit(state.copyWith(amount: jsString(state.toPay), error: null));
  void partial() => emit(state.copyWith(amount: '', error: null));

  /// Validates; returns what to confirm or null (and shows the error).
  PayConfirm? prepare() {
    if (!state.ok) {
      emit(state.copyWith(error: 'Enter an amount more than 0 (up to 1,000,000,000).'));
      return null;
    }
    final paid = r2(state.value);
    return PayConfirm(paid: paid, rest: r2(state.g.due - paid));
  }
}
