import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/dates.dart';
import '../../../platform/install_service.dart';

enum InstallMode {
  /// Nothing to show (installed, dismissed today, not web …).
  hidden,

  /// The browser can show its own install dialog.
  prompt,

  /// Show the manual steps ("How to install").
  howTo,
}

class InstallState extends Equatable {
  const InstallState(this.mode, {this.ios = false});
  final InstallMode mode;
  final bool ios;
  @override
  List<Object?> get props => [mode, ios];
}

/// Web "Install SitePay" banner logic (web `InstallBanner`): hidden when
/// installed / standalone / dismissed today; the browser prompt when we hold
/// one; iPhone Safari → how-to immediately; other browsers → how-to after
/// [lateAfter] (Chrome sends its event a moment after load).
class InstallCubit extends Cubit<InstallState> {
  InstallCubit(this._svc, this._store, {Duration lateAfter = const Duration(milliseconds: 2500)}) : super(const InstallState(InstallMode.hidden)) {
    if (!_svc.supported) return;
    _sub = _svc.changes.listen((_) => _recompute());
    _timer = Timer(lateAfter, () {
      _late = true;
      _recompute();
    });
    _recompute();
  }

  final InstallService _svc;
  final KeyValueStore _store;
  StreamSubscription<void>? _sub;
  Timer? _timer;
  bool _late = false;

  void _recompute() {
    if (isClosed) return;
    final installed = _store.getString(StorageKeys.installed) == '1';
    final dismissed = _store.getString(StorageKeys.installDismissed) == todayStr();
    if (installed || dismissed || _svc.isStandalone) {
      emit(const InstallState(InstallMode.hidden));
    } else if (_svc.canPrompt) {
      emit(const InstallState(InstallMode.prompt));
    } else if (_svc.isIOS || _late) {
      emit(InstallState(InstallMode.howTo, ios: _svc.isIOS));
    } else {
      emit(const InstallState(InstallMode.hidden));
    }
  }

  Future<void> install() async {
    final ok = await _svc.prompt();
    if (!ok) {
      await dismissToday();
    } else {
      _recompute();
    }
  }

  /// "Not now": hide until tomorrow.
  Future<void> dismissToday() async {
    await _store.setString(StorageKeys.installDismissed, todayStr());
    _recompute();
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    _sub?.cancel();
    return super.close();
  }
}
