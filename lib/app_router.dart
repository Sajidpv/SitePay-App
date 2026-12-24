import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/routing/app_shell.dart';
import 'core/routing/routes.dart';
import 'core/state/gate_cubit.dart';
import 'core/widgets/error_pages.dart';
import 'data/repositories/sitepay_repository.dart';
import 'features/attendance/attendance_routes.dart';
import 'features/estimates/estimates_routes.dart';
import 'features/home/home_routes.dart';
import 'features/more/more_routes.dart';
import 'features/pay/pay_routes.dart';
import 'features/reports/reports_routes.dart';
import 'features/setup/setup_routes.dart';
import 'features/sites/sites_routes.dart';
import 'features/staff/staff_routes.dart';

/// Root navigator: full-screen pages and sheets above the shell.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Re-evaluates the redirects only when one of their **inputs** changes (the
/// first-run flag, i.e. "Erase all data" → setup tour again). Notifying on
/// every repository write made go_router re-resolve imperative (page-based)
/// matches and bring a sheet back that was popped in the same moment.
class RepositoryRefresh extends ChangeNotifier {
  RepositoryRefresh(this._repo) : _needsSetup = _repo.needsSetup {
    _s1 = _repo.stream.listen((_) => _check());
    _s2 = _repo.metaStream.listen((_) => _check());
  }
  final SitePayRepository _repo;
  bool _needsSetup;
  late final StreamSubscription<Object?> _s1, _s2;

  void _check() {
    final now = _repo.needsSetup;
    if (now == _needsSetup) return;
    _needsSetup = now;
    notifyListeners();
  }

  @override
  void dispose() {
    _s1.cancel();
    _s2.cancel();
    super.dispose();
  }
}

/// Paths that must stay reachable even when the first-run tour or the corrupt
/// gate would otherwise intercept.
bool _isGateExempt(String path) => path == Routes.setup || path == Routes.forbiddenPath || path == Routes.more;

/// Central redirect:
///  1. unreadable saved data → `/forbidden?reason=corrupt` until acknowledged;
///  2. first run (no sites, no staff, setup not done) → `/setup`.
String? appRedirect(BuildContext context, GoRouterState state) {
  final path = state.uri.path;
  final repo = context.read<SitePayRepository>();
  final gate = context.read<CorruptGateCubit>().state;
  if (repo.loadInfo.corrupt && !gate && !_isGateExempt(path)) {
    return Routes.forbidden(reason: 'corrupt');
  }
  if (path != Routes.setup && !_isGateExempt(path) && repo.needsSetup) return Routes.setup;
  return null;
}

/// All routes (see DESIGN.md §Routing):
///
/// ```
/// shell (bottom nav)   /  /attendance  /sites[/:id…]  /staff[/:id]  /pay[/history|/supplier/:name]  /reports[/:section]
/// root navigator       /more  /setup  /estimates/new|:id  /add/*  (sheets)  /forbidden  /not-found/:kind
/// ```
GoRouter buildRouter({String initialLocation = '/', Listenable? refreshListenable}) => GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: appRedirect,
      debugLogDiagnostics: false,
      routes: <RouteBase>[
        StatefulShellRoute(
          builder: (context, state, shell) => shell,
          navigatorContainerBuilder: (context, shell, children) => DailyPromptHost(child: AppShell(navigationShell: shell, children: children)),
          branches: [
            StatefulShellBranch(routes: homeRoutes),
            StatefulShellBranch(routes: attendanceRoutes),
            StatefulShellBranch(routes: sitesRoutes),
            StatefulShellBranch(routes: staffRoutes),
            StatefulShellBranch(routes: payRoutes),
            StatefulShellBranch(routes: reportsRoutes),
          ],
        ),
        ...moreRoutes,
        ...setupRoutes,
        ...estimatesRoutes,
        ...sitesSheetRoutes,
        ...paySheetRoutes,
        GoRoute(
          path: Routes.forbiddenPath,
          name: 'forbidden',
          builder: (context, state) => ForbiddenPage(
            reason: state.uri.queryParameters['reason'],
            from: state.uri.queryParameters['from'],
            onContinue: () {
              context.read<CorruptGateCubit>().acknowledge();
              context.go(Routes.home);
            },
          ),
        ),
        GoRoute(
          path: Routes.missingPath,
          name: 'not-found-record',
          builder: (context, state) => RecordNotFoundPage(kind: state.pathParameters['kind'] ?? '', id: state.uri.queryParameters['id']),
        ),
      ],
      errorBuilder: (context, state) => NotFoundPage(location: state.uri.toString()),
    );

@visibleForTesting
bool isGateExempt(String p) => _isGateExempt(p);
