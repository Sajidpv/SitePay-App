import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/widgets/toast.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/fit_segmented.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../pay_scope.dart';
import '../viewmodel/filter_cubit.dart';
import '../viewmodel/history_cubit.dart';
import '../viewmodel/share_cubit.dart';
import '../widgets/history_widgets.dart';
import '../widgets/pay_bits.dart';
import '../widgets/pay_filter_bar.dart';
import '../widgets/pay_report_view.dart';
import 'pay_row_sheet.dart';

/// `To pay | History` switch shared by both pages of the Pay tab.
class PaySwitch extends StatelessWidget {
  const PaySwitch({super.key, required this.history});
  final bool history;

  @override
  Widget build(BuildContext context) => SegmentedPills<bool>(
    semanticLabel: context.t('Pay sections'),
    expand: true,
    value: history,
    options: [(false, context.t('To pay')), (true, context.t('History'))],
    onChanged: (h) {
      if (h == history) return;
      h ? context.go(Routes.payHistory) : context.go(Routes.pay);
    },
  );
}

/// `/pay/history`: every payment (wages, suppliers, received) newest first,
/// with combinable filters, tiles, detail sheet and the report.
class PayHistoryPage extends StatelessWidget {
  const PayHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = PayScope.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: scope.history),
        BlocProvider.value(value: scope.histFilters),
        BlocProvider(create: (c) => ShareCubit(c.read<ClipboardService>(), c.read<ShareService>())),
      ],
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    return BlocListener<ShareCubit, ShareState>(
      listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
      listener: (context, s) => AppToast.notify(context, context.t(s.notice!.text), error: s.notice!.error),
      child: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, s) => PopScope(
          // system back closes the report first (web `useBack`)
          canPop: !s.reportOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && s.reportOpen) cubit.closeReport();
          },
          child: s.reportOpen ? _ReportPage(state: s) : _ListPage(state: s),
        ),
      ),
    );
  }
}

class _ReportPage extends StatelessWidget {
  const _ReportPage({required this.state});
  final HistoryState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    return PageScaffold.list(
      title: context.t('Payment history'),
      icon: Icons.history_rounded,
      onBack: cubit.closeReport,
      children: [PayReportView(data: cubit.reportData(), onBy: cubit.setReportBy, share: context.read<ShareCubit>())],
    );
  }
}

class _ListPage extends StatelessWidget {
  const _ListPage({required this.state});
  final HistoryState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HistoryCubit>();
    final filters = context.read<FilterCubit>();
    final s = state;
    final r = s.result;
    final f = s.filters;
    Widget typePills() => FitSegmented<String>(
      semanticLabel: context.t('Payment type'),
      keyPrefix: 'hist-type',
      value: f.type,
      options: [('all', context.t('All')), ('wage', context.t('Wages')), ('sup', context.t('Suppliers')), ('recv', context.t('Received'))],
      onChanged: filters.setType,
    );
    return PageScaffold.list(
      title: context.t('Pay'),
      icon: Icons.account_balance_wallet_rounded,
      children: [
        const PaySwitch(history: true),
        const SizedBox(height: Space.lg),
        if (s.isEmpty)
          EmptyState(icon: Icons.receipt_long_rounded, message: context.t('No payments yet. Wages, supplier payments and money received will show here.'))
        else ...[
          HistoryTiles(wages: r.wages, sups: r.sups, recv: r.recv, net: r.net),
          const SizedBox(height: Space.md),
          typePills(),
          const SizedBox(height: Space.md),
          PayFilterBar(cubit: filters, show: const {'period', 'site', 'staff', 'supplier'}),
          if (s.narrowed)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Text(
                context.t('Staff, supplier and site filters hide the payment types they do not apply to.'),
                key: const ValueKey('narrow-note'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('Showing {n} of {total}', {'n': r.rows.length, 'total': s.total}),
                  key: const ValueKey('showing'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              AppButton(
                key: const ValueKey('report-share'),
                label: context.t('Report & share'),
                icon: Icons.description_rounded,
                kind: AppButtonKind.outlined,
                onPressed: cubit.openReport,
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          if (r.rows.isEmpty)
            NoMatchBox(onClear: filters.clearAll)
          else ...[
            for (final m in s.months) ...[
              Padding(
                padding: const EdgeInsets.only(top: Space.sm, bottom: Space.sm),
                child: Semantics(
                  header: true,
                  child: Text(monthTitle(m.key), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: context.sp.muted)),
                ),
              ),
              for (var i = 0; i < m.rows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: Stagger(
                    index: i,
                    child: HistoryRowTile(row: m.rows[i], onTap: () => showPayRowSheet(context, m.rows[i])),
                  ),
                ),
            ],
            if (s.hasMore) AppButton(key: const ValueKey('show-more'), label: context.t('Show more'), kind: AppButtonKind.ghost, expand: true, onPressed: cubit.showMore),
          ],
        ],
      ],
    );
  }
}
