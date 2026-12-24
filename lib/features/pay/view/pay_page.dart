import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_fab.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../domain/suppliers.dart';
import '../../../domain/wages.dart';
import '../pay_scope.dart';
import '../viewmodel/filter_cubit.dart';
import '../viewmodel/to_pay_cubit.dart';
import '../widgets/employee_pay_card.dart';
import '../widgets/pay_bits.dart';
import '../widgets/pay_filter_bar.dart';
import '../widgets/pay_hero.dart';
import '../widgets/supplier_due_card.dart';
import 'pay_dialog_sheet.dart';
import 'pay_history_page.dart';

/// `/pay` – the "To pay" half of the Pay tab: hero summary, period + filters,
/// wages per employee, shops & suppliers we owe.
class PayPage extends StatelessWidget {
  const PayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = PayScope.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: scope.toPay),
        BlocProvider.value(value: scope.toPayFilters),
      ],
      child: const _ToPayView(),
    );
  }
}

class _ToPayView extends StatelessWidget {
  const _ToPayView();

  @override
  Widget build(BuildContext context) => BlocBuilder<ToPayCubit, ToPayState>(
    builder: (context, s) {
      final cubit = context.read<ToPayCubit>();
      final filters = context.read<FilterCubit>();
      final v = s.view;
      final tt = Theme.of(context).textTheme;

      Widget wagesSection() {
        if (v.groups.isEmpty && v.paidOnly.isEmpty) {
          return (v.anyUnpaid || s.hasFilters)
              ? NoMatchBox(onClear: filters.clearAll)
              : EmptyState(compact: true, icon: Icons.task_alt_rounded, message: context.t('Nothing unpaid.'));
        }
        Widget card(PayGroup g) => EmployeePayCard(
          g: g,
          paidIn: v.paidBy[g.emp.id] ?? 0,
          expanded: s.expanded.contains(g.emp.id),
          onToggle: () => cubit.toggleBreakdown(g.emp.id),
          onPay: () => showPayDialog(context, cubit.targetFor(g)),
          onPayPart: () => showPayDialog(context, cubit.targetFor(g, partial: true)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (v.dueList.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Row(
                  children: [
                    Text(context.t('Sort'), style: tt.bodySmall),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SegmentedPills<String>(
                          semanticLabel: context.t('Sort'),
                          value: s.sort,
                          options: [('due', context.t('Most due first')), ('name', context.t('Name A–Z'))],
                          onChanged: cubit.setSort,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (v.dueList.isEmpty)
              EmptyState(compact: true, icon: Icons.task_alt_rounded, message: context.t('Everyone is paid up for this period.'))
            else
              for (var i = 0; i < v.dueList.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: Stagger(index: i, child: card(v.dueList[i])),
                ),
            if (v.nDone > 0) ...[
              CollapseHeader(key: const ValueKey('done-header'), label: '${context.t('Done')} (${v.nDone})', open: s.showDone, onTap: cubit.toggleDone),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: s.showDone
                    ? Padding(
                        padding: const EdgeInsets.only(top: Space.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final g in v.doneList)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.md),
                                child: card(g),
                              ),
                            for (final x in v.paidOnly)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.md),
                                child: PaidOnlyTile(
                                  name: x.emp.name,
                                  amount: x.amt,
                                  onTap: () => context.go(Routes.staffDetail(x.emp.id, tab: 'payments')),
                                ),
                              ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        );
      }

      Widget shopsSection() {
        if (v.supHidden) return PayHint(context.t('Shop dues are not linked to staff, so they are hidden while a staff filter is on.'));
        Widget card(SupplierRow x, {bool adv = false}) => SupplierDueCard(
          row: x,
          advance: adv,
          dates: s.dates[x.key] ?? const SupDates('', ''),
          onLedger: () => context.push(Routes.supplierDetail(x.name)),
          onPay: () => context.push(Routes.paySupplier(supplier: x.name)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.siteFilterOn)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: PayHint(context.t('Shop dues are for all sites together; the site filter does not change them.')),
              ),
            if (v.supDue.isEmpty)
              EmptyState(
                compact: true,
                icon: Icons.storefront_rounded,
                message: s.searching && s.shopsOwedAll > 0 ? context.t('No shop matches your search.') : context.t('No supplier dues'),
              )
            else
              for (var i = 0; i < v.supDue.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: Stagger(index: i, child: card(v.supDue[i])),
                ),
            if (v.supAdv.isNotEmpty) ...[
              CollapseHeader(
                key: const ValueKey('adv-header'),
                label: '${context.t('Advance given to shops')} (${v.supAdv.length})',
                open: s.showAdvance,
                onTap: cubit.toggleAdvance,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: s.showAdvance
                    ? Padding(
                        padding: const EdgeInsets.only(top: Space.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final x in v.supAdv)
                              Padding(
                                padding: const EdgeInsets.only(bottom: Space.md),
                                child: card(x, adv: true),
                              ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        );
      }

      return PageScaffold.list(
        title: context.t('Pay'),
        icon: Icons.account_balance_wallet_rounded,
        floating: AppFab(
          key: const ValueKey('pay-fab'),
          label: context.t('Pay'),
          onPressed: () => showFabMenu(context, title: context.t('Pay'), choices: [
            FabChoice(key: const ValueKey('fab-pay-employee'), label: context.t('+ Pay employee'), icon: Icons.person_rounded, kind: AppButtonKind.moneyOut, onTap: () => context.push(Routes.payEmployee())),
            FabChoice(key: const ValueKey('fab-pay-supplier'), label: context.t('+ Pay supplier'), icon: Icons.storefront_rounded, kind: AppButtonKind.moneyOut, onTap: () => context.push(Routes.paySupplier())),
          ]),
        ),
        children: [
          const PaySwitch(history: false),
          const SizedBox(height: Space.lg),
          PayHero(view: v),
          const SizedBox(height: Space.lg),
          PeriodPills(cubit: filters),
          const SizedBox(height: Space.md),
          PayFilterBar(cubit: filters, show: const {'site', 'staff'}),
          const SizedBox(height: Space.md),
          PayHint(context.t('Mark paid only records the payment here; it does not transfer money. Only the days shown on a card are paid.')),
          const SizedBox(height: Space.xl),
          PaySectionTitle(icon: Icons.groups_rounded, title: context.t('Wages'), count: v.dueList.length),
          const SizedBox(height: Space.md),
          wagesSection(),
          const SizedBox(height: Space.xl),
          PaySectionTitle(icon: Icons.storefront_rounded, title: context.t('Shops & suppliers'), count: v.supDue.length),
          const SizedBox(height: Space.md),
          shopsSection(),
        ],
      );
    },
  );
}
