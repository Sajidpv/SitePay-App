import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/locale_cubit.dart';
import '../../../core/routing/routes.dart';
import '../../../core/state/theme_cubit.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/segmented_pills.dart';
import '../../../core/widgets/staggered_list.dart';
import '../../../core/widgets/toast.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../platform/backup_service.dart';
import '../../../platform/file_service.dart';
import '../viewmodel/more_cubit.dart';
import 'business_details_sheet.dart';

/// `/more` – settings & backup (web "More" sheet as a full page).
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => MoreCubit(c.read<SitePayRepository>(), c.read<BackupService>()), child: const MoreView());
}

class MoreView extends StatelessWidget {
  const MoreView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: c.pageGradient),
        child: SafeArea(
          bottom: false,
          child: BlocListener<MoreCubit, MoreState>(
            listenWhen: (a, b) => a.notice != b.notice || a.plan != b.plan || a.restoreError != b.restoreError || a.copyFallback != b.copyFallback,
            listener: _onState,
            child: const _MoreBody(),
          ),
        ),
      ),
    );
  }

  Future<void> _onState(BuildContext context, MoreState s) async {
    final cubit = context.read<MoreCubit>();
    if (s.notice != null) {
      s.notice!.error ? AppToast.error(context, t(s.notice!.text)) : AppToast.success(context, t(s.notice!.text));
    }
    if (s.restoreError != null) {
      final msg = t(s.restoreError!);
      cubit.clearRestoreError();
      await showInfoDialog(context, title: t('Cannot restore'), message: msg, error: true);
    }
    if (s.plan != null && s.plan!.isOk && context.mounted) {
      final st = s.plan!.state!;
      final ok = await ConfirmDialog.show(
        context,
        title: t('Restore backup?'),
        body: t('Replace all current data with this backup?'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('{sites} sites · {emps} employees · {att} attendance records · {pays} payments · {exps} expenses', {
                'sites': st.sites.length,
                'emps': st.employees.length,
                'att': st.attendance.length,
                'pays': st.payouts.length,
                'exps': st.expenses.length,
              }),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (s.plan!.dropped > 0) Text(t('{n} damaged records were skipped.', {'n': s.plan!.dropped}), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        confirmLabel: t('Replace'),
        danger: true,
        icon: Icons.settings_backup_restore_rounded,
      );
      if (ok) {
        cubit.confirmRestore();
        if (context.mounted) context.go(Routes.home);
      } else {
        cubit.cancelRestore();
      }
    }
    if (s.copyFallback != null && context.mounted) {
      final text = s.copyFallback!;
      cubit.closeCopyDialog();
      await showDialog<void>(
        context: context,
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _CopyDialog(text: text),
        ),
      );
    }
  }
}

class _CopyDialog extends StatelessWidget {
  const _CopyDialog({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Dialog(
      insetPadding: const EdgeInsets.all(Space.xl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('Copy your backup'), style: tt.titleLarge),
              const SizedBox(height: Space.sm),
              Text(context.t('Save this text in a safe place (notes, email to yourself).'), style: tt.bodySmall),
              const SizedBox(height: Space.md),
              Container(
                height: 180,
                padding: const EdgeInsets.all(Space.md),
                decoration: BoxDecoration(
                  color: c.inputBg,
                  borderRadius: Radii.rMd,
                  border: Border.all(color: c.inputLine),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(text, style: tt.bodySmall?.copyWith(fontFamily: 'monospace')),
                ),
              ),
              const SizedBox(height: Space.lg),
              Row(
                children: [
                  Expanded(
                    child: AppButton(label: context.t('Close'), kind: AppButtonKind.outlined, onPressed: () => Navigator.of(context).pop()),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: AppButton(
                      label: context.t('Copy'),
                      icon: Icons.copy_rounded,
                      onPressed: () async {
                        await context.read<MoreCubit>().copyFromDialog();
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    ),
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

class _MoreBody extends StatelessWidget {
  const _MoreBody();

  @override
  Widget build(BuildContext context) {
    final st = context.watch<MoreCubit>().state;
    final cubit = context.read<MoreCubit>();
    final lang = context.watch<LocaleCubit>();
    final theme = context.watch<ThemeCubit>();
    final files = context.read<FileService>();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    var i = 0;
    Widget s(Widget w) => Stagger(index: i++, child: w);
    return PageScaffold.list(
      title: context.t('More'),
      icon: Icons.settings_rounded,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.home),
      children: [
        s(
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(title: context.t('Language'), icon: Icons.translate_rounded),
                const SizedBox(height: Space.md),
                SegmentedPills<AppLang>(
                  semanticLabel: context.t('Language'),
                  expand: true,
                  value: lang.state,
                  options: const [(AppLang.en, 'English'), (AppLang.ml, 'മലയാളം')],
                  onChanged: lang.setLang,
                ),
                const SizedBox(height: Space.xl),
                SectionHeader(title: context.t('Theme'), icon: Icons.contrast_rounded),
                const SizedBox(height: Space.md),
                SegmentedPills<ThemeMode>(
                  semanticLabel: context.t('Theme'),
                  expand: true,
                  value: theme.state,
                  options: [(ThemeMode.system, context.t('System')), (ThemeMode.light, context.t('Light')), (ThemeMode.dark, context.t('Dark'))],
                  onChanged: theme.setMode,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        s(
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: context.t('Business details'), icon: Icons.business_rounded),
                const SizedBox(height: Space.sm),
                Text(context.t('Shown at the top of quotations, receipts and reports (optional).'), style: tt.bodySmall),
                const SizedBox(height: Space.md),
                AppButton(
                  key: const ValueKey('business-details'),
                  label: context.t('Edit business details'),
                  icon: Icons.edit_note_rounded,
                  kind: AppButtonKind.secondary,
                  onPressed: () => showBusinessDetailsSheet(context),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        s(
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: context.t('Backup'), icon: Icons.cloud_upload_outlined),
                const SizedBox(height: Space.md),
                AppButton(label: context.t('Download backup file'), icon: Icons.download_rounded, loading: st.busy, onPressed: cubit.download),
                if (files.canShareFiles) ...[
                  const SizedBox(height: Space.sm),
                  AppButton(
                    label: context.t('Share backup (save to Google Drive, WhatsApp…)'),
                    icon: Icons.ios_share_rounded,
                    kind: AppButtonKind.secondary,
                    onPressed: st.busy ? null : cubit.share,
                  ),
                ],
                const SizedBox(height: Space.sm),
                AppButton(label: context.t('Copy backup as text'), icon: Icons.copy_rounded, kind: AppButtonKind.outlined, onPressed: cubit.copyText),
                const SizedBox(height: Space.md),
                Text(
                  st.lastBackup.isEmpty ? context.t('Last backup: never') : context.t('Last backup: {date}', {'date': fmtDate(st.lastBackup)}),
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(context.t('Your data lives only in this browser. Download a backup regularly.'), style: tt.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        s(
          AppCard(
            child: _RestoreSection(onFile: cubit.pickFile, onText: cubit.restoreText),
          ),
        ),
        const SizedBox(height: Space.lg),
        s(
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: context.t('Help'), icon: Icons.help_outline_rounded),
                const SizedBox(height: Space.md),
                AppButton(label: context.t('Setup guide'), icon: Icons.school_outlined, kind: AppButtonKind.secondary, onPressed: () => context.push(Routes.setup)),
                const SizedBox(height: Space.md),
                Row(
                  children: [
                    Text('SitePay', style: tt.titleSmall?.copyWith(color: c.accent)),
                    const SizedBox(width: Space.sm),
                    Text(st.version.isEmpty ? '' : '${context.t('Version')} ${st.version}', style: tt.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        s(
          AppCard(
            tint: c.badBg.withValues(alpha: .35),
            outlined: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: context.t('Danger zone'), icon: Icons.warning_amber_rounded),
                const SizedBox(height: Space.md),
                AppButton(label: context.t('Erase all data'), icon: Icons.delete_forever_rounded, kind: AppButtonKind.dangerSoft, onPressed: () => _erase(context, st)),
                const SizedBox(height: Space.sm),
                Text(context.t('Deletes everything in this browser. You will be asked twice.'), style: tt.bodySmall),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _erase(BuildContext context, MoreState st) async {
    final cubit = context.read<MoreCubit>();
    final n = st.counts;
    final first = await ConfirmDialog.show(
      context,
      title: t('Erase all data?'),
      body: n == null
          ? null
          : t(
                  'This will delete everything stored in this browser: {sites} sites, {emps} employees, {att} attendance records, {pays} payments, {exps} expenses and {sups} supplier payments.',
                  {'sites': n.sites, 'emps': n.emps, 'att': n.att, 'pays': n.pays, 'exps': n.exps, 'sups': n.sups},
                ) +
                (n.estimates > 0 ? ' ${t('Saved estimates ({n}) are deleted too.', {'n': n.estimates})}' : ''),
      content: Text(t('Take a Backup first if you may need this data again.'), style: Theme.of(context).textTheme.bodySmall),
      confirmLabel: t('Continue'),
      danger: true,
    );
    if (!first || !context.mounted) return;
    final second = await ConfirmDialog.show(
      context,
      title: t('Really erase everything?'),
      body:
          '${t('This cannot be undone.')} ${t('All sites, staff, attendance, payments, expenses and settings will be permanently deleted, and the app will restart with the setup guide.')}',
      content: Text(st.lastBackup.isEmpty ? t('Last backup: never.') : t('Last backup: {date}.', {'date': fmtDate(st.lastBackup)}), style: Theme.of(context).textTheme.bodySmall),
      confirmLabel: t('Yes, erase everything'),
      danger: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!second || !context.mounted) return;
    await cubit.eraseAll();
    if (context.mounted) context.go(Routes.setup);
  }
}

/// Restore from a file or pasted text. StatefulWidget only for the text
/// controller lifecycle.
class _RestoreSection extends StatefulWidget {
  const _RestoreSection({required this.onFile, required this.onText});
  final VoidCallback onFile;
  final ValueChanged<String> onText;
  @override
  State<_RestoreSection> createState() => _RestoreSectionState();
}

class _RestoreSectionState extends State<_RestoreSection> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: context.t('Restore'), icon: Icons.settings_backup_restore_rounded),
        const SizedBox(height: Space.sm),
        Text(context.t('To restore from Google Drive: tap Choose file, then pick Drive in the file list.'), style: tt.bodySmall),
        const SizedBox(height: Space.md),
        AppButton(label: context.t('From a backup file'), icon: Icons.folder_open_rounded, kind: AppButtonKind.secondary, onPressed: widget.onFile),
        const SizedBox(height: Space.lg),
        AppTextField(
          label: context.t('Or paste backup text'),
          controller: _c,
          maxLines: 4,
          minLines: 3,
          keyboardType: TextInputType.multiline,
          inputFormatters: [LengthLimitingTextInputFormatter(5 * 1024 * 1024 + 10)],
        ),
        const SizedBox(height: Space.sm),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _c,
          builder: (context, v, _) =>
              AppButton(label: context.t('Restore from pasted text'), kind: AppButtonKind.outlined, onPressed: v.text.trim().isEmpty ? null : () => widget.onText(_c.text)),
        ),
      ],
    );
  }
}
