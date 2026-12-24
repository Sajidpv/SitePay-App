import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/sitepay_repository.dart';

/// `true` when the last write to storage failed: show the banner
/// "Data not saved on this device — use Backup".
class SaveStatusCubit extends Cubit<bool> {
  SaveStatusCubit(SitePayRepository repo) : super(repo.saveFailed) {
    _sub = repo.saveFailedStream.listen(emit);
  }
  late final StreamSubscription<bool> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
