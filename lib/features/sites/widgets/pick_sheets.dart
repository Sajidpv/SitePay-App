import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/chip_filter_bar.dart';
import '../viewmodel/value_cubit.dart';
import 'cubit_sheet.dart';

/// One row of a [showPickSheet].
class PickItem {
  const PickItem({required this.id, required this.label, this.sub = ''});
  final String id;
  final String label;
  final String sub;
}

/// Searchable list in a bottom sheet (web `PickSheet`). Resolves the picked id.
Future<String?> showPickSheet(BuildContext context, {required String title, required List<PickItem> items, String? hint, Widget? top, String? empty}) =>
    showCubitSheet<String>(context, (_) => PickSheet(title: title, items: items, hint: hint, top: top, empty: empty));

class PickSheet extends StatelessWidget {
  const PickSheet({super.key, required this.title, required this.items, this.hint, this.top, this.empty});
  final String title;
  final List<PickItem> items;
  final String? hint;
  final Widget? top;
  final String? empty;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ValueCubit<String>(''),
    child: BlocBuilder<ValueCubit<String>, String>(
      builder: (context, q) {
        final c = context.sp;
        final tt = Theme.of(context).textTheme;
        final qq = q.trim().toLowerCase();
        final list = items.where((x) => qq.isEmpty || x.label.toLowerCase().contains(qq)).toList();
        return AppSheet(
          title: title,
          actions: [AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop())],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: Text(hint!, style: tt.bodyMedium?.copyWith(color: c.muted)),
                ),
              ?top,
              if (items.length > 4) ...[
                DebouncedSearchField(initial: q, hint: context.t('Search'), onChanged: context.read<ValueCubit<String>>().set),
                const SizedBox(height: Space.sm),
              ],
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    empty ?? context.t('Nothing to choose yet.'),
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: c.muted),
                  ),
                )
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Text(
                    context.t('Nothing matches this search'),
                    textAlign: TextAlign.center,
                    style: tt.bodyMedium?.copyWith(color: c.muted),
                  ),
                )
              else
                for (final x in list)
                  Semantics(
                    button: true,
                    label: x.sub.isEmpty ? x.label : '${x.label}, ${x.sub}',
                    excludeSemantics: true,
                    onTap: () => Navigator.of(context).pop(x.id),
                    child: InkWell(
                      borderRadius: Radii.rMd,
                      onTap: () => Navigator.of(context).pop(x.id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(x.label, style: tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                                  if (x.sub.isNotEmpty) Text(x.sub, style: tt.bodySmall?.copyWith(color: c.muted)),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: c.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    ),
  );
}

/// Choose one of a few options in a sheet (status / type filters). Resolves the value.
Future<T?> showOptionSheet<T>(BuildContext context, {required String title, required List<(T, String)> options, required T selected}) => showCubitSheet<T>(
  context,
  (ctx) => AppSheet(
    title: title,
    child: Column(
      children: [
        for (final o in options)
          Semantics(
            button: true,
            selected: o.$1 == selected,
            label: o.$2,
            excludeSemantics: true,
            onTap: () => Navigator.of(ctx).pop(o.$1),
            child: InkWell(
              borderRadius: Radii.rMd,
              onTap: () => Navigator.of(ctx).pop(o.$1),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                child: Row(
                  children: [
                    Expanded(child: Text(o.$2, style: Theme.of(ctx).textTheme.bodyLarge)),
                    if (o.$1 == selected) Icon(Icons.check_rounded, color: ctx.sp.accent),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  ),
);
