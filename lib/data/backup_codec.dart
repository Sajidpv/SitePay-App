/// Backup file format: the backup IS the persisted state, pretty-printed with
/// 2 spaces (web `JSON.stringify(state, null, 2)`), so files are interchangeable
/// between the web app and this app in both directions.
library;

import 'dart:convert';

import '../core/constants/limits.dart';
import 'models/app_state.dart';
import 'sanitizer.dart';

/// `sitepay-backup-YYYY-MM-DD.json`
String backupFileName(String today) => 'sitepay-backup-$today.json';

String encodeBackup(AppState s) => const JsonEncoder.withIndent('  ').convert(s.toJson());

/// Why a restore was refused (English keys for `t()`).
class RestoreError {
  RestoreError._();
  static const String tooBig = 'This file is too big (over 5 MB), nothing was changed.';
  static const String notJson = 'This is not valid JSON, nothing was changed.';
  static const String notBackup = 'This does not look like a SitePay backup, nothing was changed.';
  static const String unreadable = 'Could not read that file.';
}

/// A checked backup, ready to be applied after the user confirms.
class RestorePlan {
  const RestorePlan.ok(AppState this.state, this.dropped) : error = null;
  const RestorePlan.error(String this.error)
      : state = null,
        dropped = 0;
  final AppState? state;
  final int dropped;

  /// English key of the problem or null.
  final String? error;
  bool get isOk => error == null;
}

/// web `restoreText`: size cap, JSON parse, structural check, sanitise.
RestorePlan decodeBackup(String text) {
  if (text.length > Limits.maxRestoreBytes) return const RestorePlan.error(RestoreError.tooBig);
  Object? obj;
  try {
    obj = jsonDecode(text);
  } catch (_) {
    return const RestorePlan.error(RestoreError.notJson);
  }
  if (!validState(obj)) return const RestorePlan.error(RestoreError.notBackup);
  try {
    final r = sanitizeState(obj);
    return RestorePlan.ok(r.state, r.dropped);
  } catch (_) {
    return const RestorePlan.error(RestoreError.notBackup);
  }
}
