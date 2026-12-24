import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../l10n/locale_cubit.dart';
import '../motion/motion.dart';
import '../state/nav_badges_cubit.dart';
import '../theme/sitepay_colors.dart';
import '../theme/tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/brand_mark.dart';
import '../widgets/nav_badge.dart';
import '../widgets/press_scale.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/toast.dart';
import 'routes.dart';
import 'tab_history.dart';

/// The frame around the six tabs: header (logo, EN|മലയാളം, ⚙ More), the tab
/// content (all six kept alive, fade-through between them) and the flat bottom
/// nav with badges (sidebar on wide screens). Owns the Android back behaviour.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell, required this.children});
  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  /// Branch index of the Staff tab: like the web app it always opens on the list when you come back to it
  /// (an open employee page is left behind), the other tabs keep their place.
  static const int _staffBranch = 3;

  void _go(int i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex || i == _staffBranch);

  void _onBack(BuildContext context) {
    final hist = context.read<TabHistoryCubit>();
    final target = hist.back();
    if (target != null) {
      navigationShell.goBranch(target.index);
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    if (hist.exitTap()) {
      SystemNavigator.pop();
    } else {
      AppToast.show(context, t('Press back again to exit'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final cur = navigationShell.currentIndex;
    final content = Column(children: [
      AppHeader(showLogo: !wide),
      Expanded(child: _TabStack(current: cur, children: children)),
    ]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack(context);
      },
      child: Scaffold(
        backgroundColor: c.bg,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: c.pageGradient),
          child: SafeArea(
            bottom: false,
            child: wide
                ? Row(children: [AppSideNav(current: cur, onSelect: _go), Expanded(child: content)])
                : content,
          ),
        ),
        bottomNavigationBar: wide ? null : AppBottomNav(current: cur, onSelect: _go),
      ),
    );
  }
}

/// Keeps every tab alive (state preserved) and fades/rises the one you open.
class _TabStack extends StatelessWidget {
  const _TabStack({required this.current, required this.children});
  final int current;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        for (var i = 0; i < children.length; i++)
          Offstage(
            offstage: i != current,
            child: TickerMode(
              enabled: i == current,
              child: ExcludeSemantics(excluding: i != current, child: _TabEnter(active: i == current, child: children[i])),
            ),
          ),
      ]);
}

/// Plays a short fade-through when [active] turns true (animation lifecycle
/// only; no setState).
class _TabEnter extends StatefulWidget {
  const _TabEnter({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_TabEnter> createState() => _TabEnterState();
}

class _TabEnterState extends State<_TabEnter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  @override
  void didUpdateWidget(covariant _TabEnter old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !Motion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final v = Motion.ease.transform(_c.value);
          return Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 10 * (1 - v)), child: child));
        },
        child: widget.child,
      );
}

/// "SitePay" wordmark, language switch and the ⚙ More button.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.showLogo = true});
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    final lang = context.watch<LocaleCubit>();
    return DecoratedBox(
      decoration: BoxDecoration(color: c.bg.withValues(alpha: .94), border: Border(bottom: BorderSide(color: c.line))),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.sm, Space.sm),
            child: Row(children: [
              if (showLogo) ...[
                const BrandMark(size: 32),
                const SizedBox(width: Space.sm),
                Text('SitePay', style: tt.titleLarge?.copyWith(color: c.accent, letterSpacing: -.4)),
              ] else
                Text(context.t('Jobs, Staff & Wages'), style: tt.bodySmall),
              const Spacer(),
              SegmentedPills<AppLang>(
                semanticLabel: context.t('Language'),
                value: lang.state,
                options: const [(AppLang.en, 'EN'), (AppLang.ml, 'മലയാളം')],
                onChanged: lang.setLang,
              ),
              const SizedBox(width: Space.xs),
              AppIconButton(icon: Icons.settings_rounded, tooltip: context.t('More'), filled: true, onPressed: () => context.push(Routes.more)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavSpec {
  const _NavSpec(this.tab, this.label, this.icon, this.iconOn);
  final AppTab tab;
  final String label;
  final IconData icon;
  final IconData iconOn;
}

List<_NavSpec> _specs() => [
      _NavSpec(AppTab.home, t('Home'), Icons.home_outlined, Icons.home_rounded),
      _NavSpec(AppTab.attendance, t('Attendance'), Icons.fact_check_outlined, Icons.fact_check_rounded),
      _NavSpec(AppTab.sites, t('Sites'), Icons.apartment_outlined, Icons.apartment_rounded),
      _NavSpec(AppTab.staff, t('Staff'), Icons.groups_outlined, Icons.groups_rounded),
      _NavSpec(AppTab.pay, L10n.lang == AppLang.ml ? t('Pay (nav)') : t('Pay'), Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded),
      _NavSpec(AppTab.reports, t('Reports'), Icons.bar_chart_outlined, Icons.bar_chart_rounded),
    ];

int _badgeFor(AppTab t, NavBadgesState s) => t == AppTab.attendance ? s.unmarked : t == AppTab.pay ? s.payN : 0;
String _semLabel(AppTab tab, String label, int n) => n <= 0
    ? label
    : '$label, ${t(tab == AppTab.pay ? '{n} to pay' : '{n} not marked', {'n': n})}';

/// Flat bottom navigation (web look): icon + label, accent pill on the active
/// tab, counters on Attendance (not marked today) and Pay (to pay).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current, required this.onSelect});
  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    context.select<LocaleCubit, AppLang>((l) => l.state);
    final badges = context.watch<NavBadgesCubit>().state;
    final specs = _specs();
    return DecoratedBox(
      decoration: BoxDecoration(color: c.navBg, border: Border(top: BorderSide(color: c.line)), boxShadow: [BoxShadow(color: c.shadow.withValues(alpha: c.isDark ? .6 : .14), blurRadius: 22, offset: const Offset(0, -6), spreadRadius: -8)]),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(children: [
            for (var i = 0; i < specs.length; i++)
              Expanded(child: _NavItem(spec: specs[i], active: i == current, badge: _badgeFor(specs[i].tab, badges), onTap: () => onSelect(i))),
          ]),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.spec, required this.active, required this.badge, required this.onTap});
  final _NavSpec spec;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: active,
      label: _semLabel(spec.tab, spec.label, badge),
      excludeSemantics: true,
      onTap: onTap,
      child: PressScale(
        scale: .94,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.dur(context),
            curve: Motion.ease,
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            decoration: BoxDecoration(color: active ? c.accentSoft : Colors.transparent, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                AnimatedSwitcher(
                  duration: Motion.dur(context, Motion.fast),
                  child: Icon(active ? spec.iconOn : spec.icon, key: ValueKey(active), size: 24, color: active ? c.accent : c.muted),
                ),
                Positioned(right: -10, top: -6, child: NavBadge(count: badge)),
              ]),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(spec.label, maxLines: 1, style: tt.labelSmall?.copyWith(color: active ? c.accent : c.muted, fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Wide-screen navigation (≥ 900 px).
class AppSideNav extends StatelessWidget {
  const AppSideNav({super.key, required this.current, required this.onSelect});
  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.sp;
    final tt = Theme.of(context).textTheme;
    context.select<LocaleCubit, AppLang>((l) => l.state);
    final badges = context.watch<NavBadgesCubit>().state;
    final specs = _specs();
    return Container(
      width: 232,
      decoration: BoxDecoration(color: c.navBg, border: Border(right: BorderSide(color: c.line))),
      padding: const EdgeInsets.all(Space.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.sm, Space.lg),
          child: Row(children: [const BrandMark(size: 36), const SizedBox(width: Space.md), Text('SitePay', style: tt.titleLarge?.copyWith(color: c.accent, letterSpacing: -.4))]),
        ),
        for (var i = 0; i < specs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Semantics(
              button: true,
              selected: i == current,
              label: _semLabel(specs[i].tab, specs[i].label, _badgeFor(specs[i].tab, badges)),
              excludeSemantics: true,
              onTap: () => onSelect(i),
              child: Material(
                color: i == current ? c.accentSoft : Colors.transparent,
                borderRadius: Radii.rMd,
                child: InkWell(
                  borderRadius: Radii.rMd,
                  onTap: () => onSelect(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.md),
                      child: Row(children: [
                        Icon(i == current ? specs[i].iconOn : specs[i].icon, color: i == current ? c.accent : c.muted),
                        const SizedBox(width: Space.md),
                        Expanded(child: Text(specs[i].label, style: tt.labelLarge?.copyWith(color: i == current ? c.accent : c.text))),
                        NavBadge(count: _badgeFor(specs[i].tab, badges)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
