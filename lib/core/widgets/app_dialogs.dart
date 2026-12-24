import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

/// Confirm dialog. Returns `true` when the user confirmed.
///
/// ```dart
/// final ok = await ConfirmDialog.show(context, title: t('Delete site?'), body: '…', confirmLabel: t('Delete'), danger: true);
/// ```
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({super.key, required this.title, this.body, this.content, required this.confirmLabel, this.cancelLabel, this.danger = false, this.icon});
  final String title;
  final String? body;

  /// Rich content below [body].
  final Widget? content;
  final String confirmLabel;
  final String? cancelLabel;
  final bool danger;
  final IconData? icon;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? body,
    Widget? content,
    required String confirmLabel,
    String? cancelLabel,
    bool danger = false,
    IconData? icon,
  }) async {
    final r = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ConfirmDialog(title: title, body: body, content: content, confirmLabel: confirmLabel, cancelLabel: cancelLabel, danger: danger, icon: icon),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (icon != null || danger)
              Container(
                width: 44,
                height: 44,
                margin: const EdgeInsets.only(bottom: Space.md),
                decoration: BoxDecoration(color: danger ? c.badBg : c.accentSoft, shape: BoxShape.circle),
                child: Icon(icon ?? Icons.warning_amber_rounded, color: danger ? c.danger : c.accentInk),
              ),
            Semantics(header: true, child: Text(title, style: tt.titleLarge)),
            if (body != null) ...[const SizedBox(height: Space.sm), Text(body!, style: tt.bodyMedium?.copyWith(color: c.muted))],
            if (content != null) ...[const SizedBox(height: Space.sm), content!],
            const SizedBox(height: Space.xl),
            Row(children: [
              Expanded(child: AppButton(label: cancelLabel ?? context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop(false))),
              const SizedBox(width: Space.md),
              Expanded(child: AppButton(label: confirmLabel, kind: danger ? AppButtonKind.danger : AppButtonKind.primary, onPressed: () => Navigator.of(context).pop(true))),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Message dialog with a single OK button.
Future<void> showInfoDialog(BuildContext context, {required String title, required String message, String? okLabel, bool error = false}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final c = ctx.sp;
        final tt = Theme.of(ctx).textTheme;
        return Dialog(
          insetPadding: const EdgeInsets.all(Space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (error)
                  Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(bottom: Space.md),
                    decoration: BoxDecoration(color: c.badBg, shape: BoxShape.circle),
                    child: Icon(Icons.error_outline_rounded, color: c.danger),
                  ),
                Text(title, style: tt.titleLarge),
                const SizedBox(height: Space.sm),
                Text(message, style: tt.bodyMedium?.copyWith(color: c.muted)),
                const SizedBox(height: Space.xl),
                AppButton(label: okLabel ?? ctx.t('OK'), expand: true, onPressed: () => Navigator.of(ctx).pop()),
              ]),
            ),
          ),
        );
      },
    );

/// Fade + slight scale route transition for dialogs (reduced-motion aware).
Widget appDialogTransition(BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
  if (Motion.reduced(context)) return child;
  final curved = CurvedAnimation(parent: a, curve: Motion.ease);
  return FadeTransition(opacity: curved, child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(curved), child: child));
}
