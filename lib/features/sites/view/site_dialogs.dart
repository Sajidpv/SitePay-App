import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../viewmodel/site_data.dart';

/// Confirm text block: first paragraph normal, the rest muted.
class ConfirmLines extends StatelessWidget {
  const ConfirmLines(this.lines, {super.key});
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++)
          if (lines[i].trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Text(lines[i], style: i == 0 ? tt.bodyMedium : tt.bodyMedium?.copyWith(color: c.muted)),
            ),
      ],
    );
  }
}

/// "Delete site?" with the cascade explained (what goes, what stays).
Future<bool> confirmDeleteSite(BuildContext context, SiteDeletePlan plan) =>
    ConfirmDialog.show(context, title: context.t('Delete site?'), confirmLabel: context.t('Delete site'), danger: true, content: ConfirmLines(plan.lines));
