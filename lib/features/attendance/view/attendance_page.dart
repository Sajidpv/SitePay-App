import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_fab.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../data/models/site.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import '../viewmodel/attendance_bloc.dart';
import '../widgets/att_row.dart';
import '../widgets/att_sheets.dart';
import 'add_attendance_sheet.dart';
import 'calendar_view.dart';
import 'history_view.dart';

/// Attendance tab. Deep links: `/attendance?date=YYYY-MM-DD&site=<id>&view=cal`.
class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key, this.date, this.siteId, this.calendar = false});
  final String? date;
  final String? siteId;
  final bool calendar;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => AttendanceBloc(c.read<SitePayRepository>(), date: date, siteId: siteId, calendar: calendar),
    child: _SeedSync(date: date, siteId: siteId, calendar: calendar, child: const AttendanceView()),
  );
}

/// Re-applies the URL seed when the same page is opened again with another
/// `?date=` (lifecycle hook only; no state).
class _SeedSync extends StatefulWidget {
  const _SeedSync({required this.date, required this.siteId, required this.calendar, required this.child});
  final String? date;
  final String? siteId;
  final bool calendar;
  final Widget child;

  @override
  State<_SeedSync> createState() => _SeedSyncState();
}

class _SeedSyncState extends State<_SeedSync> {
  @override
  void didUpdateWidget(_SeedSync old) {
    super.didUpdateWidget(old);
    final changed = widget.date != old.date || widget.siteId != old.siteId || widget.calendar != old.calendar;
    if (changed && (widget.date != null || widget.siteId != null || widget.calendar)) {
      context.read<AttendanceBloc>().add(AttSeeded(date: widget.date, siteId: widget.siteId, calendar: widget.calendar));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class AttendanceView extends StatelessWidget {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AttendanceBloc, AttendanceState>(
      listenWhen: (a, b) => b.confirm != null && a.confirm != b.confirm,
      listener: (context, st) async {
        final bloc = context.read<AttendanceBloc>();
        final ok = await showAttConfirm(context, st.confirm!);
        bloc.add(ok ? const AttConfirmAccepted() : const AttConfirmDismissed());
      },
      child: PageScaffold(title: context.t('Attendance'), icon: Icons.fact_check_rounded, body: const _Body()),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AttendanceBloc>().state;
    final bloc = context.read<AttendanceBloc>();
    final day = st.view == AttView.day;
    return Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, cs) {
              final side = cs.maxWidth > Space.maxContent + 2 * Space.page ? (cs.maxWidth - Space.maxContent - 2 * Space.page) / 2 : 0.0;
              return ListView(
                key: const PageStorageKey('attendance-list'),
                padding: EdgeInsets.fromLTRB(Space.page + side, Space.lg, Space.page + side, 120),
                children: [
                  SegmentedPills<String>(
                    semanticLabel: context.t('Attendance'),
                    value: switch (st.view) {
                      AttView.day => 'day',
                      AttView.calendar => 'cal',
                      AttView.history => 'hist',
                    },
                    expand: true,
                    options: [('day', context.t('Day')), ('cal', context.t('Calendar')), ('hist', context.t('History'))],
                    onChanged: (v) => bloc.add(AttViewChanged(v)),
                  ),
                  const SizedBox(height: Space.lg),
                  ...switch (st.view) {
                    AttView.day => _dayChildren(context, st, bloc),
                    AttView.calendar => const [CalendarView()],
                    AttView.history => const [AttHistoryView()],
                  },
                ],
              );
            },
          ),
        ),
        if (day && st.day.allEmps.isNotEmpty)
          Positioned(
            right: Space.lg,
            bottom: Space.lg,
            child: _AddFab(bloc: bloc),
          ),
      ],
    );
  }

  List<Widget> _dayChildren(BuildContext context, AttendanceState st, AttendanceBloc bloc) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final f = st.filters;
    String shortList(List<String> n, String all) => n.isEmpty
        ? all
        : n.length == 1
        ? n.first
        : '${n.length}';
    final sn = siteNames(f.siteIds, st.app);
    final siteLabel = context.t('Marked at');
    final showOpts = [('all', context.t('All')), ('unmarked', context.t('Unmarked')), ('present', context.t('Present')), ('absent', context.t('Absent'))];
    final showCur = showOpts.firstWhere((o) => o.$1 == f.show, orElse: () => showOpts.first).$2;
    final recMarkedStyle = tt.bodySmall;
    final list = st.openDay.emps;
    void openHistory() => bloc.add(const AttViewChanged('hist'));
    return [
      Row(
        children: [
          _StepButton(icon: Icons.chevron_left_rounded, tooltip: context.t('Previous day'), onTap: () => bloc.add(const AttDateStepped(-1))),
          Expanded(
            child: Semantics(
              button: true,
              label: context.t('Date'),
              value: fmtDate(st.date, weekday: true),
              excludeSemantics: true,
              child: OutlinedButton.icon(
                key: const ValueKey('att-date'),
                onPressed: () async {
                  final picked = await showDatePicker(context: context, initialDate: parseDate(st.date), firstDate: DateTime(2000), lastDate: DateTime(2100));
                  if (picked != null) bloc.add(AttDateChanged(dstr(picked)));
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                label: FittedBox(fit: BoxFit.scaleDown, child: Text(fmtDate(st.date, weekday: true), maxLines: 1)),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(kMinTouch)),
              ),
            ),
          ),
          _StepButton(icon: Icons.chevron_right_rounded, tooltip: context.t('Next day'), onTap: () => bloc.add(const AttDateStepped(1))),
        ],
      ),
      const SizedBox(height: Space.md),
      ChipFilterBar(
        query: f.q,
        onQuery: (v) => bloc.add(AttQueryChanged(v)),
        onClearAll: st.filtersActive ? () => bloc.add(const AttFiltersCleared()) : null,
        chips: [
          FilterChipSpec(
            id: 'site',
            label: context.t('{label}: {v}', {'label': siteLabel, 'v': shortList(sn, context.t('All'))}),
            active: f.siteIds.isNotEmpty,
            activeText: context.t('{label}: {v}', {'label': siteLabel, 'v': sn.join(', ')}),
            onTap: () => _siteSheet(context, bloc, siteLabel),
            onClear: () => bloc.add(const AttSiteFilterChanged([])),
          ),
          FilterChipSpec(
            id: 'show',
            label: context.t('{label}: {v}', {'label': context.t('Show'), 'v': showCur}),
            active: f.show != 'all',
            onTap: () => showAttSheet<void>(
              context,
              bloc,
              title: context.t('Show'),
              builder: (ctx) => BlocBuilder<AttendanceBloc, AttendanceState>(
                builder: (ctx, s) => ChoiceList(
                  options: showOpts,
                  value: s.filters.show,
                  onPick: (v) {
                    bloc.add(AttShowChanged(v));
                    Navigator.of(ctx).pop();
                  },
                ),
              ),
            ),
            onClear: () => bloc.add(const AttShowChanged('all')),
          ),
        ],
        extraActive: [
          if (f.q.trim().isNotEmpty) FilterChipSpec(id: 'q', label: context.t('Search: {q}', {'q': f.q}), onTap: () {}, onClear: () => bloc.add(const AttQueryChanged(''))),
        ],
      ),
      const SizedBox(height: Space.sm),
      Text(context.t('{n} of {total} shown', {'n': list.length, 'total': st.openDay.allEmps.length}), style: recMarkedStyle?.copyWith(color: c.muted)),
      const SizedBox(height: Space.md),
      AppDropdown<String>(
        label: context.t('Site for new ticks'),
        value: st.siteEff,
        items: [('', context.t('No site')), for (final s in st.openSites) (s.id, s.name)],
        onChanged: (v) => bloc.add(AttTopSiteChanged(v ?? '')),
      ),
      const SizedBox(height: Space.md),
      _Stats(day: st.openDay),
      const SizedBox(height: Space.lg),
      // someone is missing from the list because they are paid: say where they went
      if (st.nPaidDay > 0 && st.openDay.allEmps.isNotEmpty)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('att-paid-note'),
            onPressed: openHistory,
            icon: const Icon(Icons.history_rounded, size: 18),
            label: Text(context.t('{n} paid, see History', {'n': st.nPaidDay})),
          ),
        ),
      if (st.day.allEmps.isEmpty)
        EmptyState(
          icon: Icons.groups_rounded,
          message: st.app.employees.isNotEmpty ? context.t('All staff are inactive.') : context.t('Add your staff first.'),
          actionLabel: context.t('Go to Staff'),
          onAction: () => context.go(Routes.staff),
        )
      else if (st.openDay.allEmps.isEmpty)
        EmptyState(
          icon: Icons.task_alt_rounded,
          message: context.t('Everyone marked on this day is paid.'),
          actionLabel: context.t('See History'),
          onAction: openHistory,
        )
      else if (list.isEmpty)
        EmptyState(
          icon: Icons.filter_alt_off_rounded,
          message: context.t('Nothing matches these filters'),
          actionLabel: context.t('Clear filters'),
          onAction: () => bloc.add(const AttFiltersCleared()),
        )
      else
        for (var i = 0; i < list.length; i++)
          Padding(
            key: ValueKey('att-card-${list[i].id}'),
            padding: const EdgeInsets.only(bottom: Space.md),
            child: Stagger(
              index: i,
              child: AttRow(st: st, emp: list[i], date: st.date, topSite: st.siteEff),
            ),
          ),
    ];
  }

  void _siteSheet(BuildContext context, AttendanceBloc bloc, String label) {
    showAttSheet<void>(
      context,
      bloc,
      title: label,
      builder: (ctx) => BlocBuilder<AttendanceBloc, AttendanceState>(
        builder: (ctx, s) => MultiPick(
          items: [('none', ctx.t('No site')), for (final x in s.app.sites) (x.id, x.isOpen ? x.name : '${x.name} · ${ctx.t(SiteStatus.labelEn[x.effectiveStatus] ?? 'Active')}')],
          selected: s.filters.siteIds,
          onChanged: (ids) => bloc.add(AttSiteFilterChanged(ids)),
          footnote: ctx.t('Nothing ticked = all sites.'),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
    icon: Icon(icon, size: 28),
  );
}

class _Stats extends StatelessWidget {
  const _Stats({required this.day});
  final AttendanceDayView day;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final big = tt.titleLarge!;
    Widget box(String label, Widget value, {Key? key}) => Expanded(
      child: Container(
        key: key,
        padding: const EdgeInsets.all(Space.md + 2),
        decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Space.xs),
            value,
          ],
        ),
      ),
    );
    Widget count(int n, Color color) => AnimatedCount(
      value: n,
      duration: Motion.base,
      style: big.copyWith(color: color),
    );
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              box(
                context.t('Present'),
                Row(
                  children: [
                    count(day.recs.length, c.text),
                    Text(' / ${day.activeCount}', style: big.copyWith(color: c.text)),
                  ],
                ),
                key: const ValueKey('att-stat-present'),
              ),
              const SizedBox(width: Space.md),
              box(
                context.t('Day total'),
                AnimatedCount(value: day.dayTotal, format: AnimatedCount.money, duration: Motion.slow, style: big),
                key: const ValueKey('att-stat-total'),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              box(context.t('Absent'), count(day.nAbsent, c.danger), key: const ValueKey('att-stat-absent')),
              const SizedBox(width: Space.md),
              box(context.t('Unmarked'), count(day.nUnmarked, c.amber), key: const ValueKey('att-stat-unmarked')),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddFab extends StatelessWidget {
  const _AddFab({required this.bloc});
  final AttendanceBloc bloc;

  @override
  Widget build(BuildContext context) => AppFab(key: const ValueKey('att-add-fab'), label: context.t('Add attendance'), onPressed: () => showAddAttendanceSheet(context, bloc));
}
