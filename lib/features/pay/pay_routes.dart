import 'package:go_router/go_router.dart';

import '../../core/routing/guards.dart';
import '../../core/routing/routes.dart';
import '../../core/routing/sheet_page.dart';
import 'view/pay_employee_sheet.dart';
import 'view/pay_history_page.dart';
import 'view/pay_page.dart';
import 'view/pay_supplier_sheet.dart';
import 'view/supplier_detail_page.dart';

/// Branch routes of the Pay tab (`/pay`, `/pay/history`, `/pay/supplier/:name`).
/// An unknown supplier name goes to the "supplier not found" page.
final List<RouteBase> payRoutes = <RouteBase>[
  GoRoute(
    path: Routes.pay,
    name: 'pay',
    builder: (context, state) => const PayPage(),
    routes: [
      GoRoute(path: 'history', name: 'pay-history', builder: (context, state) => const PayHistoryPage()),
      GoRoute(
        path: 'supplier/:name',
        name: 'supplier-detail',
        redirect: redirectIfMissing(RecordKind.supplier, param: 'name'),
        builder: (context, state) => SupplierDetailPage(name: state.pathParameters['name']!),
      ),
    ],
  ),
];

/// Sheets owned by the pay feature: `+ Pay supplier` (`?supplier=` pre-selects
/// a shop, `?payment=` edits one payment), `+ Pay employee` (`?employeeId=`).
final List<RouteBase> paySheetRoutes = <RouteBase>[
  GoRoute(
    path: Routes.paySupplierPath,
    name: 'pay-supplier',
    pageBuilder: (context, state) => SheetPage(
      key: state.pageKey,
      child: PaySupplierSheet(supplier: state.uri.queryParameters['supplier'], paymentId: state.uri.queryParameters['payment']),
    ),
  ),
  GoRoute(
    path: Routes.payEmployeePath,
    name: 'pay-employee',
    pageBuilder: (context, state) => SheetPage(
      key: state.pageKey,
      child: PayEmployeeSheet(employeeId: state.uri.queryParameters['employeeId']),
    ),
  ),
];
