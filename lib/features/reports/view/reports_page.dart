import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/fit_segmented.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/toast.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../../pay/viewmodel/filter_cubit.dart';
import '../../pay/viewmodel/share_cubit.dart';
import '../../pay/widgets/pay_filter_bar.dart';
import '../documents/document_service.dart';
import '../viewmodel/report_models.dart';
import '../viewmodel/reports_cubit.dart';
import '../viewmodel/reports_scope.dart';
import '../widgets/report_sections.dart';
import '../widgets/report_share_row.dart';

/// `/reports` and `/reports/:section?…` – the six reports with combinable
/// filters, charts, and the PDF / Print / WhatsApp / Copy row.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key, required this.section, this.query = const {}});
  final ReportSection section;

  /// Deep-link query (`site`, `staff`, `supplier`, `cat`, `period`, `from`, `to`, `status`, `paidBy`, `group`, `sort`).
  final Map<String, String> query;

  @override
  Widget build(BuildContext context) {
    final scope = ReportsScope.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: scope.cubit),
        BlocProvider.value(value: scope.filters),
        BlocProvider(create: (c) => ShareCubit(c.read<ClipboardService>(), c.read<ShareService>())),
        BlocProvider(create: (c) => DocumentCubit(c.read<DocumentService>())),
      ],
      child: _RouteApplier(section: section, query: query, child: const _ReportsView()),
    );
  }
}

/// URL → cubit. A StatefulWidget only for the lifecycle hooks (no UI state):
/// the route is applied after the first frame / whenever the URL changes.
class _RouteApplier extends StatefulWidget {
  const _RouteApplier({required this.section, required this.query, required this.child});
  final ReportSection section;
  final Map<String, String> query;
  final Widget child;

  @override
  State<_RouteApplier> createState() => _RouteApplierState();
}

class _RouteApplierState extends State<_RouteApplier> {
  @override
  void initState() {
    super.initState();
    // Before the first build: the cubit is a plain object, nothing listens yet.
    context.read<ReportsCubit>().applyRoute(widget.section, widget.query);
  }

  @override
  void didUpdateWidget(_RouteApplier old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section || !_same(old.query, widget.query)) {
      final cubit = context.read<ReportsCubit>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cubit.applyRoute(widget.section, widget.query);
      });
    }
  }

  static bool _same(Map<String, String> a, Map<String, String> b) => a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  @override
  Widget build(BuildContext context) => widget.child;
}

Set<String> _filtersFor(ReportSection s) => switch (s) {
  ReportSection.overview => {'period', 'site', 'status'},
  ReportSection.suppliers => {'period', 'site'},
  ReportSection.materials => {'period', 'site', 'staff', 'cat', 'supplier', 'status', 'payBy'},
  ReportSection.weekly => {'site', 'staff', 'cat', 'status'},
  _ => {'period', 'site', 'staff', 'cat', 'status'},
};

class _ReportsView extends StatelessWidget {
  const _ReportsView();

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ShareCubit, ShareState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, s) => AppToast.notify(context, context.t(s.notice!.text), error: s.notice!.error),
        ),
        BlocListener<DocumentCubit, DocumentState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, s) => AppToast.notify(context, context.t(s.notice!.text), error: s.notice!.error),
        ),
      ],
      child: BlocBuilder<ReportsCubit, ReportsState>(
        builder: (context, s) {
          final filters = context.read<FilterCubit>();
          final cubit = context.read<ReportsCubit>();
          final tt = Theme.of(context).textTheme;
          return PageScaffold.list(
            title: context.t('Reports'),
            icon: Icons.bar_chart_rounded,
            listKey: const ValueKey('reports-list'),
            children: [
              _SectionChips(current: s.section),
              const SizedBox(height: Space.md),
              PayFilterBar(cubit: filters, show: _filtersFor(s.section), search: false),
              const SizedBox(height: Space.md),
              if (s.section == ReportSection.labour) ...[
                Text(context.t('Group by'), style: tt.bodySmall),
                const SizedBox(height: Space.xs),
                FitSegmented<String>(
                  semanticLabel: context.t('Group by'),
                  keyPrefix: 'lab-group',
                  value: s.workGroup,
                  options: [('emp', labourGroupLabel('emp')), ('site', labourGroupLabel('site')), ('day', labourGroupLabel('day'))],
                  onChanged: cubit.setWorkGroup,
                ),
                const SizedBox(height: Space.md),
              ],
              if (s.section == ReportSection.materials) ...[
                Text(context.t('Group by'), style: tt.bodySmall),
                const SizedBox(height: Space.xs),
                FitSegmented<String>(
                  semanticLabel: context.t('Group by'),
                  keyPrefix: 'mat-group',
                  value: s.expGroup,
                  options: [for (final g in const ['cat', 'site', 'month', 'supplier']) (g, materialsGroupLabel(g))],
                  onChanged: cubit.setExpGroup,
                ),
                const SizedBox(height: Space.md),
              ],
              AnimatedSwitcher(
                duration: Motion.dur(context, Motion.base),
                switchInCurve: Motion.ease,
                child: KeyedSubtree(key: ValueKey(s.section), child: ReportBody(state: s)),
              ),
              if (s.rangeValid && s.data != null && !s.data!.isEmpty && !s.data!.noMatch) ...[
                const SizedBox(height: Space.xl),
                ReportShareRow(data: s.data!),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Section chips (web `chips-scroll`): horizontally scrolling, selected one
/// scrolled into view. Tapping changes the URL.
class _SectionChips extends StatelessWidget {
  const _SectionChips({required this.current});
  final ReportSection current;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const ValueKey('section-chips'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final s in ReportSection.values)
            Padding(
              padding: const EdgeInsets.only(right: Space.sm),
              child: Semantics(
                button: true,
                selected: s == current,
                label: context.t(s.label),
                excludeSemantics: true,
                onTap: () => context.go(Routes.reportSection(s.slug)),
                child: Material(
                  color: s == current ? c.accent : c.card,
                  shape: StadiumBorder(side: BorderSide(color: s == current ? c.accent : c.inputLine)),
                  child: InkWell(
                    key: ValueKey('section-${s.slug}'),
                    customBorder: const StadiumBorder(),
                    onTap: () => context.go(Routes.reportSection(s.slug)),
                    child: AnimatedContainer(
                      duration: Motion.dur(context, Motion.base),
                      constraints: const BoxConstraints(minHeight: kMinTouch),
                      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                      alignment: Alignment.center,
                      child: Text(context.t(s.label), style: tt.labelLarge?.copyWith(color: s == current ? c.onAccent : c.text), maxLines: 1),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
