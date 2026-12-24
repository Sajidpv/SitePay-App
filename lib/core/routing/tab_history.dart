import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'routes.dart';

class TabHistoryState extends Equatable {
  const TabHistoryState({this.current = AppTab.home, this.history = const []});
  final AppTab current;

  /// Tabs visited before [current], oldest first (Home clears it).
  final List<AppTab> history;

  @override
  List<Object?> get props => [current, history];
}

/// The web app's tab back-stack, as a Cubit.
///
/// * Opening a tab pushes the tab you came from; opening Home clears the stack.
/// * [back] returns the tab to go back to (previous tab, else Home) or `null`
///   when already on Home (→ the "press back again to exit" logic of the shell).
class TabHistoryCubit extends Cubit<TabHistoryState> {
  TabHistoryCubit() : super(const TabHistoryState());

  bool _fromBack = false;
  Timer? _exitTimer;

  /// "Press back again to exit": the first call arms a 2 s window and returns
  /// false; a second call inside the window returns true (exit now).
  bool exitTap({Duration window = const Duration(seconds: 2)}) {
    if (_exitTimer?.isActive ?? false) {
      _exitTimer!.cancel();
      return true;
    }
    _exitTimer = Timer(window, () {});
    return false;
  }

  @override
  Future<void> close() {
    _exitTimer?.cancel();
    return super.close();
  }

  /// Call with the current location path whenever it changes.
  void onLocation(String path) {
    final tab = Routes.tabOf(path);
    if (tab == null || tab == state.current) return;
    if (_fromBack) {
      _fromBack = false;
      emit(TabHistoryState(current: tab, history: state.history));
      return;
    }
    emit(TabHistoryState(current: tab, history: tab == AppTab.home ? const [] : [...state.history, state.current]));
  }

  /// The tab that Back should show, or null (already Home, nothing to go back to).
  AppTab? back() {
    if (state.history.isNotEmpty) {
      final h = [...state.history];
      final target = h.removeLast();
      _fromBack = true;
      emit(TabHistoryState(current: state.current, history: h));
      return target;
    }
    if (state.current != AppTab.home) {
      _fromBack = true;
      emit(TabHistoryState(current: state.current, history: const []));
      return AppTab.home;
    }
    return null;
  }
}
