import 'package:material_ui/material_ui.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';

/// Single-choice chips (web `.chips` / `.chip.on`). Wraps onto several lines by
/// default so nothing is hidden at 360 px; [scroll] gives one horizontal row.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.value, required this.options, required this.onChanged, this.scroll = false, this.semanticLabel});
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final bool scroll;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final chips = [for (final o in options) _OneChip(label: o.$2, on: o.$1 == value, onTap: () => onChanged(o.$1))];
    final body = scroll
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in chips)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: c,
                  ),
              ],
            ),
          )
        : Wrap(spacing: Space.sm, runSpacing: Space.sm, children: chips);
    return Semantics(container: true, label: semanticLabel, child: body);
  }
}

class _OneChip extends StatelessWidget {
  const _OneChip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.dur(context, Motion.fast),
        decoration: ShapeDecoration(
          color: on ? c.accent : c.card,
          shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (on) ...[Icon(Icons.check_rounded, size: 16, color: c.onAccent), const SizedBox(width: Space.xs)],
                  Flexible(
                    child: Text(label, style: tt.labelMedium?.copyWith(color: on ? c.onAccent : c.text, fontSize: 14), maxLines: 2),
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

/// Multi-select chips: tapping toggles one id in / out of [selected].
class ToggleChips extends StatelessWidget {
  const ToggleChips({super.key, required this.selected, required this.options, required this.onToggle, this.scroll = false});
  final List<String> selected;
  final List<(String, String)> options;
  final ValueChanged<String> onToggle;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final chips = [for (final o in options) _OneChip(label: o.$2, on: selected.contains(o.$1), onTap: () => onToggle(o.$1))];
    return scroll
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in chips)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: c,
                  ),
              ],
            ),
          )
        : Wrap(spacing: Space.sm, runSpacing: Space.sm, children: chips);
  }
}
