import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/share_bar.dart';
import '../../../core/widgets/toast.dart';
import '../../../platform/clipboard_service.dart';
import '../../../platform/share_service.dart';
import '../viewmodel/employee_detail_cubit.dart';
import '../viewmodel/employee_report.dart';
import 'employee_report_hooks.dart';

/// PDF · WhatsApp · Copy of the employee report (text = [buildEmployeeReportText]).
class EmployeeShareBar extends StatelessWidget {
  const EmployeeShareBar({super.key});

  EmployeeReportData? _data(BuildContext context) => context.read<EmployeeDetailCubit>().state.data;

  @override
  Widget build(BuildContext context) {
    return ShareBar(
      actions: ShareActions(
        pdf: () {
          final d = _data(context);
          if (d == null) return;
          final hook = EmployeeReportHooks.pdf;
          if (hook == null) {
            AppToast.error(context, t('Could not create PDF'));
          } else {
            hook(context, d);
          }
        },
        print: EmployeeReportHooks.print == null
            ? null
            : () {
                final d = _data(context);
                if (d != null) EmployeeReportHooks.print!(context, d);
              },
        whatsapp: () {
          final d = _data(context);
          if (d != null) context.read<ShareService>().whatsApp(buildEmployeeReportText(d));
        },
        copy: () async {
          final d = _data(context);
          if (d == null) return;
          final clip = context.read<ClipboardService>();
          final ok = await clip.copy(buildEmployeeReportText(d));
          if (context.mounted) ok ? AppToast.success(context, t('Copied')) : AppToast.error(context, t('Could not copy'));
        },
      ),
    );
  }
}
