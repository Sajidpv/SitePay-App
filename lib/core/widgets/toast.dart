import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

enum ToastKind { info, success, error }

/// Floating toast (web `toast`), **overlay based**: works on every screen,
/// including deep-linked sheets that have no Scaffold. One toast at a time; a
/// new one replaces the current one.
///
/// ```dart
/// AppToast.success(context, t('Backup restored'));
/// AppToast.error(context, t('Could not save the backup'));
/// ```
class AppToast {
  AppToast._();

  static OverlayEntry? _entry;

  /// Distance of the toast above the bottom edge: clears the bottom nav.
  static const double _bottom = 84;

  static void show(BuildContext context, String message, {ToastKind kind = ToastKind.info, Duration duration = const Duration(milliseconds: 2800)}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final reduced = Motion.reduced(context);
    final icon = switch (kind) {
      ToastKind.success => (Icons.check_circle_rounded, c.isDark ? const Color(0xFF0B7A4B) : const Color(0xFF6EE7B0)),
      ToastKind.error => (Icons.error_rounded, c.isDark ? const Color(0xFFC21F3A) : const Color(0xFFFF9AAA)),
      ToastKind.info => (Icons.info_rounded, c.toastText.withValues(alpha: .8)),
    };
    dismiss();
    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        left: Space.lg,
        right: Space.lg,
        bottom: _bottom + MediaQuery.viewPaddingOf(ctx).bottom,
        child: _AutoDismiss(
          after: duration,
          child: IgnorePointer(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduced ? 1 : 0, end: 1),
                duration: reduced ? Duration.zero : Motion.base,
                curve: Motion.ease,
                builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: child)),
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  label: message,
                  child: ExcludeSemantics(
                    child: Material(
                      color: c.toastBg,
                      elevation: 6,
                      shape: RoundedRectangleBorder(borderRadius: Radii.rMd),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (kind != ToastKind.info) ...[Icon(icon.$1, color: icon.$2, size: 22), const SizedBox(width: Space.md)],
                          Flexible(child: Text(message, style: tt.bodyMedium?.copyWith(color: c.toastText, fontWeight: FontWeight.w600))),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  /// Removes the current toast (if any).
  static void dismiss() {
    final e = _entry;
    _entry = null;
    if (e != null && e.mounted) e.remove();
  }

  static void notify(BuildContext context, String message, {bool error = false}) => error ? AppToast.error(context, message) : AppToast.success(context, message);

  static void success(BuildContext context, String message) => show(context, message, kind: ToastKind.success);
  static void error(BuildContext context, String message) => show(context, message, kind: ToastKind.error, duration: const Duration(seconds: 4));
}

/// Owns the auto-dismiss timer so it is cancelled when the overlay is torn down.
class _AutoDismiss extends StatefulWidget {
  const _AutoDismiss({required this.after, required this.child});
  final Duration after;
  final Widget child;
  @override
  State<_AutoDismiss> createState() => _AutoDismissState();
}

class _AutoDismissState extends State<_AutoDismiss> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer(widget.after, AppToast.dismiss);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
