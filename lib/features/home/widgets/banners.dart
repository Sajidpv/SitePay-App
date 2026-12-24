import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/sitepay_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/brand_mark.dart';
import '../viewmodel/home_cubit.dart';
import '../viewmodel/install_cubit.dart';

/// Backup reminder (web `BackupBanner`): never backed up / unsaved changes /
/// after 9 pm stronger wording. "Back up now" shares / downloads, "Later"
/// snoozes 6 h.
class BackupBanner extends StatelessWidget {
  const BackupBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.select<HomeCubit, ({bool never, bool night})?>((c) => c.state.reminder == null ? null : (never: c.state.reminder!.never, night: c.state.reminder!.night));
    final busy = context.select<HomeCubit, bool>((c) => c.state.busy);
    final cubit = context.read<HomeCubit>();
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      alignment: Alignment.topCenter,
      child: r == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Semantics(
                container: true,
                label: context.t('Backup reminder'),
                child: AppCard(
                  tint: c.warnBg,
                  outlined: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(!r.never && r.night ? Icons.nightlight_round : Icons.cloud_upload_outlined, color: c.warnText, size: 22),
                          const SizedBox(width: Space.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.never
                                      ? context.t('You have not backed up yet')
                                      : r.night
                                      ? context.t('Time for today’s backup')
                                      : context.t('Your latest changes are not backed up'),
                                  style: tt.titleSmall?.copyWith(color: c.warnText),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.t('Saves a file you can keep in Google Drive or WhatsApp, so your data is safe if the phone is lost.'),
                                  style: tt.bodySmall?.copyWith(color: c.warnText.withValues(alpha: .92)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.md),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppButton(label: context.t('Back up now'), icon: Icons.download_rounded, loading: busy, onPressed: cubit.backupNow),
                          AppButton(label: context.t('Later'), kind: AppButtonKind.ghost, onPressed: cubit.backupLater),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// "Install SitePay on your phone" (web only; see [InstallCubit]).
class InstallBanner extends StatelessWidget {
  const InstallBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<InstallCubit>().state;
    final cubit = context.read<InstallCubit>();
    final tt = Theme.of(context).textTheme;
    final c = context.sp;
    final prompt = st.mode == InstallMode.prompt;
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      alignment: Alignment.topCenter,
      child: st.mode == InstallMode.hidden
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Semantics(
                container: true,
                label: context.t('Install SitePay'),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BrandMark(size: 44),
                          const SizedBox(width: Space.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.t('Install SitePay on your phone'), style: tt.titleSmall),
                                Text(
                                  prompt
                                      ? context.t('Opens full screen like an app, and works without internet.')
                                      : context.t('Add it to your home screen to open it like an app, even without internet.'),
                                  style: tt.bodySmall?.copyWith(color: c.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.md),
                      Wrap(
                        spacing: Space.sm,
                        runSpacing: Space.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          prompt
                              ? AppButton(label: context.t('Install'), icon: Icons.download_rounded, onPressed: cubit.install)
                              : AppButton(
                                  label: context.t('How to install'),
                                  onPressed: () => showInstallHowTo(context, ios: st.ios, onNotNow: cubit.dismissToday),
                                ),
                          AppButton(label: context.t('Not now'), kind: AppButtonKind.ghost, onPressed: cubit.dismissToday),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Step-by-step sheet for browsers without an install prompt (iPhone Safari…).
Future<void> showInstallHowTo(BuildContext context, {required bool ios, required Future<void> Function() onNotNow}) {
  return showAppSheet<void>(
    context,
    title: context.t('How to install SitePay'),
    icon: Icons.install_mobile_rounded,
    actions: [
      AppButton(
        label: context.t('Not now'),
        kind: AppButtonKind.outlined,
        onPressed: () {
          onNotNow();
          Navigator.of(context).pop();
        },
      ),
      Builder(
        builder: (ctx) => AppButton(label: ctx.t('Done'), onPressed: () => Navigator.of(ctx).pop()),
      ),
    ],
    builder: (ctx) {
      final tt = Theme.of(ctx).textTheme;
      final c = ctx.sp;
      Widget step(int n, Widget icon, String title, [String? sub]) => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: c.accent,
              child: Text('$n', style: tt.labelMedium?.copyWith(color: c.onAccent)),
            ),
            const SizedBox(width: Space.md),
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.tile,
                borderRadius: Radii.rMd,
                border: Border.all(color: c.line),
              ),
              child: icon,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tt.titleSmall),
                  if (sub != null) Text(sub, style: tt.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
      final pill = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.accent, borderRadius: Radii.rPill),
        child: Text(ctx.t('Add'), style: tt.labelMedium?.copyWith(color: c.onAccent)),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ios) ...[
            step(
              1,
              Icon(Icons.ios_share_rounded, color: c.accentInk, size: 28),
              ctx.t('Tap the Share button'),
              ctx.t('The square with an arrow pointing up, at the bottom (or top) of Safari.'),
            ),
            step(2, Icon(Icons.add_box_outlined, color: c.accentInk, size: 28), ctx.t('Scroll down and tap “Add to Home Screen”')),
            step(3, pill, ctx.t('Tap “Add” at the top right')),
          ] else ...[
            step(
              1,
              Icon(Icons.more_vert_rounded, color: c.accentInk, size: 28),
              ctx.t('Open the browser menu'),
              ctx.t('The three dots or lines at the top or bottom of the browser.'),
            ),
            step(2, Icon(Icons.add_box_outlined, color: c.accentInk, size: 28), ctx.t('Tap “Install app” or “Add to Home Screen”')),
            step(3, pill, ctx.t('Confirm with “Add” or “Install”')),
          ],
          if (ios)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Text(ctx.t('On iPhone this only works in Safari. If you are in another browser, open this page in Safari first.'), style: tt.bodySmall),
            ),
          Text(ctx.t('After installing, open SitePay from the icon on your home screen.'), style: tt.bodySmall),
        ],
      );
    },
  );
}
