import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../routing/routes.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'brand_mark.dart';

/// Branded full-page message used by 404 / 403 / not-found-record pages.
class StatusPage extends StatelessWidget {
  const StatusPage({super.key, required this.code, required this.title, required this.message, this.detail, this.icon, required this.primaryLabel, required this.onPrimary, this.secondaryLabel, this.onSecondary});
  final String code;
  final String title;
  final String message;

  /// Monospace line (the offending path).
  final String? detail;
  final IconData? icon;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: c.pageGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const BrandMark(size: 56),
                  const SizedBox(height: Space.xl),
                  ExcludeSemantics(
                    child: Text(code, style: tt.displayLarge?.copyWith(color: c.accent, fontSize: 84, letterSpacing: -4, height: 1)),
                  ),
                  const SizedBox(height: Space.md),
                  Semantics(header: true, child: Text(title, style: tt.headlineSmall, textAlign: TextAlign.center)),
                  const SizedBox(height: Space.sm),
                  Text(message, style: tt.bodyMedium?.copyWith(color: c.muted), textAlign: TextAlign.center),
                  if (detail != null) ...[
                    const SizedBox(height: Space.md),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
                      decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rSm, border: Border.all(color: c.line)),
                      child: SelectableText(detail!, style: tt.bodySmall?.copyWith(fontFamily: 'monospace'), textAlign: TextAlign.center),
                    ),
                  ],
                  const SizedBox(height: Space.xl),
                  AppButton(label: primaryLabel, icon: icon ?? Icons.home_rounded, expand: true, onPressed: onPrimary),
                  if (secondaryLabel != null) ...[const SizedBox(height: Space.sm), AppButton(label: secondaryLabel!, kind: AppButtonKind.ghost, expand: true, onPressed: onSecondary)],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 404 – unknown URL.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key, this.location});
  final String? location;

  @override
  Widget build(BuildContext context) => StatusPage(
        code: '404',
        title: context.t('Page not found'),
        message: context.t('This page does not exist or the link is wrong.'),
        detail: location,
        primaryLabel: context.t('Go to Home'),
        onPrimary: () => context.go(Routes.home),
      );
}

/// 403 – action / page not allowed. `reason`: locked | corrupt | denied.
class ForbiddenPage extends StatelessWidget {
  const ForbiddenPage({super.key, this.reason, this.from, this.onContinue});
  final String? reason;
  final String? from;

  /// For `corrupt`: acknowledge and continue with empty data.
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final msg = switch (reason) {
      'locked' => context.t('This record is locked because it has already been paid. Undo the payment first if you need to change it.'),
      'corrupt' => context.t('The saved data on this device could not be read. A copy was kept safe. Restore a backup in More, or continue with empty data.'),
      _ => context.t('You are not allowed to open this page.'),
    };
    if (reason == 'corrupt') {
      return StatusPage(
        code: '403',
        title: context.t('Cannot open this right now'),
        message: msg,
        icon: Icons.arrow_forward_rounded,
        primaryLabel: context.t('Continue with empty data'),
        onPrimary: onContinue ?? () => context.go(Routes.home),
        secondaryLabel: context.t('Open More (restore a backup)'),
        onSecondary: () => context.go(Routes.more),
      );
    }
    return StatusPage(
      code: '403',
      title: context.t('Cannot open this right now'),
      message: msg,
      detail: from,
      primaryLabel: context.t('Go to Home'),
      onPrimary: () => context.go(Routes.home),
      secondaryLabel: context.canPop() ? context.t('Go back') : null,
      onSecondary: () => context.pop(),
    );
  }
}

/// 404 variant: the URL is fine but the record is gone ("This site was not
/// found") with a link to the matching list.
class RecordNotFoundPage extends StatelessWidget {
  const RecordNotFoundPage({super.key, required this.kind, this.id});
  final String kind;
  final String? id;

  @override
  Widget build(BuildContext context) {
    final (title, listLabel, listPath) = switch (kind) {
      'site' => (context.t('This site was not found'), context.t('Go to Sites'), Routes.sites),
      'employee' => (context.t('This employee was not found'), context.t('Go to Staff'), Routes.staff),
      'estimate' => (context.t('This estimate was not found'), context.t('Go to Sites'), Routes.sites),
      'supplier' => (context.t('This shop was not found'), context.t('Go to Pay'), Routes.pay),
      _ => (context.t('Page not found'), context.t('Go to Home'), Routes.home),
    };
    return StatusPage(
      code: '404',
      title: title,
      message: context.t('It may have been deleted, or the link is from another phone.'),
      detail: id,
      icon: Icons.arrow_forward_rounded,
      primaryLabel: listLabel,
      onPrimary: () => context.go(listPath),
      secondaryLabel: context.t('Go to Home'),
      onSecondary: () => context.go(Routes.home),
    );
  }
}
