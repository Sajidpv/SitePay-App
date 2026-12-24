import 'package:material_ui/material_ui.dart';

import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// Page frame used by every tab / detail page: sticky title bar (icon tile +
/// title, optional back button and actions) over a body that is centred and
/// capped at [Space.maxContent] on wide screens.
///
/// ```dart
/// PageScaffold(title: t('Sites'), icon: Icons.apartment_rounded, body: ListView(...))
/// PageScaffold.list(title: ..., icon: ..., children: [...])   // padded scrolling column
/// ```
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.title, this.icon, required this.body, this.actions = const [], this.onBack, this.floating, this.bottom});

  /// Padded, scrolling list with the standard gutters and bottom space.
  PageScaffold.list({super.key, required this.title, this.icon, required List<Widget> children, this.actions = const [], this.onBack, this.floating, this.bottom, ScrollController? controller, Key? listKey})
      : body = _PageList(key: listKey, controller: controller, children: children);

  final String title;
  final IconData? icon;
  final Widget body;
  final List<Widget> actions;

  /// Shows a back arrow when set.
  final VoidCallback? onBack;
  final Widget? floating;

  /// Pinned under the body (e.g. an action bar).
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    // Top-level tabs sit above the always-visible bottom navigation, which
    // already names the section → no title bar there (screen readers still get
    // the title as a header).
    final showBar = onBack != null || actions.isNotEmpty;
    return Column(children: [
      if (!showBar) Semantics(header: true, label: title, child: const SizedBox.shrink()),
      if (showBar) DecoratedBox(
        decoration: BoxDecoration(color: c.bg.withValues(alpha: .96), border: Border(bottom: BorderSide(color: c.line))),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.maxContent),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.sm),
              child: Row(children: [
                if (onBack != null)
                  IconButton(onPressed: onBack, tooltip: MaterialLocalizations.of(context).backButtonTooltip, icon: const Icon(Icons.arrow_back_rounded), constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch))
                else if (icon != null)
                  Container(width: 36, height: 36, margin: const EdgeInsets.only(right: Space.md), decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rSm), child: Icon(icon, size: 20, color: c.accentInk)),
                Expanded(child: Semantics(header: true, child: Text(title, style: tt.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis))),
                ...actions,
              ]),
            ),
          ),
        ),
      ),
      Expanded(
        child: Stack(children: [
          Positioned.fill(child: body),
          if (floating != null) Positioned(right: Space.lg, bottom: Space.lg, child: floating!),
        ]),
      ),
      ?bottom,
    ]);
  }
}

class _PageList extends StatelessWidget {
  const _PageList({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, cs) {
        final side = cs.maxWidth > Space.maxContent + 2 * Space.page ? (cs.maxWidth - Space.maxContent - 2 * Space.page) / 2 : 0.0;
        return ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(Space.page + side, Space.lg, Space.page + side, Space.xxl + 16),
          children: children,
        );
      });
}
