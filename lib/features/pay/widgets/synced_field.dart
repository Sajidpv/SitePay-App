import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_text_field.dart';

/// A text field whose text lives in a Cubit state: typing reports through
/// [onChanged]; when the state changes the text from outside (pre-fill after
/// picking a supplier, "Full" chip) the controller follows. The StatefulWidget
/// only owns the controller (no UI state, no setState).
class SyncedField extends StatefulWidget {
  const SyncedField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.required = false,
    this.money = false,
    this.maxLength,
    this.autofocus = false,
    this.hint,
    this.fieldKey,
    this.textInputAction,
  });
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final bool required;
  final bool money;
  final int? maxLength;
  final bool autofocus;
  final String? hint;
  final Key? fieldKey;
  final TextInputAction? textInputAction;

  @override
  State<SyncedField> createState() => _SyncedFieldState();
}

class _SyncedFieldState extends State<SyncedField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant SyncedField old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) {
      _c.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    controller: _c,
    errorText: widget.errorText,
    required: widget.required,
    autofocus: widget.autofocus,
    hint: widget.hint,
    fieldKey: widget.fieldKey,
    maxLength: widget.maxLength ?? (widget.money ? 14 : null),
    prefixText: widget.money ? '₹ ' : null,
    keyboardType: widget.money ? const TextInputType.numberWithOptions(decimal: true) : null,
    inputFormatters: widget.money ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))] : null,
    textInputAction: widget.textInputAction,
    onChanged: widget.onChanged,
  );
}
