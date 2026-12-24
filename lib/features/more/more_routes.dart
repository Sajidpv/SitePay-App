import 'package:go_router/go_router.dart';

import '../../core/routing/routes.dart';
import 'view/more_page.dart';

/// `/more` – full page above the shell (language, theme, backup, restore, erase).
final List<RouteBase> moreRoutes = <RouteBase>[GoRoute(path: Routes.more, name: 'more', builder: (context, state) => const MorePage())];
