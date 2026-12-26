import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../viewmodel/attendance_bloc.dart';
import 'day_detail_sheet.dart';

/// Paid attendance, newest day first (read only). Undoing the payment in
/// Pay > History moves the days back to the Day and Calendar views.
class AttHistoryView extends StatelessWidget {
  const AttHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AttendanceBloc>().state;
    final bloc = context.read<AttendanceBloc>();
    final tt = Theme.of(context).textTheme;
    final c = context.sp;
    final all = st.history;
    final searching = st.histQuery.trim().isNotEmpty;
    if (all.isEmpty && !searching) {
      return EmptyState(icon: Icons.history_rounded, message: context.t('No paid attendance yet. Days move here when their wages are marked paid.'));
    }
    final shown = all.take(st.histLimit).toList();
    final paidOn = {for (final p in st.app.payouts) p.id: p.createdAt};
    void clear() => bloc.add(const AttHistQueryChanged(''));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChipFilterBar(
          query: st.histQuery,
          onQuery: (v) => bloc.add(AttHistQueryChanged(v)),
          onClearAll: searching ? clear : null,
          chips: const [],
          extraActive: [if (searching) FilterChipSpec(id: 'q', label: context.t('Search: {q}', {'q': st.histQuery}), onTap: () {}, onClear: clear)],
        ),
        const SizedBox(height: Space.sm),
        Text(context.t('Showing {n} of {total}', {'n': shown.length, 'total': all.length}), style: tt.bodySmall?.copyWith(color: c.muted)),
        if (all.isEmpty)
          EmptyState(icon: Icons.filter_alt_off_rounded, message: context.t('Nothing matches these filters'), actionLabel: context.t('Clear filters'), onAction: clear),
        for (var i = 0; i < shown.length; i++) ...[
          if (i == 0 || shown[i].date != shown[i - 1].date)
            Padding(
              padding: const EdgeInsets.only(top: Space.md, bottom: Space.sm),
              child: Semantics(
                header: true,
                child: Text(fmtDate(shown[i].date, weekday: true), style: tt.titleSmall?.copyWith(color: c.muted)),
              ),
            ),
          Padding(
            key: ValueKey('att-hist-${shown[i].id}'),
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.md),
              child: RecLine(
                st: st,
                rec: shown[i],
                note: [
                  st.app.siteById(shown[i].siteId ?? '')?.name ?? context.t('No site'),
                  if (paidOn[shown[i].payoutId] case final d?) context.t('Paid on: {date}', {'date': fmtDate(d)}),
                ].join(' · '),
              ),
            ),
          ),
        ],
        if (all.length > shown.length)
          AppButton(key: const ValueKey('att-hist-more'), label: context.t('Show more'), kind: AppButtonKind.ghost, expand: true, onPressed: () => bloc.add(const AttHistMoreShown())),
      ],
    );
  }
}
