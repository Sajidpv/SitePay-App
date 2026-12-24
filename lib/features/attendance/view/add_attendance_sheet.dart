import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../viewmodel/add_attendance_cubit.dart';
import '../viewmodel/attendance_bloc.dart';
import '../widgets/att_row.dart';

/// The floating "Add attendance" button's sheet: pick employee + date (and, on
/// the card, the site), then use the normal attendance card.
Future<void> showAddAttendanceSheet(BuildContext context, AttendanceBloc bloc) {
  final st = bloc.state;
  final cubit = AddAttendanceCubit(date: st.date, siteId: st.siteEff);
  return showAppSheet<void>(
    context,
    title: context.t('Add attendance'),
    actions: [AppButton(label: context.t('Done'), onPressed: () => Navigator.of(context).pop())],
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: bloc),
        BlocProvider.value(value: cubit),
      ],
      child: const AddAttendanceBody(),
    ),
  ).whenComplete(cubit.close);
}

class AddAttendanceBody extends StatelessWidget {
  const AddAttendanceBody({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AttendanceBloc>().state;
    final add = context.watch<AddAttendanceCubit>();
    final a = add.state;
    final c = context.sp;
    final emps = st.app.employees.where((e) => e.active).toList();
    if (emps.isEmpty) {
      return Text(context.t('Add your staff first.'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.muted));
    }
    final emp = emps.where((e) => e.id == a.empId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdown<String>(
          key: const ValueKey('add-att-emp'),
          label: context.t('Employee'),
          value: emp?.id,
          hint: context.t('Select employee'),
          items: [for (final e in emps) (e.id, e.name)],
          onChanged: (v) => add.selectEmployee(v ?? ''),
        ),
        const SizedBox(height: Space.md),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(context.t('Date'), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c.muted)),
        ),
        OutlinedButton.icon(
          key: const ValueKey('add-att-date'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(kMinTouch), alignment: AlignmentDirectional.centerStart),
          icon: const Icon(Icons.calendar_today_rounded, size: 18),
          label: Text(fmtDate(a.date, weekday: true)),
          onPressed: () async {
            final picked = await showDatePicker(context: context, initialDate: parseDate(a.date), firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (picked != null) add.setDate(dstr(picked));
          },
        ),
        if (emp != null) ...[const SizedBox(height: Space.lg), AttRow(key: ValueKey('${emp.id}${a.date}'), st: st, emp: emp, date: a.date, topSite: a.siteId)],
      ],
    );
  }
}
