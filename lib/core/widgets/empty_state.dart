import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

/// Icon + one line + optional primary button. Used for every empty list.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message, this.title, this.actionLabel, this.onAction, this.compact = false});
  final IconData icon;
  final String message;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Tighter padding (inside a card).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? Space.lg : Space.xxl, horizontal: Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: c.accentSoft, shape: BoxShape.circle),
            child: Icon(icon, size: 30, color: c.accentInk),
          ),
          const SizedBox(height: Space.md),
          if (title != null) ...[Text(title!, style: tt.titleMedium, textAlign: TextAlign.center), const SizedBox(height: Space.xs)],
          Text(message, style: tt.bodyMedium?.copyWith(color: c.muted), textAlign: TextAlign.center),
          if (actionLabel != null) ...[const SizedBox(height: Space.lg), AppButton(label: actionLabel!, onPressed: onAction)],
        ],
      ),
    );
  }
}
