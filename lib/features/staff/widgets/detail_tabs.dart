import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/fit_segmented.dart';
import '../viewmodel/employee_detail_cubit.dart';

String tabLabel(BuildContext context, EmployeeTab t) => switch (t) {
  EmployeeTab.overview => context.t('Overview'),
  EmployeeTab.attendance => context.t('Attendance'),
  EmployeeTab.payments => context.t('Payments'),
  EmployeeTab.report => context.t('Report'),
};

/// The four sections of the employee page.
class DetailTabs extends StatelessWidget {
  const DetailTabs({super.key, required this.value, required this.onChanged});
  final EmployeeTab value;
  final ValueChanged<EmployeeTab> onChanged;

  @override
  Widget build(BuildContext context) => FitSegmented<EmployeeTab>(
    value: value,
    onChanged: onChanged,
    keyPrefix: 'tab',
    semanticLabel: context.t('Employee sections'),
    options: [for (final t in EmployeeTab.values) (t, tabLabel(context, t))],
  );
}
