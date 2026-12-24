import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../routing/routes.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import '../routing/sheet_page.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'empty_state.dart';
import 'page_scaffold.dart';

/// Temporary page used by feature routes until the real screen is built. It
/// shows the route parameters so the routing can be tested end to end.
/// Feature agents delete their usages when they ship the real page.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage(this.title, {super.key, this.icon = Icons.construction_rounded, this.params = const {}, this.fullscreen = false});
  final String title;
  final IconData icon;

  /// Route params / query to display (`state.pathParameters`, `state.uri.queryParameters`).
  final Map<String, String> params;

  /// Top-level page (no shell): wraps in a Scaffold with a back arrow.
  final bool fullscreen;

  /// Convenience for builders: `PlaceholderPage.of(state, 'Site')`.
  factory PlaceholderPage.of(GoRouterState state, String title, {IconData icon = Icons.construction_rounded, bool fullscreen = false}) =>
      PlaceholderPage(title, icon: icon, fullscreen: fullscreen, params: {...state.pathParameters, ...state.uri.queryParameters});

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final page = PageScaffold.list(
      title: context.t(title),
      icon: icon,
      onBack: fullscreen ? () => context.canPop() ? context.pop() : context.go(Routes.home) : null,
      children: [
        EmptyState(icon: icon, title: context.t(title), message: context.t('This screen is being built.')),
        if (params.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd, border: Border.all(color: c.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final e in params.entries) Text('${e.key} = ${e.value}', style: tt.bodySmall?.copyWith(fontFamily: 'monospace')),
            ]),
          ),
      ],
    );
    return fullscreen ? Scaffold(body: DecoratedBox(decoration: BoxDecoration(gradient: c.pageGradient), child: SafeArea(child: page))) : page;
  }
}

/// Sheet-shaped placeholder for `SheetPage` routes until the real form exists.
class PlaceholderSheet extends StatelessWidget {
  const PlaceholderSheet(this.title, {super.key, this.params = const {}});
  final String title;
  final Map<String, String> params;

  factory PlaceholderSheet.of(GoRouterState state, String title) => PlaceholderSheet(title, params: {...state.pathParameters, ...state.uri.queryParameters});

  @override
  Widget build(BuildContext context) => AppSheet(
        title: context.t(title),
        actions: [AppButton(label: context.t('Close'), kind: AppButtonKind.outlined, onPressed: () => closeRoute(context))],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('This screen is being built.'), style: Theme.of(context).textTheme.bodyMedium),
          for (final e in params.entries) Text('${e.key} = ${e.value}', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
        ]),
      );
}
