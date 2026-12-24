import 'package:flutter_bloc/flutter_bloc.dart';

/// Tiny Cubit for ephemeral view state (a selected tab, a picker's choice).
/// Keeps the "no setState" rule for sheets that need a little local state.
class ValueCubit<T> extends Cubit<T> {
  ValueCubit(super.initial);
  void set(T v) => emit(v);
}
