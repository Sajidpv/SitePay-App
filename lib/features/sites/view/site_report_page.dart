import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/models/money.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/figures.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../viewmodel/site_report_cubit.dart';
import '../viewmodel/site_slice_cubit.dart';
import '../viewmodel/value_cubit.dart';
import '../widgets/site_slice_view.dart';
import '../viewmodel/site_report_document.dart';
import '../widgets/badges.dart';
import '../widgets/period_filter.dart';

/// `/sites/:id/report` – the complete single-site report.
class SiteReportPage extends StatelessWidget {
  const SiteReportPage({super.key, required this.siteId});
  final String siteId;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => SiteReportCubit(c.read<SitePayRepository>(), siteId, c.read<ClipboardService>(), c.read<ShareService>())),
      BlocProvider(create: (_) => ValueCubit<SiteSliceKind?>(null)),
    ],
    child: SiteReportView(siteId: siteId),
  );
}

class SiteReportView extends StatelessWidget {
  const SiteReportView({super.key, required this.siteId});
  final String siteId;

  @override
  Widget build(BuildContext context) => BlocConsumer<SiteReportCubit, SiteReportState>(
    listenWhen: (a, b) => a.notice != b.notice || (a.copyFallback != b.copyFallback && b.copyFallback != null),
    listener: (context, s) {
      final n = s.notice;
      if (n != null && !s.busy) {
        n.error ? AppToast.error(context, t(n.text)) : AppToast.success(context, t(n.text));
      }
      if (s.copyFallback != null) {
        final cubit = context.read<SiteReportCubit>();
        showInfoDialog(context, title: context.t('Copy text'), message: s.copyFallback!).then((_) => cubit.clearCopyFallback());
      }
    },
    builder: (context, s) {
      final cubit = context.read<SiteReportCubit>();
      final d = s.doc;
      final view = context.watch<ValueCubit<SiteSliceKind?>>().state;
      var i = 0;
      Widget st(Widget w) => Stagger(index: i++, child: w);
      const gap = SizedBox(height: Space.lg);
      return PageScaffold.list(
        title: context.t('Site report'),
        onBack: () => closeRoute(context, fallback: Routes.siteDetail(siteId)),
        listKey: PageStorageKey('site-report-$siteId'),
        children: [
          if (d != null) st(Text(d.siteName, style: Theme.of(context).textTheme.titleLarge)),
          if (d != null) const SizedBox(height: Space.md),
          st(SiteViewChips(view: view, onChanged: context.read<ValueCubit<SiteSliceKind?>>().set)),
          gap,
          if (view != null && !s.gone)
            SiteSliceBlock(siteId: siteId, kind: view, filters: s.filters)
          else ...[
          st(
            Align(
              alignment: Alignment.centerLeft,
              child: PeriodChip(
                value: PeriodChoice(s.filters.period, from: s.filters.from, to: s.filters.to),
                onChanged: (p) => cubit.setPeriod(p.period, from: p.from, to: p.to),
              ),
            ),
          ),
          gap,
          if (s.rangeError)
            NoteBox(context.t('Pick a valid date range: both dates are needed and "from" must not be after "to".'), tone: NoteTone.danger, icon: Icons.error_outline_rounded)
          else if (d != null) ...[
            st(_Summary(d: d)),
            gap,
            st(_ShareRow(d: d, busy: s.busy)),
            gap,
            st(_CostCard(d: d)),
            gap,
            st(_ReceiptsCard(d: d)),
            gap,
            st(_ExpensesCard(d: d)),
            gap,
            st(_LabourCard(d: d)),
            gap,
            st(_ShopsCard(d: d)),
            gap,
            Text(context.t('Cost = labour + recorded expenses.'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.sp.muted)),
            const SizedBox(height: Space.lg),
          ],
          ],
          const SizedBox(height: Space.lg),
          AppButton(label: context.t('Back to site'), kind: AppButtonKind.outlined, expand: true, onPressed: () => context.go(Routes.siteDetail(siteId))),
        ],
      );
    },
  );
}

class _ShareRow extends StatelessWidget {
  const _ShareRow({required this.d, required this.busy});
  final SiteReportDocument d;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SiteReportCubit>();
    return ShareBar(
      busy: busy,
      actions: ShareActions(pdf: cubit.pdf, print: SiteReportPdf.printHandler == null ? null : cubit.print, whatsapp: cubit.whatsApp, copy: cubit.copy),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final profitTone = d.profit >= 0 ? MoneyTone.income : MoneyTone.danger;
    Widget w(Widget x) => x;
    final tiles = [
      StatTile(label: context.t('Received'), value: d.received, tone: MoneyTone.income),
      StatTile(label: context.t('Labour cost'), value: d.labour),
      StatTile(label: context.t('Expenses'), value: d.expenses),
      StatTile(label: context.t('Total cost'), value: d.cost),
      StatTile(label: d.profit >= 0 ? context.t('Profit') : context.t('Loss'), value: d.profit.abs(), tone: profitTone),
      StatTile(label: context.t('Pending to recover'), value: d.pending, tone: d.pending > 0 ? MoneyTone.warn : MoneyTone.normal),
      if (d.over > 0) StatTile(label: context.t('Extra received'), value: d.over, tone: MoneyTone.income),
      StatTile(label: context.t('Profit if everything is collected'), value: d.profitIfCollected, tone: d.profitIfCollected >= 0 ? MoneyTone.income : MoneyTone.danger),
      if (d.contract != null) StatTile(label: context.t('Contract value (all time)'), value: d.contract!),
      if (d.contract != null) StatTile(label: context.t('Balance to receive (all time)'), value: d.balance ?? 0, tone: (d.balance ?? 0) > 0 ? MoneyTone.warn : MoneyTone.normal),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${d.siteKind} · ${d.periodText.split(' · ').last}', style: tt.bodyMedium?.copyWith(color: c.muted)),
        const SizedBox(height: Space.sm),
        LayoutBuilder(
          builder: (context, cs) {
            final wd = (cs.maxWidth - Space.sm) / 2;
            return Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [for (final x in tiles) SizedBox(width: wd, child: w(x))],
            );
          },
        ),
      ],
    );
  }
}

class _CostCard extends StatelessWidget {
  const _CostCard({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final slices = costSlices(d.labour, d.byCategory);
    final max = d.received > d.cost ? d.received : d.cost;
    final mx = [max, d.profit.abs(), 1.0].reduce((a, b) => a > b ? a : b);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Received vs Cost'), icon: Icons.compare_arrows_rounded),
          const SizedBox(height: Space.md),
          HBarList(
            max: mx,
            rows: [
              HBarRow(label: context.t('Received'), value: d.received, valueText: inr(d.received), color: c.ok),
              HBarRow(label: context.t('Cost'), value: d.cost, valueText: inr(d.cost), color: c.amber),
              HBarRow(
                label: d.profit >= 0 ? context.t('Profit') : context.t('Loss'),
                value: d.profit.abs(),
                valueText: inr(d.profit.abs()),
                color: d.profit >= 0 ? c.ok : c.danger,
              ),
            ],
          ),
          const SizedBox(height: Space.xl),
          Text(context.t('Where the money went'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: Space.md),
          if (d.cost > 0) ...[
            DonutChart(slices: [for (final x in slices) ChartSlice(x.label, x.value, Color(x.color))], total: d.cost),
            const SizedBox(height: Space.lg),
            Text(context.t('Cost breakdown'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: Space.sm),
            KeyValueRow(label: context.t('Wages'), value: '${pctOf(d.wages, d.cost)}% · ${inr(d.wages)}'),
            KeyValueRow(label: context.t('Allowances'), value: '${pctOf(d.allowances, d.cost)}% · ${inr(d.allowances)}'),
            KeyValueRow(label: context.t('OT'), value: '${pctOf(d.ot, d.cost)}% · ${inr(d.ot)}'),
            if (d.bonus > 0) KeyValueRow(label: context.t('Bonus'), value: '${pctOf(d.bonus, d.cost)}% · ${inr(d.bonus)}'),
            for (final k in ExpCat.keys) KeyValueRow(label: context.t(ExpCat.labelEn[k]!), value: '${pctOf(d.byCategory[k] ?? 0, d.cost)}% · ${inr(d.byCategory[k] ?? 0)}'),
          ] else
            Text(context.t('No money spent in this period.'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}

class _ReceiptsCard extends StatelessWidget {
  const _ReceiptsCard({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Payments received'), icon: Icons.south_west_rounded),
          const SizedBox(height: Space.sm),
          if (d.receipts.isEmpty)
            Text(context.t('No payments in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else
            for (final x in d.receipts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fmtDate(x.date), style: tt.bodyMedium),
                          if (x.extra || x.note.isNotEmpty) Text('${x.extra ? '[${context.t('Extra')}] ' : ''}${x.note}', style: tt.bodySmall?.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                    Text(inr(x.amount), style: tt.titleSmall?.copyWith(color: c.ok)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ExpensesCard extends StatelessWidget {
  const _ExpensesCard({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Expenses'), icon: Icons.north_east_rounded),
          const SizedBox(height: Space.sm),
          if (d.expenseRows.isEmpty)
            Text(context.t('No expenses in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else
            for (final x in d.expenseRows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${fmtDate(x.date)} · ${catLabel(x.category)}${x.credit ? ' (${context.t('Credit')})' : ''}', style: tt.bodyMedium),
                          Text(
                            [if (x.supplier.isNotEmpty) x.supplier, if (x.note.isNotEmpty) x.note, context.t(x.billable ? 'Recover' : 'Our cost')].join(' · '),
                            style: tt.bodySmall?.copyWith(color: c.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(inr(x.amount), style: tt.titleSmall),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _LabourCard extends StatelessWidget {
  const _LabourCard({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Labour (attendance)'), icon: Icons.engineering_outlined),
          const SizedBox(height: Space.sm),
          if (d.workers.isEmpty)
            Text(context.t('No attendance in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else ...[
            for (final x in d.workers)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(x.label, style: tt.bodyMedium)),
                    Text('${x.days}', style: tt.bodySmall?.copyWith(color: c.muted)),
                    const SizedBox(width: Space.lg),
                    SizedBox(
                      width: 92,
                      child: Text(inr(x.total), textAlign: TextAlign.end, style: tt.titleSmall),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(child: Text(context.t('Total'), style: tt.titleSmall)),
                Text('${d.workersDays}', style: tt.bodySmall?.copyWith(color: c.muted)),
                const SizedBox(width: Space.lg),
                SizedBox(
                  width: 92,
                  child: Text(inr(d.workersTotal), textAlign: TextAlign.end, style: tt.titleSmall),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopsCard extends StatelessWidget {
  const _ShopsCard({required this.d});
  final SiteReportDocument d;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Suppliers'), icon: Icons.storefront_outlined),
          const SizedBox(height: Space.sm),
          if (d.shops.isEmpty)
            Text(context.t('No purchases from shops in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else ...[
            for (final x in d.shops)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(x.label, style: tt.bodyMedium)),
                    Text('${x.bills}', style: tt.bodySmall?.copyWith(color: c.muted)),
                    const SizedBox(width: Space.lg),
                    SizedBox(
                      width: 92,
                      child: Text(inr(x.total), textAlign: TextAlign.end, style: tt.titleSmall),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(child: Text(context.t('Total'), style: tt.titleSmall)),
                SizedBox(
                  width: 92,
                  child: Text(inr(d.shopsTotal), textAlign: TextAlign.end, style: tt.titleSmall),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
