import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/avatar_initial.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/employee_picker_cubit.dart';
import 'staff_widgets.dart';

/// "Report" button: choose an employee → returns the employee id.
Future<String?> pickEmployee(BuildContext context) {
  final cubit = EmployeePickerCubit(context.read<SitePayRepository>());
  return showStaffSheet<String>(
    context,
    builder: (_) => BlocProvider.value(value: cubit, child: const EmployeePickerSheet()),
  ).whenComplete(cubit.close);
}

class EmployeePickerSheet extends StatelessWidget {
  const EmployeePickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmployeePickerCubit>();
    final s = context.watch<EmployeePickerCubit>().state;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final shown = s.shown;
    return AppSheet(
      title: context.t('Employee report'),
      leadingIcon: Icons.assignment_ind_rounded,
      actions: [AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop())],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MutedText(context.t('Choose an employee to see only their report.')),
          const SizedBox(height: Space.md),
          if (s.all.isNotEmpty) DebouncedSearchField(initial: s.q, hint: context.t('Search'), onChanged: cubit.setQuery, delay: const Duration(milliseconds: 150)),
          const SizedBox(height: Space.sm),
          if (s.all.isEmpty)
            EmptyState(icon: Icons.people_outline_rounded, message: context.t('Nothing to choose yet.'), compact: true)
          else if (shown.isEmpty)
            EmptyState(icon: Icons.search_off_rounded, message: context.t('Nothing matches this search'), compact: true)
          else
            for (final x in shown)
              InkWell(
                key: ValueKey('pick-${x.id}'),
                borderRadius: Radii.rMd,
                onTap: () => Navigator.of(context).pop(x.id),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: kMinTouch + 8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm, horizontal: Space.xs),
                    child: Row(
                      children: [
                        AvatarInitial(x.label, size: 40),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.label, style: tt.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                              if (x.sub.isNotEmpty) Text(x.sub, style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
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
      ),
    );
  }
}
