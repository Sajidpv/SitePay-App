import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../viewmodel/attendance_bloc.dart';

/// Opens an [AppSheet] whose body can read [bloc] (a sheet route lives above
/// the page's providers).
Future<T?> showAttSheet<T>(BuildContext context, AttendanceBloc bloc, {required String title, required WidgetBuilder builder, List<Widget> actions = const []}) => showAppSheet<T>(
  context,
  title: title,
  // like the web SheetShell: always a Done button
  actions: actions.isNotEmpty ? actions : [AppButton(label: context.t('Done'), onPressed: () => Navigator.of(context).pop())],
  builder: (_) => BlocProvider.value(
    value: bloc,
    child: Builder(builder: builder),
  ),
);

/// The yes/no question of "Mark absent?" / "Remove attendance?".
Future<bool> showAttConfirm(BuildContext context, AttConfirm c) {
  final isAbsent = c.kind == ConfirmKind.absent;
  final line = isAbsent
      ? context.t('{name} will be marked absent on {date}.', {'name': c.name, 'date': fmtDate(c.date)})
      : context.t('{name} will be unmarked on {date}.', {'name': c.name, 'date': fmtDate(c.date)});
  return ConfirmDialog.show(
    context,
    title: isAbsent ? context.t('Mark absent?') : context.t('Remove attendance?'),
    body: line,
    content: c.hasExtras
        ? Text(
            context.t('The attendance record is deleted, including OT {ot} and allowances {allow} entered for that day. To undo, tick Present and enter them again.', {
              'ot': inr(c.ot ?? 0),
              'allow': inr(c.allow ?? 0),
            }),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.sp.muted),
          )
        : null,
    confirmLabel: isAbsent ? context.t('Mark absent') : context.t('Remove'),
    danger: true,
  );
}

/// A tick row of a multi-select sheet.
class CheckRow extends StatelessWidget {
  const CheckRow({super.key, required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      checked: on,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.rSm,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTouch),
          child: Row(
            children: [
              Icon(on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: on ? c.accent : c.muted),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(label, style: tt.bodyLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Multi-select list with Select all / None and a footnote (web `SiteSheet`,
/// `StaffSheet`). [items] are `(id, label)`.
class MultiPick extends StatelessWidget {
  const MultiPick({super.key, required this.items, required this.selected, required this.onChanged, required this.footnote, this.allIds, this.after});
  final List<(String, String)> items;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final String footnote;

  /// What "Select all" selects (defaults to every item).
  final List<String>? allIds;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    void toggle(String id) => onChanged(
      selected.contains(id)
          ? [
              for (final x in selected)
                if (x != id) x,
            ]
          : [...selected, id],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.sm,
          children: [
            AppButton(
              label: context.t('Select all'),
              kind: AppButtonKind.ghost,
              onPressed: () => onChanged(
                {
                  ...selected,
                  ...(allIds ?? [for (final i in items) i.$1]),
                }.toList(),
              ),
            ),
            AppButton(label: context.t('None'), kind: AppButtonKind.ghost, onPressed: () => onChanged(const [])),
          ],
        ),
        for (final (id, label) in items) CheckRow(label: label, on: selected.contains(id), onTap: () => toggle(id)),
        ?after,
        const SizedBox(height: Space.sm),
        Text(footnote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.muted)),
      ],
    );
  }
}

/// Single choice list (the "Show" filter).
class ChoiceList extends StatelessWidget {
  const ChoiceList({super.key, required this.options, required this.value, required this.onPick});
  final List<(String, String)> options;
  final String value;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final (v, label) in options)
          Semantics(
            button: true,
            selected: v == value,
            label: label,
            excludeSemantics: true,
            onTap: () => onPick(v),
            child: InkWell(
              onTap: () => onPick(v),
              borderRadius: Radii.rSm,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kMinTouch),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(label, style: tt.bodyLarge?.copyWith(fontWeight: v == value ? FontWeight.w800 : FontWeight.w500)),
                    ),
                    if (v == value) Icon(Icons.check_rounded, color: c.accent),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
