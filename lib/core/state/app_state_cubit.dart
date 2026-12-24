import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_state.dart';
import '../../data/repositories/sitepay_repository.dart';

/// Mirrors the repository's [AppState] stream as a Cubit, so any widget can
/// `context.select((AppStateCubit c) => ...)` / `BlocSelector`.
///
/// Feature ViewModels (Bloc/Cubit) should NOT depend on this cubit; they take
/// the [SitePayRepository], emit `repo.state` first and then listen to
/// `repo.stream` (see ARCHITECTURE.md, "Writing a feature Bloc").
class AppStateCubit extends Cubit<AppState> {
  AppStateCubit(this.repository) : super(repository.state) {
    _sub = repository.stream.listen(emit);
  }

  final SitePayRepository repository;
  late final StreamSubscription<AppState> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
