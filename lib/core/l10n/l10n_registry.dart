import 'l10n.dart';
import 'ml_attendance.dart';
import 'ml_estimates.dart';
import 'ml_home.dart';
import 'ml_more.dart';
import 'ml_pay.dart';
import 'ml_reports.dart';
import 'ml_setup.dart';
import 'ml_sites.dart';
import 'ml_staff.dart';

/// Registers every feature dictionary. Called once at startup (and in tests).
void registerFeatureL10n() {
  for (final m in [mlHome, mlAttendance, mlSites, mlEstimates, mlStaff, mlPay, mlReports, mlMore, mlSetup]) {
    L10n.register(m);
  }
}
