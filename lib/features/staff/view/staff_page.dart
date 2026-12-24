import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_fab.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/staff_list_cubit.dart';
import '../../../core/widgets/fit_segmented.dart';
import '../widgets/employee_form_sheet.dart';
import '../widgets/employee_picker_sheet.dart';
import '../widgets/staff_row_card.dart';
import '../widgets/staff_widgets.dart';

/// Staff tab (`/staff`).
class StaffPage extends StatelessWidget {
  const StaffPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => StaffListCubit(c.read<SitePayRepository>()), child: const StaffView());
}

class StaffView extends StatelessWidget {
  const StaffView({super.key});

  Future<void> _report(BuildContext context) async {
    final id = await pickEmployee(context);
    if (id != null && context.mounted) unawaited(context.push(Routes.staffDetail(id, tab: 'report')));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StaffListCubit>();
    final s = context.watch<StaffListCubit>().state;
    final f = s.filters;
    return PageScaffold.list(
      title: context.t('Staff'),
      icon: Icons.groups_rounded,
      listKey: const PageStorageKey('staff-list'),
      floating: AppFab(key: const ValueKey('add-employee'), label: context.t('Add employee'), onPressed: () => showEmployeeForm(context)),
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                key: const ValueKey('employee-report'),
                label: context.t('Report'),
                icon: Icons.assignment_rounded,
                kind: AppButtonKind.secondary,
                expand: true,
                onPressed: s.hasEmployees ? () => _report(context) : null,
              ),
            ),
          ],
        ),
        if (s.hasEmployees) ...[
          const SizedBox(height: Space.lg),
          TileGrid(
            tiles: [
              MetricSpec(context.t('Total employees'), s.total, money: false, id: 'total'),
              MetricSpec(context.t('Worked today'), s.today, money: false, id: 'today'),
              MetricSpec(context.t('Active'), s.active, money: false, id: 'active'),
              MetricSpec(context.t('Inactive'), s.inactive, money: false, id: 'inactive'),
              MetricSpec(context.t('Wages to pay'), s.wages, tone: s.wages > 0 ? MoneyTone.warn : MoneyTone.normal, id: 'wages'),
              MetricSpec(context.t('Advance given'), s.advance, id: 'advance'),
            ],
          ),
          const SizedBox(height: Space.lg),
          ChipFilterBar(
            query: f.q,
            onQuery: cubit.setQuery,
            searchHint: context.t('Search'),
            chips: [
              FilterChipSpec(id: 'unpaid', label: context.t('Has unpaid'), isToggle: true, active: f.hasUnpaid, onTap: cubit.toggleUnpaid, onClear: cubit.toggleUnpaid),
              FilterChipSpec(
                id: 'sort',
                label: '${context.t('Sort')}: ${f.sort == 'unpaid' ? context.t('Unpaid amount') : context.t('Name')}',
                isToggle: true,
                active: f.sort == 'unpaid',
                onTap: () => cubit.setSort(f.sort == 'unpaid' ? 'name' : 'unpaid'),
                onClear: () => cubit.setSort('name'),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          FitSegmented<String>(
            value: f.show,
            keyPrefix: 'show',
            semanticLabel: context.t('Status'),
            options: [
              ('active', context.t('Active ({n})', {'n': s.active})),
              ('inactive', context.t('Inactive ({n})', {'n': s.inactive})),
              ('all', context.t('All ({n})', {'n': s.total})),
            ],
            onChanged: cubit.setShow,
          ),
          Padding(
            padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
            child: Semantics(header: true, child: Text(context.t('Your staff'), style: Theme.of(context).textTheme.titleMedium)),
          ),
        ],
        if (!s.hasEmployees)
          EmptyState(icon: Icons.groups_outlined, message: context.t('No employees yet.'), actionLabel: context.t('+ Add employee'), onAction: () => showEmployeeForm(context))
        else if (s.rows.isEmpty)
          EmptyState(
            key: const ValueKey('no-match'),
            icon: Icons.search_off_rounded,
            message: context.t('Nothing matches these filters'),
            actionLabel: context.t('Clear filters'),
            onAction: cubit.clearFilters,
          )
        else
          for (var i = 0; i < s.rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: Stagger(
                key: ValueKey('row-${s.rows[i].id}'),
                index: i,
                child: StaffRowCard(row: s.rows[i], onTap: () => context.push(Routes.staffDetail(s.rows[i].id))),
              ),
            ),
      ],
    );
  }
}
