import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_text_field.dart';

/// A text field whose text lives in a Cubit state: it shows [value], reports
/// every edit through [onChanged] and re-syncs when the state changes the text
/// from the outside (clearing the entry row, loading a row to edit, ...).
///
/// StatefulWidget only for the controller / focus-node lifecycle – there is no
/// `setState`; all UI state is in the Cubit.
class BoundField extends StatefulWidget {
  const BoundField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.helperText,
    this.hint,
    this.required = false,
    this.money = false,
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.textInputAction,
    this.onSubmitted,
    this.focusToken = 0,
    this.fieldKey,
    this.prefixText,
    this.autofocus = false,
    this.readOnly = false,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final String? helperText;
  final String? hint;
  final bool required;

  /// Rupee input: digits, `.` and `,` only, decimal keyboard, `₹` prefix.
  final bool money;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Increase to move the keyboard focus into this field.
  final int focusToken;
  final Key? fieldKey;
  final String? prefixText;
  final bool autofocus;
  final bool readOnly;

  @override
  State<BoundField> createState() => _BoundFieldState();
}

class _BoundFieldState extends State<BoundField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(BoundField old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) {
      _c.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    if (widget.focusToken != old.focusToken) _focus.requestFocus();
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    controller: _c,
    focusNode: _focus,
    fieldKey: widget.fieldKey,
    errorText: widget.errorText,
    helperText: widget.helperText,
    hint: widget.hint,
    required: widget.required,
    prefixText: widget.prefixText ?? (widget.money ? '₹ ' : null),
    maxLength: widget.maxLength ?? (widget.money ? 14 : null),
    maxLines: widget.maxLines,
    minLines: widget.minLines,
    autofocus: widget.autofocus,
    readOnly: widget.readOnly,
    keyboardType: widget.keyboardType ?? (widget.money ? const TextInputType.numberWithOptions(decimal: true) : null),
    inputFormatters: widget.money ? [MoneyField.formatter] : null,
    textInputAction: widget.textInputAction,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
  );
}
