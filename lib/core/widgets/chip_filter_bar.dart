import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../motion/motion.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';

/// One chip of a [ChipFilterBar] ("Period: This month ▾", "Site: 2 ▾",
/// "Unpaid only" toggle…). The *screen's* Cubit owns the filter state; the
/// chip only describes how it looks and what tapping / clearing does.
class FilterChipSpec {
  const FilterChipSpec({
    required this.id,
    required this.label,
    required this.onTap,
    this.active = false,
    this.onClear,
    this.activeText,
    this.isToggle = false,
  });
  final String id;
  final String label;
  final VoidCallback onTap;

  /// Differs from the screen default → highlighted + listed under the bar.
  final bool active;

  /// Resets this filter (the ✕ on the active-filter pill).
  final VoidCallback? onClear;

  /// Long text for the active pill (defaults to [label]).
  final String? activeText;

  /// Toggle chips show no ▾.
  final bool isToggle;
}

/// Generic, combinable filter bar (web `FilterBar`): optional debounced search
/// box (under reduced motion the pill row switches without an `AnimatedSize`, which re-dirties its layout at zero duration), a horizontally scrolling row of chips that open pickers (sheets), and a
/// row of removable active-filter pills with "Clear all".
class ChipFilterBar extends StatelessWidget {
  const ChipFilterBar({
    super.key,
    required this.chips,
    this.query,
    this.onQuery,
    this.searchHint,
    this.onClearAll,
    this.extraActive = const [],
  });
  final List<FilterChipSpec> chips;

  /// Current search text (null = no search box).
  final String? query;
  final ValueChanged<String>? onQuery;
  final String? searchHint;
  final VoidCallback? onClearAll;

  /// Additional active pills (e.g. the search text).
  final List<FilterChipSpec> extraActive;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final active = [...chips.where((x) => x.active), ...extraActive];
    final pills = active.isEmpty
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: Space.sm),
                child: Wrap(spacing: Space.sm, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final x in active)
                    Container(
                      padding: const EdgeInsets.only(left: Space.md, top: 2, bottom: 2),
                      decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rPill),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: Text(x.activeText ?? x.label, style: tt.labelMedium?.copyWith(color: c.accentInk), overflow: TextOverflow.ellipsis)),
                        if (x.onClear != null)
                          InkResponse(
                            onTap: x.onClear,
                            radius: 22,
                            child: Semantics(
                              button: true,
                              label: context.t('Remove filter'),
                              child: SizedBox(width: 44, height: 40, child: Icon(Icons.close_rounded, size: 16, color: c.accentInk)),
                            ),
                          )
                        else
                          const SizedBox(width: Space.md),
                      ]),
                    ),
                  if (onClearAll != null) TextButton(onPressed: onClearAll, child: Text(context.t('Clear all'))),
                ]),
              );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (onQuery != null) ...[
        DebouncedSearchField(initial: query ?? '', hint: searchHint ?? context.t('Search'), onChanged: onQuery!),
        const SizedBox(height: Space.sm),
      ],
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final x in chips) Padding(padding: const EdgeInsets.only(right: Space.sm), child: _Chip(spec: x)),
        ]),
      ),
      Motion.reduced(context)
          ? pills
          : AnimatedSize(duration: Motion.base, curve: Motion.ease, alignment: Alignment.topLeft, child: pills),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.spec});
  final FilterChipSpec spec;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final on = spec.active;
    return Semantics(
      button: true,
      selected: on,
      label: spec.label,
      excludeSemantics: true,
      onTap: spec.onTap,
      child: Material(
        color: on ? c.accent : c.card,
        shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.inputLine)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: spec.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(spec.label, style: tt.labelMedium?.copyWith(color: on ? c.onAccent : c.text, fontSize: 14)),
                if (!spec.isToggle) Icon(Icons.expand_more_rounded, size: 18, color: on ? c.onAccent : c.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Search box that reports changes 200 ms after the last key (web FilterBar).
/// StatefulWidget only for the controller + debounce timer lifecycle.
class DebouncedSearchField extends StatefulWidget {
  const DebouncedSearchField({super.key, required this.initial, required this.hint, required this.onChanged, this.delay = const Duration(milliseconds: 200)});
  final String initial;
  final String hint;
  final ValueChanged<String> onChanged;
  final Duration delay;

  @override
  State<DebouncedSearchField> createState() => _DebouncedSearchFieldState();
}

class _DebouncedSearchFieldState extends State<DebouncedSearchField> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);
  Timer? _t;

  @override
  void didUpdateWidget(covariant DebouncedSearchField old) {
    super.didUpdateWidget(old);
    // external reset ("Clear all")
    if (widget.initial != old.initial && widget.initial != _c.text) _c.text = widget.initial;
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _on(String v) {
    _t?.cancel();
    _t = Timer(widget.delay, () => widget.onChanged(v));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      textField: true,
      label: widget.hint,
      child: TextField(
        controller: _c,
        onChanged: _on,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(hintText: widget.hint, prefixIcon: Icon(Icons.search_rounded, color: c.muted)),
      ),
    );
  }
}
