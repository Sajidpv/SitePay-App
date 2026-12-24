import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sitepay/core/widgets/toast.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/filters.dart';
import '../../../domain/suppliers.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../pay_documents.dart';
import '../viewmodel/filter_cubit.dart';
import '../viewmodel/share_cubit.dart';
import '../viewmodel/supplier_detail_cubit.dart';
import '../widgets/pay_filter_bar.dart';

/// Link of the "edit this payment" sheet (`/add/pay-supplier?payment=`).
String editSupplierPaymentLink(String id) => Uri(path: Routes.paySupplierPath, queryParameters: {'payment': id}).toString();

/// `/pay/supplier/:name` – ledger of one shop: credit bought, paid, still due
/// or advance, purchases and payments (period + site filters), statement share.
class SupplierDetailPage extends StatelessWidget {
  const SupplierDetailPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (c) => FilterCubit(c.read<SitePayRepository>(), 'rpt')),
      BlocProvider(create: (c) => SupplierDetailCubit(c.read<SitePayRepository>(), c.read<FilterCubit>(), supKey(name))),
      BlocProvider(create: (c) => ShareCubit(c.read<ClipboardService>(), c.read<ShareService>())),
    ],
    child: BlocListener<ShareCubit, ShareState>(
      listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
      listener: (context, s) => AppToast.notify(context, context.t(s.notice!.text), error: s.notice!.error),
      child: const _SupplierView(),
    ),
  );
}

class _SupplierView extends StatelessWidget {
  const _SupplierView();

  @override
  Widget build(BuildContext context) => BlocBuilder<SupplierDetailCubit, SupplierDetailState>(
    builder: (context, s) {
      final c = context.sp;
      final tt = Theme.of(context).textTheme;
      final cubit = context.read<SupplierDetailCubit>();
      final share = context.read<ShareCubit>();
      final d = s.data;
      final sup = d.sup;
      void back() => closeRoute(context, fallback: Routes.pay);
      if (sup == null) {
        return PageScaffold.list(
          title: context.t('Supplier'),
          onBack: back,
          children: [EmptyState(icon: Icons.storefront_rounded, message: context.t('Nothing recorded for this supplier any more.'))],
        );
      }
      final siteNames = {for (final x in context.read<FilterCubit>().state.sites) x.id: x.name};
      String site(String? id) => (id == null || id.isEmpty || !siteNames.containsKey(id)) ? context.t('No site') : siteNames[id]!;
      return PageScaffold.list(
        title: sup.name,
        icon: Icons.storefront_rounded,
        onBack: back,
        children: [
          AppButton(
            key: const ValueKey('sup-pay'),
            label: context.t('+ Pay supplier'),
            icon: Icons.account_balance_wallet_rounded,
            expand: true,
            onPressed: () => context.push(Routes.paySupplier(supplier: sup.name)),
          ),
          const SizedBox(height: Space.lg),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatTile(label: context.t('Bought on credit'), value: sup.credit),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: StatTile(label: context.t('Paid so far'), value: sup.paid, tone: MoneyTone.income),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: sup.advance > 0
                      ? StatTile(label: context.t('Advance paid'), value: sup.advance)
                      : StatTile(label: context.t('Still to pay'), value: sup.still, tone: sup.still > 0 ? MoneyTone.warn : MoneyTone.normal),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(context.t('Credit, paid and still to pay are all time. The lists below follow the period and site filters.'), style: tt.bodySmall),
          if (sup.credit == 0 && sup.paid > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${context.t('Advance:')} ${context.t('payments recorded but no credit purchases yet.')}', style: tt.bodySmall),
            ),
          const SizedBox(height: Space.lg),
          PayFilterBar(cubit: context.read<FilterCubit>(), show: const {'period', 'site'}),
          const SizedBox(height: Space.lg),
          Text(context.t('Purchases'), style: tt.titleMedium),
          const SizedBox(height: Space.sm),
          if (d.buys.isEmpty)
            Text(context.t('No purchases in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
              child: Column(
                children: [
                  for (final x in d.buys)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(fmtDate(x.date), style: tt.titleSmall),
                                Text('${site(x.siteId)} · ${catLabel(x.category)}', style: tt.bodySmall),
                              ],
                            ),
                          ),
                          const SizedBox(width: Space.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(inr(x.amount), style: tt.titleSmall),
                              StatusBadge(expPay(x) == 'credit' ? context.t('Credit') : context.t('Cash'), tone: expPay(x) == 'credit' ? PillTone.warn : PillTone.neutral),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm),
                    child: Row(
                      children: [
                        Expanded(child: Text(context.t('Total'), style: tt.titleSmall)),
                        Text(inr(d.buysTotal), key: const ValueKey('buys-total'), style: tt.titleSmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.lg),
          Text(context.t('Payments made'), style: tt.titleMedium),
          const SizedBox(height: Space.sm),
          if (d.pays.isEmpty)
            Text(context.t('No payments in this period.'), style: tt.bodyMedium?.copyWith(color: c.muted))
          else ...[
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
              child: Column(
                children: [
                  for (final x in d.pays)
                    InkWell(
                      key: ValueKey('sup-pay-row-${x.id}'),
                      borderRadius: Radii.rSm,
                      onTap: () => context.push(editSupplierPaymentLink(x.id)),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: kMinTouch + 8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(fmtDate(x.date), style: tt.titleSmall),
                                    if (x.note.isNotEmpty) Text(x.note, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              Text(inr(x.amount), style: tt.titleSmall?.copyWith(color: c.ok)),
                              Icon(Icons.chevron_right_rounded, color: c.muted),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm),
                    child: Row(
                      children: [
                        Expanded(child: Text(context.t('Total'), style: tt.titleSmall)),
                        Text(inr(d.paysTotal), key: const ValueKey('pays-total'), style: tt.titleSmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Text(context.t('Tap a payment row to edit or delete it.'), style: tt.bodySmall),
            ),
          ],
          const SizedBox(height: Space.lg),
          BlocBuilder<ShareCubit, ShareState>(
            builder: (context, sh) => ShareBar(
              busy: sh.busy,
              actions: ShareActions(
                pdf: PayDocHooks.supplierStatementPdf == null ? null : () => share.pdf(PayDocHooks.supplierStatementPdf, cubit.statement()),
                print: PayDocHooks.supplierStatementPrint == null ? null : () => share.pdf(PayDocHooks.supplierStatementPrint, cubit.statement()),
                whatsapp: () => share.whatsApp(buildSupplierStatementText(cubit.statement())),
                copy: () => share.copy(buildSupplierStatementText(cubit.statement())),
              ),
            ),
          ),
        ],
      );
    },
  );
}
