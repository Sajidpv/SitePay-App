import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../data/models/site.dart';
import '../../../domain/filters.dart';
import '../../../domain/lists.dart';
import '../viewmodel/attendance_bloc.dart';
import '../widgets/att_sheets.dart';
import 'day_detail_sheet.dart';

const List<String> _wdEn = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const List<String> _wdMl = ['ഞായർ', 'തിങ്കൾ', 'ചൊവ്വ', 'ബുധൻ', 'വ്യാഴം', 'വെള്ളി', 'ശനി'];

/// Month grid of who worked which day (web `CalendarView`): paid days
/// green, unpaid days amber, partly paid days split.
class CalendarView extends StatelessWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AttendanceBloc>().state;
    final bloc = context.read<AttendanceBloc>();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final f = st.calFilters;
    final cal = st.calendar;
    final single = f.empIds.length == 1;
    final ml = L10n.lang == AppLang.ml;
    final title = '${monthNames()[st.calMonth - 1]} ${st.calYear}';
    final today = todayStr();
    String shortList(List<String> n) => n.isEmpty
        ? context.t('All')
        : n.length == 1
        ? n.first
        : '${n.length}';
    final sn = siteNames(f.siteIds, st.app);
    final en = empNames(f.empIds, st.app);
    final legend = <(String, String)>[
      for (final s in st.app.sites)
        if (cal.used.contains(s.id)) (s.id, s.name),
      if (cal.used.contains('none')) ('none', context.t('No site')),
    ];
    final sumText = single
        ? context.t(cal.n == 1 ? '{month}: {n} day · {amt}' : '{month}: {n} days · {amt}', {'month': title, 'n': cal.n, 'amt': inr(cal.amt)})
        : context.t(cal.n == 1 ? '{month}: {n} worker-day · {amt}' : '{month}: {n} worker-days · {amt}', {'month': title, 'n': cal.n, 'amt': inr(cal.amt)});
    final anyFilter = f.siteIds.isNotEmpty || f.empIds.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChipFilterBar(
          onClearAll: anyFilter ? () => bloc.add(const AttCalFiltersCleared()) : null,
          chips: [
            FilterChipSpec(
              id: 'site',
              label: context.t('{label}: {v}', {'label': context.t('Site'), 'v': shortList(sn)}),
              active: f.siteIds.isNotEmpty,
              activeText: context.t('{label}: {v}', {'label': context.t('Site'), 'v': sn.join(', ')}),
              onTap: () => showAttSheet<void>(
                context,
                bloc,
                title: context.t('Site'),
                builder: (ctx) => BlocBuilder<AttendanceBloc, AttendanceState>(
                  builder: (ctx, s) => MultiPick(
                    items: [
                      ('none', ctx.t('No site')),
                      for (final x in s.app.sites) (x.id, x.isOpen ? x.name : '${x.name} · ${ctx.t(SiteStatus.labelEn[x.effectiveStatus] ?? 'Active')}'),
                    ],
                    selected: s.calFilters.siteIds,
                    onChanged: (ids) => bloc.add(AttCalSitesChanged(ids)),
                    footnote: ctx.t('Nothing ticked = all sites.'),
                  ),
                ),
              ),
              onClear: () => bloc.add(const AttCalSitesChanged([])),
            ),
            FilterChipSpec(
              id: 'staff',
              label: context.t('Staff: {list}', {'list': shortList(en)}),
              active: f.empIds.isNotEmpty,
              activeText: context.t('Staff: {list}', {'list': en.join(', ')}),
              onTap: () => showAttSheet<void>(
                context,
                bloc,
                title: context.t('Staff'),
                builder: (ctx) => BlocBuilder<AttendanceBloc, AttendanceState>(
                  builder: (ctx, s) {
                    final list = s.app.employees.where((e) => e.active || s.calInactive || s.calFilters.empIds.contains(e.id)).toList();
                    return MultiPick(
                      items: [for (final e in list) (e.id, e.active ? e.name : '${e.name} (${ctx.t('Inactive')})')],
                      selected: s.calFilters.empIds,
                      onChanged: (ids) => bloc.add(AttCalStaffChanged(ids)),
                      footnote: ctx.t('Nothing ticked = all staff.'),
                      after: Column(
                        children: [
                          if (list.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(Space.md),
                              child: Text(ctx.t('No staff yet.'), style: tt.bodyMedium?.copyWith(color: c.muted)),
                            ),
                          CheckRow(label: ctx.t('Include inactive staff'), on: s.calInactive, onTap: () => bloc.add(const AttCalInactiveToggled())),
                        ],
                      ),
                    );
                  },
                ),
              ),
              onClear: () => bloc.add(const AttCalStaffChanged([])),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            IconButton(
              tooltip: context.t('Previous month'),
              constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
              onPressed: () => bloc.add(const AttCalStepped(-1)),
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            IconButton(
              tooltip: context.t('Next month'),
              constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
              onPressed: () => bloc.add(const AttCalStepped(1)),
              icon: const Icon(Icons.chevron_right_rounded, size: 28),
            ),
            AppButton(label: context.t('Today'), kind: AppButtonKind.ghost, onPressed: () => bloc.add(const AttCalToday())),
          ],
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(ml ? String.fromCharCodes(_firstCluster(_wdMl[i])) : _wdEn[i], style: tt.labelMedium?.copyWith(color: c.muted), maxLines: 1),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        AnimatedSwitcher(
          duration: Motion.dur(context, Motion.base),
          switchInCurve: Motion.ease,
          child: Column(
            key: ValueKey('${st.calYear}-${st.calMonth}-${f.siteIds.length}-${f.empIds.length}'),
            children: [
              for (var r = 0; r < cal.cells.length ~/ 7; r++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      for (var k = 0; k < 7; k++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: k == 0 ? 0 : 2.5, right: k == 6 ? 0 : 2.5),
                            child: _Cell(
                              cell: cal.cells[r * 7 + k],
                              single: single,
                              colorOf: cal.colorOf,
                              today: today,
                              onTap: () => _openDay(context, bloc, cal.cells[r * 7 + k].ds),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (cal.n > 0)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Wrap(
              key: const ValueKey('cal-pay-legend'),
              spacing: Space.md,
              runSpacing: Space.xs,
              children: [
                for (final (pay, label) in [(CellPay.unpaid, context.t('Unpaid')), (CellPay.paid, context.t('Paid')), (CellPay.partly, context.t('Partly paid'))])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 16, height: 16, decoration: cellDecoration(c, pay, radius: BorderRadius.circular(5))),
                      const SizedBox(width: 6),
                      Text(label, style: tt.bodySmall),
                    ],
                  ),
              ],
            ),
          ),
        if (legend.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Wrap(
              spacing: Space.md,
              runSpacing: Space.xs,
              children: [
                for (final (k, n) in legend)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: Color(cal.colorOf[k] ?? 0xFF9CA3AF), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(n, style: tt.bodySmall, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        const SizedBox(height: Space.md),
        Text(
          sumText,
          key: const ValueKey('cal-sum'),
          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  static void _openDay(BuildContext context, AttendanceBloc bloc, String ds) {
    showAttSheet<void>(
      context,
      bloc,
      title: fmtDate(ds, weekday: true),
      builder: (ctx) => DayDetailBody(date: ds),
      actions: [
        AppButton(label: context.t('Close'), kind: AppButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
        AppButton(
          key: const ValueKey('cal-open-day'),
          label: context.t('Open this day'),
          onPressed: () {
            Navigator.of(context).pop();
            bloc.add(AttSeeded(date: ds));
          },
        ),
      ],
    );
  }
}

Iterable<int> _firstCluster(String s) {
  // base letter + the vowel sign / virama chain that follows it
  final r = s.runes.toList();
  final out = <int>[r.first];
  for (var i = 1; i < r.length; i++) {
    final x = r[i];
    final mark = (x >= 0x0D3E && x <= 0x0D4D);
    if (!mark) break;
    out.add(x);
    if (x == 0x0D4D && i + 1 < r.length) {
      out.add(r[i + 1]);
      i++;
    }
  }
  return out;
}

/// Payment state of a calendar day.
enum CellPay {
  none,
  unpaid,
  partly,
  paid;

  static CellPay of(CalendarCell x) => x.n == 0
      ? none
      : x.nPaid == 0
      ? unpaid
      : x.nPaid == x.n
      ? paid
      : partly;
}

/// Amber = unpaid, green = paid, split = partly paid.
BoxDecoration cellDecoration(SitePayColors c, CellPay pay, {BorderRadius? radius, bool today = false}) {
  final amber = Color.alphaBlend(c.moneyOut.withValues(alpha: .24), c.card);
  final green = Color.alphaBlend(c.moneyIn.withValues(alpha: .24), c.card);
  final line = switch (pay) {
    CellPay.none => c.line,
    CellPay.unpaid => c.moneyOut.withValues(alpha: .7),
    CellPay.paid || CellPay.partly => c.moneyIn.withValues(alpha: .7),
  };
  return BoxDecoration(
    color: switch (pay) {
      CellPay.none => c.card,
      CellPay.unpaid => amber,
      CellPay.paid => green,
      CellPay.partly => null,
    },
    gradient: pay == CellPay.partly ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [amber, amber, green, green], stops: const [0, .5, .5, 1]) : null,
    borderRadius: radius ?? Radii.rSm,
    border: Border.all(color: today ? c.accent : line, width: today ? 2 : 1),
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.cell, required this.single, required this.colorOf, required this.today, required this.onTap});
  final CalendarCell cell;
  final bool single;
  final Map<String, int> colorOf;
  final String today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final has = cell.n > 0;
    final pay = CellPay.of(cell);
    final isToday = cell.ds == today;
    final label =
        '${fmtDate(cell.ds)}, ${single
            ? (has ? context.t('worked') : context.t('not worked'))
            : cell.n == 1
            ? context.t('1 worker')
            : has
            ? context.t('{n} workers', {'n': cell.n})
            : context.t('no one')}${switch (pay) {
          CellPay.none => '',
          CellPay.unpaid => ', ${context.t('Unpaid')}',
          CellPay.paid => ', ${context.t('Paid')}',
          CellPay.partly => ', ${context.t('Partly paid')}',
        }}';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: cell.inMonth ? 1 : .42,
        child: AnimatedContainer(
          duration: Motion.dur(context, Motion.base),
          decoration: cellDecoration(c, pay, today: isToday),
          child: InkWell(
            key: ValueKey('cal-cell-${cell.ds}'),
            borderRadius: Radii.rSm,
            onTap: onTap,
            child: SizedBox(
              height: 58,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${cell.day}',
                    style: tt.labelSmall?.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                  ),
                  if (has)
                    Text(
                      single ? '✓' : '${cell.n}',
                      style: tt.titleSmall?.copyWith(color: c.text, fontWeight: FontWeight.w800, height: 1.1),
                    ),
                  if (has)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final k in cell.sites.take(3))
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(color: Color(colorOf[k] ?? 0xFF9CA3AF), shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
