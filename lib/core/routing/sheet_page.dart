import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/sitepay_colors.dart';

/// A go_router page shown as a **modal bottom sheet** with its own URL
/// (`/add/expense`). Use for forms that open over whatever screen you are on:
///
/// ```dart
/// GoRoute(path: Routes.addExpensePath, pageBuilder: (c, s) => SheetPage(key: s.pageKey, child: ExpenseSheet(...)))
/// ```
/// Put such routes in the feature's list; `app_router.dart` hoists them to the
/// root navigator so they overlay the tab bar. Wrap the content in `AppSheet`.
class SheetPage<T> extends Page<T> {
  const SheetPage({super.key, required this.child, super.name, super.arguments, super.restorationId, this.dismissible = true});
  final Widget child;
  final bool dismissible;

  @override
  Route<T> createRoute(BuildContext context) => ModalBottomSheetRoute<T>(
        settings: this,
        builder: (_) => child,
        isScrollControlled: true,
        useSafeArea: false,
        isDismissible: dismissible,
        enableDrag: dismissible,
        backgroundColor: Colors.transparent,
        modalBarrierColor: context.sp.scrim,
        capturedThemes: InheritedTheme.capture(from: context, to: Navigator.of(context, rootNavigator: true).context),
      );
}

/// Pop a sheet / page, or go to [fallback] when it was opened by deep link
/// (nothing to pop).
void closeRoute(BuildContext context, {String fallback = '/'}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}
