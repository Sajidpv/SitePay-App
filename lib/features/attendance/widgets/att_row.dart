import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/animated_count.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/utils/number_format.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/employee.dart';
import '../../../data/models/site.dart';
import '../../../domain/calc.dart';
import '../viewmodel/attendance_bloc.dart';
import '../viewmodel/attendance_ops.dart';
import 'commit_field.dart';
import 'mini_widgets.dart';

/// One employee's attendance card (web `AttRow`): header (avatar, name, ₹/day,
/// site pill, Absent ✕, Present ✓) that toggles Present on tap, and for a
/// Present record a summary line + animated details panel (allowances, OT).
///
/// Pure view of [AttendanceState]: every tap is an event of the surrounding
/// [AttendanceBloc]. [topSite] is the value of the "Site for new ticks"
/// selector this card sits under (the add sheet has its own).
class AttRow extends StatelessWidget {
  const AttRow({super.key, required this.st, required this.emp, required this.date, required this.topSite});
  final AttendanceState st;
  final Employee emp;
  final String date;
  final String topSite;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final bloc = context.read<AttendanceBloc>();
    final rec = st.recFor(emp.id, date);
    final leave = rec == null && st.app.hasLeave(emp.id, date);
    final paid = rec?.isPaid ?? false;
    final locked = paid || !emp.active;
    final expanded = rec != null && st.expanded.contains(rec.id);
    final eff = st.effSite(emp.id, topSite);

    void tapPresent() => bloc.add(AttPresentTapped(emp.id, date, topSite));
    void tapAbsent() => bloc.add(AttAbsentTapped(emp.id, date, topSite));

    final bg = leave ? c.tile : c.card;
    final border = rec != null ? c.accent.withValues(alpha: .55) : c.line;
    return AnimatedContainer(
      duration: Motion.dur(context, Motion.base),
      curve: Motion.ease,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: Radii.rLg,
        border: Border.all(color: border, width: rec != null ? 1.5 : 1),
        boxShadow: leave ? null : c.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: Radii.rLg,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: ValueKey('att-header-${emp.id}'),
              onTap: locked ? null : tapPresent,
              excludeFromSemantics: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.md + 2, Space.md, Space.md, Space.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Opacity(opacity: leave ? .7 : 1, child: _Avatar(emp.name)),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: _NameBlock(st: st, emp: emp, rec: rec, leave: leave, paid: paid, eff: eff, onSite: (v) => bloc.add(AttCardSiteChanged(emp.id, date, topSite, v))),
                    ),
                    const SizedBox(width: Space.xs),
                    _Controls(emp: emp, present: rec != null, leave: leave, paid: paid, locked: locked, onPresent: tapPresent, onAbsent: tapAbsent),
                  ],
                ),
              ),
            ),
            if (rec != null) _Summary(st: st, emp: emp, rec: rec, expanded: expanded, onTap: () => bloc.add(AttExpandToggled(rec.id))),
            if (rec != null)
              _Reveal(
                open: expanded,
                child: _Details(key: ValueKey('att-details-${emp.id}'), st: st, emp: emp, rec: rec, locked: locked),
              ),
          ],
        ),
      ),
    );
  }
}

/// Height-animated show / hide of the details panel (plain switch under
/// reduced motion: a zero-length AnimatedSize re-dirties its own layout).
class _Reveal extends StatelessWidget {
  const _Reveal({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = open ? child : const SizedBox(width: double.infinity);
    if (Motion.reduced(context)) return body;
    return AnimatedSize(duration: Motion.base, curve: Motion.ease, alignment: Alignment.topCenter, child: body);
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(this.name);
  final String name;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final n = name.trim();
    final letter = n.isEmpty ? '?' : String.fromCharCodes(n.runes.take(1)).toUpperCase();
    return Semantics(
      excludeSemantics: true,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.tile,
          borderRadius: Radii.rMd,
          border: Border.all(color: c.line),
        ),
        child: Text(
          letter,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: c.accentInk, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _NameBlock extends StatelessWidget {
  const _NameBlock({required this.st, required this.emp, required this.rec, required this.leave, required this.paid, required this.eff, required this.onSite});
  final AttendanceState st;
  final Employee emp;
  final AttendanceRecord? rec;
  final bool leave;
  final bool paid;
  final String eff;
  final ValueChanged<String> onSite;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final curSite = rec != null ? (rec!.siteId ?? '') : eff;
    // a record may sit on a site that is no longer active: keep it selectable
    final List<Site> opts = [...st.openSites];
    final recSite = rec?.siteId;
    if (recSite != null && !opts.any((x) => x.id == recSite)) {
      final s = st.app.siteById(recSite);
      if (s != null) opts.add(s);
    }
    final shownSite = opts.any((s) => s.id == curSite) ? curSite : '';
    return Opacity(
      opacity: leave ? .8 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                emp.name,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (!emp.active) StatusBadge(context.t('Inactive')),
              if (leave) StatusBadge(context.t('Absent'), tone: PillTone.danger),
            ],
          ),
          const SizedBox(height: 2),
          Wrap(
            spacing: Space.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(context.t('{amt} / day', {'amt': inr(emp.dailyWage)}), style: tt.bodySmall?.copyWith(color: c.muted)),
              if (emp.active)
                MiniSelect<String>(
                  key: ValueKey('att-site-${emp.id}'),
                  value: shownSite,
                  enabled: !paid,
                  semanticLabel: context.t('Site'),
                  maxWidth: 150,
                  icon: Icons.place_outlined,
                  items: [('', context.t('No site')), for (final s in opts) (s.id, s.name)],
                  onChanged: onSite,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.emp, required this.present, required this.leave, required this.paid, required this.locked, required this.onPresent, required this.onAbsent});
  final Employee emp;
  final bool present;
  final bool leave;
  final bool paid;
  final bool locked;
  final VoidCallback onPresent;
  final VoidCallback onAbsent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (paid)
          Padding(
            padding: const EdgeInsets.only(right: Space.sm),
            child: StatusBadge(context.t('Paid'), tone: PillTone.ok),
          ),
        if (!paid && emp.active) AttRoundButton(key: ValueKey('att-absent-${emp.id}'), label: context.t('Absent'), hint: emp.name, on: leave, danger: true, onTap: onAbsent),
        const SizedBox(width: 2),
        AttRoundButton(key: ValueKey('att-check-${emp.id}'), label: context.t('Present'), hint: emp.name, on: present, onTap: locked ? null : onPresent, big: true),
      ],
    );
  }
}

/// 48 dp hit area, 44/46 px round visual. The icon pops when it turns on.
class AttRoundButton extends StatelessWidget {
  const AttRoundButton({super.key, required this.label, required this.hint, required this.on, required this.onTap, this.danger = false, this.big = false});
  final String label;
  final String hint;
  final bool on;
  final bool danger;
  final bool big;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final size = big ? 46.0 : 44.0;
    final fill = on ? (danger ? c.badBg : c.accent) : c.tile;
    final edge = on ? (danger ? c.danger : Colors.transparent) : c.inputLine;
    final fg = on ? (danger ? c.danger : c.onAccent) : (danger ? c.muted : c.muted.withValues(alpha: .4));
    final icon = danger ? Icons.close_rounded : Icons.check_rounded;
    return Semantics(
      button: true,
      toggled: on,
      enabled: onTap != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null && !on ? .45 : 1,
        child: SizedBox(
          width: kMinTouch,
          height: kMinTouch,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.dur(context, Motion.base),
              curve: Motion.ease,
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                border: Border.all(color: edge, width: 2),
                boxShadow: on && !danger ? [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 5))] : null,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  excludeFromSemantics: true,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: Motion.dur(context, Motion.base),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (w, a) => ScaleTransition(
                        scale: a,
                        child: FadeTransition(opacity: a, child: w),
                      ),
                      child: Icon(icon, key: ValueKey(on), size: big ? 26 : 22, color: fg),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "₹1,225 · OT ₹200 · Food · Vehicle  ⌄"
class _Summary extends StatelessWidget {
  const _Summary({required this.st, required this.emp, required this.rec, required this.expanded, required this.onTap});
  final AttendanceState st;
  final Employee emp;
  final AttendanceRecord rec;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final a = st.calc(rec);
    final bits = <String>[];
    final amt = rec.otMode == 'amount';
    if (amt ? rec.otAmount > 0 : rec.otHours > 0) {
      bits.add(amt ? '${context.t('OT')} ${inr(rec.otAmount)}' : '${context.t('OT')} ${numText(rec.otHours)}h');
    }
    for (final al in emp.allowances.where((x) => rec.allowanceIds.contains(x.id))) {
      bits.add(alLabel(al.label));
    }
    for (final x in rec.extraAllowances) {
      bits.add(alLabel(x.label));
    }
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        key: ValueKey('att-more-${emp.id}'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: kMinTouch),
          padding: const EdgeInsets.fromLTRB(Space.md + 2, 0, Space.md, 0),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: AnimatedCount(
                          value: a.total,
                          format: AnimatedCount.money,
                          duration: Motion.slow,
                          style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (bits.isNotEmpty)
                        TextSpan(
                          text: ' · ${bits.join(' · ')}',
                          style: tt.bodySmall?.copyWith(color: c.muted),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AnimatedRotation(
                turns: expanded ? .5 : 0,
                duration: Motion.dur(context, Motion.base),
                curve: Motion.ease,
                child: Icon(Icons.expand_more_rounded, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({super.key, required this.st, required this.emp, required this.rec, required this.locked});
  final AttendanceState st;
  final Employee emp;
  final AttendanceRecord rec;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final bloc = context.read<AttendanceBloc>();
    final a = st.calc(rec);
    final amtMode = rec.otMode == 'amount';
    final adding = st.addingExtra[rec.id];
    final onAllow = emp.allowances.where((al) => rec.allowanceIds.contains(al.id)).toList();
    final extras = rec.extraAllowances;
    double effAmt(Allowance al) => rec.allowanceAmounts[al.id] ?? al.amount;

    Widget line(String label, Widget field, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: Space.sm),
          field,
          ?trailing,
        ],
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(Space.md + 2, 0, Space.md, Space.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (emp.allowances.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final al in emp.allowances)
                    AttChip(
                      key: ValueKey('att-allow-${al.id}'),
                      label: '${alLabel(al.label)} ${inr(al.amount)}',
                      on: rec.allowanceIds.contains(al.id),
                      onTap: locked ? null : () => bloc.add(AttAllowanceToggled(rec.id, al.id)),
                    ),
                ],
              ),
            ),
          for (final al in onAllow)
            line(
              alLabel(al.label).isEmpty ? context.t('Allowance') : alLabel(al.label),
              CommitField(
                key: ValueKey('att-allow-amt-${al.id}'),
                value: effAmt(al),
                amount: true,
                enabled: !locked,
                semanticLabel: alLabel(al.label),
                onCommit: (t) => bloc.add(AttAllowanceAmountCommitted(rec.id, al.id, t)),
              ),
            ),
          for (var i = 0; i < extras.length; i++)
            line(
              alLabel(extras[i].label),
              CommitField(
                key: ValueKey('att-extra-amt-${rec.id}-$i-${extras[i].label}'),
                value: extras[i].amount,
                amount: true,
                enabled: !locked,
                semanticLabel: alLabel(extras[i].label),
                onCommit: (t) => bloc.add(AttExtraAmountCommitted(rec.id, i, t)),
              ),
              trailing: SizedBox(
                width: kMinTouch,
                height: kMinTouch,
                child: IconButton(
                  tooltip: context.t('Remove'),
                  onPressed: locked ? null : () => bloc.add(AttExtraRemoved(rec.id, i)),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ),
            ),
          if (!locked && adding == null && extras.length < 5)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AttChip(key: ValueKey('att-add-allow-${emp.id}'), label: context.t('+ Add allowance'), onTap: () => bloc.add(AttExtraFormOpened(rec.id))),
              ),
            ),
          if (!locked && adding != null) _AddExtraForm(recId: rec.id, label: adding),
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Row(
              children: [
                Flexible(
                  child: MiniSelect<String>(
                    key: ValueKey('att-ot-mode-${emp.id}'),
                    value: amtMode ? 'amount' : 'hours',
                    enabled: !locked,
                    semanticLabel: context.t('Overtime'),
                    maxWidth: 170,
                    items: [('amount', context.t('OT ₹ amount')), ('hours', context.t('OT hours'))],
                    onChanged: (m) => bloc.add(AttOtModeChanged(rec.id, m)),
                  ),
                ),
                const SizedBox(width: Space.sm),
                if (amtMode)
                  CommitField(
                    key: ValueKey('att-ot-amt-${emp.id}'),
                    value: rec.otAmount,
                    amount: true,
                    enabled: !locked,
                    semanticLabel: context.t('Overtime'),
                    onCommit: (t) => bloc.add(AttOtCommitted(rec.id, t)),
                  )
                else
                  CommitField(
                    key: ValueKey('att-ot-hrs-${emp.id}'),
                    value: rec.otHours,
                    amount: false,
                    enabled: !locked,
                    semanticLabel: context.t('OT hours'),
                    onCommit: (t) => bloc.add(AttOtCommitted(rec.id, t)),
                  ),
                if (!amtMode && a.ot > 0) ...[
                  const SizedBox(width: Space.sm),
                  Flexible(
                    child: Text(
                      '= ${inr(a.ot)}',
                      key: const ValueKey('att-ot-eq'),
                      style: tt.bodyMedium?.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Food ▾  [₹ amount]  Add  ✕" – the amount text is the only local state.
class _AddExtraForm extends StatefulWidget {
  const _AddExtraForm({required this.recId, required this.label});
  final String recId;
  final String label;

  @override
  State<_AddExtraForm> createState() => _AddExtraFormState();
}

class _AddExtraFormState extends State<_AddExtraForm> {
  final TextEditingController _amt = TextEditingController();

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AttendanceBloc>();
    void submit() => bloc.add(AttExtraSubmitted(widget.recId, _amt.text));
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Wrap(
        spacing: Space.sm,
        runSpacing: Space.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          MiniSelect<String>(
            key: const ValueKey('att-extra-label'),
            value: widget.label,
            semanticLabel: context.t('Allowance'),
            maxWidth: 130,
            items: [('Food', context.t('Food')), ('Vehicle', context.t('Vehicle')), ('Other', context.t('Other'))],
            onChanged: (v) => bloc.add(AttExtraLabelChanged(widget.recId, v)),
          ),
          SizedBox(
            width: 104,
            child: Semantics(
              textField: true,
              label: context.t('Amount'),
              child: TextField(
                key: const ValueKey('att-extra-amount'),
                controller: _amt,
                maxLength: 12,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [MoneyField.formatter],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submit(),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  isDense: true,
                  counterText: '',
                  prefixIcon: RupeePrefix(),
                  prefixIconConstraints: RupeePrefix.constraints,
                  contentPadding: EdgeInsets.symmetric(horizontal: Space.md, vertical: 12),
                ),
              ),
            ),
          ),
          AttChip(key: const ValueKey('att-extra-add'), label: context.t('Add'), on: true, onTap: submit),
          IconButton(
            tooltip: context.t('Cancel'),
            constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
            onPressed: () => bloc.add(AttExtraFormClosed(widget.recId)),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
