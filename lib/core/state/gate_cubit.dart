import 'package:flutter_bloc/flutter_bloc.dart';

/// Session flags that guards read (`app_router.dart`). `true` = the user
/// accepted to continue with empty data after the saved data turned out to be
/// unreadable (403 `corrupt` gate).
class CorruptGateCubit extends Cubit<bool> {
  CorruptGateCubit() : super(false);
  void acknowledge() => emit(true);
}
