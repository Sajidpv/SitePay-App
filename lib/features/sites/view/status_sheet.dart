import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../viewmodel/site_data.dart';
import '../viewmodel/site_status_cubit.dart';
import '../widgets/badges.dart';
import '../widgets/bound_field.dart';
import '../widgets/choice_chips.dart';
import '../widgets/cubit_sheet.dart';
import '../widgets/date_field.dart';

/// "Change status" sheet. Resolves true when the status was saved.
Future<bool?> showStatusSheet(BuildContext context, Site site) => showCubitSheet<bool>(context, (_) => StatusSheet(site: site));

class StatusSheet extends StatelessWidget {
  const StatusSheet({super.key, required this.site});
  final Site site;

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => SiteStatusCubit(c.read<SitePayRepository>(), site), child: const _StatusView());
}

class _StatusView extends StatelessWidget {
  const _StatusView();

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<SiteStatusCubit>();
    final plan = cubit.plan();
    if (plan == null) return;
    if (plan.noChange) {
      cubit.commit(plan);
      return;
    }
    final ok = await ConfirmDialog.show(
      context,
      title: plan.title,
      confirmLabel: plan.label,
      danger: plan.danger,
      content: _PlanBody(plan: plan),
    );
    if (ok) cubit.commit(plan);
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SiteStatusCubit, SiteStatusState>(
    listenWhen: (a, b) => !a.saved && b.saved,
    listener: (context, s) => Navigator.of(context).pop(true),
    builder: (context, s) {
      final cubit = context.read<SiteStatusCubit>();
      return AppSheet(
        title: context.t('Site status'),
        subtitle: cubit.site.name,
        actions: [
          AppButton(label: context.t('Cancel'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop()),
          AppButton(label: context.t('Save'), icon: Icons.check_rounded, onPressed: () => _save(context)),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChoiceChips<String>(semanticLabel: context.t('Status'), value: s.selected, options: [for (final k in SiteStatus.all) (k, statusLabel(k))], onChanged: cubit.pick),
            const SizedBox(height: Space.lg),
            DateField(label: context.t('Date'), value: s.date, onChanged: cubit.setDate, errorText: s.error != null ? context.t(s.error!) : null),
            const SizedBox(height: Space.md),
            BoundField(label: statusPrompt(s.selected), value: s.reason, maxLength: 500, maxLines: 4, minLines: 3, onChanged: cubit.setReason),
          ],
        ),
      );
    },
  );
}

class _PlanBody extends StatelessWidget {
  const _PlanBody({required this.plan});
  final StatusPlan plan;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cl = plan.closing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < plan.lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: Text(plan.lines[i], style: i == 0 ? tt.bodyMedium : tt.bodyMedium?.copyWith(color: c.muted)),
          ),
        if (cl != null) ...[
          const SizedBox(height: Space.sm),
          Text(context.t('Closing summary'), style: tt.titleSmall),
          const SizedBox(height: Space.xs),
          if (cl.balance != null) KeyValueRow(label: context.t('Contract balance still to receive'), value: inr(cl.balance!), valueColor: cl.balance! > 0 ? c.amber : null),
          KeyValueRow(label: context.t('To recover from client'), value: inr(cl.recover), valueColor: cl.recover > 0 ? c.amber : null),
          KeyValueRow(label: cl.profit >= 0 ? context.t('Final profit') : context.t('Final loss'), value: inr(cl.profit.abs()), valueColor: cl.profit >= 0 ? c.ok : c.danger),
          if (cl.pending) ...[
            const SizedBox(height: Space.sm),
            NoteBox(
              context.t('Warning: money is still pending on this site. You can still mark it completed and record the payments later.'),
              tone: NoteTone.warn,
              icon: Icons.warning_amber_rounded,
            ),
          ],
        ],
      ],
    );
  }
}
