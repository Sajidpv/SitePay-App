import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/state/app_update_cubit.dart';
import 'package:sitepay/platform/update_service.dart';

class _FakeUpdate implements UpdateService {
  final ctrl = StreamController<bool>.broadcast();
  bool ready = false;
  int applied = 0;
  @override
  Stream<bool> get updateReady => ctrl.stream;
  @override
  bool get isUpdateReady => ready;
  @override
  void applyUpdate() => applied++;
  @override
  void checkNow() {}
}

void main() {
  test('banner shows when a build waits, dismiss hides it, reload applies', () async {
    final f = _FakeUpdate();
    final c = AppUpdateCubit(f);
    expect(c.state, false);
    f.ctrl.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(c.state, true);
    c.reload();
    expect(f.applied, 1);
    c.dismiss();
    expect(c.state, false);
    f.ctrl.add(true); // same session, dismissed: stays hidden
    await Future<void>.delayed(Duration.zero);
    expect(c.state, false);
    await c.close();
  });

  test('already waiting at start-up (event fired before the app listened)', () async {
    final f = _FakeUpdate()..ready = true;
    final c = AppUpdateCubit(f);
    expect(c.state, true);
    await c.close();
  });
}
