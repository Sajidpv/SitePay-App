import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/home.dart';
import '../../../platform/backup_service.dart';
import '../../../platform/file_service.dart';

/// A one-shot message for the view to toast (English `t()` key).
class HomeNotice extends Equatable {
  const HomeNotice(this.id, this.text, {this.error = false});
  final int id;
  final String text;
  final bool error;
  @override
  List<Object?> get props => [id, text, error];
}

/// Everything the Home screen shows, derived by the pure `domain/home.dart`.
class HomeState extends Equatable {
  const HomeState({
    required this.rev,
    required this.range,
    required this.span,
    required this.collapsed,
    required this.summary,
    required this.today,
    required this.data,
    required this.badges,
    required this.reminder,
    required this.hasAny,
    required this.hasSummary,
    required this.hasStaff,
    this.busy = false,
    this.notice,
  });

  /// Bumped on every data change (the derived objects are not Equatable).
  final int rev;

  /// `month` | `all`
  final String range;

  /// 7 | 30 (labour per day chart)
  final int span;
  final bool collapsed;
  final HomeSummaryData summary;
  final TodayData today;
  final HomeData data;
  final NavBadges badges;
  final BackupReminder? reminder;

  /// Any site or employee exists (else: the "Your overview will appear here" card).
  final bool hasAny;

  /// The summary card shows only when there are sites or staff.
  final bool hasSummary;

  /// Any employee exists (Today card prompt).
  final bool hasStaff;
  final bool busy;
  final HomeNotice? notice;

  bool get month => range != 'all';

  /// Labour per day for the chosen span.
  List<DayCost> get days => span == 7 ? data.days30.sublist(23) : data.days30;

  HomeState copyWith({String? range, int? span, bool? collapsed, bool? busy, HomeNotice? notice, bool clearNotice = false}) => HomeState(
    rev: rev,
    range: range ?? this.range,
    span: span ?? this.span,
    collapsed: collapsed ?? this.collapsed,
    summary: summary,
    today: today,
    data: data,
    badges: badges,
    reminder: reminder,
    hasAny: hasAny,
    hasSummary: hasSummary,
    hasStaff: hasStaff,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : (notice ?? this.notice),
  );

  @override
  List<Object?> get props => [rev, range, span, collapsed, busy, notice, reminder == null ? null : (reminder!.never, reminder!.night)];
}

/// View-model of the Home tab (MVVM): listens to the repository, recomputes the
/// derived figures and exposes the actions (range, span, back up now, later).
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repo, this._backup, {String range = 'month'}) : super(_build(_repo, 0, range, 7, false)) {
    _s1 = _repo.stream.listen((_) => _refresh());
    _s2 = _repo.metaStream.listen((_) => _refresh());
  }

  final SitePayRepository _repo;
  final BackupService _backup;
  late final StreamSubscription<AppState> _s1;
  late final StreamSubscription<void> _s2;
  int _rev = 0;
  int _noticeId = 0;

  static HomeState _build(SitePayRepository r, int rev, String range, int span, bool collapsed) {
    final s = r.state;
    return HomeState(
      rev: rev,
      range: range,
      span: span,
      collapsed: collapsed,
      summary: homeSummary(s, range: range),
      today: todayData(s),
      data: homeData(s, range: range),
      badges: navBadges(s),
      reminder: r.backupReminder(),
      hasAny: s.sites.length + s.employees.length > 0,
      hasSummary: s.sites.length + s.employees.length > 0,
      hasStaff: s.employees.isNotEmpty,
    );
  }

  void _refresh({String? range}) {
    final cur = state;
    final next = _build(_repo, ++_rev, range ?? cur.range, cur.span, cur.collapsed);
    emit(next.copyWith(busy: cur.busy, notice: cur.notice));
  }

  void setRange(String r) {
    if (r != state.range) _refresh(range: r);
  }

  void setSpan(int n) => emit(state.copyWith(span: n));
  void toggleCollapsed() => emit(state.copyWith(collapsed: !state.collapsed));

  void _notice(String text, {bool error = false}) => emit(state.copyWith(busy: false, notice: HomeNotice(++_noticeId, text, error: error)));

  /// "Back up now": share on mobile / download on web, then mark backed up.
  Future<void> backupNow() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    final r = await _backup.download(preferShare: _backup.files.canShareFiles);
    switch (r) {
      case SaveOutcome.cancel:
        emit(state.copyWith(busy: false));
      case SaveOutcome.failed:
        _notice('Could not save the backup', error: true);
      case SaveOutcome.shared:
        _notice('Backup shared');
      case SaveOutcome.saved:
        _notice('Backup downloaded — look in your Downloads folder');
    }
  }

  /// "Later": hide the reminder for 6 hours.
  Future<void> backupLater() => _repo.snoozeBackup();

  @override
  Future<void> close() async {
    await _s1.cancel();
    await _s2.cancel();
    return super.close();
  }
}
