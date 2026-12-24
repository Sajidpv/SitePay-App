import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'view/home_page.dart';

/// Branch routes of the Home tab.
final List<RouteBase> homeRoutes = <RouteBase>[GoRoute(path: Routes.home, name: 'home', builder: (context, state) => const HomePage())];
