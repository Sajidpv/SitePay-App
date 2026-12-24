import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/number_format_ui.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/employee_form_cubit.dart';
import 'staff_widgets.dart';

/// Opens the add / edit employee form (`employeeId` = edit).
Future<void> showEmployeeForm(BuildContext context, {String? employeeId}) async {
  final cubit = EmployeeFormCubit(context.read<SitePayRepository>(), employeeId: employeeId);
  await showStaffSheet<void>(
    context,
    builder: (_) => BlocProvider.value(value: cubit, child: const EmployeeFormSheet()),
  );
  await cubit.close();
}

/// The form inside an [AppSheet] with Cancel / Save.
class EmployeeFormSheet extends StatelessWidget {
  const EmployeeFormSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final edit = context.select<EmployeeFormCubit, bool>((c) => c.state.isEdit);
    return AppSheet(
      title: edit ? context.t('Edit employee') : context.t('Add employee'),
      actions: [
        AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop()),
        AppButton(label: context.t('Save'), icon: Icons.check_rounded, onPressed: () => _save(context)),
      ],
      child: const EmployeeFormBody(),
    );
  }

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<EmployeeFormCubit>();
    final plan = cubit.prepare();
    if (plan == null) return;
    final name = cubit.state.name.trim();
    for (final q in plan.confirms) {
      if (!context.mounted) return;
      if (!await _ask(context, q, name, plan.unpaid)) return;
    }
    if (!context.mounted) return;
    final r = cubit.commit();
    if (r.isOk && context.mounted) {
      Navigator.of(context).pop();
    } else if (!r.isOk && context.mounted) {
      AppToast.error(context, t(r.error!, r.errorVars));
    }
  }
}

Future<bool> _ask(BuildContext context, FormConfirm q, String name, double unpaid) => switch (q) {
  FormConfirm.duplicateName => ConfirmDialog.show(
    context,
    title: t('Same name exists'),
    confirmLabel: t('Add anyway'),
    icon: Icons.people_outline_rounded,
    body: t('An employee named "{name}" is already in your list. Add another one with the same name?', {'name': name}),
    content: MutedText(t('Check the Staff list first if this might be the same person.')),
  ),
  FormConfirm.makeInactive => ConfirmDialog.show(
    context,
    title: t('Make {name} inactive?', {'name': name}),
    confirmLabel: t('Make inactive'),
    danger: true,
    body: t('{name} will no longer appear in the Attendance list or the daily popup, and cannot be ticked present on new days.', {'name': name}),
    content: MutedText(
      unpaid > 0
          ? t(
              'Past attendance, payments and reports are kept. They stay in the Staff list and in Pay, where {amt} unpaid is still visible and payable. You can reactivate them any time.',
              {'amt': moneyStr(unpaid)},
            )
          : t('Past attendance, payments and reports are kept. They stay in the Staff list. You can reactivate them any time.'),
    ),
  ),
  FormConfirm.reactivate => ConfirmDialog.show(
    context,
    title: t('Reactivate {name}?', {'name': name}),
    confirmLabel: t('Reactivate'),
    icon: Icons.person_add_alt_1_rounded,
    body: t('{name} will appear again in the Attendance list and the daily popup.', {'name': name}),
  ),
};

/// Fields of the form. The TextFields keep their text in controllers owned by
/// this widget; every change goes to the cubit.
class EmployeeFormBody extends StatefulWidget {
  const EmployeeFormBody({super.key});
  @override
  State<EmployeeFormBody> createState() => _EmployeeFormBodyState();
}

class _EmployeeFormBodyState extends State<EmployeeFormBody> {
  late final EmployeeFormState _init = context.read<EmployeeFormCubit>().state;
  late final _name = TextEditingController(text: _init.name);
  late final _role = TextEditingController(text: _init.role);
  late final _phone = TextEditingController(text: _init.phone);
  late final _wage = TextEditingController(text: _init.wage);
  late final _ot = TextEditingController(text: _init.ot);
  late final _note = TextEditingController(text: _init.leftNote);

  @override
  void dispose() {
    for (final c in [_name, _role, _phone, _wage, _ot, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _err(BuildContext context, EmployeeFormState s, EmpField f) => s.error != null && s.errorField == f ? context.t(s.error!, s.errorVars) : null;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmployeeFormCubit>();
    final s = context.watch<EmployeeFormCubit>().state;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final gap = const SizedBox(height: Space.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: context.t('Name'),
          controller: _name,
          required: true,
          maxLength: 80,
          textInputAction: TextInputAction.next,
          errorText: _err(context, s, EmpField.name),
          onChanged: cubit.setName,
          fieldKey: const ValueKey('emp-name'),
        ),
        gap,
        AppTextField(
          label: context.t('Role / trade (optional)'),
          controller: _role,
          maxLength: 60,
          hint: context.t('e.g. Mason'),
          textInputAction: TextInputAction.next,
          onChanged: cubit.setRole,
          fieldKey: const ValueKey('emp-role'),
        ),
        gap,
        AppTextField(
          label: context.t('Phone (optional)'),
          controller: _phone,
          maxLength: 20,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          onChanged: cubit.setPhone,
          fieldKey: const ValueKey('emp-phone'),
        ),
        gap,
        MoneyField(label: context.t('Daily wage (₹)'), controller: _wage, required: true, errorText: _err(context, s, EmpField.wage), onChanged: cubit.setWage),
        gap,
        MoneyField(label: context.t('OT rate per hour (₹, optional)'), controller: _ot, hint: s.otHint, errorText: _err(context, s, EmpField.ot), onChanged: cubit.setOt),
        gap,
        Text(context.t('Allowances (per day)'), style: tt.labelMedium?.copyWith(color: c.muted)),
        const SizedBox(height: Space.xs),
        for (final a in s.allowances) _AllowanceRow(key: ValueKey(a.id), draft: a),
        if (_err(context, s, EmpField.allowances) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: _ErrorLine(_err(context, s, EmpField.allowances)!),
          ),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            _PresetChip(label: context.t('+ Food'), onTap: s.hasAllowance('Food') ? null : () => cubit.addAllowance('Food')),
            _PresetChip(label: context.t('+ Vehicle'), onTap: s.hasAllowance('Vehicle') ? null : () => cubit.addAllowance('Vehicle')),
            _PresetChip(label: context.t('+ Other'), onTap: () => cubit.addAllowance('')),
          ],
        ),
        gap,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
          decoration: BoxDecoration(color: c.tile, borderRadius: Radii.rMd),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.active ? context.t('Active') : context.t('Inactive'), style: tt.titleSmall),
                    Text(s.active ? context.t('Shown in Attendance.') : context.t('Hidden from Attendance; still in Staff and Pay.'), style: tt.bodySmall),
                  ],
                ),
              ),
              Semantics(
                label: context.t('Active'),
                child: Switch(value: s.active, onChanged: cubit.setActive),
              ),
            ],
          ),
        ),
        if (!s.active) ...[
          gap,
          _DateField(label: context.t('Left on'), value: s.leftOn, onPick: cubit.setLeftOn),
          gap,
          AppTextField(label: context.t('Note (optional)'), controller: _note, maxLength: 300, onChanged: cubit.setLeftNote),
        ],
        if (s.error != null && s.errorField == EmpField.other) ...[gap, _ErrorLine(context.t(s.error!, s.errorVars))],
      ],
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
        const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: Material(
          color: c.accentSoft,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kMinTouch, minWidth: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                child: Center(
                  widthFactor: 1,
                  child: Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c.accentInk)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Date button (Left on): opens the date picker, shows the formatted date.
class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onPick});
  final String label;
  final String value;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(label, style: tt.labelMedium?.copyWith(color: c.muted)),
        ),
        Semantics(
          button: true,
          label: '$label ${fmtDate(value)}',
          excludeSemantics: true,
          child: Material(
            color: c.inputBg,
            shape: RoundedRectangleBorder(
              borderRadius: Radii.rMd,
              side: BorderSide(color: c.inputLine),
            ),
            child: InkWell(
              borderRadius: Radii.rMd,
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: value.isEmpty ? parseDate(todayStr()) : parseDate(value),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (d != null) onPick(dstr(d));
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: kMinTouch),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  child: Row(
                    children: [
                      Expanded(child: Text(value.isEmpty ? '—' : fmtDate(value), style: tt.bodyLarge)),
                      Icon(Icons.calendar_today_rounded, size: 18, color: c.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AllowanceRow extends StatefulWidget {
  const _AllowanceRow({super.key, required this.draft});
  final AllowanceDraft draft;
  @override
  State<_AllowanceRow> createState() => _AllowanceRowState();
}

class _AllowanceRowState extends State<_AllowanceRow> {
  late final _l = TextEditingController(text: widget.draft.label);
  late final _a = TextEditingController(text: widget.draft.amount);

  @override
  void dispose() {
    _l.dispose();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EmployeeFormCubit>();
    final id = widget.draft.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _l,
              maxLength: 60,
              decoration: InputDecoration(hintText: context.t('Label'), counterText: ''),
              onChanged: (v) => cubit.setAllowanceLabel(id, v),
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _a,
              maxLength: 12,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [MoneyField.formatter],
              decoration: const InputDecoration(prefixIcon: RupeePrefix(), prefixIconConstraints: RupeePrefix.constraints, counterText: ''),
              onChanged: (v) => cubit.setAllowanceAmount(id, v),
            ),
          ),
          IconButton(
            tooltip: context.t('Remove'),
            onPressed: () => cubit.removeAllowance(id),
            icon: const Icon(Icons.close_rounded),
            constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
          ),
        ],
      ),
    );
  }
}
