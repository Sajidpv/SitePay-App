import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/dates.dart';
import '../../data/backup_codec.dart';
import '../../data/repositories/sitepay_repository.dart';
import '../../platform/file_service.dart';
import '../l10n/l10n.dart';
import '../state/crash_cubit.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';
import 'brand_mark.dart';

/// Shown instead of the app when a screen crashed while building (web
/// `ErrorBoundary`): copy my data, download backup, try again, two-step reset.
class AppErrorScreen extends StatelessWidget {
  const AppErrorScreen({super.key, required this.onReset});

  /// Called after the second tap on "Reset app": erase everything + restart.
  final Future<void> Function() onReset;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<CrashCubit>();
    final repo = context.read<SitePayRepository>();
    final st = context.watch<CrashCubit>().state;
    final raw = repo.rawStored;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: c.pageGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Align(child: BrandMark(size: 52)),
                  const SizedBox(height: Space.lg),
                  Semantics(header: true, child: Text(context.t('Something went wrong'), style: tt.headlineSmall, textAlign: TextAlign.center)),
                  const SizedBox(height: Space.sm),
                  Text(
                    context.t('SitePay could not show this screen. Your data is still saved on this device. Save a copy first, then you can reset the app.'),
                    style: tt.bodyMedium?.copyWith(color: c.muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Space.xl),
                  AppButton(label: context.t('Copy my data'), icon: Icons.copy_rounded, onPressed: cubit.showRaw),
                  if (st.showRaw) ...[
                    const SizedBox(height: Space.sm),
                    Container(
                      height: 140,
                      padding: const EdgeInsets.all(Space.md),
                      decoration: BoxDecoration(color: c.inputBg, borderRadius: Radii.rMd, border: Border.all(color: c.inputLine)),
                      child: SingleChildScrollView(child: SelectableText(raw.isEmpty ? '{}' : raw, style: tt.bodySmall?.copyWith(fontFamily: 'monospace'))),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(context.t('Select all the text above and copy it.'), style: tt.bodySmall),
                  ],
                  const SizedBox(height: Space.sm),
                  AppButton(
                    label: context.t('Download backup'),
                    icon: Icons.download_rounded,
                    kind: AppButtonKind.outlined,
                    onPressed: () async {
                      final r = await context.read<FileService>().saveText(backupFileName(todayStr()), raw.isEmpty ? '{}' : raw);
                      cubit.setMessage(r == SaveOutcome.saved || r == SaveOutcome.shared ? 'Backup saved' : '');
                    },
                  ),
                  if (st.message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Text(context.t(st.message), style: tt.bodySmall, textAlign: TextAlign.center)),
                  const SizedBox(height: Space.sm),
                  AppButton(label: context.t('Try again'), kind: AppButtonKind.ghost, onPressed: cubit.dismiss),
                  const SizedBox(height: Space.sm),
                  AppButton(
                    label: st.confirmReset ? context.t('Tap again to erase everything and restart') : context.t('Reset app'),
                    kind: st.confirmReset ? AppButtonKind.danger : AppButtonKind.dangerSoft,
                    onPressed: () {
                      if (cubit.armOrConfirmReset()) onReset();
                    },
                  ),
                  if (st.confirmReset) Padding(padding: const EdgeInsets.only(top: Space.sm), child: Text(context.t('This deletes all data in this browser. It cannot be undone.'), style: tt.bodySmall, textAlign: TextAlign.center)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
