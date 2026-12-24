import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/avatar_initial.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/employee_detail_cubit.dart';
import '../widgets/attendance_tab.dart';
import '../widgets/detail_tabs.dart';
import '../widgets/overview_tab.dart';
import '../widgets/payments_tab.dart';
import '../widgets/report_tab.dart';

/// `/staff/:id?tab=overview|attendance|payments|report`
class EmployeeDetailPage extends StatelessWidget {
  const EmployeeDetailPage({super.key, required this.id, this.tab = EmployeeTab.overview});
  final String id;
  final EmployeeTab tab;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('emp-$id'),
    create: (c) => EmployeeDetailCubit(c.read<SitePayRepository>(), id),
    child: EmployeeDetailView(id: id, tab: tab),
  );
}

class EmployeeDetailView extends StatelessWidget {
  const EmployeeDetailView({super.key, required this.id, required this.tab});
  final String id;
  final EmployeeTab tab;

  @override
  Widget build(BuildContext context) {
    final d = context.watch<EmployeeDetailCubit>().state.data;
    // Back = the Staff list (the same as the web app's Back button).
    void back() => context.go(Routes.staff);
    if (d == null) {
      return PageScaffold(
        title: context.t('Employee'),
        icon: Icons.person_rounded,
        onBack: back,
        body: Center(
          child: EmptyState(icon: Icons.person_off_rounded, message: context.t('Nothing to choose yet.')),
        ),
      );
    }
    final e = d.employee;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final sub = [e.role, e.phone].where((s) => s.isNotEmpty).join(' · ');
    return PageScaffold.list(
      title: context.t('Employee'),
      icon: Icons.person_rounded,
      onBack: back,
      listKey: PageStorageKey('employee-$id'),
      children: [
        Row(
          children: [
            AvatarInitial(e.name, size: 56),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name, style: tt.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (sub.isNotEmpty) Text(sub, style: tt.bodySmall?.copyWith(color: c.muted)),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            StatusBadge(e.active ? context.t('Active') : context.t('Inactive'), tone: e.active ? PillTone.ok : PillTone.neutral, dot: true),
          ],
        ),
        const SizedBox(height: Space.lg),
        DetailTabs(
          value: tab,
          onChanged: (t) => context.go(Routes.staffDetail(id, tab: t == EmployeeTab.overview ? null : t.name)),
        ),
        const SizedBox(height: Space.lg),
        AnimatedSwitcher(
          duration: Motion.dur(context, Motion.base),
          switchInCurve: Motion.ease,
          switchOutCurve: Curves.easeIn,
          layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          child: KeyedSubtree(
            key: ValueKey('content-${tab.name}'),
            child: switch (tab) {
              EmployeeTab.overview => const OverviewTab(),
              EmployeeTab.attendance => const AttendanceTab(),
              EmployeeTab.payments => const PaymentsTab(),
              EmployeeTab.report => const ReportTab(),
            },
          ),
        ),
      ],
    );
  }
}
