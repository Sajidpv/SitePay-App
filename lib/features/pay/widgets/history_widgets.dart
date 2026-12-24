import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/history.dart';
import '../../../domain/wages.dart';
import '../pay_documents.dart';

Color histColor(SitePayColors c, HistKind k) => k == HistKind.recv ? c.ok : c.amber;

IconData histIcon(HistKind k) => switch (k) {
  HistKind.wage => Icons.person_rounded,
  HistKind.sup => Icons.storefront_rounded,
  HistKind.recv => Icons.south_west_rounded,
};

PillTone histTone(HistKind k) => k == HistKind.recv ? PillTone.ok : PillTone.warn;

/// `Wages` / `Supplier` / `Received` badge.
class HistKindBadge extends StatelessWidget {
  const HistKindBadge(this.kind, {super.key});
  final HistKind kind;
  @override
  Widget build(BuildContext context) => StatusBadge(histKindLabel(kind), tone: histTone(kind));
}

/// "May 2026" for a `yyyy-MM` key.
String monthTitle(String key) {
  final p = key.split('-');
  final m = p.length > 1 ? int.tryParse(p[1]) : null;
  if (p.length < 2 || m == null || m < 1 || m > 12) return key;
  return '${monthNames()[m - 1]} ${p[0]}';
}

/// Four tiles: Wages paid · Suppliers paid · Received · Net.
class HistoryTiles extends StatelessWidget {
  const HistoryTiles({super.key, required this.wages, required this.sups, required this.recv, required this.net});
  final double wages, sups, recv, net;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    Widget tile(String id, String label, Widget value, Color accent) => Container(
      key: ValueKey('hist-tile-$id'),
      padding: const EdgeInsets.all(Space.md + 2),
      decoration: BoxDecoration(
        color: c.tile,
        borderRadius: Radii.rMd,
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: Space.xs),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: value),
        ],
      ),
    );
    final big = tt.titleLarge!;
    final netColor = net >= 0 ? c.ok : c.amber;
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: tile(
                  'wages',
                  context.t('Wages paid'),
                  AnimatedCount(
                    value: wages,
                    format: AnimatedCount.money,
                    style: big.copyWith(color: c.amber),
                  ),
                  c.amber,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: tile(
                  'sups',
                  context.t('Suppliers paid'),
                  AnimatedCount(
                    value: sups,
                    format: AnimatedCount.money,
                    style: big.copyWith(color: c.amber),
                  ),
                  c.amber,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: tile(
                  'recv',
                  context.t('Received'),
                  AnimatedCount(
                    value: recv,
                    format: AnimatedCount.money,
                    style: big.copyWith(color: c.ok),
                  ),
                  c.ok,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: tile(
                  'net',
                  context.t('Net (received − paid)'),
                  AnimatedCount(
                    value: net,
                    format: (n) => '${n < 0 ? '−' : ''}${inr(n.abs())}',
                    style: big.copyWith(color: netColor),
                  ),
                  netColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One payment of the list (web `PayRow`).
class HistoryRowTile extends StatelessWidget {
  const HistoryRowTile({super.key, required this.row, required this.onTap});
  final HistRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final x = row;
    final p = x.payout;
    final sub = <String>[
      if (x.kind == HistKind.wage)
        '${t('{from} – {to}', {'from': fmtDate(p!.from), 'to': fmtDate(p.to)})} · ${dayText(p.days)}'
      else if (x.kind == HistKind.recv) ...[
        x.receipt!.kind == 'extra' ? t('Extra work') : t('Contract'),
        if (x.note.isNotEmpty) x.note,
      ] else if (x.note.isNotEmpty)
        x.note,
    ];
    final col = histColor(c, x.kind);
    return Semantics(
      button: true,
      label: '${x.name}, ${histKindLabel(x.kind)}, ${fmtDate(x.date)}, ${rowSign(x)}',
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        scale: .985,
        child: Material(
          color: c.card,
          borderRadius: Radii.rMd,
          child: InkWell(
            key: ValueKey('hist-row-${x.id}'),
            borderRadius: Radii.rMd,
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(horizontal: Space.md + 2, vertical: Space.md),
              decoration: BoxDecoration(
                borderRadius: Radii.rMd,
                border: Border.all(color: c.line),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: col.withValues(alpha: .14), shape: BoxShape.circle),
                    child: Icon(histIcon(x.kind), size: 18, color: col),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(x.name, style: tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: Space.sm,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            HistKindBadge(x.kind),
                            Text(fmtDate(x.date), style: tt.bodySmall),
                          ],
                        ),
                        if (sub.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(sub.join(' · '), style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                        if (x.kind == HistKind.wage && p!.carry != 0)
                          Text(
                            p.carry > 0 ? t('Balance left {amt}', {'amt': inr(p.carry)}) : t('Extra {amt}', {'amt': inr(-p.carry)}),
                            style: tt.bodySmall?.copyWith(color: p.carry > 0 ? c.amber : c.muted, fontWeight: p.carry > 0 ? FontWeight.w700 : null),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 118),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        rowSign(x),
                        style: tt.titleSmall?.copyWith(color: col, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Share row with the actions that exist: PDF only when its hook is installed.
ShareActions payShareActions({VoidCallback? pdf, required VoidCallback whatsapp, required VoidCallback copy}) => ShareActions(pdf: pdf, whatsapp: whatsapp, copy: copy);
