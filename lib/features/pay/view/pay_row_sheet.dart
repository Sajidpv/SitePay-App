import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/widgets/toast.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/history.dart';
import '../../../domain/wages.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../pay_documents.dart';
import '../viewmodel/pay_row_cubit.dart';
import '../viewmodel/payments_bloc.dart';
import '../viewmodel/share_cubit.dart';
import '../widgets/history_widgets.dart';
import '../widgets/pay_bits.dart';

/// Opens the detail sheet of one history row.
Future<void> showPayRowSheet(BuildContext context, HistRow row) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: false,
  backgroundColor: Colors.transparent,
  barrierColor: context.sp.scrim,
  builder: (_) => PayRowSheet(row: row),
);

/// Figures of one payment, receipt share (PDF / WhatsApp / Copy), links to the
/// related page and Undo (wages).
class PayRowSheet extends StatelessWidget {
  const PayRowSheet({super.key, required this.row});
  final HistRow row;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => PayRowCubit(c.read<SitePayRepository>(), row)),
      BlocProvider(create: (c) => ShareCubit(c.read<ClipboardService>(), c.read<ShareService>())),
      BlocProvider(create: (c) => PaymentsBloc(c.read<SitePayRepository>())),
    ],
    child: MultiBlocListener(
      listeners: [
        BlocListener<ShareCubit, ShareState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, s) => s.notice!.error ? AppToast.notify(context, context.t(s.notice!.text), error: true) : AppToast.notify(context, context.t(s.notice!.text)),
        ),
        BlocListener<PaymentsBloc, PaymentsState>(
          listenWhen: (a, b) => a.seq != b.seq,
          listener: (context, s) {
            if (s.ok) {
              AppToast.notify(context, context.t('Payment undone'));
              Navigator.of(context).pop();
            }
          },
        ),
      ],
      child: const _RowView(),
    ),
  );
}

class _RowView extends StatelessWidget {
  const _RowView();

  Future<void> _undo(BuildContext context, HistRow x) async {
    final bloc = context.read<PaymentsBloc>();
    final p = x.payout!;
    final name = x.emp != null ? x.emp!.name : t('this employee');
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    Widget muted(String s) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(s, style: tt.bodySmall?.copyWith(color: c.muted)),
    );
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Undo payment?'),
      confirmLabel: context.t('Undo payment'),
      danger: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.isBonusOnly ? context.t('The bonus of {amt} to {name} will be removed from history.', {'amt': inr(p.bonus), 'name': name}) :
            context.t('The payment of {amt} to {name} ({from} – {to}, {days}) will be removed from history.', {
              'amt': inr(p.paidOut),
              'name': name,
              'from': fmtDate(p.from),
              'to': fmtDate(p.to),
              'days': dayText(p.days),
            }),
            style: tt.bodyMedium,
          ),
          if (p.bonus > 0 && !p.isBonusOnly) muted(context.t('This includes the bonus of {amt}.', {'amt': inr(p.bonus)})),
          if (!p.isBonusOnly) muted(
            context.t(
              "Those days become unpaid again and show in Pay. Wages are recalculated from the employee's current rates. If you really paid cash, it is not returned by this app.",
            ),
          ),
          if (p.carry != 0) muted(context.t('The balance of {name} goes back to what it was before this payment.', {'name': name})),
        ],
      ),
    );
    if (ok) bloc.add(PayoutUndoRequested(p.id));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PayRowCubit, PayRowState>(
    builder: (context, s) {
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final x = s.row;
      final p = x.payout;
      final cubit = context.read<PayRowCubit>();
      final share = context.read<ShareCubit>();
      final router = GoRouter.of(context);
      final nav = Navigator.of(context);
      void go(void Function() f) {
        nav.pop();
        f();
      }

      Widget line(String l, String v, {Color? color, bool bold = false}) => PayLine(l, v, color: color, bold: bold);
      Widget menu(IconData icon, String label, VoidCallback onTap, {bool danger = false, String? key}) => InkWell(
        key: key == null ? null : ValueKey<String>(key),
        borderRadius: Radii.rMd,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTouch),
          child: Row(
            children: [
              Icon(icon, size: 20, color: danger ? c.danger : c.accentInk),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(
                  label,
                  style: tt.bodyLarge?.copyWith(color: danger ? c.danger : c.text, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.muted),
            ],
          ),
        ),
      );
      final col = histColor(c, x.kind);
      return AppSheet(
        title: x.name,
        actions: [AppButton(label: context.t('Close'), kind: AppButtonKind.outlined, onPressed: () => nav.pop())],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: Alignment.centerLeft, child: HistKindBadge(x.kind)),
            const SizedBox(height: Space.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                rowSign(x),
                key: const ValueKey('row-amount'),
                style: tt.headlineMedium?.copyWith(color: col, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: Space.sm),
            line(x.kind == HistKind.recv ? context.t('Received on') : context.t('Paid on'), fmtDate(x.date)),
            if (x.kind == HistKind.wage && p != null) ...[
              if (!p.isBonusOnly) ...[
                line(context.t('Period'), '${fmtDate(p.from)} – ${fmtDate(p.to)}'),
                line(context.t('Days'), dayText(p.days)),
                if (p.due != p.total) line(context.t('Wages for the period'), inr(p.total)),
                line(context.t('Total due'), inr(p.due)),
              ],
              if (p.bonus > 0) ...[
                if (!p.isBonusOnly) line(context.t('Wages paid'), inr(p.amount)),
                line(context.t('Bonus'), inr(p.bonus)),
                if (p.bonusNote.isNotEmpty) line(context.t('Bonus note'), p.bonusNote),
                line(context.t('Bonus is a cost of'), s.bonusSite.isEmpty ? context.t('General (no site)') : s.bonusSite),
              ],
              line(context.t('Paid'), inr(x.amount), bold: true),
              if (p.carry != 0) line(p.carry > 0 ? context.t('Balance left') : context.t('Extra paid (advance)'), inr(p.carry.abs()), color: p.carry > 0 ? c.amber : c.text),
              if (p.filterNote.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(p.filterNote, style: tt.bodySmall),
                ),
              if (s.days.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
                    decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
                    child: Column(children: [for (final d in s.days) PayLine(fmtDate(d.date), inr(d.total))]),
                  ),
                ),
            ],
            if (x.kind == HistKind.recv) ...[
              line(context.t('Site'), x.name),
              line(context.t('Type'), x.receipt!.kind == 'extra' ? context.t('Extra work') : context.t('Contract')),
            ],
            if (x.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: Text(x.note, style: tt.bodyMedium?.copyWith(color: c.muted)),
              ),
            const SizedBox(height: Space.lg),
            Text(context.t('Share'), style: tt.labelLarge?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
            BlocBuilder<ShareCubit, ShareState>(
              builder: (context, sh) => ShareBar(
                busy: sh.busy,
                actions: ShareActions(
                  pdf: PayDocHooks.receiptPdf == null ? null : () => share.pdf(PayDocHooks.receiptPdf, cubit.receipt()),
                  print: PayDocHooks.receiptPrint == null ? null : () => share.pdf(PayDocHooks.receiptPrint, cubit.receipt()),
                  whatsapp: () => share.whatsApp(buildReceiptText(cubit.receipt())),
                  copy: () => share.copy(buildReceiptText(cubit.receipt())),
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            const Divider(height: 1),
            if (s.canOpenEmployee)
              menu(Icons.person_rounded, context.t('Open employee payments'), () => go(() => router.go(Routes.staffDetail(x.emp!.id, tab: 'payments'))), key: 'open-employee'),
            if (x.kind == HistKind.sup)
              menu(
                Icons.storefront_rounded,
                context.t('Open supplier ledger'),
                () => go(() => router.push(Routes.supplierDetail(x.supplierPayment!.supplier))),
                key: 'open-supplier',
              ),
            if (s.canOpenSite) menu(Icons.home_work_rounded, context.t('Open site'), () => go(() => router.go(Routes.siteDetail(x.receipt!.siteId))), key: 'open-site'),
            if (x.kind == HistKind.wage) menu(Icons.undo_rounded, context.t('Undo payment'), () => _undo(context, x), danger: true, key: 'undo-payment'),
          ],
        ),
      );
    },
  );
}
