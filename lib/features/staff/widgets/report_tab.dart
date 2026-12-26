import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/money_text.dart';
import '../viewmodel/employee_detail_cubit.dart';
import '../viewmodel/employee_report.dart';
import 'period_bar.dart';
import 'report_share.dart';
import 'staff_widgets.dart';

/// Rows of the attendance table in the report (web `REP_MAX`).
const int reportMaxRows = 100;

/// Complete report of this employee only + PDF / WhatsApp / Copy.
class ReportTab extends StatelessWidget {
  const ReportTab({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<EmployeeDetailCubit>().state;
    final d = st.data!;
    final f = d.figures;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PeriodBar(),
        const SizedBox(height: Space.sm),
        MutedText(context.t('This report is only for {name}.', {'name': d.employee.name})),
        const SizedBox(height: Space.md),
        AppCard(
          key: const ValueKey('report-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.t('Employee report – {name}', {'name': d.employee.name}), style: tt.titleLarge),
              const SizedBox(height: 2),
              Text(d.periodText, style: tt.bodyMedium),
              Text(context.t('Generated {date}', {'date': fmtDate(d.generatedOn)}), style: tt.bodySmall),
              const SizedBox(height: Space.lg),
              TileGrid(
                tiles: [for (final x in reportTiles(d)) MetricSpec(x.label, x.value, money: x.money, tone: x.warn ? MoneyTone.warn : MoneyTone.normal, id: x.id)],
              ),
              if (f.bySite.isNotEmpty) ...[
                BlockTitle(context.t('By site')),
                _Table(
                  head: [context.t('Site'), context.t('Days'), context.t('Total')],
                  flex: const [5, 2, 3],
                  numeric: const [false, true, true],
                  rows: [
                    for (final x in f.bySite) [x.label, '${x.days}', moneyStr(x.total)],
                  ],
                  foot: [context.t('Total'), '${d.daysWorked}', moneyStr(f.earned)],
                ),
              ],
              if (f.rows.isNotEmpty) ...[
                BlockTitle(context.t('Attendance history')),
                _Table(
                  head: [context.t('Date'), context.t('Site'), context.t('Total'), ''],
                  flex: const [4, 4, 3, 2],
                  numeric: const [false, false, true, false],
                  rows: [
                    for (final r in f.rows.take(reportMaxRows)) [fmtDate(r.rec.date), d.siteOf(r.rec), moneyStr(r.a.total), r.rec.isPaid ? context.t('Paid') : ''],
                  ],
                ),
                if (f.rows.length > reportMaxRows)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: MutedText(context.t('Latest {n} days shown.', {'n': reportMaxRows})),
                  ),
              ],
              if (f.pays.isNotEmpty) ...[
                BlockTitle(context.t('Payments')),
                _Table(
                  head: [context.t('Date'), context.t('Paid'), context.t('Balance')],
                  flex: const [4, 3, 4],
                  numeric: const [false, true, true],
                  rows: [
                    for (final p in f.pays)
                      [
                        fmtDate(p.createdAt),
                        p.bonus > 0 ? '${moneyStr(p.paidOut)}\n${context.t('Bonus {amt}', {'amt': moneyStr(p.bonus)})}' : moneyStr(p.amount),
                        p.carry == 0 ? '–' : (p.carry > 0 ? moneyStr(p.carry) : context.t('Extra {amt}', {'amt': moneyStr(-p.carry)})),
                      ],
                  ],
                ),
              ],
              if (f.bySite.isEmpty && f.rows.isEmpty && f.pays.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Space.lg),
                  child: Text(context.t('No work recorded in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        const EmployeeShareBar(),
      ],
    );
  }
}

/// Simple table of the report (header, rows, optional total row).
class _Table extends StatelessWidget {
  const _Table({required this.head, required this.flex, required this.numeric, required this.rows, this.foot});
  final List<String> head;
  final List<int> flex;
  final List<bool> numeric;
  final List<List<String>> rows;
  final List<String>? foot;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    Widget line(List<String> cells, {TextStyle? style, Color? bg, bool border = true}) => Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: Space.xs),
      decoration: BoxDecoration(
        color: bg,
        border: border ? Border(bottom: BorderSide(color: c.line)) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: flex[i],
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  cells[i],
                  textAlign: numeric[i] ? TextAlign.end : TextAlign.start,
                  style: style ?? tt.bodySmall?.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
            ),
        ],
      ),
    );
    return Column(
      children: [
        line(head, style: tt.labelMedium?.copyWith(color: c.muted)),
        for (final r in rows) line(r),
        if (foot != null) line(foot!, style: tt.labelLarge, bg: c.tile, border: false),
      ],
    );
  }
}
