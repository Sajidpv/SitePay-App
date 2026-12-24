import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

/// Bottom sheet frame: drag handle, title row, scrollable body with bottom
/// padding (so the last field is never hidden by the action bar) and a sticky
/// **opaque** action bar. Use through [showAppSheet] or inside a `SheetPage`.
///
/// ```dart
/// showAppSheet(context, title: t('Add expense'), builder: (_) => form, actions: [AppButton(...)]);
/// ```
class AppSheet extends StatelessWidget {
  const AppSheet({super.key, required this.title, required this.child, this.actions = const [], this.subtitle, this.leadingIcon, this.showHandle = true});
  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget child;

  /// Buttons of the sticky bar. One → full width; several → equal width.
  final List<Widget> actions;
  final bool showHandle;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final mq = MediaQuery.of(context);
    final maxH = (mq.size.height - mq.viewInsets.bottom) * .92;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SafeArea(
      bottom: false,
      // heightFactor: 1 → the Align hugs the sheet; without it it fills the
      // whole route and swallows the scrim taps (tap outside never dismissed).
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH, maxWidth: 640),
          child: Material(
            color: c.card,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg + 4))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (showHandle)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm + 2, bottom: Space.xs),
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: c.inputLine, borderRadius: Radii.rPill)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.md),
                child: Row(children: [
                  if (leadingIcon != null) ...[Icon(leadingIcon, color: c.accentInk), const SizedBox(width: Space.sm)],
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text(title, style: tt.titleLarge)),
                    if (subtitle != null) Text(subtitle!, style: tt.bodySmall),
                  ])),
                ]),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(Space.xl, Space.xs, Space.xl, Space.xl),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: child,
                ),
              ),
              if (actions.isNotEmpty)
                DecoratedBox(
                  decoration: BoxDecoration(color: c.card, border: Border(top: BorderSide(color: c.line))),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(Space.xl, Space.md, Space.xl, Space.md),
                      child: Row(children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: Space.md),
                          // a quiet "Later" next to two real actions gets less room, so the labels of the others are not cut
                          Expanded(flex: actions.length > 2 && actions[i] is AppButton && (actions[i] as AppButton).kind == AppButtonKind.ghost ? 2 : 3, child: actions[i]),
                        ],
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    ));
  }
}

/// Opens an [AppSheet] as a modal bottom sheet (scroll-controlled, keyboard
/// aware, 4 : 1 scrim). Returns the value popped by the sheet.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  List<Widget> actions = const [],
  String? subtitle,
  IconData? icon,
  bool isDismissible = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      barrierColor: context.sp.scrim,
      isDismissible: isDismissible,
      builder: (ctx) => AppSheet(title: title, subtitle: subtitle, leadingIcon: icon, actions: actions, child: Builder(builder: builder)),
    );
