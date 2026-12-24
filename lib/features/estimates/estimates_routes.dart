import 'package:go_router/go_router.dart';

import '../../core/routing/guards.dart';
import '../../core/routing/routes.dart';
import '../../data/repositories/sitepay_repository.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'estimate_paths.dart';
import 'view/estimate_editor_page.dart';
import 'view/estimate_view_page.dart';
import 'view/estimates_list_page.dart';
import 'view/new_estimate_page.dart';

/// Full-screen routes of the estimates feature (above the shell). NOTE: the
/// static `new` path must stay before `:id`.
///
/// * `/estimates` – all estimates
/// * `/estimates/new` – step 1: choose a site (or add one)
/// * `/estimates/new?siteId=X` – the quotation flow for a site: its list opens
///   first when it has estimates, else the editor (`…&editor=1`)
/// * `/estimates/:id` – the saved estimate (formal view + share)
/// * `/estimates/:id/edit` – the editor
final List<RouteBase> estimatesRoutes = <RouteBase>[
  GoRoute(
    path: Routes.estimates,
    name: 'estimates',
    builder: (context, state) => const EstimatesPage(),
    routes: [
      GoRoute(
        path: 'new',
        name: 'estimate-new',
        redirect: (context, state) {
          final id = state.uri.queryParameters['siteId'];
          if (id == null || id.isEmpty) return null;
          final repo = context.read<SitePayRepository>();
          if (repo.state.siteById(id) == null) return Routes.missing('site', id);
          if (state.uri.queryParameters['editor'] == '1') return null;
          return repo.state.estimates.any((e) => e.siteId == id) ? Routes.siteEstimates(id) : estimateEditorPath(id);
        },
        builder: (context, state) {
          final id = state.uri.queryParameters['siteId'];
          return (id == null || id.isEmpty) ? const NewEstimatePage() : EstimateEditorPage(siteId: id);
        },
      ),
      GoRoute(
        path: ':id',
        name: 'estimate-detail',
        redirect: redirectIfMissing(RecordKind.estimate),
        builder: (context, state) => EstimateViewPage(estimateId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            name: 'estimate-edit',
            builder: (context, state) => EstimateEditorPage(siteId: '', estimateId: state.pathParameters['id']),
          ),
        ],
      ),
    ],
  ),
];
