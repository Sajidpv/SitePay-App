import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../domain/history.dart';
import '../pay_documents.dart';
import '../viewmodel/share_cubit.dart';
import 'history_widgets.dart';

/// The printable / shareable report of the filtered payment history (web
/// `PayHistReport`): filters in the header, totals, By type / By date.
class PayReportView extends StatelessWidget {
  const PayReportView({super.key, required this.data, required this.onBy, required this.share});
  final PaymentHistoryReportData data;
  final ValueChanged<String> onBy;
  final ShareCubit share;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final d = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(context.t('{n} payments', {'n': d.rows.length}), style: tt.bodySmall)),
          ],
        ),
        const SizedBox(height: Space.sm),
        SegmentedPills<String>(
          semanticLabel: context.t('Group report'),
          expand: true,
          value: d.by,
          options: [('type', context.t('By type')), ('date', context.t('By date'))],
          onChanged: onBy,
        ),
        const SizedBox(height: Space.md),
        AppCard(
          key: const ValueKey('hist-report'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.t('Payment history'), style: tt.titleLarge),
              const SizedBox(height: 2),
              Text(d.periodText, key: const ValueKey('report-period'), style: tt.bodySmall),
              Text(d.filterText, key: const ValueKey('report-filters'), style: tt.bodySmall),
              Text(context.t('Generated {date}', {'date': fmtDate(d.generatedOn)}), style: tt.bodySmall),
              const SizedBox(height: Space.md),
              HistoryTiles(wages: d.wages, sups: d.sups, recv: d.recv, net: d.net),
              const SizedBox(height: Space.md),
              if (d.rows.isEmpty)
                Text(context.t('No payments for these filters.'), style: tt.bodyMedium?.copyWith(color: c.muted))
              else if (d.by == 'type')
                for (final k in d.kinds) _TypeSection(data: d, kind: k)
              else
                _DateTable(data: d),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        BlocBuilder<ShareCubit, ShareState>(
          bloc: share,
          builder: (context, sh) => ShareBar(
            busy: sh.busy,
            actions: ShareActions(
              pdf: PayDocHooks.historyReportPdf == null ? null : () => share.pdf(PayDocHooks.historyReportPdf, d),
              print: PayDocHooks.historyReportPrint == null ? null : () => share.pdf(PayDocHooks.historyReportPrint, d),
              whatsapp: () => share.whatsApp(buildHistoryReportText(d)),
              copy: () => share.copy(buildHistoryReportText(d)),
            ),
          ),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.sub, this.flex = 1, this.right = false, this.bold = false, this.color});
  final String text;
  final String? sub;
  final int flex;
  final bool right;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            text,
            textAlign: right ? TextAlign.end : TextAlign.start,
            style: tt.bodyMedium?.copyWith(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          if (sub != null && sub!.isNotEmpty) Text(sub!, textAlign: right ? TextAlign.end : TextAlign.start, style: tt.bodySmall),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();
  @override
  Widget build(BuildContext context) => Divider(height: 1, color: context.sp.line);
}

class _TypeSection extends StatelessWidget {
  const _TypeSection({required this.data, required this.kind});
  final PaymentHistoryReportData data;
  final HistKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final k = kind;
    final rows = data.rowsOf(k);
    final title = k == HistKind.wage
        ? context.t('Wages paid')
        : k == HistKind.sup
        ? context.t('Suppliers paid')
        : context.t('Received');
    final party = k == HistKind.wage
        ? context.t('Employee')
        : k == HistKind.sup
        ? context.t('Supplier')
        : context.t('Site');
    return Padding(
      key: ValueKey('report-type-${k.name}'),
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: tt.titleMedium?.copyWith(color: histColor(c, k))),
          const SizedBox(height: Space.xs),
          Row(
            children: [
              _Cell(context.t('Date'), flex: 3, bold: true),
              _Cell(party, flex: 4, bold: true),
              if (k == HistKind.wage) _Cell(context.t('Balance'), flex: 3, right: true, bold: true),
              _Cell(context.t('Amount'), flex: 3, right: true, bold: true),
            ],
          ),
          const _Rule(),
          for (final x in rows) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cell(fmtDate(x.date), flex: 3),
                  _Cell(x.name, sub: histDetail(x), flex: 4),
                  if (k == HistKind.wage) _Cell(histBalanceText(x), flex: 3, right: true),
                  _Cell(inr(x.amount), flex: 3, right: true),
                ],
              ),
            ),
            const _Rule(),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                _Cell(context.t('Total'), flex: 7, bold: true),
                if (k == HistKind.wage) const _Cell('', flex: 3),
                _Cell(inr(data.totalOf(k)), flex: 3, right: true, bold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateTable extends StatelessWidget {
  const _DateTable({required this.data});
  final PaymentHistoryReportData data;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Column(
      key: const ValueKey('report-by-date'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [_Cell(context.t('Date'), flex: 3, bold: true), _Cell(context.t('Payment'), flex: 5, bold: true), _Cell(context.t('Amount'), flex: 3, right: true, bold: true)],
        ),
        const _Rule(),
        for (final g in data.byDate)
          for (var i = 0; i < g.rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cell(i == 0 ? fmtDate(g.date) : '', flex: 3),
                  _Cell(
                    '${g.rows[i].name} · ${histKindLabel(g.rows[i].kind)}',
                    sub: '${histDetail(g.rows[i])}${g.rows[i].kind == HistKind.wage && g.rows[i].payout!.carry != 0 ? ' · ${histBalanceText(g.rows[i])}' : ''}',
                    flex: 5,
                    bold: true,
                  ),
                  _Cell(histSign(g.rows[i]), flex: 3, right: true, bold: true, color: histColor(c, g.rows[i].kind)),
                ],
              ),
            ),
            const _Rule(),
          ],
      ],
    );
  }
}
