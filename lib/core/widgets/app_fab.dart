import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'app_sheet.dart';

/// Extended floating action button used by every tab (bottom-right, soft
/// shadow). Pass it to `PageScaffold.floating`.
class AppFab extends StatelessWidget {
  const AppFab({super.key, required this.label, required this.onPressed, this.icon = Icons.add_rounded});
  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: Radii.rPill,
          boxShadow: [BoxShadow(color: context.sp.shadow, blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: AppButton(label: label, icon: icon, onPressed: onPressed),
      );
}

/// One choice of a [showFabMenu] sheet.
class FabChoice {
  const FabChoice({required this.label, required this.icon, required this.kind, required this.onTap, this.key});
  final String label;
  final IconData icon;
  final AppButtonKind kind;
  final VoidCallback onTap;
  final Key? key;
}

/// Bottom sheet listing the things a FAB can start. The sheet closes first,
/// then the chosen action runs on the page's own context.
Future<void> showFabMenu(BuildContext context, {required String title, required List<FabChoice> choices}) =>
    showAppSheet<void>(
      context,
      title: title,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < choices.length; i++) ...[
            if (i > 0) const SizedBox(height: Space.sm),
            AppButton(
              key: choices[i].key,
              label: choices[i].label,
              icon: choices[i].icon,
              kind: choices[i].kind,
              expand: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                choices[i].onTap();
              },
            ),
          ],
        ],
      ),
    );
