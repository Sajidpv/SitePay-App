import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import '../utils/number_format.dart';

/// Label-above text field with required star and inline red error.
///
/// ```dart
/// AppTextField(label: t('Site name'), required: true, controller: c, errorText: state.nameError)
/// ```
/// Keep the controller + error in a Cubit/form view-model (no setState).
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.errorText,
    this.helperText,
    this.required = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.prefixText,
    this.suffix,
    this.obscure = false,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
    this.enabled = true,
    this.fieldKey,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final bool required;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? prefixText;
  final Widget? suffix;
  final bool obscure;
  final bool readOnly;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool enabled;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: tt.labelMedium?.copyWith(color: c.muted)),
            if (required) TextSpan(text: ' *', style: tt.labelMedium?.copyWith(color: c.danger)),
          ])),
        ),
        Semantics(
          textField: true,
          label: required ? '$label *' : label,
          child: TextField(
            key: fieldKey,
            controller: controller ?? (initialValue != null ? TextEditingController(text: initialValue) : null),
            focusNode: focusNode,
            enabled: enabled,
            readOnly: readOnly,
            autofocus: autofocus,
            obscureText: obscure,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            maxLines: obscure ? 1 : maxLines,
            minLines: minLines,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: tt.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: prefixText == null ? null : const RupeePrefix(),
              prefixIconConstraints: RupeePrefix.constraints,
              suffixIcon: suffix,
              counterText: '',
              error: null,
              enabledBorder: errorText != null ? Theme.of(context).inputDecorationTheme.errorBorder : null,
              focusedBorder: errorText != null ? Theme.of(context).inputDecorationTheme.focusedErrorBorder : null,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.topLeft,
          child: errorText == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 6, left: 2),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
                    const SizedBox(width: 6),
                    Expanded(child: Semantics(liveRegion: true, child: Text(errorText!, style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600)))),
                  ]),
                ),
        ),
        if (helperText != null && errorText == null)
          Padding(padding: const EdgeInsets.only(top: 6, left: 2), child: Text(helperText!, style: tt.bodySmall)),
      ],
    );
  }
}

/// Amount field: numeric keyboard, `₹` prefix, only digits + one dot, max 12
/// chars (web `inputMode="decimal" maxLength=12`). Validate with
/// [MoneyField.error] (the strict web `parseNum`).
class MoneyField extends StatelessWidget {
  const MoneyField({super.key, required this.label, this.controller, this.errorText, this.required = false, this.hint, this.onChanged, this.onSubmitted, this.textInputAction, this.autofocus = false, this.helperText});
  final String label;
  final TextEditingController? controller;
  final String? errorText;
  final bool required;
  final String? hint;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;

  /// Allowed characters while typing.
  static final TextInputFormatter formatter = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

  /// `null` when [text] is a valid amount (or empty and not [required]),
  /// otherwise the translated message.
  static String? error(String text, {bool required = false, bool allowZero = false}) {
    if (text.trim().isEmpty) return required ? t('Enter an amount') : null;
    final v = parseNum(text);
    if (v.isNaN) return t('Enter a valid amount');
    if (!allowZero && v <= 0) return t('Enter an amount greater than 0');
    return null;
  }

  @override
  Widget build(BuildContext context) => AppTextField(
        label: label,
        controller: controller,
        errorText: errorText,
        required: required,
        hint: hint,
        helperText: helperText,
        prefixText: '₹ ',
        maxLength: 12,
        autofocus: autofocus,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: textInputAction,
        inputFormatters: [formatter],
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      );
}

/// Dropdown with a custom chevron and proper right padding (the native arrow
/// sat on the text in the web app).
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({super.key, required this.label, required this.value, required this.items, required this.onChanged, this.hint, this.required = false, this.errorText});
  final String label;
  final T? value;

  /// `value → text shown`, in order.
  final List<(T, String)> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final bool required;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: label, style: tt.labelMedium?.copyWith(color: c.muted)),
          if (required) TextSpan(text: ' *', style: tt.labelMedium?.copyWith(color: c.danger)),
        ])),
      ),
      DropdownButtonFormField<T>(
        initialValue: items.any((e) => e.$1 == value) ? value : null,
        isExpanded: true,
        hint: hint == null ? null : Text(hint!, style: tt.bodyLarge?.copyWith(color: c.muted)),
        icon: Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.expand_more_rounded, color: c.muted)),
        borderRadius: Radii.rMd,
        dropdownColor: c.card,
        style: tt.bodyLarge,
        decoration: InputDecoration(contentPadding: const EdgeInsets.fromLTRB(Space.lg, 10, Space.md, 10), errorText: errorText),
        items: [for (final (v, text) in items) DropdownMenuItem<T>(value: v, child: Text(text, overflow: TextOverflow.ellipsis))],
        onChanged: onChanged,
      ),
    ]);
  }
}


/// "₹" inside an input, **always** visible (Flutter's `prefixText` hides itself
/// while the field is empty and unfocused, so a money field looked different
/// from a filled one). Use as `prefixIcon: const RupeePrefix(), prefixIconConstraints: RupeePrefix.constraints`.
class RupeePrefix extends StatelessWidget {
  const RupeePrefix({super.key});
  static const BoxConstraints constraints = BoxConstraints(minWidth: 0, minHeight: 0);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: Space.lg, right: Space.sm),
        child: ExcludeSemantics(child: Text('₹', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.sp.muted))),
      );
}
