import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/setup_cubit.dart';

/// `/setup` – first-run tour.
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => SetupCubit(c.read<SitePayRepository>()), child: const SetupView());
}

class SetupView extends StatelessWidget {
  const SetupView({super.key});

  Future<void> _finish(BuildContext context) async {
    await context.read<SetupCubit>().complete();
    if (context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final st = context.watch<SetupCubit>().state;
    final cubit = context.read<SetupCubit>();
    final titles = [context.t('Welcome to SitePay'), context.t('Add your first site'), context.t('Add your first employee'), context.t('Daily attendance'), context.t('Backup')];
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: c.pageGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  padding: const EdgeInsets.all(Space.xl),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: Radii.rLg,
                    boxShadow: c.cardShadow,
                    border: Border.all(color: c.isDark ? c.line : Colors.transparent),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BrandMark(size: 36),
                          const SizedBox(width: Space.md),
                          Expanded(child: Text(context.t('Step {n} of 5', {'n': st.step}), style: tt.bodySmall)),
                        ],
                      ),
                      const SizedBox(height: Space.md),
                      _Dots(step: st.step),
                      const SizedBox(height: Space.lg),
                      Semantics(header: true, child: Text(titles[st.step - 1], style: tt.headlineSmall)),
                      const SizedBox(height: Space.md),
                      AnimatedSwitcher(
                        duration: Motion.dur(context, Motion.base),
                        switchInCurve: Motion.ease,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a),
                            child: child,
                          ),
                        ),
                        layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topLeft, children: [...prev, ?cur]),
                        child: KeyedSubtree(key: ValueKey(st.step), child: _body(context, st, cubit)),
                      ),
                      const SizedBox(height: Space.md),
                      Center(
                        child: AppButton(label: context.t('Skip setup'), kind: AppButtonKind.ghost, onPressed: () => _finish(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, SetupState st, SetupCubit cubit) {
    final tt = Theme.of(context).textTheme;
    final c = context.sp;
    Widget actions(List<Widget> w) => Padding(
      padding: const EdgeInsets.only(top: Space.lg),
      child: Wrap(spacing: Space.sm, runSpacing: Space.sm, alignment: WrapAlignment.end, children: w),
    );
    switch (st.step) {
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('Track your sites, staff attendance and wages in one place. Your data stays in this browser. Setup takes about 2 minutes.'), style: tt.bodyLarge),
            const SizedBox(height: Space.lg),
            AppButton(label: context.t('Start'), expand: true, icon: Icons.arrow_forward_rounded, onPressed: cubit.next),
          ],
        );
      case 2:
        return _SiteStep(key: ValueKey('site${st.formEpoch}'), actions: actions);
      case 3:
        return _EmployeeStep(key: ValueKey('emp${st.formEpoch}'), actions: actions);
      case 4:
        final items = [
          context.t('Open the Attendance tab.'),
          context.t('Pick the date.'),
          context.t('Tap Present.'),
          context.t('Tick Food/Vehicle if given that day.'),
          context.t('Enter OT hours.'),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: c.accentSoft,
                      child: Text('${i + 1}', style: tt.labelMedium?.copyWith(color: c.accentInk)),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(child: Text(items[i], style: tt.bodyLarge)),
                  ],
                ),
              ),
            Text(context.t('The Pay tab shows the weekly/monthly wages to pay. Mark paid resets it, history stays.'), style: tt.bodySmall),
            actions([AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back), AppButton(label: context.t('Next'), onPressed: cubit.next)]),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.cloud_upload_outlined, color: c.accent),
                const SizedBox(width: Space.md),
                Expanded(child: Text(context.t('Your data lives only in this browser. Tap ⚙ → Backup regularly and keep the file somewhere safe.'), style: tt.bodyLarge)),
              ],
            ),
            actions([
              AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back),
              AppButton(label: context.t('Finish'), icon: Icons.check_rounded, onPressed: () => _finish(context)),
            ]),
          ],
        );
    }
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.step});
  final int step;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Row(
      children: [
        for (var n = 1; n <= SetupState.steps; n++)
          Expanded(
            child: AnimatedContainer(
              duration: Motion.dur(context),
              curve: Motion.ease,
              height: 6,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: n <= step ? c.accent : c.track, borderRadius: Radii.rPill),
            ),
          ),
      ],
    );
  }
}

typedef _Actions = Widget Function(List<Widget>);

class _ErrorLine extends StatelessWidget {
  const _ErrorLine();
  @override
  Widget build(BuildContext context) {
    final st = context.watch<SetupCubit>().state;
    if (st.error == null) return const SizedBox.shrink();
    final c = context.sp;
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: c.danger),
          const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                context.t(st.error!, st.errorVars),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.danger, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Added extends StatelessWidget {
  const _Added(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.md),
    child: Row(
      children: [
        Icon(Icons.check_circle_rounded, color: context.sp.ok, size: 20),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(context.t('Added: {name}', {'name': name}), style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

class _SiteStep extends StatefulWidget {
  const _SiteStep({super.key, required this.actions});
  final _Actions actions;
  @override
  State<_SiteStep> createState() => _SiteStepState();
}

class _SiteStepState extends State<_SiteStep> {
  final _name = TextEditingController();
  final _amt = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SetupCubit>().state;
    final cubit = context.read<SetupCubit>();
    final tt = Theme.of(context).textTheme;
    final contract = st.siteType == 'contract';
    if (st.added.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Added(st.added),
          widget.actions([
            AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back),
            AppButton(label: context.t('Add another site'), kind: AppButtonKind.outlined, onPressed: cubit.addAnother),
            AppButton(label: context.t('Next'), onPressed: cubit.next),
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(label: context.t('Site name'), controller: _name, maxLength: 80, required: true, textInputAction: TextInputAction.next),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          children: [
            ChoiceChip(label: Text(context.t('Contract')), selected: contract, onSelected: (_) => cubit.setType('contract')),
            ChoiceChip(label: Text(context.t('Normal')), selected: !contract, onSelected: (_) => cubit.setType('normal')),
          ],
        ),
        if (contract) ...[
          const SizedBox(height: Space.md),
          MoneyField(label: context.t('Contract amount (₹)'), controller: _amt),
          const SizedBox(height: Space.md),
          Text(context.t('Materials included in contract price?'), style: tt.labelMedium?.copyWith(color: context.sp.muted)),
          const SizedBox(height: Space.xs),
          Wrap(
            spacing: Space.sm,
            children: [
              ChoiceChip(label: Text(context.t('Yes')), selected: st.materialIncluded, onSelected: (_) => cubit.setMaterialIncluded(true)),
              ChoiceChip(label: Text(context.t('No')), selected: !st.materialIncluded, onSelected: (_) => cubit.setMaterialIncluded(false)),
            ],
          ),
          Text(context.t('Yes: material you buy is your cost. No: material is charged to the client.'), style: tt.bodySmall),
        ],
        const _ErrorLine(),
        widget.actions([
          AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back),
          AppButton(label: context.t('Skip this step'), kind: AppButtonKind.outlined, onPressed: cubit.next),
          AppButton(label: context.t('Save & next'), onPressed: () => cubit.saveSite(_name.text, _amt.text)),
        ]),
      ],
    );
  }
}

class _EmployeeStep extends StatefulWidget {
  const _EmployeeStep({super.key, required this.actions});
  final _Actions actions;
  @override
  State<_EmployeeStep> createState() => _EmployeeStepState();
}

class _EmployeeStepState extends State<_EmployeeStep> {
  final _name = TextEditingController();
  final _wage = TextEditingController();
  final _ot = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _wage.dispose();
    _ot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<SetupCubit>().state;
    final cubit = context.read<SetupCubit>();
    final tt = Theme.of(context).textTheme;
    if (st.added.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Added(st.added),
          widget.actions([
            AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back),
            AppButton(label: context.t('Add another employee'), kind: AppButtonKind.outlined, onPressed: cubit.addAnother),
            AppButton(label: context.t('Next'), onPressed: cubit.next),
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(label: context.t('Name'), controller: _name, maxLength: 80, required: true, textInputAction: TextInputAction.next),
        const SizedBox(height: Space.md),
        MoneyField(label: context.t('Daily wage (₹)'), controller: _wage, required: true, onChanged: (_) {}),
        const SizedBox(height: Space.md),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _wage,
          builder: (context, v, _) => MoneyField(label: context.t('OT rate per hour (₹, optional)'), controller: _ot, hint: SetupCubit.otHint(v.text, context.t('wage / 8'))),
        ),
        const SizedBox(height: Space.md),
        Text(context.t('Allowances (per day)'), style: tt.labelMedium?.copyWith(color: context.sp.muted)),
        const SizedBox(height: Space.xs),
        for (final a in st.allowances) _AllowanceRow(key: ValueKey(a.id), id: a.id, label: a.label, amount: a.amount),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.xs,
          children: [
            ActionChip(label: Text(context.t('+ Food')), onPressed: cubit.hasAllowance('Food') ? null : () => cubit.addAllowance('Food')),
            ActionChip(label: Text(context.t('+ Vehicle')), onPressed: cubit.hasAllowance('Vehicle') ? null : () => cubit.addAllowance('Vehicle')),
            ActionChip(label: Text(context.t('+ Other')), onPressed: () => cubit.addAllowance('')),
          ],
        ),
        const _ErrorLine(),
        widget.actions([
          AppButton(label: context.t('Back'), kind: AppButtonKind.ghost, onPressed: cubit.back),
          AppButton(label: context.t('Skip this step'), kind: AppButtonKind.outlined, onPressed: cubit.next),
          AppButton(label: context.t('Save & next'), onPressed: () => cubit.saveEmployee(_name.text, _wage.text, _ot.text)),
        ]),
      ],
    );
  }
}

class _AllowanceRow extends StatefulWidget {
  const _AllowanceRow({super.key, required this.id, required this.label, required this.amount});
  final String id, label, amount;
  @override
  State<_AllowanceRow> createState() => _AllowanceRowState();
}

class _AllowanceRowState extends State<_AllowanceRow> {
  late final _l = TextEditingController(text: widget.label);
  late final _a = TextEditingController(text: widget.amount);

  @override
  void dispose() {
    _l.dispose();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SetupCubit>();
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
              onChanged: (v) => cubit.editAllowance(widget.id, label: v),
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
              onChanged: (v) => cubit.editAllowance(widget.id, amount: v),
            ),
          ),
          IconButton(
            tooltip: context.t('Remove'),
            onPressed: () => cubit.removeAllowance(widget.id),
            icon: const Icon(Icons.close_rounded),
            constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
          ),
        ],
      ),
    );
  }
}
