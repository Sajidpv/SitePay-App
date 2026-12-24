import 'package:flutter/widgets.dart' show BuildContext;

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/models/business_details.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/file_service.dart';
import '../../estimates/viewmodel/estimate_data.dart';
import '../../pay/pay_documents.dart';
import '../../sites/viewmodel/site_report_document.dart';
import '../../staff/widgets/employee_report_hooks.dart';
import 'builders/employee_doc.dart';
import 'builders/estimate_doc.dart';
import 'builders/history_doc.dart';
import 'builders/receipt_doc.dart';
import 'builders/site_report_doc.dart';
import 'builders/statement_doc.dart';
import 'doc_model.dart';
import 'document_service.dart';

/// Connects the formal-document engine to the `DOC-HOOK` extension points of
/// the other features (estimate, site report, pay receipts / history /
/// statements, employee report). Installed once by the app shell.
class DocumentHooks {
  DocumentHooks._();

  static BusinessDetails _biz(SitePayRepository repo) => repo.businessDetails();

  /// The print dialog returns false on Cancel, so it is never an error.
  static Future<bool> _print(DocumentService s, DocModel m) async {
    await s.printDoc(m);
    return true;
  }

  static Future<bool> _pdf(DocumentService s, DocModel m) async => (await s.sharePdf(m)) != SaveOutcome.failed;

  static void install(DocumentService s, SitePayRepository repo) {
    EstimatePdf.handler = (d) => _pdf(s, buildEstimateDoc(d, _biz(repo)));
    EstimatePdf.printHandler = (d) => _print(s, buildEstimateDoc(d, _biz(repo)));
    SiteReportPdf.handler = (d) => _pdf(s, buildSiteReportDoc(d, _biz(repo)));
    SiteReportPdf.printHandler = (d) => _print(s, buildSiteReportDoc(d, _biz(repo)));
    PayDocHooks.receiptPdf = (d) => _throwIfFailed(_pdf(s, buildReceiptDoc(d, _biz(repo))));
    PayDocHooks.receiptPrint = (d) async {
      await s.printDoc(buildReceiptDoc(d, _biz(repo)));
    };
    PayDocHooks.historyReportPdf = (d) => _throwIfFailed(_pdf(s, buildHistoryDoc(d, _biz(repo))));
    PayDocHooks.historyReportPrint = (d) async {
      await s.printDoc(buildHistoryDoc(d, _biz(repo)));
    };
    PayDocHooks.supplierStatementPdf = (d) => _throwIfFailed(_pdf(s, buildSupplierStatementDoc(d, _biz(repo))));
    PayDocHooks.supplierStatementPrint = (d) async {
      await s.printDoc(buildSupplierStatementDoc(d, _biz(repo)));
    };
    EmployeeReportHooks.pdf = (c, d) => _withToast(c, () => _pdf(s, buildEmployeeDoc(d, _biz(repo))));
    EmployeeReportHooks.print = (c, d) => _withToast(c, () => _print(s, buildEmployeeDoc(d, _biz(repo))), quiet: true);
  }

  /// Removes every hook (tests).
  static void uninstall() {
    EstimatePdf.handler = EstimatePdf.printHandler = null;
    SiteReportPdf.handler = SiteReportPdf.printHandler = null;
    PayDocHooks.receiptPdf = PayDocHooks.receiptPrint = null;
    PayDocHooks.historyReportPdf = PayDocHooks.historyReportPrint = null;
    PayDocHooks.supplierStatementPdf = PayDocHooks.supplierStatementPrint = null;
    EmployeeReportHooks.pdf = EmployeeReportHooks.print = null;
  }

  /// Pay hooks signal a failure by throwing (the share cubit shows the toast).
  static Future<void> _throwIfFailed(Future<bool> f) async {
    if (!await f) throw StateError('document failed');
  }

  static Future<void> _withToast(BuildContext context, Future<bool> Function() job, {bool quiet = false}) async {
    var ok = false;
    try {
      ok = await job();
    } catch (_) {
      ok = false;
    }
    if (!context.mounted) return;
    if (!ok) {
      AppToast.error(context, t('Could not create PDF'));
    } else if (!quiet) {
      AppToast.success(context, t('PDF ready'));
    }
  }
}
