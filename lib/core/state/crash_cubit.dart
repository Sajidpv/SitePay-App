import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CrashState extends Equatable {
  const CrashState({this.error, this.showRaw = false, this.confirmReset = false, this.message = ''});

  /// Non-null = the app crashed while building and the error screen is shown.
  final Object? error;
  final bool showRaw;

  /// First tap on "Reset app" done, waiting for the second.
  final bool confirmReset;

  /// English key of a status line ("Backup saved").
  final String message;

  bool get crashed => error != null;

  CrashState copyWith({bool? showRaw, bool? confirmReset, String? message}) =>
      CrashState(error: error, showRaw: showRaw ?? this.showRaw, confirmReset: confirmReset ?? this.confirmReset, message: message ?? this.message);

  @override
  List<Object?> get props => [error, showRaw, confirmReset, message];
}

/// App-level error boundary (web `ErrorBoundary`).
///
/// * [installGlobalHandlers] hooks `FlutterError.onError`,
///   `PlatformDispatcher.onError` and `ErrorWidget.builder`.
/// * A widget that throws while **building** shows a calm inline placeholder
///   and switches the whole app to the error screen (copy my data / download
///   backup / try again / two-step reset).
/// * Uncaught async errors are logged (never blank the app).
class CrashCubit extends Cubit<CrashState> {
  CrashCubit() : super(const CrashState());

  /// Last error reported by any handler (for diagnostics / tests).
  Object? lastError;

  void report(Object error) {
    lastError = error;
    if (!state.crashed) emit(CrashState(error: error));
  }

  void dismiss() => emit(const CrashState());
  void showRaw() => emit(state.copyWith(showRaw: true));
  void setMessage(String m) => emit(state.copyWith(message: m));

  /// First call arms, second call returns true (caller erases + reloads).
  bool armOrConfirmReset() {
    if (!state.confirmReset) {
      emit(state.copyWith(confirmReset: true));
      return false;
    }
    return true;
  }

  /// Wire the three global hooks to [cubit].
  static void installGlobalHandlers(CrashCubit cubit) {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      cubit.lastError = details.exception;
      if (previous != null) {
        previous(details);
      } else {
        FlutterError.presentError(details);
      }
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      cubit.lastError = error;
      debugPrint('Uncaught async error: $error');
      return true; // handled: do not kill the app
    };
    ErrorWidget.builder = (details) {
      // Called when a build() throws. Switch to the error screen after the frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => cubit.report(details.exception));
      return const _InlineError();
    };
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
