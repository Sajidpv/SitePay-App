import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/motion/motion.dart';
import '../../../data/models/money.dart';
import '../../../domain/filters.dart';
import '../viewmodel/filter_cubit.dart';

/// Opens a picker sheet bound to [cubit] (sheets live above the page, so the
/// Cubit is handed over explicitly).
Future<void> showFilterSheet(BuildContext context, FilterCubit cubit, Widget Function() sheet) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: false,
  backgroundColor: Colors.transparent,
  barrierColor: context.sp.scrim,
  builder: (_) => BlocProvider.value(value: cubit, child: sheet()),
);

/// `Name` or `Name · On hold` (web `siteTag`).
String siteOptionLabel(BuildContext context, SiteOption s) => s.status == null ? s.name : '${s.name} · ${context.t(s.status!)}';

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.on, required this.label, required this.onTap, this.keyValue});
  final bool on;
  final String label;
  final VoidCallback onTap;
  final String? keyValue;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      checked: on,
      inMutuallyExclusiveGroup: false,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: keyValue == null ? null : ValueKey<String>(keyValue!),
        onTap: onTap,
        borderRadius: Radii.rSm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTouch),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Motion.dur(context, Motion.fast),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: on ? c.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: on ? c.accent : c.inputLine, width: 1.6),
                ),
                child: on ? Icon(Icons.check_rounded, size: 18, color: c.onAccent) : null,
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(label, style: Theme.of(context).textTheme.bodyLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllNone extends StatelessWidget {
  const _AllNone({required this.onAll, required this.onNone});
  final VoidCallback onAll;
  final VoidCallback onNone;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppButton(label: context.t('Select all'), kind: AppButtonKind.ghost, onPressed: onAll),
      const SizedBox(width: Space.sm),
      AppButton(label: context.t('None'), kind: AppButtonKind.ghost, onPressed: onNone),
    ],
  );
}

Widget _doneAction(BuildContext context) => AppButton(label: context.t('Done'), expand: true, onPressed: () => Navigator.of(context).pop());

/// Period picker (web `PeriodSheet`): quick periods + custom range.
class PeriodSheet extends StatelessWidget {
  const PeriodSheet({super.key});

  static const _order = ['all', 'today', 'week', 'lastweek', 'month', 'lastmonth', 'custom'];
  static const _label = {'all': 'All time', 'today': 'Today', 'week': 'This week', 'lastweek': 'Last week', 'month': 'This month', 'lastmonth': 'Last month', 'custom': 'Custom'};

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return BlocBuilder<FilterCubit, FilterState>(
      builder: (context, s) {
        final cubit = context.read<FilterCubit>();
        return AppSheet(
          title: context.t('Period'),
          actions: [_doneAction(context)],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final k in _order)
                InkWell(
                  key: ValueKey('period-$k'),
                  borderRadius: Radii.rSm,
                  onTap: () {
                    if (cubit.pickPeriod(k)) Navigator.of(context).pop();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: kMinTouch),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(context.t(_label[k]!), style: tt.bodyLarge?.copyWith(fontWeight: s.draftMode == k ? FontWeight.w800 : FontWeight.w500)),
                        ),
                        if (s.draftMode == k) Icon(Icons.check_rounded, color: c.accent),
                      ],
                    ),
                  ),
                ),
              if (s.draftMode == 'custom') ...[
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    Expanded(
                      child: DateButton(
                        label: context.t('From'),
                        value: s.draftFrom,
                        onPicked: (d) => cubit.setDraftRange(from: d),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: DateButton(
                        label: context.t('To'),
                        value: s.draftTo,
                        onPicked: (d) => cubit.setDraftRange(to: d),
                      ),
                    ),
                  ],
                ),
                if (s.draftBad)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(
                      context.t('Pick both dates; "from" must not be after "to". Not applied yet.'),
                      style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A tappable date field (opens the system date picker).
class DateButton extends StatelessWidget {
  const DateButton({super.key, required this.label, required this.value, required this.onPicked});
  final String label;

  /// `yyyy-MM-dd` or ''.
  final String value;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label ${value.isEmpty ? '' : fmtDate(value)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: Radii.rMd,
        onTap: () async {
          final init = value.isEmpty ? AppClock.now() : parseDate(value);
          final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2000), lastDate: DateTime(2100), locale: Localizations.localeOf(context));
          if (d != null) onPicked(dstr(d));
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          decoration: BoxDecoration(
            color: c.inputBg,
            borderRadius: Radii.rMd,
            border: Border.all(color: c.inputLine),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 18, color: c.muted),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: tt.labelSmall?.copyWith(color: c.muted)),
                    Text(value.isEmpty ? '—' : fmtDate(value), style: tt.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sites picker (web `SiteSheet`): "No site" + every site; nothing ticked = all.
class SiteFilterSheet extends StatelessWidget {
  const SiteFilterSheet({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    builder: (context, s) {
      final cubit = context.read<FilterCubit>();
      final ids = s.filters.siteIds;
      return AppSheet(
        title: context.t(title),
        actions: [_doneAction(context)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AllNone(onAll: cubit.selectAllSites, onNone: cubit.clearSites),
            _CheckRow(keyValue: 'site-none', on: ids.contains('none'), label: context.t('No site'), onTap: () => cubit.toggleSite('none')),
            for (final x in s.sites) _CheckRow(keyValue: 'site-${x.id}', on: ids.contains(x.id), label: siteOptionLabel(context, x), onTap: () => cubit.toggleSite(x.id)),
            const SizedBox(height: Space.sm),
            Text(context.t('Nothing ticked = all sites.'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
    },
  );
}

/// Staff picker (web `StaffSheet`) with "Include inactive staff".
class StaffFilterSheet extends StatelessWidget {
  const StaffFilterSheet({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    builder: (context, s) {
      final cubit = context.read<FilterCubit>();
      final list = s.staffShown;
      return AppSheet(
        title: context.t('Staff'),
        actions: [_doneAction(context)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AllNone(onAll: cubit.selectAllStaff, onNone: cubit.clearStaff),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Text(context.t('No staff yet.'), style: Theme.of(context).textTheme.bodyMedium),
              ),
            for (final e in list)
              _CheckRow(
                keyValue: 'staff-${e.id}',
                on: s.filters.empIds.contains(e.id),
                label: e.active ? e.name : '${e.name} (${context.t('Inactive')})',
                onTap: () => cubit.toggleStaff(e.id),
              ),
            const Divider(height: Space.lg),
            _CheckRow(keyValue: 'staff-inactive', on: s.includeInactive, label: context.t('Include inactive staff'), onTap: cubit.toggleIncludeInactive),
            const SizedBox(height: Space.sm),
            Text(context.t('Nothing ticked = all staff.'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
    },
  );
}

/// Supplier picker (web `SupplierFilterSheet`): "No supplier" + every shop.
class SupplierFilterSheet extends StatelessWidget {
  const SupplierFilterSheet({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    builder: (context, s) {
      final cubit = context.read<FilterCubit>();
      final keys = s.filters.supKeys;
      return AppSheet(
        title: context.t('Supplier'),
        actions: [_doneAction(context)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AllNone(onAll: cubit.selectAllSuppliers, onNone: cubit.clearSuppliers),
            _CheckRow(keyValue: 'sup-none', on: keys.contains(''), label: context.t('No supplier'), onTap: () => cubit.toggleSupplier('')),
            for (final x in s.suppliers) _CheckRow(keyValue: 'sup-${x.key}', on: keys.contains(x.key), label: x.name, onTap: () => cubit.toggleSupplier(x.key)),
            const SizedBox(height: Space.sm),
            Text(context.t('Nothing ticked = all suppliers.'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
    },
  );
}

/// Expense category picker (web `CatSheet`).
class CategoryFilterSheet extends StatelessWidget {
  const CategoryFilterSheet({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    builder: (context, s) {
      final cubit = context.read<FilterCubit>();
      return AppSheet(
        title: context.t('Category'),
        actions: [_doneAction(context)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AllNone(onAll: cubit.selectAllCategories, onNone: cubit.clearCategories),
            for (final k in ExpCat.keys) _CheckRow(keyValue: 'cat-$k', on: s.filters.catIds.contains(k), label: catLabel(k), onTap: () => cubit.toggleCategory(k)),
            const SizedBox(height: Space.sm),
            Text(context.t('Nothing ticked = all categories.'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
    },
  );
}

/// One-of-N choice (status, paid by). [field] = `status` | `payBy`.
class ChoiceFilterSheet extends StatelessWidget {
  const ChoiceFilterSheet({super.key, required this.title, required this.field, required this.options});
  final String title;
  final String field;
  final List<(String, String)> options;

  @override
  Widget build(BuildContext context) => BlocBuilder<FilterCubit, FilterState>(
    builder: (context, s) {
      final cubit = context.read<FilterCubit>();
      final cur = field == 'status' ? s.filters.status : s.filters.payBy;
      final c = context.sp;
      return AppSheet(
        title: context.t(title),
        actions: [_doneAction(context)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final o in options)
              InkWell(
                key: ValueKey('$field-${o.$1}'),
                borderRadius: Radii.rSm,
                onTap: () {
                  field == 'status' ? cubit.setStatus(o.$1) : cubit.setPayBy(o.$1);
                  Navigator.of(context).pop();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kMinTouch),
                  child: Row(
                    children: [
                      Expanded(child: Text(context.t(o.$2), style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: cur == o.$1 ? FontWeight.w800 : FontWeight.w500))),
                      if (cur == o.$1) Icon(Icons.check_rounded, color: c.accent),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
