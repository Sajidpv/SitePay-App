import 'dart:convert';
import 'dart:io';

import 'package:sitepay/core/l10n/l10n.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/core/utils/dates.dart';
import 'package:sitepay/data/models/business_details.dart';
import 'package:sitepay/data/models/estimate.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/domain/filters.dart';
import 'package:sitepay/domain/history.dart';
import 'package:sitepay/domain/reports.dart' hide EmployeeReportData;
import 'package:sitepay/data/models/app_state.dart' show AppState;
import 'package:sitepay/domain/wages.dart';
import 'package:sitepay/features/estimates/viewmodel/estimate_data.dart';
import 'package:sitepay/features/pay/pay_documents.dart';
import 'package:sitepay/features/reports/documents/builders/employee_doc.dart';
import 'package:sitepay/features/reports/documents/builders/estimate_doc.dart';
import 'package:sitepay/features/reports/documents/builders/history_doc.dart';
import 'package:sitepay/features/reports/documents/builders/receipt_doc.dart';
import 'package:sitepay/features/reports/documents/builders/report_docs.dart';
import 'package:sitepay/features/reports/documents/builders/site_report_doc.dart';
import 'package:sitepay/features/reports/documents/builders/statement_doc.dart';
import 'package:sitepay/features/reports/documents/doc_model.dart';
import 'package:sitepay/features/reports/viewmodel/report_models.dart';
import 'package:sitepay/features/sites/viewmodel/site_report_document.dart';
import 'package:sitepay/features/staff/viewmodel/employee_report.dart';

import '../support/golden_support.dart';


const BusinessDetails sampleBusiness = BusinessDetails(name: 'Kumar Builders & Contractors', phone: '+91 98765 43210', address: 'Kollam, Kerala 691001', registration: 'GSTIN 32ABCDE1234F1Z5');

/// The ST fixture. [ml] renames people / sites / suppliers to long Malayalam
/// names (and adds a payout) to prove conjuncts and wrapping.
Future<SitePayRepository> sampleRepo({bool ml = false}) async {
  freezeWorld();
  var raw = File('test/fixtures/st_state.json').readAsStringSync();
  if (ml) {
    raw = raw
        .replaceAll('"Raju"', '"ശ്രീകുമാർ കൃഷ്ണൻകുട്ടി നായർ"')
        .replaceAll('Villa Kochi', 'കൊച്ചി വില്ല – ഗ്രീൻ ഹോംസ് ഫേസ് രണ്ട്')
        .replaceAll('Sharma Traders', 'ശർമ്മ ട്രേഡേഴ്സ് ആൻഡ് ഹാർഡ്‌വെയർ')
        .replaceAll('Mr Thomas', 'ശ്രീ തോമസ് ജോർജ്ജ്');
  }
  final store = MemoryKeyValueStore({'sitepay_v1': raw, 'sitepay_setup_done': '1'});
  final repo = await SitePayRepository.open(store, debounce: Duration.zero);
  // one wage payment so receipts / statements have a payout
  final emp = repo.state.employees.first;
  repo.markPaid(allUnpaidGroup(repo.state, emp), 1000, note: ml ? 'ഭാഗികമായി' : 'part payment');
  return repo;
}

Estimate sampleEstimate({bool ml = false}) => Estimate(
  id: 'est-1',
  siteId: 's1',
  no: 'EST-0007',
  title: ml ? 'ക്വട്ടേഷൻ' : 'Quotation',
  date: '2026-12-18',
  preparedBy: ml ? 'സുരേഷ് കുമാർ' : 'Suresh Kumar',
  phone: '9876543210',
  clientName: ml ? 'ശ്രീ തോമസ് ജോർജ്ജ്' : 'Mr Thomas',
  clientPhone: '9999999999',
  notes: ml ? 'പണി തുടങ്ങുമ്പോൾ 50% അഡ്വാൻസ്.\nസാധനങ്ങളുടെ വില മാറിയേക്കാം.' : '50% advance at start.\nPrices valid for 15 days.',
  materials: [
    EstMaterial(name: ml ? 'സിമന്റ് (OPC 53 ഗ്രേഡ്)' : 'Cement OPC 53', qty: 100, unit: 'bag', rate: 410),
    EstMaterial(name: ml ? 'മണൽ – പുഴ' : 'River sand', qty: 12, unit: 'load', rate: 6500),
    const EstMaterial(name: 'TMT 12mm', qty: 2.5, unit: 'ton'),
    for (var i = 0; i < (ml ? 0 : 0); i++) EstMaterial(name: 'Extra $i', qty: 1, rate: 100),
  ],
  contractItems: [
    EstContractItem(kind: 'labour', name: ml ? 'കല്ലുപണി' : 'Masonry', qty: 1, amount: 85000),
    EstContractItem(kind: 'work', name: ml ? 'പ്ലംബിംഗ് ജോലി' : 'Plumbing', amount: 22000),
  ],
);

/// Every document of the app, built from the sample repo in the current [L10n.lang].
Map<String, DocModel> allDocuments(SitePayRepository repo, {String? today}) {
  final td = today ?? goldenToday;
  final s = repo.state;
  final biz = sampleBusiness;
  final out = <String, DocModel>{};
  final site = s.sites.first;
  final est = sampleEstimate(ml: L10n.lang == AppLang.ml);
  out['quotation'] = buildEstimateDoc(EstimateData.of(est, site), biz, today: td);

  final hist = histRows(s, const Filters(), today: td);
  HistRow row(HistKind k) => hist.rows.firstWhere((x) => x.kind == k);
  out['receipt-wage'] = buildReceiptDoc(PaymentReceiptData.fromRow(s, row(HistKind.wage), today: td), biz, today: td);
  out['receipt-supplier'] = buildReceiptDoc(PaymentReceiptData.fromRow(s, row(HistKind.sup), today: td), biz, today: td);
  out['receipt-client'] = buildReceiptDoc(PaymentReceiptData.fromRow(s, row(HistKind.recv), today: td), biz, today: td);

  const f = Filters();
  final r = periodRange(f, today: td);
  out['site-report'] = buildSiteReportDoc(SiteReportDocument.build(s, site, f), biz, today: td);
  out['employee-report'] = buildEmployeeDoc(EmployeeReportData.of(s, s.employees.first, f, today: td), biz, today: td);
  for (final by in ['type', 'date']) {
    out['history-$by'] = buildHistoryDoc(PaymentHistoryReportData.build(s, f, hist, by: by, today: td), biz);
  }
  final sup = supplierDetailOf(s, r);
  out['supplier-statement'] = buildSupplierStatementDoc(sup, biz);
  for (final sec in ReportSection.values) {
    final res = computeReport(s, ReportQuery(section: sec, filters: f, today: td));
    out['report-${sec.slug}'] = buildReportDoc(res.data!, biz, today: td);
  }
  return out;
}

SupplierStatementData supplierDetailOf(AppState s, DateRange r) {
  final key = s.expenses.firstWhere((e) => e.supplier.isNotEmpty).supplier.toString().toLowerCase().trim();
  return SupplierStatementData(
    detail: supplierDetail(s, key, const Filters(), r),
    siteNames: {for (final x in s.sites) x.id: x.name},
    periodText: periodLabel(const Filters()),
    filterText: filterSummary(const Filters(), s),
    generatedOn: todayStr(),
  );
}

String encodeForDebug(Object o) => const JsonEncoder.withIndent(' ').convert(o);
