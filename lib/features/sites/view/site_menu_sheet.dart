import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../data/models/site.dart';
import '../viewmodel/site_data.dart';
import '../widgets/cubit_sheet.dart';

/// What the ⋯ menu of a site card can do.
enum SiteMenuAction { edit, status, report, estimates, delete }

/// The ⋯ menu: Edit site / Change status / Report / Estimates / Delete site.
Future<SiteMenuAction?> showSiteMenu(BuildContext context, {required Site site, required int estimates}) =>
    showCubitSheet<SiteMenuAction>(context, (_) => SiteMenuSheet(site: site, estimates: estimates));

class SiteMenuSheet extends StatelessWidget {
  const SiteMenuSheet({super.key, required this.site, required this.estimates});
  final Site site;
  final int estimates;

  @override
  Widget build(BuildContext context) {
    Widget row(SiteMenuAction a, IconData icon, String label, {String? sub, bool danger = false}) {
      final c = context.sp;
      final fg = danger ? c.danger : c.text;
      return Semantics(
        button: true,
        label: sub == null ? label : '$label, $sub',
        excludeSemantics: true,
        onTap: () => Navigator.of(context).pop(a),
        child: InkWell(
          borderRadius: Radii.rMd,
          onTap: () => Navigator.of(context).pop(a),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: danger ? c.badBg : c.accentSoft, borderRadius: Radii.rSm),
                  child: Icon(icon, size: 20, color: danger ? c.danger : c.accentInk),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: fg)),
                ),
                if (sub != null) Text(sub, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted)),
              ],
            ),
          ),
        ),
      );
    }

    return AppSheet(
      title: site.name,
      child: Column(
        children: [
          row(SiteMenuAction.edit, Icons.edit_outlined, context.t('Edit site')),
          row(SiteMenuAction.status, Icons.flag_outlined, context.t('Change status'), sub: statusLabel(site.effectiveStatus)),
          row(SiteMenuAction.report, Icons.assessment_outlined, context.t('Report'), sub: context.t('This site only')),
          row(SiteMenuAction.estimates, Icons.request_quote_outlined, context.t('Estimates'), sub: estimates > 0 ? '$estimates' : null),
          row(SiteMenuAction.delete, Icons.delete_outline_rounded, context.t('Delete site'), danger: true),
        ],
      ),
    );
  }
}
