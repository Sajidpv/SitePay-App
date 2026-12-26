import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart' show expPay;
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../viewmodel/site_slice_cubit.dart';
import 'badges.dart';
import 'choice_chips.dart';
import 'period_filter.dart';

/// "Overall | Labour | Materials | Other costs" chips (web `SiteViewChips`),
/// shared by the site page and the site report page. `null` = Overall.
class SiteViewChips extends StatelessWidget {
  const SiteViewChips({super.key, required this.view, required this.onChanged});
  final SiteSliceKind? view;
  final ValueChanged<SiteSliceKind?> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceChips<SiteSliceKind?>(
    semanticLabel: context.t('Site view'),
    value: view,
    options: [
      (null, context.t('Overall')),
      (SiteSliceKind.labour, context.t('Labour')),
      (SiteSliceKind.material, context.t('Materials')),
      (SiteSliceKind.other, context.t('Other costs')),
    ],
    onChanged: onChanged,
  );
}

/// The Labour / Materials / Other costs report of one site, with its own period.
class SiteSliceBlock extends StatelessWidget {
  const SiteSliceBlock({super.key, required this.siteId, required this.kind, this.filters});
  final String siteId;
  final SiteSliceKind kind;
  final Filters? filters;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('slice-$siteId-${kind.name}'),
    create: (c) => SiteSliceCubit(c.read<SitePayRepository>(), siteId, kind, c.read<ClipboardService>(), c.read<ShareService>(), filters: filters),
    child: const _SliceBody(),
  );
}

class _SliceBody extends StatelessWidget {
  const _SliceBody();

  @override
  Widget build(BuildContext context) => BlocConsumer<SiteSliceCubit, SiteSliceState>(
    listenWhen: (a, b) => a.notice != b.notice || (a.copyFallback != b.copyFallback && b.copyFallback != null),
    listener: (context, s) {
      final n = s.notice;
      if (n != null) AppToast.notify(context, t(n.text), error: n.error);
      if (s.copyFallback != null) {
        final cubit = context.read<SiteSliceCubit>();
        showInfoDialog(context, title: context.t('Copy text'), message: s.copyFallback!).then((_) => cubit.clearCopyFallback());
      }
    },
    builder: (context, s) {
      final cubit = context.read<SiteSliceCubit>();
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final isLabour = s.kind == SiteSliceKind.labour;
      final name = switch (s.kind) {
        SiteSliceKind.labour => context.t('Labour'),
        SiteSliceKind.material => context.t('Materials'),
        SiteSliceKind.other => context.t('Other costs'),
      };
      final period = PeriodChoice(s.filters.period, from: s.filters.from, to: s.filters.to);
      final children = <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: PeriodChip(value: period, onChanged: (p) => cubit.setPeriod(p.period, from: p.from, to: p.to)),
        ),
        const SizedBox(height: Space.lg),
      ];
      if (s.rangeError) {
        children.add(NoteBox(context.t('Pick a valid date range: both dates are needed and "from" must not be after "to".'), tone: NoteTone.danger, icon: Icons.error_outline_rounded));
      } else if (isLabour) {
        final d = s.labour!;
        if (d.rows.isEmpty) {
          children.add(EmptyState(icon: Icons.engineering_outlined, message: context.t('No work recorded at this site for these filters.')));
        } else {
          final max = d.rows.fold<double>(0, (a, x) => x.total > a ? x.total : a);
          children.addAll([
            Text(context.t('Labour – {name}', {'name': s.siteName}), style: tt.titleLarge),
            const SizedBox(height: Space.sm),
            ShareBar(actions: ShareActions(whatsapp: cubit.whatsApp, copy: cubit.copy)),
            const SizedBox(height: Space.lg),
            _Tiles([
              StatTile(label: context.t('Days worked'), value: d.tot.days, text: '${d.tot.days}'),
              StatTile(label: context.t('Wages'), value: d.tot.wages),
              StatTile(label: context.t('Allowances'), value: d.tot.allow),
              StatTile(label: context.t('Overtime'), value: d.tot.ot),
              if (d.tot.bonus > 0) StatTile(label: context.t('Bonus'), value: d.tot.bonus),
              StatTile(label: context.t('Total labour cost'), value: d.tot.total),
              StatTile(label: context.t('Wages to pay'), value: d.unpaid, tone: d.unpaid > 0 ? MoneyTone.warn : MoneyTone.normal),
            ]),
            const SizedBox(height: Space.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: context.t('Cost by worker'), icon: Icons.bar_chart_rounded),
                  const SizedBox(height: Space.md),
                  if (max > 0)
                    HBarList(rows: [for (final x in d.rows) HBarRow(label: x.label, value: x.total, valueText: inr(x.total), color: const Color(0xFF0369A1))])
                  else
                    Text(context.t('Nothing to chart.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            AppCard(
              child: Column(
                children: [
                  for (final x in d.rows) _WorkerRow(label: x.label, days: x.days, wages: x.wages, allow: x.allow, ot: x.ot, bonus: x.bonus, total: x.total),
                  const Divider(),
                  _WorkerRow(label: context.t('Total'), days: d.tot.days, wages: d.tot.wages, allow: d.tot.allow, ot: d.tot.ot, bonus: d.tot.bonus, total: d.tot.total, bold: true),
                ],
              ),
            ),
          ]);
        }
      } else {
        final d = s.costs!;
        final isMat = s.kind == SiteSliceKind.material;
        if (d.list.isEmpty) {
          children.add(EmptyState(
            icon: Icons.receipt_long_outlined,
            message: isMat ? context.t('No materials recorded at this site for these filters.') : context.t('No other costs recorded at this site for these filters.'),
          ));
        } else {
          final gmax = d.groups.fold<double>(0, (a, x) => x.total > a ? x.total : a);
          children.addAll([
            Text(context.t('{name} – {site}', {'name': name, 'site': s.siteName}), style: tt.titleLarge),
            const SizedBox(height: Space.sm),
            ShareBar(actions: ShareActions(whatsapp: cubit.whatsApp, copy: cubit.copy)),
            const SizedBox(height: Space.lg),
            _Tiles([
              StatTile(label: context.t('Total'), value: d.total),
              StatTile(label: context.t('Our cost'), value: d.our),
              StatTile(label: context.t('To recover from client'), value: d.rec, tone: d.rec > 0 ? MoneyTone.warn : MoneyTone.normal),
              StatTile(label: context.t('Entries'), value: d.list.length, text: '${d.list.length}'),
            ]),
            const SizedBox(height: Space.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: isMat ? context.t('By shop / supplier') : context.t('By category'), icon: Icons.bar_chart_rounded),
                  const SizedBox(height: Space.md),
                  if (gmax > 0)
                    HBarList(rows: [for (final x in d.groups) HBarRow(label: x.label, value: x.total, valueText: inr(x.total), color: isMat ? const Color(0xFFB45309) : const Color(0xFF0F766E))])
                  else
                    Text(context.t('Nothing to chart.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            AppCard(
              child: Column(
                children: [
                  for (final x in d.list)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${fmtDate(x.date)}${isMat ? '' : ' · ${catLabel(x.category)}'}${expPay(x) == 'credit' ? ' (${context.t('Credit')})' : ''}', style: tt.bodyMedium),
                                Text(
                                  [if (x.supplier.isNotEmpty) x.supplier, if (x.note.isNotEmpty) x.note, context.t(x.billable ? 'Recover' : 'Our cost')].join(' · '),
                                  style: tt.bodySmall?.copyWith(color: c.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Space.md),
                          Text(inr(x.amount), style: tt.titleSmall),
                        ],
                      ),
                    ),
                  const Divider(),
                  KeyValueRow(label: context.t('Total'), value: inr(d.total), bold: true),
                ],
              ),
            ),
          ]);
        }
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    },
  );
}

class _Tiles extends StatelessWidget {
  const _Tiles(this.tiles);
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cs) {
      final wd = (cs.maxWidth - Space.sm) / 2;
      return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [for (final x in tiles) SizedBox(width: wd, child: x)]);
    },
  );
}

class _WorkerRow extends StatelessWidget {
  const _WorkerRow({required this.label, required this.days, required this.wages, required this.allow, required this.ot, required this.bonus, required this.total, this.bold = false});
  final String label;
  final int days;
  final double wages, allow, ot, bonus, total;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final st = bold ? tt.titleSmall : tt.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label, style: st?.copyWith(fontWeight: FontWeight.w700))),
            Text(inr(total), style: tt.titleSmall),
          ]),
          Text(
            '${days == 1 ? t('1 day') : t('{n} days', {'n': days})} · ${context.t('Wages')} ${inr(wages)} · ${context.t('Allow.')} ${inr(allow)} · ${context.t('OT')} ${inr(ot)}${bonus > 0 ? ' · ${context.t('Bonus')} ${inr(bonus)}' : ''}',
            style: tt.bodySmall?.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}
