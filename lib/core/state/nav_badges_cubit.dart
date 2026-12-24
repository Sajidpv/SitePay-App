import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/sitepay_repository.dart';
import '../../domain/home.dart';

class NavBadgesState extends Equatable {
  const NavBadgesState({this.unmarked = 0, this.payN = 0});

  /// Attendance tab: active staff not marked present/absent today.
  final int unmarked;

  /// Pay tab: people with wages due + shops with money due.
  final int payN;

  @override
  List<Object?> get props => [unmarked, payN];
}

/// Counters on the bottom nav (domain `navBadges`). Recomputed on every data
/// change and once a minute (the date rolls over at midnight).
class NavBadgesCubit extends Cubit<NavBadgesState> {
  NavBadgesCubit(this._repo, {Duration tick = const Duration(minutes: 1)}) : super(_of(_repo)) {
    _sub = _repo.stream.listen((_) => _refresh());
    _timer = Timer.periodic(tick, (_) => _refresh());
  }
  final SitePayRepository _repo;
  late final StreamSubscription<Object?> _sub;
  late final Timer _timer;

  static NavBadgesState _of(SitePayRepository r) {
    final b = navBadges(r.state);
    return NavBadgesState(unmarked: b.unmarked, payN: b.payN);
  }

  void _refresh() => emit(_of(_repo));

  @override
  Future<void> close() async {
    _timer.cancel();
    await _sub.cancel();
    return super.close();
  }
}
