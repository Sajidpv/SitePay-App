import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'view/setup_page.dart';

/// `/setup` – first-run tour (also reachable from More → Setup guide).
final List<RouteBase> setupRoutes = <RouteBase>[GoRoute(path: Routes.setup, name: 'setup', builder: (context, state) => const SetupPage())];
