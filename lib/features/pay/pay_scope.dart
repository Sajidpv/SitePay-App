import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/sitepay_repository.dart';
import 'viewmodel/filter_cubit.dart';
import 'viewmodel/history_cubit.dart';
import 'viewmodel/to_pay_cubit.dart';

/// The long-lived view-models of the Pay tab. "To pay", "History" and the
/// supplier ledger are different routes, but – as in the web app – the filters
/// of each screen survive switching between them, so the Cubits live as long as
/// the repository (one scope per repository).
class PayScope {
  PayScope._(SitePayRepository repo) : toPayFilters = FilterCubit(repo, 'pay'), histFilters = FilterCubit(repo, 'phist') {
    toPay = ToPayCubit(repo, toPayFilters);
    history = HistoryCubit(repo, histFilters);
  }

  final FilterCubit toPayFilters;
  final FilterCubit histFilters;
  late final ToPayCubit toPay;
  late final HistoryCubit history;

  static final Expando<PayScope> _scopes = Expando<PayScope>('PayScope');

  static PayScope forRepository(SitePayRepository repo) => _scopes[repo] ??= PayScope._(repo);

  static PayScope of(BuildContext context) => forRepository(context.read<SitePayRepository>());

  /// Drops the scope of [repo] (tests / data erase).
  static Future<void> dispose(SitePayRepository repo) async {
    final s = _scopes[repo];
    if (s == null) return;
    _scopes[repo] = null;
    await s.toPay.close();
    await s.history.close();
    await s.toPayFilters.close();
    await s.histFilters.close();
  }
}
