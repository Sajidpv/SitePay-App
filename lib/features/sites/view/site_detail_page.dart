import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/hero_card.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/figures.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';
import '../sites_paths.dart';
import '../viewmodel/site_detail_cubit.dart';
import '../viewmodel/site_slice_cubit.dart';
import '../viewmodel/value_cubit.dart';
import '../widgets/site_slice_view.dart';
import '../viewmodel/site_texts.dart';
import '../widgets/badges.dart';
import '../widgets/choice_chips.dart';
import '../widgets/period_filter.dart';
import '../widgets/progress_bar.dart';
import 'site_dialogs.dart';
import 'site_form_sheet.dart';
import 'status_sheet.dart';

/// `/sites/:id` – everything about one site.
class SiteDetailPage extends StatelessWidget {
  const SiteDetailPage({super.key, required this.siteId});
  final String siteId;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => SiteDetailCubit(c.read<SitePayRepository>(), siteId)),
      BlocProvider(create: (_) => ValueCubit<SiteSliceKind?>(null)),
    ],
    child: const SiteDetailView(),
  );
}

class SiteDetailView extends StatelessWidget {
  const SiteDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SiteDetailCubit>().state;
    if (s.gone) {
      return PageScaffold.list(
        title: context.t('Site'),
        onBack: () => closeRoute(context, fallback: Routes.sites),
        children: const [],
      );
    }
    final site = s.site;
    final view = context.watch<ValueCubit<SiteSliceKind?>>().state;
    var i = 0;
    Widget st(Widget w) => Stagger(index: i++, child: w);
    final gap = const SizedBox(height: Space.lg);
    return PageScaffold.list(
      title: site.name,
      onBack: () => closeRoute(context, fallback: Routes.sites),
      listKey: PageStorageKey('site-${site.id}'),
      children: [
        st(SiteViewChips(view: view, onChanged: context.read<ValueCubit<SiteSliceKind?>>().set)),
        gap,
        if (view != null)
          SiteSliceBlock(siteId: site.id, kind: view)
        else ...[
        st(_Hero(s: s)),
        gap,
        st(_MoneyActions(site: site)),
        gap,
        st(_StatusCard(s: s)),
        gap,
        if (site.isContract) ...[st(_ContractCard(s: s)), gap],
        st(_MoneyCard(s: s)),
        gap,
        st(_SpendCard(s: s)),
        gap,
        st(_LabourCard(s: s)),
        gap,
        st(_Shortcuts(s: s)),
        gap,
        st(_ExpensesSection(s: s)),
        gap,
        st(_ReceiptsSection(s: s)),
        gap,
        st(_ManageRow(s: s)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- hero ----

class _Hero extends StatelessWidget {
  const _Hero({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final m = s.money;
    final site = s.site;
    final profit = m.profit;
    final onHero = c.onHero;
    final muted = c.onHeroMuted;
    return HeroCard(
      semanticLabel: site.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  site.name,
                  style: tt.titleLarge?.copyWith(color: onHero),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.xs,
            children: [
              // the badges are designed for a card surface: give them one on the dark hero
              _OnCard(child: SiteStatusPill(status: site.effectiveStatus, date: site.statusDate)),
              _OnCard(child: SiteTypeBadge(isContract: site.isContract)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Text(profit >= 0 ? context.t('Profit') : context.t('Loss'), style: tt.bodyMedium?.copyWith(color: muted)),
          AnimatedCount(
            key: const Key('hero-profit'),
            value: profit.abs(),
            format: AnimatedCount.money,
            style: tt.headlineMedium?.copyWith(color: onHero, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: _HeroFig(label: context.t('Received'), value: m.received),
              ),
              Expanded(
                child: _HeroFig(label: context.t('Spent'), value: m.cost),
              ),
              if (site.isContract)
                Expanded(
                  child: _HeroFig(label: context.t('Balance'), value: m.balance ?? 0),
                ),
            ],
          ),
          if (site.isContract && (site.contractAmount ?? 0) > 0) ...[
            const SizedBox(height: Space.md),
            Text(
              context.t('{p}% of contract received · {recv} of {total}', {'p': m.contractPct, 'recv': inr(m.contractReceived), 'total': inr(site.contractAmount!)}),
              style: tt.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: Space.xs + 2),
            ProgressBar(fraction: m.contractPct / 100, color: onHero, semanticLabel: context.t('{p}% of contract received', {'p': m.contractPct})),
          ],
        ],
      ),
    );
  }
}

class _OnCard extends StatelessWidget {
  const _OnCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(decoration: BoxDecoration(color: context.sp.card, borderRadius: Radii.rPill), child: child);
}

class _HeroFig extends StatelessWidget {
  const _HeroFig({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.bodySmall?.copyWith(color: c.onHeroMuted)),
        AnimatedCount(
          value: value,
          format: AnimatedCount.money,
          style: tt.titleMedium?.copyWith(color: c.onHero, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

// --------------------------------------------------- money in / out ----

class _MoneyActions extends StatelessWidget {
  const _MoneyActions({required this.site});
  final Site site;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
   child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: AppButton(
          label: context.t('+ Payment received'),
          kind: AppButtonKind.moneyIn,
          expand: true,
          onPressed: () => context.push(receiptSheetPath(siteId: site.id, lock: true)),
        ),
      ),
      const SizedBox(width: Space.md),
      Expanded(
        child: AppButton(
          label: context.t('+ Expense'),
          kind: AppButtonKind.moneyOut,
          expand: true,
          onPressed: () => context.push(expenseSheetPath(siteId: site.id, lock: true)),
        ),
      ),
    ],
   ),
  );
}

// -------------------------------------------------------- status ----

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final site = s.site;
    final stt = site.effectiveStatus;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: context.t('Status'),
            icon: Icons.flag_outlined,
            trailing: SiteStatusPill(status: stt, date: site.statusDate),
          ),
          if (site.statusReason.isNotEmpty && stt != SiteStatus.active) ...[
            const SizedBox(height: Space.md),
            Text(site.statusReason, style: tt.bodyMedium?.copyWith(color: c.muted)),
          ],
          if (site.createdAt.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(context.t('Created {date}', {'date': fmtDate(site.createdAt)}), style: tt.bodySmall?.copyWith(color: c.muted)),
          ],
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              AppButton(label: context.t('Change status'), icon: Icons.swap_horiz_rounded, kind: AppButtonKind.secondary, onPressed: () => showStatusSheet(context, site)),
              if (stt != SiteStatus.active) AppButton(label: context.t('Reopen'), icon: Icons.restart_alt_rounded, kind: AppButtonKind.outlined, onPressed: () => _reopen(context)),
            ],
          ),
          if (site.clientName.isNotEmpty || site.clientPhone.isNotEmpty || site.location.isNotEmpty) ...[
            const SizedBox(height: Space.lg),
            Divider(color: c.line, height: 1),
            const SizedBox(height: Space.md),
            if (site.clientName.isNotEmpty) _InfoLine(icon: Icons.person_outline_rounded, text: t('Client: {v}', {'v': site.clientName})),
            if (site.clientPhone.isNotEmpty) _InfoLine(icon: Icons.phone_outlined, text: t('Phone: {v}', {'v': site.clientPhone})),
            if (site.location.isNotEmpty) _InfoLine(icon: Icons.place_outlined, text: site.location),
          ],
        ],
      ),
    );
  }

  Future<void> _reopen(BuildContext context) async {
    final cubit = context.read<SiteDetailCubit>();
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Reopen site?'),
      confirmLabel: context.t('Reopen site'),
      content: ConfirmLines([SiteTexts.reopenBody(s.site), t('The status note is cleared.')]),
    );
    if (ok) cubit.reopen();
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.sp.muted),
        const SizedBox(width: Space.sm),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}

// --------------------------------------------------------- contract ----

class _ContractCard extends StatelessWidget {
  const _ContractCard({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final m = s.money;
    final bal = m.balance ?? 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Contract balance'), icon: Icons.handshake_outlined),
          const SizedBox(height: Space.md),
          KeyValueRow(label: context.t('Contract amount'), value: inr(s.site.contractAmount ?? 0)),
          KeyValueRow(label: context.t('Contract received'), value: inr(m.contractReceived), valueColor: c.ok),
          KeyValueRow(
            label: bal < 0 ? context.t('Received more than the contract') : context.t('Balance still to receive'),
            value: inr(bal.abs()),
            valueColor: bal > 0
                ? c.amber
                : bal < 0
                ? c.ok
                : null,
            bold: true,
          ),
          if (!s.site.matIncluded) ...[
            const SizedBox(height: Space.sm),
            Text(
              context.t('Materials are not included in this contract. Material you buy is charged to the client.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted),
            ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ money ----

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final m = s.money;
    final profit = m.profit;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Money'), icon: Icons.account_balance_wallet_outlined),
          const SizedBox(height: Space.md),
          KeyValueRow(label: context.t('Received'), value: inr(m.received), valueColor: c.ok),
          if (m.extraReceived > 0) KeyValueRow(label: context.t('· Contract {c} · Extra {e}', {'c': inr(m.contractReceived), 'e': inr(m.extraReceived)}), value: ''),
          KeyValueRow(label: context.t('Labour cost booked'), value: inr(m.labour)),
          KeyValueRow(label: context.t('Expenses'), value: inr(m.expenses)),
          if (m.recover > 0) KeyValueRow(label: context.t('To recover'), value: inr(m.recover), valueColor: c.amber),
          if (m.over > 0) KeyValueRow(label: context.t('Extra received'), value: inr(m.over), valueColor: c.ok),
          const Divider(height: Space.xl),
          KeyValueRow(label: profit >= 0 ? context.t('Profit') : context.t('Loss'), value: inr(profit.abs()), valueColor: profit >= 0 ? c.ok : c.danger, bold: true),
        ],
      ),
    );
  }
}

class _SpendCard extends StatelessWidget {
  const _SpendCard({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final m = s.money;
    final slices = costSlices(m.labour, m.byCat);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Where the money went'), icon: Icons.donut_large_rounded),
          const SizedBox(height: Space.md),
          if (m.cost > 0)
            DonutChart(slices: [for (final x in slices) ChartSlice(x.label, x.value, Color(x.color))], total: m.cost, semanticLabel: context.t('Where the money went'))
          else
            Text(context.t('No money spent on this site yet.'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.sp.muted)),
        ],
      ),
    );
  }
}

class _LabourCard extends StatelessWidget {
  const _LabourCard({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final a = s.attendance;
    final m = s.money;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Labour'), icon: Icons.engineering_outlined),
          const SizedBox(height: Space.md),
          if (a.days == 0 && m.bonus == 0)
            Text(context.t('No attendance on this site yet.'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.sp.muted))
          else ...[
            KeyValueRow(label: context.t('Days booked'), value: '${a.days}'),
            KeyValueRow(label: context.t('Workers'), value: '${a.workers}'),
            if (a.days > 0) KeyValueRow(label: context.t('Last attendance'), value: fmtDate(a.lastDate)),
            KeyValueRow(label: context.t('Wages'), value: inr(m.wages)),
            if (m.allow > 0) KeyValueRow(label: context.t('Allowances'), value: inr(m.allow)),
            if (m.ot > 0) KeyValueRow(label: context.t('OT'), value: inr(m.ot)),
            if (m.bonus > 0) KeyValueRow(label: context.t('Bonus'), value: inr(m.bonus)),
            KeyValueRow(label: context.t('Labour cost booked'), value: inr(m.labour), bold: true),
          ],
        ],
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: AppButton(
          label: context.t('Profit / Loss report'),
          icon: Icons.assessment_outlined,
          kind: AppButtonKind.secondary,
          expand: true,
          onPressed: () => context.push(Routes.siteReport(s.site.id)),
        ),
      ),
      const SizedBox(width: Space.md),
      Expanded(
        child: AppButton(
          label: '${context.t('Estimates')}${s.estimates > 0 ? ' (${s.estimates})' : ''}',
          icon: Icons.request_quote_outlined,
          kind: AppButtonKind.outlined,
          expand: true,
          onPressed: () => context.push(Routes.siteEstimates(s.site.id)),
        ),
      ),
    ],
  );
}

// ----------------------------------------------------------- expenses ----

class _ExpensesSection extends StatelessWidget {
  const _ExpensesSection({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<SiteDetailCubit>();
    final f = s.expenseFilter;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Expenses'), icon: Icons.north_east_rounded, trailing: s.expenses.isEmpty ? null : MoneyChipText(inr(s.expensesTotal))),
          const SizedBox(height: Space.md),
          if (s.allExpenses > 0) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  PeriodChip(
                    value: PeriodChoice(f.period, from: f.from, to: f.to),
                    onChanged: (p) => cubit.setExpensePeriod(p.period, from: p.from, to: p.to),
                  ),
                  const SizedBox(width: Space.sm),
                  ChoiceChips<String>(
                    value: f.payBy,
                    options: [('all', context.t('All')), ('cash', context.t('Cash')), ('credit', context.t('Credit'))],
                    onChanged: cubit.setPayBy,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.sm),
            ToggleChips(scroll: true, selected: f.catIds, options: [for (final k in ExpCat.keys) (k, context.t(ExpCat.labelEn[k]!))], onToggle: cubit.toggleCategory),
          ],
          if (s.allExpenses > 0) ...[
            const SizedBox(height: Space.sm),
            Text(context.t('Showing {n} of {total}', {'n': s.expenses.length, 'total': s.allExpenses}), style: tt.bodySmall?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
          ],
          if (s.allExpenses == 0)
            EmptyState(
              compact: true,
              icon: Icons.receipt_long_outlined,
              message: context.t('No expenses yet.'),
              actionLabel: context.t('+ Add expense'),
              onAction: () => context.push(expenseSheetPath(siteId: s.site.id, lock: true)),
            )
          else if (s.expenses.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.filter_alt_off_rounded,
              message: context.t('Nothing matches these filters'),
              actionLabel: context.t('Clear filters'),
              onAction: cubit.clearExpenseFilters,
            )
          else ...[
            for (final x in s.expenses) _ExpenseRow(key: ValueKey('exp-${x.id}'), x: x, site: s.site),
            const SizedBox(height: Space.sm),
            Text(context.t('Tap the Recover / Our cost badge to switch it (you will be asked to confirm).'), style: tt.bodySmall?.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
  }
}

class MoneyChipText extends StatelessWidget {
  const MoneyChipText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.titleMedium);
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({super.key, required this.x, required this.site});
  final Expense x;
  final Site site;

  Future<void> _toggle(BuildContext context) async {
    final cubit = context.read<SiteDetailCubit>();
    final ok = await ConfirmDialog.show(
      context,
      title: SiteTexts.toggleTitle(x),
      confirmLabel: SiteTexts.toggleLabel(x),
      content: ConfirmLines([SiteTexts.toggleMain(x), SiteTexts.toggleDetail(x)]),
    );
    if (ok) cubit.toggleBillable(x.id);
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<SiteDetailCubit>();
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Delete expense?'),
      confirmLabel: context.t('Delete expense'),
      danger: true,
      content: ConfirmLines([SiteTexts.deleteExpenseMain(x, site), SiteTexts.deleteExpenseDetail(x)]),
    );
    if (ok) cubit.deleteExpense(x.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final sub = [fmtDate(x.date), if (x.supplier.isNotEmpty) x.supplier, if (x.note.isNotEmpty) x.note].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.sm,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(inr(x.amount), style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(catLabel(x.category), style: tt.bodyMedium?.copyWith(color: c.muted)),
                    StatusBadge(context.t(expPay(x) == 'credit' ? 'Credit' : 'Cash'), tone: expPay(x) == 'credit' ? PillTone.warn : PillTone.neutral),
                  ],
                ),
                if (sub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(sub, style: tt.bodySmall?.copyWith(color: c.muted)),
                  ),
                const SizedBox(height: Space.xs),
                _BillableBadge(billable: x.billable, onTap: () => _toggle(context)),
              ],
            ),
          ),
          IconButton(
            tooltip: context.t('Edit expense'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => context.push(expenseSheetPath(siteId: site.id, expenseId: x.id, lock: true)),
            icon: Icon(Icons.edit_outlined, color: c.muted),
          ),
          IconButton(
            tooltip: context.t('Delete expense'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => _delete(context),
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
          ),
        ],
      ),
    );
  }
}

class _BillableBadge extends StatelessWidget {
  const _BillableBadge({required this.billable, required this.onTap});
  final bool billable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final label = context.t(billable ? 'Recover' : 'Our cost');
    return Semantics(
      button: true,
      label: context.t(billable ? 'Recover - tap to change to our cost' : 'Our cost - tap to change to recover'),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: Radii.rPill,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 5),
              decoration: BoxDecoration(
                color: billable ? c.warnBg : c.normalBg,
                borderRadius: Radii.rPill,
                border: Border.all(color: billable ? c.amber.withValues(alpha: .4) : c.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: tt.labelSmall?.copyWith(color: billable ? c.warnText : c.normalText, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.swap_horiz_rounded, size: 14, color: billable ? c.warnText : c.normalText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- receipts ----

class _ReceiptsSection extends StatelessWidget {
  const _ReceiptsSection({required this.s});
  final SiteDetailState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<SiteDetailCubit>();
    final f = s.receiptFilter;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: context.t('Payments received'),
            icon: Icons.south_west_rounded,
            trailing: s.receipts.isEmpty ? null : Text(inr(s.receiptsTotal), style: tt.titleMedium?.copyWith(color: c.ok)),
          ),
          const SizedBox(height: Space.md),
          if (s.allReceipts > 0) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  PeriodChip(
                    value: PeriodChoice(f.period, from: f.from, to: f.to),
                    onChanged: (p) => cubit.setReceiptPeriod(p.period, from: p.from, to: p.to),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.sm),
            Text(context.t('Showing {n} of {total}', {'n': s.receipts.length, 'total': s.allReceipts}), style: tt.bodySmall?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
          ],
          if (s.allReceipts == 0)
            EmptyState(
              compact: true,
              icon: Icons.savings_outlined,
              message: context.t('No payments yet.'),
              actionLabel: context.t('+ Payment received'),
              onAction: () => context.push(receiptSheetPath(siteId: s.site.id, lock: true)),
            )
          else if (s.receipts.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.filter_alt_off_rounded,
              message: context.t('Nothing matches these filters'),
              actionLabel: context.t('Clear filters'),
              onAction: cubit.clearReceiptFilters,
            )
          else
            for (final r in s.receipts) _ReceiptRow(key: ValueKey('rec-${r.id}'), r: r, site: s.site),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({super.key, required this.r, required this.site});
  final SiteReceipt r;
  final Site site;

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<SiteDetailCubit>();
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Delete payment?'),
      confirmLabel: context.t('Delete payment'),
      danger: true,
      content: ConfirmLines([SiteTexts.deleteReceiptMain(r, site), SiteTexts.deleteReceiptDetail(r)]),
    );
    if (ok) cubit.deleteReceipt(r.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final sub = [fmtDate(r.date), if (r.note.isNotEmpty) r.note].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      inr(r.amount),
                      style: tt.titleSmall?.copyWith(color: c.ok, fontWeight: FontWeight.w800),
                    ),
                    if (r.isExtra) StatusBadge(context.t('Extra'), tone: PillTone.ok),
                  ],
                ),
                Text(sub, style: tt.bodySmall?.copyWith(color: c.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: context.t('Edit payment'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => context.push(receiptSheetPath(siteId: site.id, receiptId: r.id, lock: true)),
            icon: Icon(Icons.edit_outlined, color: c.muted),
          ),
          IconButton(
            tooltip: context.t('Delete payment'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => _delete(context),
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ manage ----

class _ManageRow extends StatelessWidget {
  const _ManageRow({required this.s});
  final SiteDetailState s;

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<SiteDetailCubit>();
    final repo = context.read<SitePayRepository>();
    final plan = cubit.deletePlan();
    if (plan == null) return;
    if (!await confirmDeleteSite(context, plan) || !context.mounted) return;
    // leave first, so the router's "missing record" redirect never flashes
    closeRoute(context, fallback: Routes.sites);
    repo.deleteSite(plan.siteId);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: AppButton(
          label: context.t('Edit site'),
          icon: Icons.edit_outlined,
          kind: AppButtonKind.outlined,
          expand: true,
          onPressed: () => showSiteFormSheet(context, site: s.site),
        ),
      ),
      const SizedBox(width: Space.md),
      Expanded(
        child: AppButton(label: context.t('Delete site'), icon: Icons.delete_outline_rounded, kind: AppButtonKind.dangerSoft, expand: true, onPressed: () => _delete(context)),
      ),
    ],
  );
}
