import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../sites/view/site_form_sheet.dart';
import '../../sites/viewmodel/site_data.dart';
import '../viewmodel/new_estimate_cubit.dart';
import '../widgets/full_page.dart';

/// `/estimates/new` (no site yet): step 1 of the quotation flow – choose the
/// site (or add one), then the estimate list / editor opens.
class NewEstimatePage extends StatelessWidget {
  const NewEstimatePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => NewEstimateCubit(c.read<SitePayRepository>()),
    child: const FullPage(child: _NewEstimateView()),
  );
}

class _NewEstimateView extends StatelessWidget {
  const _NewEstimateView();

  /// Site chosen: its list opens first when it has estimates, else the editor
  /// (the router's redirect decides – same rule for deep links).
  void _go(BuildContext context, String id) => context.pushReplacement(Routes.newEstimate(siteId: id));

  Future<void> _newSite(BuildContext context) async {
    final site = await showSiteFormSheet(context);
    if (site != null && context.mounted) _go(context, site.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<NewEstimateCubit>().state;
    final cubit = context.read<NewEstimateCubit>();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final shown = s.shown;
    var i = 0;
    Widget st(Widget w) => Stagger(index: i++, child: w);
    return PageScaffold.list(
      title: context.t('Quotation / Estimate'),
      onBack: () => closeRoute(context, fallback: Routes.sites),
      children: [
        st(Text(context.t('Step 1: choose the site this estimate is for, or add a new site.'), style: tt.bodyMedium?.copyWith(color: c.muted))),
        const SizedBox(height: Space.lg),
        st(AppButton(key: const Key('new-site'), label: context.t('New site'), icon: Icons.add_rounded, expand: true, onPressed: () => _newSite(context))),
        const SizedBox(height: Space.lg),
        if (s.sites.isEmpty)
          st(EmptyState(icon: Icons.apartment_rounded, message: context.t('No sites yet. Tap "New site" above.')))
        else ...[
          if (s.sites.length > 4) ...[st(DebouncedSearchField(initial: s.query, hint: context.t('Search'), onChanged: cubit.setQuery)), const SizedBox(height: Space.md)],
          if (shown.isEmpty)
            st(EmptyState(icon: Icons.search_off_rounded, message: context.t('Nothing matches this search')))
          else
            for (final x in shown)
              st(
                Padding(
                  key: ValueKey('pick-${x.site.id}'),
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: AppCard(
                    onTap: () => _go(context, x.site.id),
                    semanticLabel: x.site.name,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.site.name, style: tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                              Text(
                                [
                                  siteTypeLabel(x.site),
                                  if (x.estimates > 0) x.estimates == 1 ? t('1 saved estimate') : t('{n} saved estimates', {'n': x.estimates}),
                                ].join(' · '),
                                style: tt.bodySmall?.copyWith(color: c.muted),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.muted),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
