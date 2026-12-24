import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_text_field.dart';
import '../viewmodel/attendance_ops.dart';

/// Small number box that commits on blur / Enter (web `OtInput`): invalid or
/// negative text becomes 0, hours cap at 24, amounts at 1,00,00,000. The text
/// follows [value] whenever the stored number changes. StatefulWidget only
/// for the controller + focus-node lifecycle (no setState).
class CommitField extends StatefulWidget {
  const CommitField({super.key, required this.value, required this.amount, required this.onCommit, this.enabled = true, this.semanticLabel, this.width = 112});
  final double value;

  /// Rupee box (`₹` hint, up to 1e7) or hours box (up to 24).
  final bool amount;

  /// Receives the raw text; the Bloc clamps and stores it.
  final ValueChanged<String> onCommit;
  final bool enabled;
  final String? semanticLabel;
  final double width;

  @override
  State<CommitField> createState() => _CommitFieldState();
}

class _CommitFieldState extends State<CommitField> {
  late final TextEditingController _c = TextEditingController(text: numText(widget.value));
  late final FocusNode _f = FocusNode()..addListener(_onFocus);

  void _onFocus() {
    if (!_f.hasFocus) _commit();
  }

  void _commit() {
    final n = clampAttInput(_c.text, amount: widget.amount);
    final txt = numText(n);
    if (_c.text != txt) _c.text = txt;
    widget.onCommit(txt);
  }

  @override
  void didUpdateWidget(CommitField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && numText(widget.value) != _c.text) _c.text = numText(widget.value);
  }

  @override
  void dispose() {
    _f.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return SizedBox(
      width: widget.width,
      child: Semantics(
        textField: true,
        label: widget.semanticLabel,
        child: TextField(
          controller: _c,
          focusNode: _f,
          enabled: widget.enabled,
          maxLength: 12,
          textAlign: TextAlign.end,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [MoneyField.formatter],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _f.unfocus(),
          style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            hintText: widget.amount ? '₹' : null,
            prefixIcon: widget.amount ? const RupeePrefix() : null,
            prefixIconConstraints: RupeePrefix.constraints,
            prefixStyle: tt.bodyMedium?.copyWith(color: c.muted),
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 12),
          ),
        ),
      ),
    );
  }
}
