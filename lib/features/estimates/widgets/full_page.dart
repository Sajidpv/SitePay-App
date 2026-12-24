import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sitepay_colors.dart';

/// Page background + safe area for full-screen (above the shell) pages.
class FullPage extends StatelessWidget {
  const FullPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    body: DecoratedBox(
      decoration: BoxDecoration(gradient: context.sp.pageGradient),
      child: SafeArea(child: child),
    ),
  );
}
