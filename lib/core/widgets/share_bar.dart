import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

/// What a screen can do with its report/receipt. The Reports feature provides
/// the real implementations (PDF via `pdf`/`printing`, WhatsApp via
/// `ShareService.whatsApp`, copy via `ClipboardService`). A `null` callback
/// hides that button.
class ShareActions {
  const ShareActions({this.pdf, this.whatsapp, this.copy, this.print});
  final VoidCallback? pdf;
  final VoidCallback? whatsapp;
  final VoidCallback? copy;
  final VoidCallback? print;

  bool get isEmpty => pdf == null && whatsapp == null && copy == null && print == null;
}

/// Row of share buttons: PDF · WhatsApp · Copy (· Print).
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.actions, this.busy = false});
  final ShareActions actions;

  /// Disables the buttons while a PDF is being built.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final items = <Widget>[
      if (actions.pdf != null) AppButton(label: context.t('PDF'), icon: Icons.picture_as_pdf_rounded, kind: AppButtonKind.secondary, onPressed: busy ? null : actions.pdf),
      if (actions.whatsapp != null) AppButton(label: context.t('WhatsApp'), icon: Icons.chat_rounded, kind: AppButtonKind.moneyIn, onPressed: busy ? null : actions.whatsapp),
      if (actions.copy != null) AppButton(label: context.t('Copy'), icon: Icons.copy_rounded, kind: AppButtonKind.outlined, onPressed: busy ? null : actions.copy),
      if (actions.print != null) AppButton(label: context.t('Print'), icon: Icons.print_rounded, kind: AppButtonKind.outlined, onPressed: busy ? null : actions.print),
    ];
    return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: items);
  }
}
