import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../platform/update_service.dart';

/// `true` while a new build is waiting and the banner "New version available – Reload" should show.
/// [dismiss] hides it for this session (the next update shows it again); [reload] activates the new build.
class AppUpdateCubit extends Cubit<bool> {
  AppUpdateCubit(this._service) : super(_service.isUpdateReady) {
    _sub = _service.updateReady.listen((ready) {
      if (ready && !_dismissed) emit(true);
      if (!ready) emit(false);
    });
  }

  final UpdateService _service;
  late final StreamSubscription<bool> _sub;
  bool _dismissed = false;

  void dismiss() {
    _dismissed = true;
    emit(false);
  }

  void reload() => _service.applyUpdate();

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
