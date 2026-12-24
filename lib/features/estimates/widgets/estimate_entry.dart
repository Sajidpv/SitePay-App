import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../domain/estimates.dart';
import '../../sites/widgets/bound_field.dart';
import '../viewmodel/estimate_editor_cubit.dart';

/// THE one entry row of a list: item name, qty (+ unit select for materials,
/// type for contract items), price. "Add" appends to the list below; editing a
/// row loads it here (amber, "Update" + "Cancel edit").
class EstimateEntry extends StatelessWidget {
  const EstimateEntry({super.key, required this.list});
  final EstList list;

  bool get _mat => list == EstList.mat;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<EstimateEditorCubit>();
    final s = context.watch<EstimateEditorCubit>().state;
    final x = s.entry(list);
    final editNo = s.editNo(list);
    final editing = editNo > 0;
    final err = s.entryError(list);
    final full = s.listFull(list);
    return AnimatedContainer(
      key: Key('entry-${list.name}'),
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: editing ? c.warnBg : c.tile,
        borderRadius: Radii.rMd,
        border: Border.all(color: editing ? c.amber.withValues(alpha: .55) : c.line, width: editing ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (editing) ...[Icon(Icons.edit_rounded, size: 16, color: c.warnText), const SizedBox(width: Space.xs)],
              Expanded(
                child: Text(
                  editing ? context.t('Editing item {n}', {'n': editNo}) : context.t(_mat ? 'Add a material' : 'Add a labour / work item'),
                  style: tt.labelMedium?.copyWith(color: editing ? c.warnText : c.muted, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          BoundField(
            fieldKey: Key('entry-name-${list.name}'),
            label: context.t('Item name'),
            value: x.name,
            maxLength: 100,
            focusToken: s.focus(list),
            textInputAction: TextInputAction.done,
            onChanged: (v) => cubit.setName(list, v),
            onSubmitted: (_) => cubit.addEntry(list),
            errorText: err == EntryError.name ? context.t('Enter the item name.') : null,
          ),
          const SizedBox(height: Space.sm),
          if (_mat) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: BoundField(
                    fieldKey: Key('entry-qty-${list.name}'),
                    label: context.t('Qty'),
                    value: x.qty,
                    maxLength: 14,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    onChanged: (v) => cubit.setQty(list, v),
                    onSubmitted: (_) => cubit.addEntry(list),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  flex: 5,
                  child: AppDropdown<String>(
                    label: context.t('Unit'),
                    value: x.other ? 'other' : x.unit,
                    items: [for (final u in estUnits) (u, t(u)), ('other', context.t('Other…'))],
                    onChanged: (v) => cubit.setUnit(v ?? 'nos'),
                  ),
                ),
              ],
            ),
            if (x.other) ...[
              const SizedBox(height: Space.sm),
              BoundField(
                fieldKey: const Key('entry-other-unit'),
                label: context.t('Unit'),
                hint: context.t('Type the unit, e.g. coil'),
                value: x.unit,
                maxLength: 20,
                textInputAction: TextInputAction.done,
                onChanged: cubit.setOtherUnit,
                onSubmitted: (_) => cubit.addEntry(list),
              ),
            ],
            const SizedBox(height: Space.sm),
            BoundField(
              fieldKey: Key('entry-price-${list.name}'),
              label: context.t('Rate ₹ (optional)'),
              value: x.price,
              money: true,
              textInputAction: TextInputAction.done,
              onChanged: (v) => cubit.setPrice(list, v),
              onSubmitted: (_) => cubit.addEntry(list),
            ),
          ] else ...[
            AppDropdown<String>(
              label: context.t('Type'),
              value: x.kind,
              items: [for (final k in Limits.estKinds) (k, estKindLabel(k))],
              onChanged: (v) => cubit.setKind(list, v ?? 'labour'),
            ),
            const SizedBox(height: Space.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: BoundField(
                    fieldKey: Key('entry-qty-${list.name}'),
                    label: context.t('Qty (optional)'),
                    value: x.qty,
                    maxLength: 14,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    onChanged: (v) => cubit.setQty(list, v),
                    onSubmitted: (_) => cubit.addEntry(list),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: BoundField(
                    fieldKey: Key('entry-price-${list.name}'),
                    label: context.t('Amount ₹'),
                    value: x.price,
                    money: true,
                    textInputAction: TextInputAction.done,
                    onChanged: (v) => cubit.setPrice(list, v),
                    onSubmitted: (_) => cubit.addEntry(list),
                  ),
                ),
              ],
            ),
          ],
          if (err == EntryError.number)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.t('Quantity and money must be plain numbers (digits and one decimal point).'),
                      style: tt.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              if (editing) ...[
                Expanded(
                  child: AppButton(
                    key: Key('cancel-edit-${list.name}'),
                    label: context.t('Cancel edit'),
                    icon: Icons.close_rounded,
                    kind: AppButtonKind.outlined,
                    onPressed: () => cubit.cancelEdit(list),
                  ),
                ),
                const SizedBox(width: Space.sm),
              ],
              Expanded(
                flex: editing ? 1 : 1,
                child: AppButton(
                  key: Key('add-${list.name}'),
                  label: context.t(editing ? 'Update' : 'Add'),
                  icon: editing ? Icons.check_rounded : Icons.add_rounded,
                  kind: editing ? AppButtonKind.moneyOut : AppButtonKind.primary,
                  onPressed: full ? null : () => cubit.addEntry(list),
                  expand: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The compact list below the entry row.
class EstimateItemList extends StatelessWidget {
  const EstimateItemList({super.key, required this.list});
  final EstList list;

  bool get _mat => list == EstList.mat;

  Future<void> _delete(BuildContext context, EstRow r) async {
    final cubit = context.read<EstimateEditorCubit>();
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Remove this row?'),
      body: context.t('"{name}" will be removed from this estimate.', {'name': r.name.trim()}),
      confirmLabel: context.t('Remove'),
      danger: true,
    );
    if (ok) cubit.removeRow(list, r.key);
  }

  Future<void> _edit(BuildContext context, EstRow r) async {
    final cubit = context.read<EstimateEditorCubit>();
    if (cubit.startEdit(list, r.key) == EditStart.needsDiscard) {
      final ok = await ConfirmDialog.show(
        context,
        title: context.t('Discard what you typed?'),
        body: context.t('What you typed in the entry row has not been added. Discard it and edit this item?'),
        confirmLabel: context.t('Discard'),
        danger: true,
      );
      if (ok) cubit.forceEdit(list, r.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final s = context.watch<EstimateEditorCubit>().state;
    final rows = s.rows(list);
    final editKey = s.editKey(list);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Space.lg, bottom: Space.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.t('Added items'),
                  style: tt.labelMedium?.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                key: Key('count-${list.name}'),
                padding: const EdgeInsets.symmetric(horizontal: Space.sm + 2, vertical: 2),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: Radii.rPill),
                child: Text(
                  '${rows.length}',
                  style: tt.labelMedium?.copyWith(color: c.accentInk, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Text(
              context.t(_mat ? 'No items added yet. Fill in the row above and tap Add.' : 'No labour or work items added yet. Fill in the row above and tap Add.'),
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
          )
        else
          for (var i = 0; i < rows.length; i++)
            Stagger(
              key: ValueKey('est-${list.name}-${rows[i].key}'),
              index: 0,
              child: _ItemTile(
                index: i,
                row: rows[i],
                list: list,
                editing: editKey == rows[i].key,
                onEdit: () => _edit(context, rows[i]),
                onDelete: () => _delete(context, rows[i]),
              ),
            ),
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.index, required this.row, required this.list, required this.editing, required this.onEdit, required this.onDelete});
  final int index;
  final EstRow row;
  final EstList list;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final mat = list == EstList.mat;
    final q = row.qtyValue, pr = row.priceValue;
    final a = row.amountFor(list);
    final sub = mat
        ? ([if (q != null) estQty(q) + (row.unit.isNotEmpty ? ' ${unitLabel(row.unit)}' : ''), if (pr != null) '${q != null ? '× ' : '@ '}${estMoney(pr)}'].join(' ').trim())
        : estKindLabel(row.kind) + (q != null ? ' · ${estQty(q)}' : '');
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: Space.sm),
      padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.xs, Space.xs),
      decoration: BoxDecoration(
        color: editing ? c.warnBg : c.card,
        borderRadius: Radii.rMd,
        border: Border.all(color: editing ? c.amber.withValues(alpha: .6) : c.line, width: editing ? 1.5 : 1),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.accentSoft, shape: BoxShape.circle),
            child: Text('${index + 1}', style: tt.labelSmall?.copyWith(color: c.accentInk)),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name, style: tt.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sub.isEmpty ? '–' : sub,
                          style: tt.bodySmall?.copyWith(color: c.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      if (a != null)
                        Text(estMoney(a), style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800))
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 2),
                          decoration: BoxDecoration(color: c.normalBg, borderRadius: Radii.rPill),
                          child: Text(context.t('No price'), style: tt.labelSmall?.copyWith(color: c.normalText)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: Key('edit-${list.name}-$index'),
            tooltip: '${context.t('Edit item')} ${index + 1}',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, color: c.muted, size: 20),
          ),
          IconButton(
            key: Key('del-${list.name}-$index'),
            tooltip: '${context.t('Delete item')} ${index + 1}',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline_rounded, color: c.danger, size: 20),
          ),
        ],
      ),
    );
  }
}
