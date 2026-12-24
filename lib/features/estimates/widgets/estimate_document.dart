import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/estimate.dart';
import '../../../domain/estimates.dart';
import '../viewmodel/estimate_data.dart';

/// The saved estimate as a formal document (what the PDF will print): head
/// with title / number / date, parties, materials, contract items, grand total,
/// notes.
class EstimateDocument extends StatelessWidget {
  const EstimateDocument({super.key, required this.data});
  final EstimateData data;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final e = data.estimate;
    final T = data.totals;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: Radii.rLg,
        border: Border.all(color: c.line),
        boxShadow: c.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title.isNotEmpty ? e.title : context.t('Estimate'), style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      if (e.preparedBy.isNotEmpty) Text(e.preparedBy, style: tt.titleSmall),
                      if (e.phone.isNotEmpty) Text(t('Phone: {v}', {'v': e.phone}), style: tt.bodySmall?.copyWith(color: c.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (e.no.isNotEmpty) Text(e.no, style: tt.titleMedium?.copyWith(color: c.accentInk)),
                    if (e.date.isNotEmpty) Text(fmtDate(e.date), style: tt.bodySmall?.copyWith(color: c.muted)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Party(label: context.t('Site'), value: data.siteName),
                  if (e.clientName.isNotEmpty || e.clientPhone.isNotEmpty) _Party(label: context.t('Client'), value: e.clientName, extra: e.clientPhone),
                ],
              ),
            ),
            if (e.materials.isNotEmpty) ...[
              const SizedBox(height: Space.lg),
              _H(context.t('Materials')),
              _Head(cols: [context.t('Item'), context.t('Qty'), context.t('Rate'), context.t('Amount')]),
              for (final m in e.materials) _MatRow(m: m),
              if (e.materials.any((m) => m.amount != null)) _TotalRow(label: context.t('Materials total'), value: estMoney(T.materials)),
            ],
            if (T.hasContract) ...[
              const SizedBox(height: Space.lg),
              _H(context.t('Contract estimate')),
              _Head(cols: [context.t('Item'), context.t('Qty'), '', context.t('Amount')]),
              for (final x in e.contractItems) _ConRow(x: x),
              if (T.hasFixedPrice || e.contractItems.any((x) => x.amount != null))
                _TotalRow(label: T.hasFixedPrice ? context.t('Contract total (fixed price)') : context.t('Contract total'), value: estMoney(T.contract)),
            ],
            if (data.anyPrice) ...[
              const SizedBox(height: Space.lg),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rMd),
                child: Row(
                  children: [
                    Expanded(child: Text(context.t('Grand total'), style: tt.titleMedium)),
                    Text(
                      estMoney(T.grand),
                      key: const Key('doc-grand'),
                      style: tt.titleLarge?.copyWith(color: c.accentInk, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (T.unpriced > 0)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Text(unpricedText(T.unpriced), style: tt.bodySmall?.copyWith(color: c.muted)),
                ),
            ],
            if (e.notes.isNotEmpty) ...[const SizedBox(height: Space.lg), _H(context.t('Notes / terms')), Text(e.notes, style: tt.bodyMedium)],
          ],
        ),
      ),
    );
  }
}

class _H extends StatelessWidget {
  const _H(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: context.sp.accentInk)),
  );
}

class _Party extends StatelessWidget {
  const _Party({required this.label, required this.value, this.extra = ''});
  final String label;
  final String value;
  final String extra;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(label, style: tt.bodySmall?.copyWith(color: c.muted)),
          ),
          Expanded(child: Text([value, if (extra.isNotEmpty) extra].where((x) => x.isNotEmpty).join(' · '), style: tt.titleSmall)),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.cols});
  final List<String> cols;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final st = Theme.of(context).textTheme.labelSmall?.copyWith(color: c.muted);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(cols[0], style: st)),
          Expanded(
            flex: 3,
            child: Text(cols[1], style: st, textAlign: TextAlign.end),
          ),
          Expanded(
            flex: 3,
            child: Text(cols[2], style: st, textAlign: TextAlign.end),
          ),
          Expanded(
            flex: 3,
            child: Text(cols[3], style: st, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.flex = 3, this.bold = false, this.left = false});
  final String text;
  final int flex;
  final bool bold;
  final bool left;
  @override
  Widget build(BuildContext context) => Expanded(
    flex: flex,
    child: Text(
      text,
      textAlign: left ? TextAlign.start : TextAlign.end,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: bold ? FontWeight.w700 : null, color: bold ? context.sp.text : null),
    ),
  );
}

class _MatRow extends StatelessWidget {
  const _MatRow({required this.m});
  final EstMaterial m;
  @override
  Widget build(BuildContext context) {
    final a = m.amount;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.sp.line.withValues(alpha: .6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cell(m.name, flex: 5, left: true, bold: true),
          _Cell(m.qty != null ? '${estQty(m.qty!)}${m.unit.isNotEmpty ? ' ${unitLabel(m.unit)}' : ''}' : '–'),
          _Cell(m.rate != null ? estMoney(m.rate!) : '–'),
          _Cell(a != null ? estMoney(a) : '–', bold: true),
        ],
      ),
    );
  }
}

class _ConRow extends StatelessWidget {
  const _ConRow({required this.x});
  final EstContractItem x;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: Space.sm),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.sp.line.withValues(alpha: .6))),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                x.name,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: context.sp.text),
              ),
              Text(estKindLabel(x.kind), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.sp.muted)),
            ],
          ),
        ),
        _Cell(x.qty != null ? estQty(x.qty!) : '–'),
        const _Cell(''),
        _Cell(x.amount != null ? estMoney(x.amount!) : '–', bold: true),
      ],
    ),
  );
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.sm),
    child: Row(
      children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    ),
  );
}
