import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/utils/dates.dart';
import '../../../data/backup_codec.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/backup_service.dart';
import '../../../platform/file_service.dart';

class MoreNotice extends Equatable {
  const MoreNotice(this.id, this.text, {this.error = false});
  final int id;
  final String text;
  final bool error;
  @override
  List<Object?> get props => [id, text, error];
}

class MoreState extends Equatable {
  const MoreState({this.lastBackup = '', this.version = '', this.busy = false, this.notice, this.plan, this.restoreError, this.copyFallback, this.counts});

  /// `YYYY-MM-DD` of the last backup ('' = never).
  final String lastBackup;
  final String version;
  final bool busy;
  final MoreNotice? notice;

  /// A checked backup waiting for the user's "Replace" (confirm dialog).
  final RestorePlan? plan;

  /// English key: why a restore was refused (error dialog).
  final String? restoreError;

  /// Copy failed → show this text in a selectable dialog.
  final String? copyFallback;

  /// Current data counts for the erase dialog.
  final DataCounts? counts;

  MoreState copyWith({
    String? lastBackup,
    String? version,
    bool? busy,
    MoreNotice? notice,
    RestorePlan? plan,
    String? restoreError,
    String? copyFallback,
    DataCounts? counts,
    bool clearPlan = false,
    bool clearError = false,
    bool clearCopy = false,
  }) => MoreState(
    lastBackup: lastBackup ?? this.lastBackup,
    version: version ?? this.version,
    busy: busy ?? this.busy,
    notice: notice ?? this.notice,
    plan: clearPlan ? null : (plan ?? this.plan),
    restoreError: clearError ? null : (restoreError ?? this.restoreError),
    copyFallback: clearCopy ? null : (copyFallback ?? this.copyFallback),
    counts: counts ?? this.counts,
  );

  @override
  List<Object?> get props => [lastBackup, version, busy, notice, plan?.state, plan?.dropped, restoreError, copyFallback, counts];
}

class DataCounts extends Equatable {
  const DataCounts({required this.sites, required this.emps, required this.att, required this.pays, required this.exps, required this.sups, required this.estimates});
  final int sites, emps, att, pays, exps, sups, estimates;
  @override
  List<Object?> get props => [sites, emps, att, pays, exps, sups, estimates];
}

/// View-model of the More page: backup / share / copy, restore (file or pasted
/// text, always confirmed), erase all. Dialogs are driven by state fields
/// (`plan`, `restoreError`, `copyFallback`) that the view listens to.
class MoreCubit extends Cubit<MoreState> {
  MoreCubit(this._repo, this._backup) : super(MoreState(lastBackup: _repo.backupMeta.lastBackup, counts: _counts(_repo))) {
    _sub = _repo.metaStream.listen((_) => emit(state.copyWith(lastBackup: _repo.backupMeta.lastBackup, counts: _counts(_repo))));
    _sub2 = _repo.stream.listen((_) => emit(state.copyWith(counts: _counts(_repo))));
    _loadVersion();
  }
  final SitePayRepository _repo;
  final BackupService _backup;
  late final StreamSubscription<void> _sub;
  late final StreamSubscription<Object?> _sub2;
  int _n = 0;

  static DataCounts _counts(SitePayRepository r) {
    final s = r.state;
    return DataCounts(
      sites: s.sites.length,
      emps: s.employees.length,
      att: s.attendance.length,
      pays: s.payouts.length,
      exps: s.expenses.length,
      sups: s.supplierPayments.length,
      estimates: s.estimates.length,
    );
  }

  Future<void> _loadVersion() async {
    try {
      final p = await PackageInfo.fromPlatform();
      if (!isClosed) emit(state.copyWith(version: '${p.version} (${p.buildNumber})'));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(version: '1.0.0'));
    }
  }

  void _notice(String text, {bool error = false}) => emit(state.copyWith(busy: false, notice: MoreNotice(++_n, text, error: error)));

  Future<void> download() => _save(share: false);
  Future<void> share() => _save(share: true);

  Future<void> _save({required bool share}) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    final r = share ? await _backup.share() : await _backup.download();
    switch (r) {
      case SaveOutcome.cancel:
        emit(state.copyWith(busy: false));
      case SaveOutcome.failed:
        emit(state.copyWith(busy: false, copyFallback: _repo.exportBackup()));
      case SaveOutcome.shared:
        _notice(share ? 'Backup shared' : 'Backup ready — choose “Save to Files”');
      case SaveOutcome.saved:
        _notice('Backup downloaded — look in your Downloads folder');
    }
  }

  Future<void> copyText() async {
    final ok = await _backup.copyText();
    if (ok) {
      _notice('Copied');
    } else {
      emit(state.copyWith(copyFallback: _repo.exportBackup()));
    }
  }

  /// The "Copy backup as text" dialog button (text is shown in the dialog).
  Future<void> copyFromDialog() async {
    final ok = await _backup.copyText();
    _notice(ok ? 'Copied' : 'Copy failed — select the text and copy manually', error: !ok);
  }

  void closeCopyDialog() => emit(state.copyWith(clearCopy: true));

  Future<void> pickFile() async {
    final o = await _backup.pickAndPrepare();
    _handle(o);
  }

  void restoreText(String text) => _handle(_backup.prepareText(text));

  void _handle(RestoreOutcome o) {
    if (o.plan != null) {
      emit(state.copyWith(plan: o.plan));
    } else if (o.error != null) {
      emit(state.copyWith(restoreError: o.error));
    }
  }

  void clearRestoreError() => emit(state.copyWith(clearError: true));
  void cancelRestore() => emit(state.copyWith(clearPlan: true));

  /// "Replace" confirmed. Returns true when applied.
  bool confirmRestore() {
    final p = state.plan;
    if (p == null) return false;
    _backup.apply(p);
    emit(state.copyWith(clearPlan: true));
    _notice('Backup restored');
    return true;
  }

  Future<void> eraseAll() async {
    await _repo.eraseAll();
    _notice('All data erased');
  }

  /// `Last backup: 25 Feb 2026` is built by the view with [fmtDate].
  static String today() => todayStr();

  @override
  Future<void> close() async {
    await _sub.cancel();
    await _sub2.cancel();
    return super.close();
  }
}
