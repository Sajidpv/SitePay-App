import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../domain/filters.dart';
import '../viewmodel/filter_cubit.dart';
import 'filter_sheets.dart';

String _short(BuildContext context, List<String> names) => names.isEmpty
    ? context.t('All')
    : names.length == 1
    ? names.first
    : '${names.length}';

List<String> _siteNames(BuildContext context, FilterState s) => [
  for (final id in s.filters.siteIds)
    if (id == 'none')
      context.t('No site')
    else ...[
      for (final x in s.sites)
        if (x.id == id) x.name,
    ],
];
List<String> _staffNames(FilterState s) => [
  for (final id in s.filters.empIds)
    for (final x in s.staff)
      if (x.id == id) x.name,
];
List<String> _supNames(BuildContext context, FilterState s) => [
  for (final k in s.filters.supKeys)
    if (k.isEmpty) context.t('No supplier') else (s.suppliers.where((x) => x.key == k).map((x) => x.name).firstOrNull ?? k),
];

/// Combinable filters (web `FilterBar`): search + chips that open pickers +
/// removable active pills + "Clear all". [show] ⊂ period, site, staff, supplier.
class PayFilterBar extends StatelessWidget {
  const PayFilterBar({super.key, required this.cubit, this.show = const {'site', 'staff'}, this.search = true});
  final FilterCubit cubit;

  /// Any of: period, site, staff, supplier, cat, status, payBy.
  final Set<String> show;

  /// Show the search box.
  final bool search;

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    bloc: cubit,
    builder: (context, s) {
      final f = s.filters;
      final chips = <FilterChipSpec>[];
      if (show.contains('period')) {
        chips.add(
          FilterChipSpec(
            id: 'period',
            label: context.t('Period: {v}', {'v': periodLabel(f)}),
            active: s.periodActive,
            onTap: () {
              cubit.beginPeriodEdit();
              showFilterSheet(context, cubit, () => const PeriodSheet());
            },
            onClear: () => cubit.setPeriod(s.defaults.period),
          ),
        );
      }
      if (show.contains('site')) {
        final names = _siteNames(context, s);
        chips.add(
          FilterChipSpec(
            id: 'site',
            label: context.t('{label}: {v}', {'label': context.t('Site'), 'v': _short(context, names)}),
            activeText: context.t('{label}: {v}', {'label': context.t('Site'), 'v': names.join(', ')}),
            active: s.siteActive,
            onTap: () => showFilterSheet(context, cubit, () => const SiteFilterSheet(title: 'Site')),
            onClear: cubit.clearSites,
          ),
        );
      }
      if (show.contains('staff')) {
        final names = _staffNames(s);
        chips.add(
          FilterChipSpec(
            id: 'staff',
            label: context.t('Staff: {list}', {'list': _short(context, names)}),
            activeText: context.t('Staff: {list}', {'list': names.join(', ')}),
            active: s.staffActive,
            onTap: () => showFilterSheet(context, cubit, () => const StaffFilterSheet()),
            onClear: cubit.clearStaff,
          ),
        );
      }
      if (show.contains('supplier')) {
        final names = _supNames(context, s);
        chips.add(
          FilterChipSpec(
            id: 'supplier',
            label: context.t('Supplier: {list}', {'list': _short(context, names)}),
            activeText: context.t('Supplier: {list}', {'list': names.join(', ')}),
            active: s.supplierActive,
            onTap: () => showFilterSheet(context, cubit, () => const SupplierFilterSheet()),
            onClear: cubit.clearSuppliers,
          ),
        );
      }
      if (show.contains('cat')) {
        final names = [for (final k in f.catIds) catLabel(k)];
        chips.add(
          FilterChipSpec(
            id: 'cat',
            label: context.t('Category: {list}', {'list': _short(context, names)}),
            activeText: context.t('Category: {list}', {'list': names.join(', ')}),
            active: f.catIds.isNotEmpty,
            onTap: () => showFilterSheet(context, cubit, () => const CategoryFilterSheet()),
            onClear: cubit.clearCategories,
          ),
        );
      }
      if (show.contains('status')) {
        chips.add(
          FilterChipSpec(
            id: 'status',
            label: f.status == 'all' ? context.t('Status') : context.t('Status: {v}', {'v': f.status == 'paid' ? context.t('Paid') : context.t('Unpaid')}),
            active: f.status != s.defaults.status,
            onTap: () => showFilterSheet(
              context,
              cubit,
              () => const ChoiceFilterSheet(title: 'Status', field: 'status', options: [('all', 'All'), ('paid', 'Paid'), ('unpaid', 'Unpaid')]),
            ),
            onClear: () => cubit.setStatus(s.defaults.status),
          ),
        );
      }
      if (show.contains('payBy')) {
        chips.add(
          FilterChipSpec(
            id: 'payBy',
            label: context.t('{label}: {v}', {'label': context.t('Paid by'), 'v': context.t(f.payBy == 'cash' ? 'Cash' : f.payBy == 'credit' ? 'Credit' : 'All')}),
            active: f.payBy != s.defaults.payBy,
            onTap: () => showFilterSheet(
              context,
              cubit,
              () => const ChoiceFilterSheet(title: 'Paid by', field: 'payBy', options: [('all', 'All'), ('cash', 'Cash'), ('credit', 'Credit')]),
            ),
            onClear: () => cubit.setPayBy(s.defaults.payBy),
          ),
        );
      }
      return ChipFilterBar(
        chips: chips,
        query: search ? f.q : null,
        onQuery: search ? cubit.setQuery : null,
        onClearAll: s.anyActive && show.contains('period') ? cubit.clearAll : (chips.any((x) => x.active) || s.hasQuery ? cubit.clearAll : null),
        extraActive: s.hasQuery
            ? [
                FilterChipSpec(id: 'q', label: context.t('Search: {q}', {'q': f.q}), onTap: () {}, onClear: () => cubit.setQuery('')),
              ]
            : const [],
      );
    },
  );
}

/// Period pills of the To-pay screen: This week · This month · Last month ·
/// All time · Other… with the date range under them.
class PeriodPills extends StatelessWidget {
  const PeriodPills({super.key, required this.cubit});
  final FilterCubit cubit;

  static const _std = [('week', 'This week'), ('month', 'This month'), ('lastmonth', 'Last month'), ('all', 'All time')];

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    bloc: cubit,
    builder: (context, s) {
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final f = s.filters;
      final std = _std.any((e) => e.$1 == f.period);
      Widget pill(String id, String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.only(right: Space.sm),
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          excludeSemantics: true,
          onTap: tap,
          child: Material(
            color: on ? c.accent : c.card,
            shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
            child: InkWell(
              key: ValueKey('pill-$id'),
              customBorder: const StadiumBorder(),
              onTap: tap,
              child: AnimatedContainer(
                duration: Motion.dur(context, Motion.base),
                curve: Motion.ease,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                alignment: Alignment.center,
                child: Text(label, style: tt.labelLarge?.copyWith(color: on ? c.onAccent : c.text), maxLines: 1),
              ),
            ),
          ),
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final e in _std) pill(e.$1, context.t(e.$2), f.period == e.$1, () => cubit.setPeriod(e.$1)),
                pill('other', std ? context.t('Other…') : periodLabel(f), !std, () {
                  cubit.beginPeriodEdit();
                  showFilterSheet(context, cubit, () => const PeriodSheet());
                }),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: c.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(_range(periodRange(f)), key: const ValueKey('period-range'), style: tt.bodySmall, maxLines: 2),
              ),
            ],
          ),
        ],
      );
    },
  );

  static String _range(DateRange r) => (r.hasFrom && r.hasTo) ? '${fmtDate(r.from)} – ${fmtDate(r.to)}' : t('All dates');
}
