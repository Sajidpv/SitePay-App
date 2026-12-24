import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/dates.dart';

class AddAttendanceState extends Equatable {
  const AddAttendanceState({this.empId = '', required this.date, this.siteId = ''});
  final String empId;
  final String date;

  /// "Site" of the add sheet ('' = No site) - plays the role of the Day
  /// view's "Site for new ticks" for the card shown in the sheet.
  final String siteId;

  AddAttendanceState copyWith({String? empId, String? date, String? siteId}) =>
      AddAttendanceState(empId: empId ?? this.empId, date: date ?? this.date, siteId: siteId ?? this.siteId);

  @override
  List<Object?> get props => [empId, date, siteId];
}

/// Employee + date + site pickers of the "Add attendance" sheet. The card
/// below the pickers is the normal attendance card driven by [AttendanceBloc].
class AddAttendanceCubit extends Cubit<AddAttendanceState> {
  AddAttendanceCubit({required String date, String siteId = ''}) : super(AddAttendanceState(date: date, siteId: siteId));

  void selectEmployee(String id) => emit(state.copyWith(empId: id));
  void setDate(String d) {
    if (dateOk(d)) emit(state.copyWith(date: d));
  }

  void setSite(String id) => emit(state.copyWith(siteId: id));
}
