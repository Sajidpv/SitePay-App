import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'view/attendance_page.dart';

export 'view/daily_prompt.dart' show DailyPromptHost, maybeShowDailyPrompt, showDailyPrompt;

/// Deep link into the Attendance tab:
/// `/attendance?date=YYYY-MM-DD&site=<siteId>&view=cal`.
String attendanceLink({String? date, String? siteId, bool calendar = false}) {
  final q = <String, String>{if (date != null && date.isNotEmpty) 'date': date, if (siteId != null && siteId.isNotEmpty) 'site': siteId, if (calendar) 'view': 'cal'};
  return q.isEmpty ? Routes.attendance : Uri(path: Routes.attendance, queryParameters: q).toString();
}

/// Branch routes of the Attendance tab (inside the shell).
final List<RouteBase> attendanceRoutes = <RouteBase>[
  GoRoute(
    path: Routes.attendance,
    name: 'attendance',
    builder: (context, state) {
      final q = state.uri.queryParameters;
      return AttendancePage(date: q['date'], siteId: q['site'], calendar: q['view'] == 'cal');
    },
  ),
];
