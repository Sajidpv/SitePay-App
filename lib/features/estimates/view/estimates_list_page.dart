import 'package:flutter_bloc/flutter_bloc.dart';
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
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../sites/widgets/badges.dart';
import '../estimate_paths.dart';
import '../viewmodel/estimate_data.dart';
import '../viewmodel/estimates_list_cubit.dart';
import '../widgets/full_page.dart';

/// `/estimates`: every saved estimate, newest first.
class EstimatesPage extends StatelessWidget {
  const EstimatesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => EstimatesListCubit(c.read<SitePayRepository>()),
    child: const FullPage(child: EstimatesListView()),
  );
}

/// `/sites/:id/estimates`: one site's estimates (inside the Sites tab).
class SiteEstimatesPage extends StatelessWidget {
  const SiteEstimatesPage({super.key, required this.siteId});
  final String siteId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => EstimatesListCubit(c.read<SitePayRepository>(), siteId: siteId),
    child: const EstimatesListView(),
  );
}

class EstimatesListView extends StatelessWidget {
  const EstimatesListView({super.key});

  void _new(BuildContext context, String? siteId) => siteId == null ? context.push(Routes.newEstimate()) : context.push(estimateEditorPath(siteId));

  Future<void> _delete(BuildContext context, EstimateRowData r) async {
    final cubit = context.read<EstimatesListCubit>();
    final e = r.estimate;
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
    if (ok && context.mounted) {
      cubit.delete(e.id);
      AppToast.success(context, t('Estimate deleted'));
    }
  }

  void _dup(BuildContext context, EstimateRowData r) {
    final res = context.read<EstimatesListCubit>().duplicate(r.estimate.id);
    if (res.isOk) {
      AppToast.success(context, t('Estimate duplicated as {no}', {'no': res.value!.no}));
    } else {
      AppToast.error(context, t(res.error!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<EstimatesListCubit>().state;
    final cubit = context.read<EstimatesListCubit>();
    final siteId = cubit.siteId;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    var i = 0;
    Widget st(Widget w) => Stagger(index: i++, child: w);
    return PageScaffold.list(
      title: context.t('Estimates'),
      onBack: () => closeRoute(context, fallback: siteId != null ? Routes.siteDetail(siteId) : Routes.home),
      listKey: PageStorageKey('estimates-${siteId ?? 'all'}'),
      children: [
        if (s.site != null)
          st(
            Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Text(s.site!.name, style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: Space.sm),
                  SiteTypeBadge(isContract: s.site!.isContract),
                ],
              ),
            ),
          ),
        if (!s.isEmpty)
          st(
            Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: AppButton(key: const Key('new-estimate'), label: context.t('New estimate'), icon: Icons.add_rounded, expand: true, onPressed: () => _new(context, siteId)),
            ),
          ),
        if (s.isEmpty)
          st(
            EmptyState(
              icon: Icons.request_quote_outlined,
              message: context.t(siteId != null ? 'No estimates for this site yet.' : 'No estimates yet.'),
              actionLabel: context.t('New estimate'),
              onAction: () => _new(context, siteId),
            ),
          )
        else
          for (final r in s.rows)
            st(
              Padding(
                key: ValueKey('est-${r.estimate.id}'),
                padding: const EdgeInsets.only(bottom: Space.md),
                child: _EstimateCard(
                  r: r,
                  showSite: siteId == null,
                  onOpen: () => context.push(Routes.estimate(r.estimate.id)),
                  onEdit: () => context.push(estimateEditPath(r.estimate.id)),
                  onDup: () => _dup(context, r),
                  onDelete: () => _delete(context, r),
                  muted: c.muted,
                ),
              ),
            ),
      ],
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.r, required this.showSite, required this.onOpen, required this.onEdit, required this.onDup, required this.onDelete, required this.muted});
  final EstimateRowData r;
  final bool showSite;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDup;
  final VoidCallback onDelete;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final e = r.estimate;
    final T = r.data.totals;
    final un = T.unpriced;
    final summary = [
      e.materials.length == 1 ? t('1 material') : t('{n} materials', {'n': e.materials.length}),
      if (e.contractItems.isNotEmpty) e.contractItems.length == 1 ? t('1 contract item') : t('{n} contract items', {'n': e.contractItems.length}),
      if (un > 0) un == 1 ? t('1 without price') : t('{n} without price', {'n': un}),
    ].join(' · ');
    return AppCard(
      onTap: onOpen,
      semanticLabel: t('Open estimate {no}', {'no': e.no}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(e.title.isNotEmpty ? e.title : context.t('Estimate'), style: tt.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: Space.sm),
              StatusBadge(e.no, tone: PillTone.accent),
            ],
          ),
          if (showSite && r.siteName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(r.siteName, style: tt.bodyMedium?.copyWith(color: c.accentInk)),
            ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Text(fmtDate(estimateShownDate(e)), style: tt.bodyMedium?.copyWith(color: muted)),
              ),
              if (r.data.anyPrice)
                Text(estMoney(T.grand), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800))
              else
                Text(context.t('No prices'), style: tt.bodyMedium?.copyWith(color: muted)),
            ],
          ),
          const SizedBox(height: 2),
          Text(summary, style: tt.bodySmall?.copyWith(color: muted)),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              _Act(label: context.t('Open'), icon: Icons.visibility_outlined, onTap: onOpen),
              _Act(label: context.t('Edit'), icon: Icons.edit_outlined, onTap: onEdit),
              _Act(label: context.t('Duplicate'), icon: Icons.copy_rounded, onTap: onDup),
              _Act(label: context.t('Delete'), icon: Icons.delete_outline_rounded, onTap: onDelete, danger: true, semantic: context.t('Delete estimate')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Act extends StatelessWidget {
  const _Act({required this.label, required this.icon, required this.onTap, this.danger = false, this.semantic});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;
  final String? semantic;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final fg = danger ? c.danger : c.accentInk;
    return Semantics(
      button: true,
      label: semantic ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: Radii.rMd,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
