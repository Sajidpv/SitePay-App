import 'package:go_router/go_router.dart';

import '../../core/routing/guards.dart';
import '../../core/routing/routes.dart';
import '../../core/routing/sheet_page.dart';
import '../estimates/view/estimates_list_page.dart';
import 'view/expense_sheet.dart';
import 'view/receipt_sheet.dart';
import 'view/site_detail_page.dart';
import 'view/site_report_page.dart';
import 'view/sites_page.dart';

/// Branch routes of the Sites tab (inside the shell, bottom nav stays visible).
final List<RouteBase> sitesRoutes = <RouteBase>[
  GoRoute(
    path: Routes.sites,
    name: 'sites',
    builder: (context, state) => const SitesPage(),
    routes: [
      GoRoute(
        path: ':id',
        name: 'site-detail',
        redirect: redirectIfMissing(RecordKind.site),
        builder: (context, state) => SiteDetailPage(siteId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'report',
            name: 'site-report',
            builder: (context, state) => SiteReportPage(siteId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'estimates',
            name: 'site-estimates',
            builder: (context, state) => SiteEstimatesPage(siteId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  ),
];

/// Sheets owned by the sites feature: `+ Payment received`, `+ Expense`
/// (open over any screen, root navigator).
/// `?siteId=` pre-selects the site, `?receiptId=` / `?expenseId=` edits one,
/// `?lock=1` hides the site picker (opened from the site page).
final List<RouteBase> sitesSheetRoutes = <RouteBase>[
  GoRoute(
    path: Routes.addReceiptPath,
    name: 'add-receipt',
    pageBuilder: (context, state) => SheetPage(
      key: state.pageKey,
      child: ReceiptSheet(siteId: state.uri.queryParameters['siteId'], receiptId: state.uri.queryParameters['receiptId'], lockSite: state.uri.queryParameters['lock'] == '1'),
    ),
  ),
  GoRoute(
    path: Routes.addExpensePath,
    name: 'add-expense',
    pageBuilder: (context, state) => SheetPage(
      key: state.pageKey,
      child: ExpenseSheet(siteId: state.uri.queryParameters['siteId'], expenseId: state.uri.queryParameters['expenseId'], lockSite: state.uri.queryParameters['lock'] == '1'),
    ),
  ),
];
