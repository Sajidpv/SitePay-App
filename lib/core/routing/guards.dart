/// Redirect helpers for routes whose params reference a record.
///
/// ```dart
/// GoRoute(
///   path: ':id',
///   redirect: redirectIfMissing(RecordKind.site),          // /sites/xyz → "site not found" page
///   builder: (c, s) => SiteDetailPage(id: s.pathParameters['id']!),
/// )
/// ```
/// Locked / not-allowed actions → `context.go(Routes.forbidden(reason: 'locked'))`.
library;

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_state.dart';
import '../../domain/suppliers.dart';
import '../../data/repositories/sitepay_repository.dart';
import 'routes.dart';

enum RecordKind { site, employee, estimate, supplier }

/// Does the record exist in [s]? (`supplier` = a name with any expense or payment.)
bool recordExists(AppState s, RecordKind kind, String id) {
  switch (kind) {
    case RecordKind.site:
      return s.sites.any((x) => x.id == id);
    case RecordKind.employee:
      return s.employees.any((x) => x.id == id);
    case RecordKind.estimate:
      return s.estimates.any((x) => x.id == id);
    case RecordKind.supplier:
      final k = supKey(id);
      return k.isNotEmpty && (s.expenses.any((x) => supKey(x.supplier) == k) || s.supplierPayments.any((x) => supKey(x.supplier) == k));
  }
}

/// A `GoRoute.redirect` that sends to the branded "not found" page when the
/// record named by the path parameter [param] does not exist.
FutureOr<String?> Function(BuildContext, GoRouterState) redirectIfMissing(RecordKind kind, {String param = 'id'}) {
  return (context, state) {
    final id = state.pathParameters[param];
    if (id == null) return null;
    final repo = context.read<SitePayRepository>();
    return recordExists(repo.state, kind, id) ? null : Routes.missing(kind.name, id);
  };
}
