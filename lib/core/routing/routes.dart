/// Every URL of the app in one place (DESIGN.md §Routing). Feature agents:
/// use these builders for navigation (`context.go(Routes.siteDetail(id))`),
/// never hand-written strings, and register new paths here.
library;

/// The six bottom-nav tabs, in display order. [Routes.tabPaths] has the paths.
enum AppTab { home, attendance, sites, staff, pay, reports }

class Routes {
  Routes._();

  // ---- tabs (StatefulShellRoute branches) ---------------------------------
  static const String home = '/';
  static const String attendance = '/attendance';
  static const String sites = '/sites';
  static const String staff = '/staff';
  static const String pay = '/pay';
  static const String reports = '/reports';

  /// Tab root paths indexed by [AppTab.index].
  static const List<String> tabPaths = [home, attendance, sites, staff, pay, reports];

  // ---- full-screen pages above the shell ----------------------------------
  static const String more = '/more';
  static const String setup = '/setup';
  static const String estimates = '/estimates';

  /// "+ Quotation / Estimate" (optionally `?siteId=`).
  static String newEstimate({String? siteId}) => _q('/estimates/new', {'siteId': siteId});
  static String estimate(String id) => '/estimates/${_e(id)}';

  // ---- sheet entry points (modal bottom-sheet routes, owned by features) ----
  /// "+ Payment received" (`?siteId=` pre-selects the site).
  static String addReceipt({String? siteId}) => _q('/add/receipt', {'siteId': siteId});

  /// "+ Expense".
  static String addExpense({String? siteId}) => _q('/add/expense', {'siteId': siteId});

  /// "+ Pay supplier" (`?supplier=` pre-selects the shop).
  static String paySupplier({String? supplier}) => _q('/add/pay-supplier', {'supplier': supplier});

  /// "+ Pay employee" (`?employeeId=`).
  static String payEmployee({String? employeeId}) => _q('/add/pay-employee', {'employeeId': employeeId});

  static const String addReceiptPath = '/add/receipt';
  static const String addExpensePath = '/add/expense';
  static const String paySupplierPath = '/add/pay-supplier';
  static const String payEmployeePath = '/add/pay-employee';

  // ---- details inside a tab (bottom nav stays visible) ----------------------
  static String siteDetail(String id) => '/sites/${_e(id)}';
  static String siteReport(String id, {String? section}) => _q('/sites/${_e(id)}/report', {'view': section});
  static String siteEstimates(String id) => '/sites/${_e(id)}/estimates';

  /// `tab` = overview | attendance | payments | report
  static String staffDetail(String id, {String? tab}) => _q('/staff/${_e(id)}', {'tab': tab});
  static const String payHistory = '/pay/history';
  static String supplierDetail(String name) => '/pay/supplier/${_e(name)}';

  /// `section` = labour | expenses | weekly | sites | suppliers …
  static String reportSection(String section) => '/reports/${_e(section)}';

  // ---- error pages ----------------------------------------------------------
  static const String forbiddenPath = '/forbidden';

  /// 403 page. [reason]: `locked` | `corrupt` | `denied` (default).
  static String forbidden({String? reason, String? from}) => _q(forbiddenPath, {'reason': reason, 'from': from});

  /// "This site / employee … was not found" (kind = `site|employee|estimate|supplier`).
  static String missing(String kind, String id) => _q('/not-found/${_e(kind)}', {'id': id});
  static const String missingPath = '/not-found/:kind';

  // ---- helpers ---------------------------------------------------------------
  static String _e(String s) => Uri.encodeComponent(s);
  static String _q(String path, Map<String, String?> q) {
    final qp = {for (final e in q.entries) if (e.value != null && e.value!.isNotEmpty) e.key: e.value!};
    return qp.isEmpty ? path : Uri(path: path, queryParameters: qp).toString();
  }

  /// Which tab does [path] belong to? `null` when it is not a tab URL.
  static AppTab? tabOf(String path) {
    if (path == home || path.isEmpty) return AppTab.home;
    final seg = path.split('/').where((s) => s.isNotEmpty).firstOrNull;
    return switch (seg) {
      'attendance' => AppTab.attendance,
      'sites' => AppTab.sites,
      'staff' => AppTab.staff,
      'pay' => AppTab.pay,
      'reports' => AppTab.reports,
      _ => null,
    };
  }
}
