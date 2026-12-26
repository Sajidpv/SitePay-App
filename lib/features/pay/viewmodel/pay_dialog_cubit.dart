import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/js_compat.dart';
import '../../../core/utils/number_format.dart';
import '../../../domain/wages.dart';
import 'to_pay_cubit.dart';

/// What the confirmation shows (web `PayDialog.go`).
class PayConfirm extends Equatable {
  const PayConfirm({required this.paid, required this.rest, this.bonus = 0, this.bonusOnly = false});

  /// Wages paid now (without the bonus).
  final double paid;
  final double bonus;

  /// Only a bonus is given; no days are marked paid.
  final bool bonusOnly;

  /// `due - paid`: >0 stays due, <0 kept as advance, 0 clears everything.
  final double rest;
  @override
  List<Object?> get props => [paid, rest, bonus, bonusOnly];
}

class PayDialogState extends Equatable {
  const PayDialogState({required this.target, required this.amount, this.error, this.bonus = '', this.bonusNote = '', this.bonusSiteId = '', this.bonusError, this.sites = const []});
  final PayTarget target;
  final String amount;

  /// English i18n key.
  final String? error;

  /// Bonus / extra on top of the wages ('' = none), its note and the site it is
  /// a cost of ('' = general).
  final String bonus;
  final String bonusNote;
  final String bonusSiteId;
  final String? bonusError;

  /// Sites the bonus can be booked on: (id, name).
  final List<(String, String)> sites;

  double get bonusValue => bonus.trim().isEmpty ? 0 : parseNum(bonus);
  bool get hasBonus => bonusOk(bonusValue) && bonusValue > 0;

  /// The wage amount is empty / 0 and a bonus is typed: pay the bonus alone.
  bool get bonusOnly => hasBonus && isBonusOnlyPay(g, amount.trim().isEmpty ? 0 : value, bonusValue);

  /// Wages + bonus, null while the amounts are invalid or there is no bonus.
  double? get handOver => !hasBonus
      ? null
      : bonusOnly
      ? r2(bonusValue)
      : ok
      ? r2(value + bonusValue)
      : null;

  PayGroup get g => target.group;
  double get toPay => math.max(0, g.due);
  double get value => parseNum(amount);
  bool get ok => payAmountOk(g, value);

  /// Balance after paying (`due - v`), null while the amount is invalid.
  double? get left => ok ? r2(g.due - value) : null;

  /// The amount equals the full due ("Full" chip on).
  bool get isFull => ok && r2(value) == toPay;

  PayDialogState copyWith({String? amount, Object? error = _keep, String? bonus, String? bonusNote, String? bonusSiteId, Object? bonusError = _keep}) => PayDialogState(
    target: target,
    amount: amount ?? this.amount,
    error: identical(error, _keep) ? this.error : error as String?,
    bonus: bonus ?? this.bonus,
    bonusNote: bonusNote ?? this.bonusNote,
    bonusSiteId: bonusSiteId ?? this.bonusSiteId,
    bonusError: identical(bonusError, _keep) ? this.bonusError : bonusError as String?,
    sites: sites,
  );

  @override
  List<Object?> get props => [target, amount, error, bonus, bonusNote, bonusSiteId, bonusError, sites];
}

const Object _keep = Object();

/// State of the "Mark as paid?" amount form (full / partial / extra).
class PayDialogCubit extends Cubit<PayDialogState> {
  PayDialogCubit(PayTarget target, {List<(String, String)> sites = const []})
    : super(PayDialogState(target: target, amount: target.partial ? '' : jsString(math.max(0.0, target.group.due)), sites: sites));

  void setAmount(String v) => emit(state.copyWith(amount: v, error: null));
  void full() => emit(state.copyWith(amount: jsString(state.toPay), error: null));
  void setBonus(String v) => emit(state.copyWith(bonus: v, bonusError: null, error: null));
  void setBonusNote(String v) => emit(state.copyWith(bonusNote: v));
  void setBonusSite(String v) => emit(state.copyWith(bonusSiteId: v));
  void partial() => emit(state.copyWith(amount: '', error: null));

  /// Validates; returns what to confirm or null (and shows the error).
  PayConfirm? prepare() {
    if (!bonusOk(state.bonusValue)) {
      emit(state.copyWith(bonusError: 'Enter a bonus of 0 or more (up to 1,000,000,000).'));
      return null;
    }
    final bonus = r2(state.bonusValue);
    if (state.bonusOnly) return PayConfirm(paid: 0, rest: 0, bonus: bonus, bonusOnly: true);
    if (!state.ok) {
      emit(state.copyWith(error: 'Enter an amount more than 0 (up to 1,000,000,000).'));
      return null;
    }
    final paid = r2(state.value);
    return PayConfirm(paid: paid, rest: r2(state.g.due - paid), bonus: bonus);
  }
}
