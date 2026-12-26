import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/money.dart';
import '../../../data/models/site.dart';
import '../../../core/utils/js_compat.dart';
import '../../../domain/figures.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import '../../../domain/suppliers.dart';
import '../viewmodel/attendance_bloc.dart';
import '../viewmodel/attendance_ops.dart' show numText;

/// Body of the calendar's day sheet (web `DayDetail`): who worked at which
/// site with their wages, expenses and payments of the day, who was absent.
class DayDetailBody extends StatelessWidget {
  const DayDetailBody({super.key, required this.date});
  final String date;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<AttendanceBloc>();
    final st = bloc.state;
    final d = bloc.dayDetailFor(date);
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    if (d.groups.isEmpty && d.absent.isEmpty) {
      final anyPaid = dayDetail(st.app, date, st.calFilters.copyWith(status: 'paid')).groups.isNotEmpty;
      return EmptyState(icon: Icons.event_busy_rounded, message: anyPaid ? context.t('Everyone marked on this day is paid.') : context.t('No one is marked on this day.'), compact: true);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in d.groups) _SiteBlock(st: st, group: g, date: date),
        if (d.groups.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: Space.md),
            padding: const EdgeInsets.only(top: Space.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line, width: 2)),
            ),
            child: Row(
              children: [
                Expanded(child: Text(d.nWork == 1 ? context.t('Day total · 1 worker') : context.t('Day total · {n} workers', {'n': d.nWork}), style: tt.bodyLarge)),
                Text(
                  inr(d.total),
                  key: const ValueKey('cal-day-total'),
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        if (d.absent.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${context.t('Absent')} · ${d.absent.length}', style: tt.bodySmall?.copyWith(color: c.muted)),
                for (final e in d.absent)
                  Opacity(
                    opacity: .85,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.xs + 1),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(e.name, style: tt.bodyLarge?.copyWith(color: c.muted)),
                          ),
                          StatusBadge(context.t('Absent'), tone: PillTone.danger),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SiteBlock extends StatelessWidget {
  const _SiteBlock({required this.st, required this.group, required this.date});
  final AttendanceState st;
  final DayGroup group;
  final String date;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final Site? site = group.siteKey == 'none' ? null : st.app.siteById(group.siteKey);
    final sub = r2(group.recs.fold<double>(0, (s, r) => s + st.calc(r).total));
    final exps = st.app.expenses.where((e) => (e.siteId ?? '') == (site?.id ?? '') && e.date == date).toList();
    final rcs = site == null ? const <SiteReceipt>[] : st.app.siteReceipts.where((x) => x.siteId == site.id && x.date == date).toList();
    return Container(
      margin: const EdgeInsets.only(top: Space.md),
      padding: const EdgeInsets.only(top: Space.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(site?.name ?? context.t('No site'), style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              if (site != null && !site.isOpen)
                StatusBadge(context.t(SiteStatus.labelEn[site.effectiveStatus] ?? 'Active'), tone: StatusBadge.toneForSiteStatus(site.effectiveStatus)),
            ],
          ),
          for (final r in group.recs) RecLine(st: st, rec: r),
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(context.t('Site total'), style: tt.bodyMedium?.copyWith(color: c.muted)),
                ),
                Text(inr(sub), style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          if (exps.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(context.t('Expenses on this day'), style: tt.bodySmall?.copyWith(color: c.muted)),
            for (final e in exps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: Space.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('${catLabel(e.category)}${e.supplier.isNotEmpty ? ' · ${e.supplier}' : ''}', style: tt.bodyMedium),
                          StatusBadge(expPay(e) == 'credit' ? context.t('Credit') : context.t('Cash'), tone: expPay(e) == 'credit' ? PillTone.warn : PillTone.neutral),
                        ],
                      ),
                    ),
                    Text(inr(e.amount), style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
          if (rcs.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(context.t('Payments received on this day'), style: tt.bodySmall?.copyWith(color: c.muted)),
            for (final x in rcs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(x.isExtra ? context.t('Extra') : context.t('Contract'), style: tt.bodyMedium)),
                    Text(
                      inr(x.amount),
                      style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: c.ok),
                    ),
                  ],
                ),
              ),
          ],
          if (site != null) _SiteDetails(st: st, site: site),
        ],
      ),
    );
  }
}

/// One worked day of one person: name, badges, amount and how it adds up.
class RecLine extends StatelessWidget {
  const RecLine({super.key, required this.st, required this.rec, this.note});
  final AttendanceState st;
  final AttendanceRecord rec;

  /// Extra line under the breakdown.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final emp = st.emp(rec.employeeId);
    final a = st.calc(rec);
    final ot = a.ot > 0
        ? ' · ${rec.otMode == 'amount' ? context.t('OT {amt}', {'amt': inr(a.ot)}) : context.t('OT {h} h = {amt}', {'h': numText(rec.otHours), 'amt': inr(a.ot)})}'
        : '';
    final detail = '${context.t('Wage')} ${inr(a.wage)}${a.allow.map((x) => ' · ${x.label} ${inr(x.amount)}').join()}$ot';
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: Space.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(emp?.name ?? '—', style: tt.bodyLarge),
                    if (emp != null && !emp.active) StatusBadge(context.t('Inactive')),
                    if (rec.isPaid) StatusBadge(context.t('Paid'), tone: PillTone.ok),
                  ],
                ),
              ),
              Text(inr(a.total), style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          Text(detail, style: tt.bodySmall?.copyWith(color: c.muted)),
          if (note != null) Text(note!, style: tt.bodySmall?.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}

class _SiteDetails extends StatelessWidget {
  const _SiteDetails({required this.st, required this.site});
  final AttendanceState st;
  final Site site;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final stats = siteStats(st.app, st.books.calc, site);
    Widget row(String l, String v, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l, style: tt.bodyMedium?.copyWith(color: c.muted)),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: tt.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: ValueKey('cal-site-details-${site.id}'),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.all(Space.md),
        title: Text(context.t('Site details'), style: tt.labelLarge?.copyWith(color: c.accentInk)),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rSm),
            child: Column(
              children: [
                if (site.clientName.isNotEmpty) row(context.t('Client'), site.clientName),
                if (site.clientPhone.isNotEmpty) row(context.t('Phone'), site.clientPhone),
                if (site.location.isNotEmpty) row(context.t('Location'), site.location),
                row(context.t('Type'), site.isContract ? '${context.t('Contract')} · ${inr(site.contractAmount ?? 0)}' : context.t('Normal')),
                row(context.t('Status'), '${context.t(SiteStatus.labelEn[site.effectiveStatus] ?? 'Active')}${site.statusDate.isNotEmpty ? ' · ${fmtDate(site.statusDate)}' : ''}'),
                if (site.statusReason.isNotEmpty)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(site.statusReason, style: tt.bodySmall?.copyWith(color: c.muted)),
                  ),
                row(context.t('Received so far'), inr(stats.received), color: c.ok),
                row(stats.profit >= 0 ? context.t('Profit') : context.t('Loss'), inr(stats.profit.abs()), color: stats.profit >= 0 ? c.ok : c.danger),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: context.t('Open site'),
                    kind: AppButtonKind.ghost,
                    onPressed: () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.go(Routes.siteDetail(site.id));
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
