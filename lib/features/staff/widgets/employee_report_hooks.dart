import 'package:flutter/widgets.dart' show BuildContext;

import '../viewmodel/employee_report.dart';

/// Signature of the PDF renderer the Reports feature installs.
typedef EmployeeReportPdf = Future<void> Function(BuildContext context, EmployeeReportData data);

/// Extension point for the Reports feature.
class EmployeeReportHooks {
  EmployeeReportHooks._();

  // DOC-HOOK: the Reports agent sets this (e.g. in main()) to render the
  // employee report as a PDF (`EmployeeReportData` has every number + the
  // per-site / per-day / per-payment tables). While `null` the PDF button
  // shows "Could not create PDF".
  static EmployeeReportPdf? pdf;

  /// Print dialog variant of [pdf].
  static EmployeeReportPdf? print;
}
