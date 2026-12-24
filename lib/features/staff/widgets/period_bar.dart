import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../domain/filters.dart';
import '../viewmodel/employee_detail_cubit.dart';
import '../viewmodel/period_sheet_cubit.dart';
import 'staff_widgets.dart';

const List<String> _quick = ['all', 'week', 'month', 'lastmonth'];

/// Period filter of the employee tabs: All time · This week · This month ·
/// Last month · Other… (sheet: Today, Last week, Custom range) + the date range line.
class PeriodBar extends StatelessWidget {
  const PeriodBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmployeeDetailCubit>();
    final st = context.watch<EmployeeDetailCubit>().state;
    final f = st.filters;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final quick = _quick.contains(f.period);
    final range = st.data?.rangeText ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final k in _quick) _PeriodChip(key: ValueKey('period-$k'), label: context.t(periodLabelEn[k]!), on: f.period == k, onTap: () => cubit.setPeriod(k)),
            _PeriodChip(key: const ValueKey('period-other'), label: quick ? context.t('Other…') : periodLabel(f), on: !quick, more: true, onTap: () => showPeriodSheet(context)),
          ],
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            Icon(Icons.schedule_rounded, size: 16, color: c.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(range, key: const ValueKey('period-range'), style: tt.bodySmall),
            ),
          ],
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({super.key, required this.label, required this.on, required this.onTap, this.more = false});
  final String label;
  final bool on;
  final bool more;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.dur(context, Motion.base),
        curve: Motion.ease,
        decoration: ShapeDecoration(
          color: on ? c.accent : c.card,
          shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: on ? c.onAccent : c.text, fontSize: 14)),
                  if (more) Icon(Icons.expand_more_rounded, size: 18, color: on ? c.onAccent : c.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The "Period" sheet: every period + a custom date range.
Future<void> showPeriodSheet(BuildContext context) {
  final detail = context.read<EmployeeDetailCubit>();
  final f = detail.state.filters;
  final sheet = PeriodSheetCubit(period: f.period, from: f.from, to: f.to);
  return showStaffSheet<void>(
    context,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: detail),
        BlocProvider.value(value: sheet),
      ],
      child: const PeriodSheet(),
    ),
  ).whenComplete(sheet.close);
}

class PeriodSheet extends StatelessWidget {
  const PeriodSheet({super.key});

  Future<void> _pick(BuildContext context, String current, ValueChanged<String> onPick) async {
    final d = await showDatePicker(
      context: context,
      initialDate: current.isEmpty ? parseDate(todayStr()) : parseDate(current),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) onPick(dstr(d));
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.read<EmployeeDetailCubit>();
    final cubit = context.read<PeriodSheetCubit>();
    final s = context.watch<PeriodSheetCubit>().state;
    final active = context.watch<EmployeeDetailCubit>().state.filters;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final current = s.custom ? 'custom' : active.period;
    return AppSheet(
      title: context.t('Period'),
      leadingIcon: Icons.date_range_rounded,
      actions: [AppButton(label: context.t('Close'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop())],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final k in periodOrder)
            InkWell(
              key: ValueKey('sheet-period-$k'),
              borderRadius: Radii.rMd,
              onTap: () {
                if (k == 'custom') {
                  cubit.chooseCustom();
                  detail.setCustomRange(s.from, s.to);
                } else {
                  detail.setPeriod(k);
                  Navigator.of(context).pop();
                }
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kMinTouch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(context.t(periodLabelEn[k]!), style: tt.bodyLarge?.copyWith(fontWeight: current == k ? FontWeight.w700 : FontWeight.w500)),
                      ),
                      if (current == k) Icon(Icons.check_rounded, color: c.accent),
                    ],
                  ),
                ),
              ),
            ),
          if (s.custom) ...[
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    key: const ValueKey('custom-from'),
                    label: context.t('From'),
                    value: s.from,
                    onTap: () => _pick(context, s.from, (v) {
                      cubit.setFrom(v);
                      detail.setCustomRange(v, cubit.state.to);
                    }),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: _DateButton(
                    key: const ValueKey('custom-to'),
                    label: context.t('To'),
                    value: s.to,
                    onTap: () => _pick(context, s.to, (v) {
                      cubit.setTo(v);
                      detail.setCustomRange(cubit.state.from, v);
                    }),
                  ),
                ),
              ],
            ),
            if (s.bad)
              Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Text(
                  context.t('Pick both dates; "from" must not be after "to". Not applied yet.'),
                  style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({super.key, required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: c.inputBg,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.rMd,
        side: BorderSide(color: c.inputLine),
      ),
      child: InkWell(
        borderRadius: Radii.rMd,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: tt.bodySmall),
                Text(value.isEmpty ? '—' : fmtDate(value), style: tt.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
