import 'package:go_router/go_router.dart';

import '../../core/routing/guards.dart';
import '../../core/routing/routes.dart';
import 'view/employee_detail_page.dart';
import 'view/staff_page.dart';
import 'viewmodel/employee_detail_cubit.dart';

export 'viewmodel/employee_report.dart' show EmployeeReportData, buildEmployeeReportText;
export 'widgets/employee_report_hooks.dart' show EmployeeReportHooks, EmployeeReportPdf;

/// Branch routes of the Staff tab (`/staff/:id?tab=overview|attendance|payments|report`).
final List<RouteBase> staffRoutes = <RouteBase>[
  GoRoute(
    path: Routes.staff,
    name: 'staff',
    builder: (context, state) => const StaffPage(),
    routes: [
      GoRoute(
        path: ':id',
        name: 'staff-detail',
        redirect: redirectIfMissing(RecordKind.employee),
        builder: (context, state) => EmployeeDetailPage(id: state.pathParameters['id']!, tab: EmployeeTab.parse(state.uri.queryParameters['tab'])),
      ),
    ],
  ),
];
