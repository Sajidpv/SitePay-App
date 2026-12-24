import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../motion/motion.dart';
import '../state/app_update_cubit.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import 'app_button.dart';

/// Small top banner "New version available — Reload" (web service worker update).
/// Lives above the router (see `SitePayApp`), so it works on every screen.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final show = context.watch<AppUpdateCubit>().state;
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: Motion.dur(context, Motion.base),
          switchInCurve: Motion.ease,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, -.4), end: Offset.zero).animate(a), child: child),
          ),
          child: !show
              ? const SizedBox.shrink(key: ValueKey('no-update'))
              : Padding(
                  key: const ValueKey('update'),
                  padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Semantics(
                        liveRegion: true,
                        container: true,
                        child: Material(
                          color: c.toastBg,
                          elevation: 6,
                          borderRadius: BorderRadius.circular(Radii.md),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.xs, Space.xs),
                            child: Row(
                              children: [
                                Icon(Icons.system_update_alt_rounded, color: c.toastText, size: 20),
                                const SizedBox(width: Space.sm),
                                Expanded(
                                  child: Text(context.t('New version available'), style: tt.bodyMedium?.copyWith(color: c.toastText, fontWeight: FontWeight.w700)),
                                ),
                                AppButton(
                                  label: context.t('Reload'),
                                  kind: AppButtonKind.primary,
                                  onPressed: () => context.read<AppUpdateCubit>().reload(),
                                ),
                                IconButton(
                                  tooltip: context.t('Later'),
                                  constraints: const BoxConstraints(minWidth: kMinTouch, minHeight: kMinTouch),
                                  icon: Icon(Icons.close_rounded, color: c.toastText.withValues(alpha: .8)),
                                  onPressed: () => context.read<AppUpdateCubit>().dismiss(),
                                ),
                              ],
                            ),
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
