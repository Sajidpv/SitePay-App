import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';

/// Pending dates of the "Custom" period (web `PeriodSheet`): applied only when valid.
class PeriodSheetState extends Equatable {
  const PeriodSheetState({required this.custom, required this.from, required this.to});
  final bool custom;
  final String from;
  final String to;

  /// Both dates set and `from <= to`.
  bool get valid => from.isNotEmpty && to.isNotEmpty && from.compareTo(to) <= 0;

  /// Custom mode with an invalid range: "Not applied yet".
  bool get bad => custom && !valid;

  @override
  List<Object?> get props => [custom, from, to];
}

class PeriodSheetCubit extends Cubit<PeriodSheetState> {
  PeriodSheetCubit({required String period, String from = '', String to = ''})
    : super(PeriodSheetState(custom: period == 'custom', from: from.isNotEmpty ? from : addDays(todayStr(), -6), to: to.isNotEmpty ? to : todayStr()));

  void chooseCustom() => emit(PeriodSheetState(custom: true, from: state.from, to: state.to));
  void setFrom(String v) => emit(PeriodSheetState(custom: true, from: v, to: state.to));
  void setTo(String v) => emit(PeriodSheetState(custom: true, from: state.from, to: v));
}
