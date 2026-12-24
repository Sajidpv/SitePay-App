/// localStorage / SharedPreferences keys: identical to the web app so a
/// browser profile and a Flutter-web profile read the same data.
class StorageKeys {
  StorageKeys._();
  static const String data = 'sitepay_v1';
  static const String corrupt = 'sitepay_v1_corrupt';
  static const String lastBackup = 'sitepay_lastbackup';
  static const String dirty = 'sitepay_dirty';
  static const String backupSnooze = 'sitepay_backup_snooze';
  static const String setupDone = 'sitepay_setup_done';
  static const String promptDate = 'sitepay_prompt_date';
  static const String theme = 'sitepay_theme';
  static const String lang = 'sitepay_lang';
  static const String installDismissed = 'sitepay_install_dismissed';
  static const String installed = 'sitepay_installed';
  static const String estPrefs = 'sitepay_est_prefs';

  /// Optional business details printed in the letterhead of PDFs.
  static const String business = 'sitepay_business';

  /// Keys removed by "Erase all data" (the web `eraseAll`).
  static const List<String> eraseOnReset = [data, setupDone, promptDate, lastBackup, estPrefs, business];
}
