import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/sitepay_repository.dart';
import '../../pay/viewmodel/filter_cubit.dart';
import 'reports_cubit.dart';

/// Long-lived view-models of the Reports tab: like the web, the filters and
/// grouping survive switching sections and tabs.
class ReportsScope {
  ReportsScope._(SitePayRepository repo) : filters = FilterCubit(repo, 'rpt') {
    cubit = ReportsCubit(repo, filters);
  }

  final FilterCubit filters;
  late final ReportsCubit cubit;

  static final Expando<ReportsScope> _scopes = Expando<ReportsScope>('ReportsScope');

  static ReportsScope forRepository(SitePayRepository repo) => _scopes[repo] ??= ReportsScope._(repo);
  static ReportsScope of(BuildContext context) => forRepository(context.read<SitePayRepository>());

  static Future<void> dispose(SitePayRepository repo) async {
    final s = _scopes[repo];
    if (s == null) return;
    _scopes[repo] = null;
    await s.cubit.close();
    await s.filters.close();
  }
}
