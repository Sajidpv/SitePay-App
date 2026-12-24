import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../domain/filters.dart';
import '../viewmodel/value_cubit.dart';
import 'choice_chips.dart';
import 'cubit_sheet.dart';
import 'date_field.dart';

/// A period as the filters know it: `all|today|week|lastweek|month|lastmonth|custom`.
class PeriodChoice extends Equatable {
  const PeriodChoice(this.period, {this.from = '', this.to = ''});
  final String period;
  final String from;
  final String to;

  PeriodChoice copyWith({String? period, String? from, String? to}) => PeriodChoice(period ?? this.period, from: from ?? this.from, to: to ?? this.to);

  String get label => periodLabel(Filters(period: period, from: from, to: to));

  bool get valid => period != 'custom' || (from.isNotEmpty && to.isNotEmpty && from.compareTo(to) <= 0);

  @override
  List<Object?> get props => [period, from, to];
}

/// Opens the period picker; resolves the new choice (null = cancelled).
Future<PeriodChoice?> showPeriodSheet(BuildContext context, PeriodChoice current) => showCubitSheet<PeriodChoice>(context, (_) => _PeriodSheet(initial: current));

class _PeriodSheet extends StatelessWidget {
  const _PeriodSheet({required this.initial});
  final PeriodChoice initial;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ValueCubit<(PeriodChoice, bool)>((initial, false)),
    child: BlocBuilder<ValueCubit<(PeriodChoice, bool)>, (PeriodChoice, bool)>(
      builder: (context, st) {
        final (p, tried) = st;
        final cubit = context.read<ValueCubit<(PeriodChoice, bool)>>();
        final c = context.sp;
        return AppSheet(
          title: context.t('Period'),
          actions: [
            AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop()),
            AppButton(
              label: context.t('Done'),
              icon: Icons.check_rounded,
              onPressed: () {
                if (!p.valid) {
                  cubit.set((p, true));
                } else {
                  Navigator.of(context).pop(p);
                }
              },
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChoiceChips<String>(
                value: p.period,
                options: [for (final k in periodLabelEn.keys) (k, context.t(periodLabelEn[k]!))],
                onChanged: (v) => cubit.set((p.copyWith(period: v), false)),
              ),
              if (p.period == 'custom') ...[
                const SizedBox(height: Space.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DateField(
                        label: context.t('From'),
                        value: p.from,
                        onChanged: (v) => cubit.set((p.copyWith(from: v), false)),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: DateField(
                        label: context.t('To'),
                        value: p.to,
                        onChanged: (v) => cubit.set((p.copyWith(to: v), false)),
                      ),
                    ),
                  ],
                ),
                if (tried && !p.valid)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.md),
                    child: Text(
                      context.t('Pick a valid date range: both dates are needed and "from" must not be after "to".'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

/// "Period: This month ▾" chip that opens [showPeriodSheet].
class PeriodChip extends StatelessWidget {
  const PeriodChip({super.key, required this.value, required this.onChanged});
  final PeriodChoice value;
  final ValueChanged<PeriodChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final on = value.period != 'all';
    Future<void> open() async {
      final r = await showPeriodSheet(context, value);
      if (r != null) onChanged(r);
    }

    return Semantics(
      button: true,
      selected: on,
      label: '${context.t('Period')}: ${value.label}',
      excludeSemantics: true,
      onTap: open,
      child: Material(
        color: on ? c.accent : c.card,
        shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.date_range_rounded, size: 18, color: on ? c.onAccent : c.muted),
                  const SizedBox(width: Space.sm),
                  Flexible(
                    child: Text(
                      value.label,
                      style: tt.labelMedium?.copyWith(color: on ? c.onAccent : c.text, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, size: 18, color: on ? c.onAccent : c.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
