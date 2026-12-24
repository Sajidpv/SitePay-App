import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';

/// Round avatar with the first letter of a name. Colour is stable per name.
class AvatarInitial extends StatelessWidget {
  const AvatarInitial(this.name, {super.key, this.size = 36, this.overflowCount});
  final String name;
  final double size;

  /// Shows "+N" instead of a letter (the "+3 more" bubble).
  final int? overflowCount;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final letter = overflowCount != null ? '+$overflowCount' : (name.trim().isEmpty ? '?' : String.fromCharCodes(name.trim().runes.take(1)).toUpperCase());
    final palette = [c.accentSoft, c.warnBg, c.doneBg, c.okBg];
    final fg = [c.accentInk, c.warnText, c.doneText, c.ok];
    final i = overflowCount != null ? 0 : name.runes.fold<int>(0, (a, b) => a + b) % palette.length;
    return Semantics(
      label: overflowCount != null ? '+$overflowCount' : name,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: palette[i], shape: BoxShape.circle, border: Border.all(color: c.card, width: 2)),
        child: Text(letter, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg[i], fontSize: size * .38, height: 1)),
      ),
    );
  }
}
