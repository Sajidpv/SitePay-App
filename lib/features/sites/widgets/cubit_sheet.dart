import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sitepay_colors.dart';

/// Opens a bottom sheet above the tab bar (root navigator). The sheet widget
/// creates / provides its own Cubit, so its action bar can read it.
Future<T?> showCubitSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: false,
  backgroundColor: Colors.transparent,
  barrierColor: context.sp.scrim,
  builder: builder,
);
