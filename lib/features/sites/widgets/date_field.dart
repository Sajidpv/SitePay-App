import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';

/// Tap-to-pick date (`YYYY-MM-DD`), 48 dp tall. The value lives in a Cubit.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.errorText, this.required = false});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final bool required;

  Future<void> _pick(BuildContext context) async {
    final init = dateOk(value) ? parseDate(value) : AppClock.now();
    final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d != null) onChanged(dstr(d));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final bad = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label,
                  style: tt.labelMedium?.copyWith(color: c.muted),
                ),
                if (required)
                  TextSpan(
                    text: ' *',
                    style: tt.labelMedium?.copyWith(color: c.danger),
                  ),
              ],
            ),
          ),
        ),
        Semantics(
          button: true,
          label: '$label ${fmtDate(value)}',
          excludeSemantics: true,
          onTap: () => _pick(context),
          child: InkWell(
            borderRadius: Radii.rMd,
            onTap: () => _pick(context),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              decoration: BoxDecoration(
                color: c.inputBg,
                borderRadius: Radii.rMd,
                border: Border.all(color: bad ? c.danger : c.inputLine),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(value.isEmpty ? '—' : fmtDate(value), style: tt.bodyLarge)),
                  Icon(Icons.calendar_today_rounded, size: 18, color: c.muted),
                ],
              ),
            ),
          ),
        ),
        if (bad)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    errorText!,
                    style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
