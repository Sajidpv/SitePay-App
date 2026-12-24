import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import '../../core/widgets/error_pages.dart';
import 'view/reports_page.dart';
import 'viewmodel/report_models.dart';

/// Branch routes of the Reports tab: `/reports` (Overview) and
/// `/reports/:section?site=…&from=…&to=…` (deep links; unknown section → 404).
final List<RouteBase> reportsRoutes = <RouteBase>[
  GoRoute(
    path: Routes.reports,
    name: 'reports',
    builder: (context, state) => ReportsPage(section: ReportSection.overview, query: state.uri.queryParameters),
    routes: [
      GoRoute(
        path: ':section',
        name: 'report-section',
        builder: (context, state) {
          final section = ReportSection.fromSlug(state.pathParameters['section']);
          if (section == null) return NotFoundPage(location: state.uri.toString());
          return ReportsPage(section: section, query: state.uri.queryParameters);
        },
      ),
    ],
  ),
];
