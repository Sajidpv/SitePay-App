import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/employee.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../attendance_routes.dart';
import '../viewmodel/daily_prompt_bloc.dart';
import '../widgets/att_row.dart';
import '../widgets/att_sheets.dart';

/// Wrap the app shell body with this: once per app start (and only if today's
/// prompt was not seen yet) it opens the "Today's attendance" sheet.
///
/// ```dart
/// DailyPromptHost(child: …shell body…)   // or: maybeShowDailyPrompt(context) once
/// ```
class DailyPromptHost extends StatefulWidget {
  const DailyPromptHost({super.key, required this.child});
  final Widget child;

  static bool _askedThisRun = false;

  /// Forget that the prompt was offered in this app run (tests).
  static void debugReset() => _askedThisRun = false;

  @override
  State<DailyPromptHost> createState() => _DailyPromptHostState();
}

class _DailyPromptHostState extends State<DailyPromptHost> {
  @override
  void initState() {
    super.initState();
    if (DailyPromptHost._askedThisRun) return;
    DailyPromptHost._askedThisRun = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeShowDailyPrompt(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Opens the prompt when [shouldPrompt] says so (active staff not all marked,
/// not seen today, first-run tour finished). Returns when it is closed.
Future<void> maybeShowDailyPrompt(BuildContext context) async {
  final repo = context.read<SitePayRepository>();
  if (repo.needsSetup || !DailyPromptBloc.shouldShow(repo)) return;
  await showDailyPrompt(context);
}

/// Always opens the prompt; marks it seen when it closes (any way).
Future<void> showDailyPrompt(BuildContext context) async {
  final repo = context.read<SitePayRepository>();
  final router = GoRouter.maybeOf(context);
  final bloc = DailyPromptBloc(repo);
  var full = false;
  await showAppSheet<void>(
    context,
    title: context.t('Today’s attendance'),
    actions: [
      AppButton(label: context.t('Later'), kind: AppButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
      AppButton(
        label: context.t('Open full attendance'),
        kind: AppButtonKind.outlined,
        onPressed: () {
          full = true;
          Navigator.of(context).pop();
        },
      ),
      AppButton(label: context.t('Done'), onPressed: () => Navigator.of(context).pop()),
    ],
    builder: (_) => BlocProvider.value(value: bloc, child: const DailyPromptBody()),
  );
  await repo.markPromptSeen();
  final site = bloc.state.siteId;
  final today = bloc.state.today;
  if (full) router?.go(attendanceLink(date: today, siteId: site.isEmpty ? null : site));
  await bloc.close();
}

class DailyPromptBody extends StatelessWidget {
  const DailyPromptBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DailyPromptBloc, DailyPromptState>(
      listenWhen: (a, b) => b.confirm != null && a.confirm != b.confirm,
      listener: (context, st) async {
        final bloc = context.read<DailyPromptBloc>();
        final ok = await showAttConfirm(context, st.confirm!);
        bloc.add(ok ? const PromptConfirmAccepted() : const PromptConfirmDismissed());
      },
      builder: (context, st) {
        final c = context.sp;
        final tt = Theme.of(context).textTheme;
        final bloc = context.read<DailyPromptBloc>();
        final sites = st.openSites;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(fmtDate(st.today, weekday: true), style: tt.bodyMedium?.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
            if (st.hasSites && sites.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: Text(context.t('No active sites. Ticks will have no site.'), style: tt.bodySmall?.copyWith(color: c.muted)),
              ),
            if (sites.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: AppDropdown<String>(
                  key: const ValueKey('prompt-site'),
                  label: context.t('Working at'),
                  value: st.siteId,
                  items: [('', context.t('No site')), for (final s in sites) (s.id, s.name)],
                  onChanged: (v) => bloc.add(PromptSiteChanged(v ?? '')),
                ),
              ),
            for (final e in st.emps)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: _PromptRow(st: st, emp: e),
              ),
            const SizedBox(height: Space.xs),
            Text(
              '${context.t('{n} present', {'n': st.present})}${st.absent > 0 ? ' · ${context.t('{n} absent', {'n': st.absent})}' : ''}',
              key: const ValueKey('prompt-summary'),
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
          ],
        );
      },
    );
  }
}

class _PromptRow extends StatelessWidget {
  const _PromptRow({required this.st, required this.emp});
  final DailyPromptState st;
  final Employee emp;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final bloc = context.read<DailyPromptBloc>();
    final rec = st.rec(emp.id);
    final leave = st.leave(emp.id);
    final locked = rec?.isPaid ?? false;
    final other = rec != null && rec.siteId != null && rec.siteId != st.siteId ? st.siteName(rec.siteId!) : '';
    return Container(
      key: ValueKey('prompt-row-${emp.id}'),
      padding: const EdgeInsets.fromLTRB(Space.md + 2, Space.sm, Space.sm, Space.sm),
      decoration: BoxDecoration(
        color: leave ? c.tile : c.card,
        borderRadius: Radii.rMd,
        border: Border.all(color: rec != null ? c.accent.withValues(alpha: .55) : c.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      emp.name,
                      style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (leave) StatusBadge(context.t('Absent'), tone: PillTone.danger),
                  ],
                ),
                Text(context.t('{amt} / day', {'amt': inr(emp.dailyWage)}), style: tt.bodySmall?.copyWith(color: c.muted)),
                if (other.isNotEmpty) Text(context.t('At {site}', {'site': other}), style: tt.bodySmall?.copyWith(color: c.muted)),
              ],
            ),
          ),
          if (locked)
            Padding(
              padding: const EdgeInsets.only(right: Space.sm),
              child: StatusBadge(context.t('Paid'), tone: PillTone.ok),
            ),
          if (!locked)
            AttRoundButton(
              key: ValueKey('prompt-absent-${emp.id}'),
              label: context.t('Absent'),
              hint: emp.name,
              on: leave,
              danger: true,
              onTap: () => bloc.add(PromptAbsentTapped(emp.id)),
            ),
          AttRoundButton(
            key: ValueKey('prompt-check-${emp.id}'),
            label: context.t('Present'),
            hint: emp.name,
            on: rec != null,
            big: true,
            onTap: locked ? null : () => bloc.add(PromptPresentTapped(emp.id)),
          ),
        ],
      ),
    );
  }
}
