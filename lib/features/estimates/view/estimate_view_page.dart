import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../estimate_paths.dart';
import '../viewmodel/estimate_data.dart';
import '../viewmodel/estimate_view_cubit.dart';
import '../widgets/estimate_document.dart';
import '../widgets/full_page.dart';

/// `/estimates/:id` – the saved estimate as a formal document + share row.
class EstimateViewPage extends StatelessWidget {
  const EstimateViewPage({super.key, required this.estimateId});
  final String estimateId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => EstimateViewCubit(c.read<SitePayRepository>(), estimateId, c.read<ClipboardService>(), c.read<ShareService>()),
    child: FullPage(child: EstimateView(estimateId: estimateId)),
  );
}

class EstimateView extends StatelessWidget {
  const EstimateView({super.key, required this.estimateId});
  final String estimateId;

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<EstimateViewCubit>();
    final repo = context.read<SitePayRepository>();
    final d = cubit.state.data;
    if (d == null) return;
    final e = d.estimate;
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Delete estimate?'),
      confirmLabel: context.t('Delete estimate'),
      danger: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('"{name}" will be deleted.', {'name': '${e.title.isNotEmpty ? e.title : context.t('Estimate')}${e.no.isNotEmpty ? ' ${e.no}' : ''}'})),
          const SizedBox(height: Space.sm),
          Text(context.t('This cannot be undone. Your accounts are not affected.'), style: TextStyle(color: context.sp.muted)),
        ],
      ),
    );
    if (!ok || !context.mounted) return;
    // leave first so the "estimate not found" redirect never flashes
    closeRoute(context, fallback: Routes.siteEstimates(e.siteId));
    repo.deleteEstimate(e.id);
    AppToast.success(context, t('Estimate deleted'));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<EstimateViewCubit, EstimateViewState>(
    listenWhen: (a, b) => a.notice != b.notice || (a.copyFallback != b.copyFallback && b.copyFallback != null),
    listener: (context, s) {
      final n = s.notice;
      if (n != null && !s.busy) {
        final msg = t(n.text, n.vars);
        n.error ? AppToast.error(context, msg) : AppToast.success(context, msg);
      }
      if (s.copyFallback != null) {
        final cubit = context.read<EstimateViewCubit>();
        showInfoDialog(context, title: context.t('Copy text'), message: s.copyFallback!).then((_) => cubit.clearCopyFallback());
      }
    },
    builder: (context, s) {
      final d = s.data;
      final cubit = context.read<EstimateViewCubit>();
      return PageScaffold.list(
        title: context.t('Estimate'),
        onBack: () => closeRoute(context, fallback: d != null ? Routes.siteEstimates(d.estimate.siteId) : Routes.estimates),
        actions: [
          if (d != null)
            TextButton.icon(
              key: const Key('edit-estimate'),
              onPressed: () => context.push(estimateEditPath(estimateId)),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(context.t('Edit')),
            ),
        ],
        listKey: PageStorageKey('estimate-$estimateId'),
        children: [
          if (d != null) ...[
            Stagger(index: 0, child: EstimateDocument(data: d)),
            const SizedBox(height: Space.lg),
            Stagger(
              index: 1,
              child: ShareBar(
                busy: s.busy,
                actions: ShareActions(pdf: cubit.pdf, print: EstimatePdf.printHandler == null ? null : cubit.print, whatsapp: cubit.whatsApp, copy: cubit.copy),
              ),
            ),
            const SizedBox(height: Space.md),
            Stagger(
              index: 2,
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(label: context.t('Duplicate'), icon: Icons.copy_rounded, kind: AppButtonKind.outlined, expand: true, onPressed: cubit.duplicate),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: AppButton(
                      label: context.t('Delete estimate'),
                      icon: Icons.delete_outline_rounded,
                      kind: AppButtonKind.dangerSoft,
                      expand: true,
                      onPressed: () => _delete(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Text(
              context.t('Estimates are only quotes. They are never counted in your income, expenses or profit.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.sp.muted),
            ),
          ],
        ],
      );
    },
  );
}
