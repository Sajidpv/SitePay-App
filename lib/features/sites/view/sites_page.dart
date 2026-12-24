import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_fab.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/site_data.dart';
import '../viewmodel/sites_cubit.dart';
import '../widgets/badges.dart';
import '../widgets/pick_sheets.dart';
import '../widgets/site_card.dart';
import 'site_dialogs.dart';
import 'site_form_sheet.dart';
import 'site_menu_sheet.dart';
import 'status_sheet.dart';

/// Sites tab.
class SitesPage extends StatelessWidget {
  const SitesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => SitesCubit(c.read<SitePayRepository>()), child: const SitesView());
}

class SitesView extends StatelessWidget {
  const SitesView({super.key});

  Future<void> _newSite(BuildContext context) => showSiteFormSheet(context);

  Future<void> _pickReport(BuildContext context) async {
    final cubit = context.read<SitesCubit>();
    final id = await showPickSheet(
      context,
      title: context.t('Site report'),
      hint: context.t("Choose a site to see only that site's report."),
      items: [
        for (final s in cubit.allSites) PickItem(id: s.id, label: s.name, sub: [siteTypeLabel(s), if (!s.isOpen) statusLabel(s.effectiveStatus)].join(' · ')),
      ],
    );
    if (id != null && context.mounted) unawaited(context.push(Routes.siteReport(id)));
  }

  Future<void> _menu(BuildContext context, SiteCardData d) async {
    final cubit = context.read<SitesCubit>();
    final a = await showSiteMenu(context, site: d.site, estimates: d.estimates);
    if (a == null || !context.mounted) return;
    switch (a) {
      case SiteMenuAction.edit:
        await showSiteFormSheet(context, site: d.site);
      case SiteMenuAction.status:
        await showStatusSheet(context, d.site);
      case SiteMenuAction.report:
        unawaited(context.push(Routes.siteReport(d.site.id)));
      case SiteMenuAction.estimates:
        unawaited(context.push(Routes.siteEstimates(d.site.id)));
      case SiteMenuAction.delete:
        final plan = cubit.deletePlan(d.site.id);
        if (plan == null) return;
        if (await confirmDeleteSite(context, plan) && context.mounted) {
          cubit.deleteSite(d.site.id);
          AppToast.success(context, t('Site deleted'));
        }
    }
  }

  Future<void> _pickStatus(BuildContext context, SitesState s) async {
    final v = await showOptionSheet<String>(
      context,
      title: context.t('Status'),
      selected: s.filters.status,
      options: [
        ('all', context.t('All ({n})', {'n': s.counts['all'] ?? 0})),
        for (final k in SiteStatus.all) (k, '${statusLabel(k)} (${s.counts[k] ?? 0})'),
      ],
    );
    if (v != null && context.mounted) context.read<SitesCubit>().setStatus(v);
  }

  Future<void> _pickType(BuildContext context, SitesState s) async {
    final v = await showOptionSheet<String>(
      context,
      title: context.t('Type'),
      selected: s.filters.type,
      options: [('all', context.t('All')), ('contract', context.t('Contract')), ('normal', context.t('Normal'))],
    );
    if (v != null && context.mounted) context.read<SitesCubit>().setType(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SitesCubit>().state;
    final cubit = context.read<SitesCubit>();
    final f = s.filters;
    final def = cubit.state.filters;
    final statusActive = f.status != 'active';
    final statusText = f.status == 'all' ? context.t('All') : statusLabel(f.status);
    var i = 0;
    Widget st(Widget w) => Stagger(index: i++, child: w);
    return PageScaffold.list(
      title: context.t('Sites'),
      icon: Icons.apartment_rounded,
      listKey: const PageStorageKey('sites-list'),
      floating: AppFab(key: const ValueKey('sites-fab'), label: context.t('Payment received'), onPressed: () => context.push(Routes.addReceipt())),
      children: [
        st(
          ChipFilterBar(
            query: def.q,
            onQuery: cubit.setQuery,
            searchHint: context.t('Search'),
            onClearAll: s.filtered ? cubit.clearFilters : null,
            chips: [
              FilterChipSpec(
                id: 'status',
                label: '${context.t('Status')}: $statusText',
                active: statusActive,
                activeText: '${context.t('Status')}: $statusText',
                onTap: () => _pickStatus(context, s),
                onClear: () => cubit.setStatus('active'),
              ),
              FilterChipSpec(
                id: 'type',
                label: f.type == 'all' ? context.t('Type') : '${context.t('Type')}: ${context.t(f.type == 'contract' ? 'Contract' : 'Normal')}',
                active: f.type != 'all',
                onTap: () => _pickType(context, s),
                onClear: () => cubit.setType('all'),
              ),
              FilterChipSpec(id: 'due', label: context.t('Balance due'), active: f.due, isToggle: true, onTap: cubit.toggleDue, onClear: cubit.toggleDue),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        st(_Totals(s: s)),
        const SizedBox(height: Space.sm),
        st(SecLabel(context.t('Quotes & reports'))),
        st(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AppButton(
                  label: context.t('Quotation / Estimate'),
                  icon: Icons.request_quote_outlined,
                  kind: AppButtonKind.secondary,
                  expand: true,
                  onPressed: () => context.push(Routes.newEstimate()),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: context.t('Report'),
                  icon: Icons.assessment_outlined,
                  kind: AppButtonKind.outlined,
                  expand: true,
                  onPressed: s.isEmpty ? null : () => _pickReport(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        st(SecLabel(context.t('Add or pay'))),
        st(_ActionGrid(onAddSite: () => _newSite(context))),
        const SizedBox(height: Space.sm),
        st(SecLabel(context.t('Your sites'))),
        if (s.isEmpty)
          st(EmptyState(icon: Icons.apartment_rounded, message: context.t('No sites yet.'), actionLabel: context.t('+ Add site'), onAction: () => _newSite(context)))
        else if (s.noMatch)
          st(
            EmptyState(
              icon: Icons.filter_alt_off_rounded,
              message: context.t('Nothing matches these filters'),
              actionLabel: context.t('Clear filters'),
              onAction: cubit.clearFilters,
            ),
          )
        else
          for (final d in s.cards)
            st(
              Padding(
                key: ValueKey('card-${d.site.id}'),
                padding: const EdgeInsets.only(bottom: Space.md),
                child: SiteCard(data: d, onOpen: () => context.push(Routes.siteDetail(d.site.id)), onMore: () => _menu(context, d)),
              ),
            ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.s});
  final SitesState s;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      StatTile(label: context.t('Total received'), value: s.received, tone: MoneyTone.income),
      StatTile(label: context.t('Contract balance'), value: s.balance),
      if (s.recover > 0) StatTile(label: context.t('To recover'), value: s.recover, tone: MoneyTone.warn),
    ];
    return LayoutBuilder(
      builder: (context, cs) {
        final w = (cs.maxWidth - Space.sm) / 2;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      },
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.onAddSite});
  final VoidCallback onAddSite;

  @override
  Widget build(BuildContext context) {
    final items = [
      AppButton(label: context.t('+ Add site'), kind: AppButtonKind.primary, expand: true, onPressed: onAddSite),
      AppButton(label: context.t('+ Expense'), kind: AppButtonKind.moneyOut, expand: true, onPressed: () => context.push(Routes.addExpense())),
      AppButton(label: context.t('+ Pay supplier'), kind: AppButtonKind.secondary, expand: true, onPressed: () => context.push(Routes.paySupplier())),
    ];
    return LayoutBuilder(
      builder: (context, cs) {
        final w = (cs.maxWidth - Space.sm) / 2;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [for (final b in items) SizedBox(width: w, child: b)],
        );
      },
    );
  }
}
