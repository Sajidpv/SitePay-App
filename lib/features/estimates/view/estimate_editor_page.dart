import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/routes.dart';
import '../../../core/routing/sheet_page.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/estimates.dart';
import '../../sites/widgets/badges.dart';
import '../../sites/widgets/bound_field.dart';
import '../../sites/widgets/date_field.dart';
import '../viewmodel/estimate_editor_cubit.dart';
import '../widgets/estimate_entry.dart';
import '../widgets/full_page.dart';

/// `/estimates/new?siteId=…&editor=1` and `/estimates/:id/edit`.
class EstimateEditorPage extends StatelessWidget {
  const EstimateEditorPage({super.key, required this.siteId, this.estimateId});
  final String siteId;
  final String? estimateId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => EstimateEditorCubit(c.read<SitePayRepository>(), siteId: siteId, estimateId: estimateId),
    child: const EstimateEditorView(),
  );
}

class EstimateEditorView extends StatelessWidget {
  const EstimateEditorView({super.key});

  Future<void> _leave(BuildContext context) async {
    final cubit = context.read<EstimateEditorCubit>();
    final fallback = Routes.siteEstimates(cubit.state.siteId);
    if (!cubit.state.dirty) return closeRoute(context, fallback: fallback);
    final ok = await ConfirmDialog.show(
      context,
      title: context.t('Discard changes?'),
      body: context.t('The changes you made to this estimate are not saved.'),
      confirmLabel: context.t('Discard'),
      danger: true,
    );
    if (ok && context.mounted) closeRoute(context, fallback: fallback);
  }

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<EstimateEditorCubit>();
    cubit.save();
  }

  Future<void> _askPending(BuildContext context, EstPending p) async {
    final cubit = context.read<EstimateEditorCubit>();
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PendingDialog(update: p.update),
    );
    if (r == null) {
      cubit.dismissPending();
    } else {
      cubit.resolvePending(add: r);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<EstimateEditorCubit>().state;
    if (s.missing) {
      return FullPage(
        child: PageScaffold.list(
          title: context.t('Estimate'),
          onBack: () => closeRoute(context, fallback: Routes.estimates),
          children: const [],
        ),
      );
    }
    final cubit = context.read<EstimateEditorCubit>();
    return PopScope(
      canPop: !s.dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<EstimateEditorCubit, EstimateEditorState>(
            listenWhen: (a, b) => a.pending != b.pending && b.pending != null,
            listener: (context, st) => _askPending(context, st.pending!),
          ),
          BlocListener<EstimateEditorCubit, EstimateEditorState>(
            listenWhen: (a, b) => a.savedId == null && b.savedId != null,
            listener: (context, st) {
              AppToast.success(context, t('Estimate saved'));
              if (st.isEdit) {
                closeRoute(context, fallback: Routes.estimate(st.savedId!));
              } else {
                context.pushReplacement(Routes.estimate(st.savedId!));
              }
            },
          ),
        ],
        child: FullPage(
          child: PageScaffold.list(
            title: context.t(s.isEdit ? 'Edit estimate' : 'New estimate'),
            onBack: () => _leave(context),
            listKey: const PageStorageKey('estimate-editor'),
            bottom: _SaveBar(s: s, onSave: () => _save(context)),
            children: [
              Stagger(index: 0, child: _SiteLine(s: s)),
              const SizedBox(height: Space.lg),
              Stagger(
                index: 1,
                child: _DetailsCard(s: s, cubit: cubit),
              ),
              const SizedBox(height: Space.lg),
              Stagger(
                index: 2,
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: context.t('Materials needed'),
                        icon: Icons.inventory_2_outlined,
                        subtitle: context.t('Item, how much, and the rate if you know it. The amount is worked out for you.'),
                      ),
                      const SizedBox(height: Space.lg),
                      const EstimateEntry(list: EstList.mat),
                      const EstimateItemList(list: EstList.mat),
                    ],
                  ),
                ),
              ),
              if (s.isContract) ...[
                const SizedBox(height: Space.lg),
                Stagger(
                  index: 3,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: context.t('Contract estimate'),
                          icon: Icons.handyman_outlined,
                          subtitle: context.t('Labour, work items and other charges for this contract. Amounts are optional.'),
                        ),
                        const SizedBox(height: Space.lg),
                        const EstimateEntry(list: EstList.con),
                        const EstimateItemList(list: EstList.con),
                        const SizedBox(height: Space.lg),
                        BoundField(
                          fieldKey: const Key('est-lump'),
                          label: context.t('Fixed contract price ₹ (optional)'),
                          value: s.lump,
                          money: true,
                          onChanged: (v) => cubit.setField(EstField.lump, v),
                        ),
                        const SizedBox(height: Space.sm),
                        Text(
                          s.live.hasFixedPrice
                              ? context.t('Using the fixed contract price. The rows above are not added.')
                              : context.t('If you fill this, it is used as the contract total instead of adding up the rows above.'),
                          key: const Key('lump-note'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: s.live.hasFixedPrice ? context.sp.accentInk : context.sp.muted, fontWeight: s.live.hasFixedPrice ? FontWeight.w700 : null),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: Space.lg),
              Stagger(index: 4, child: _TotalsCard(s: s)),
              const SizedBox(height: Space.lg),
              Stagger(
                index: 5,
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(title: context.t('Notes / terms'), icon: Icons.notes_rounded),
                      const SizedBox(height: Space.md),
                      BoundField(
                        fieldKey: const Key('est-notes'),
                        label: context.t('Notes / terms'),
                        hint: context.t('Optional: validity, payment terms, what is not included…'),
                        value: s.notes,
                        maxLength: 2000,
                        maxLines: 5,
                        minLines: 3,
                        onChanged: (v) => cubit.setField(EstField.notes, v),
                      ),
                    ],
                  ),
                ),
              ),
              if (s.error != null) ...[const SizedBox(height: Space.lg), NoteBox(context.t(s.error!), tone: NoteTone.danger, icon: Icons.error_outline_rounded)],
            ],
          ),
        ),
      ),
    );
  }
}

class _SiteLine extends StatelessWidget {
  const _SiteLine({required this.s});
  final EstimateEditorState s;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(context.t('For site: {name}', {'name': s.siteName}), style: Theme.of(context).textTheme.titleMedium)),
      const SizedBox(width: Space.sm),
      SiteTypeBadge(isContract: s.isContract),
    ],
  );
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.s, required this.cubit});
  final EstimateEditorState s;
  final EstimateEditorCubit cubit;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: context.t('Estimate details'), icon: Icons.description_outlined, subtitle: context.t('All optional. An empty title shows as "Estimate".')),
        const SizedBox(height: Space.lg),
        BoundField(
          fieldKey: const Key('est-title'),
          label: context.t('Title'),
          hint: context.t('Estimate'),
          value: s.title,
          maxLength: 80,
          onChanged: (v) => cubit.setField(EstField.title, v),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BoundField(
                fieldKey: const Key('est-no'),
                label: context.t('Estimate no.'),
                value: s.no,
                maxLength: 30,
                onChanged: (v) => cubit.setField(EstField.no, v),
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: DateField(
                label: context.t('Date'),
                value: s.date,
                onChanged: (v) => cubit.setField(EstField.date, v),
                errorText: s.tried && !_ok(s.date) ? context.t('Pick a date.') : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        BoundField(
          fieldKey: const Key('est-by'),
          label: context.t('Prepared by / team name (optional)'),
          value: s.by,
          maxLength: 80,
          onChanged: (v) => cubit.setField(EstField.by, v),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        BoundField(
          fieldKey: const Key('est-phone'),
          label: context.t('Your phone (optional)'),
          value: s.phone,
          maxLength: 20,
          keyboardType: TextInputType.phone,
          onChanged: (v) => cubit.setField(EstField.phone, v),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        BoundField(
          fieldKey: const Key('est-client'),
          label: context.t('Client name (optional)'),
          value: s.clientName,
          maxLength: 80,
          onChanged: (v) => cubit.setField(EstField.clientName, v),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: Space.md),
        BoundField(
          fieldKey: const Key('est-client-phone'),
          label: context.t('Client phone (optional)'),
          value: s.clientPhone,
          maxLength: 20,
          keyboardType: TextInputType.phone,
          onChanged: (v) => cubit.setField(EstField.clientPhone, v),
        ),
      ],
    ),
  );

  bool _ok(String d) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d);
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.s});
  final EstimateEditorState s;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final l = s.live;
    Widget row(String label, double v, {bool grand = false, Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: grand ? tt.titleMedium : tt.bodyMedium?.copyWith(color: c.muted)),
          ),
          AnimatedCount(
            key: key,
            value: v,
            duration: Motion.base,
            format: (n) => estMoney(n),
            style: grand ? tt.titleLarge?.copyWith(color: c.accentInk, fontWeight: FontWeight.w800) : tt.titleSmall,
          ),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: context.t('Totals'), icon: Icons.functions_rounded),
          const SizedBox(height: Space.md),
          row(context.t('Materials total'), l.materials, key: const Key('total-materials')),
          if (s.isContract) row(l.hasFixedPrice ? context.t('Contract total (fixed price)') : context.t('Contract total'), l.contract, key: const Key('total-contract')),
          const Divider(height: Space.xl),
          row(context.t('Grand total'), l.grand, grand: true, key: const Key('total-grand')),
          const SizedBox(height: Space.sm),
          Text(
            s.isContract
                ? context.t('Grand total = materials (rows with qty and rate) + contract total. Rows without a price are listed but not added.')
                : context.t('Grand total = materials with both qty and rate. Rows without a price are listed but not added.'),
            style: tt.bodySmall?.copyWith(color: c.muted),
          ),
          if (l.unpriced > 0)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(
                unpricedText(l.unpriced),
                key: const Key('unpriced-note'),
                style: tt.bodySmall?.copyWith(color: c.muted),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(context.t('Estimates are only quotes. They are never counted in your income, expenses or profit.'), style: tt.bodySmall?.copyWith(color: c.muted)),
          ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.s, required this.onSave});
  final EstimateEditorState s;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Space.maxContent),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.t('Grand total'), style: tt.bodySmall?.copyWith(color: c.muted)),
                      Text(
                        estMoney(s.live.grand),
                        key: const Key('bar-grand'),
                        style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                AppButton(key: const Key('save-estimate'), label: context.t('Save estimate'), icon: Icons.check_rounded, onPressed: onSave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "You have an item not added yet — Add it?" with Discard / Add (or Update).
/// Resolves true = add / update, false = discard, null = dismissed.
class _PendingDialog extends StatelessWidget {
  const _PendingDialog({required this.update});
  final bool update;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Dialog(
      insetPadding: const EdgeInsets.all(Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(context.t('Item not added yet'), style: tt.titleLarge)),
              const SizedBox(height: Space.sm),
              Text(
                update ? context.t('You changed an item but did not tap Update — Update it?') : context.t('You have an item not added yet — Add it?'),
                style: tt.bodyMedium?.copyWith(color: context.sp.muted),
              ),
              const SizedBox(height: Space.xl),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      key: const Key('pending-discard'),
                      label: context.t('Discard'),
                      kind: AppButtonKind.outlined,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: AppButton(key: const Key('pending-add'), label: context.t(update ? 'Update' : 'Add'), onPressed: () => Navigator.of(context).pop(true)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
