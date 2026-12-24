# SitePay – design system, shell and routing

Everything a feature screen needs lives in `lib/core/theme`, `lib/core/widgets`, `lib/core/motion` and `lib/core/routing`.
Import Material from `package:material_ui/material_ui.dart`. Screens **never** use `setState` / `StatefulBuilder`
(an architecture test greps for them); state lives in a Cubit (`view → Cubit → repository/domain`).

## 1. Tokens

| Token | Where | Values |
|---|---|---|
| Colors | `context.sp` → `SitePayColors` (ThemeExtension) | `bg text muted line card tile accent accentSoft accentInk ok danger amber`, status colors, `moneyIn moneyOut`, `track`, `heroA/B/C`, `inputBg`, `scrim`, `toastBg/toastText`, `isDark`; getters `heroGradient pageGradient cardShadow onHero onHeroMuted` |
| Spacing | `Space` | `xxs 2 · xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32 · page 16 · maxContent 720` |
| Radii | `Radii` | `sm 10 · md 14 · lg 22 · pill` (+ `Radii.rMd` …) |
| Touch | `kMinTouch` | 48 (every tappable control ≥ 48 dp) |
| Type | `Theme.of(context).textTheme` | Manrope 400–800, Noto Sans Malayalam fallback (both bundled, no network) |
| Motion | `Motion` | ease `Cubic(.22,1,.36,1)`; `fast 140 · base 260 · slow 520 · chart 900` ms |

Light and dark palettes are ported from the web `theme.css`; every text/background pair is contrast-tested (≥ 4.5:1) in `test/shell/theme_test.dart`.
Never hard-code colors: `final c = context.sp; … color: c.muted`.

## 2. Widgets (`lib/core/widgets/*`)

```dart
AppButton(label: context.t('Save'), icon: Icons.check_rounded, kind: AppButtonKind.primary, loading: busy, expand: true, onPressed: save);
// kinds: primary secondary outlined ghost dangerSoft danger moneyIn moneyOut.  AppIconButton(icon:, tooltip:, onPressed:)
AppCard(onTap: open, child: …);                      // surface, radius lg, hairline + soft shadow
SectionHeader(title: context.t('Insights'), icon: Icons.lightbulb_outline, trailing: …);
EmptyState(icon: Icons.inbox, message: context.t('No sites yet'), actionLabel: context.t('Add site'), onAction: add);
StatusBadge('Active', tone: PillTone.ok, dot: true);  PlPill(text: 'Profit ₹1,000', profit: true);
MoneyText(12500, sign: true, tone: MoneyTone.danger);  // ₹12,500 · uses jsRound/inr, never toStringAsFixed
AppTextField(label:, controller:, required: true, errorText:, maxLength:) // label above, inline red error + icon
MoneyField(label:, controller:);  MoneyField.error(text, required: true, allowZero: false) // strict web parseNum rules
AppDropdown<String>(label:, value:, items: [('id','Label')], onChanged:)
SegmentedPills<String>(value:, options: [('month','This month'),('all','All time')], onChanged:, expand: true)
ChipFilterBar(query:, onQuery:, chips: [FilterChipSpec(id:, label:, active:, onTap:, onClear:)], onClearAll:) // + DebouncedSearchField
AppToast.show / .success / .error (context, 'text')   // SnackBar based, reduced-motion aware
ConfirmDialog.show(context, title:, body:, confirmLabel:, danger: true) → Future<bool>;  showInfoDialog(context, title:, message:)
showAppSheet<T>(context, title:, builder: (_) => …, actions: [AppButton…]) // keyboard aware, sticky OPAQUE action bar
AvatarInitial('Raju', overflowCount: 3);  StatTile(label:, value: 3875, tone:);  NavBadge(count: n) // hidden at 0, "99+"
AnimatedCount(value: 59000, format: AnimatedCount.money);  // rolls up from 0, instant under reduced motion
HeroCard(child: …)                                   // animated gradient + glow + grain; static in dark/reduced motion
DonutChart(slices: [ChartSlice('Labour', 3875, color)], total:);  BarChart(data: [BarDatum(...)], semanticLabel:);  HBarList(rows: [HBarRow(...)])
StaggeredColumn(children: […]);  Stagger(index: i, child: …)   // entrance cascade
ShareBar(actions: ShareActions(pdf: …, whatsapp: …, copy: …, print: …), busy: building) // only provided actions are shown
PageScaffold.list(title:, icon:, onBack:, actions:, children: […]) // sticky title bar + padded centered (720) list
NotFoundPage / ForbiddenPage(reason: locked|corrupt|denied) / RecordNotFoundPage(kind:) / StatusPage / PlaceholderPage.of(state, title)
```
`ShareBar` is the single share row for Reports/Pay history/receipts: PDF + WhatsApp + Copy (+ Print).

## 3. Motion rules
* Durations/curve come from `Motion`; never inline `Duration(milliseconds: …)` for UI transitions.
* Entrances: `Stagger*` (≤ 8 items animate, the rest appear at once). Numbers: `AnimatedCount`. Charts grow once.
* Press feedback: `PressScale` (already inside `AppButton`, `AppCard(onTap)`).
* **Reduced motion** (`MediaQuery.disableAnimations`): use `Motion.dur(context, d)` / `Motion.reduced(context)`; all shared widgets already do.
* Endless ambient animation (HeroCard glow) only when `Motion.ambient(context)`; tests set `Motion.ambientEnabled = false` so `pumpAndSettle` terminates.

## 4. Routing (`go_router`, path URLs)

`lib/app_router.dart` owns the router; each feature contributes `<feature>Routes` in `lib/features/<f>/<f>_routes.dart`.

| URL | Screen |
|---|---|
| `/` `/attendance` `/sites` `/staff` `/pay` `/reports` | 6 tabs (`StatefulShellRoute`, tabs stay alive, bottom nav < 900 px, side nav ≥ 900) |
| `/more` `/setup` | full screen (root navigator) |
| `/estimates` `/estimates/new?siteId=` `/estimates/:id` | estimates |
| `/sites/:id` `/sites/:id/report` `/sites/:id/estimates` | site pages (`redirectIfMissing(RecordKind.site)`) |
| `/staff/:id` `/pay/history` `/pay/supplier/:name` `/reports/:section` | detail pages |
| `/add/receipt` `/add/expense` `/add/pay-supplier` `/add/pay-employee` | bottom **sheets with URLs** (`SheetPage`) |
| `/forbidden?reason=locked|corrupt|denied&from=` | 403 |
| `/not-found/:kind?id=` | record-not-found variants (site/employee/estimate/supplier) |
| anything else | 404 (`errorBuilder`) |

Rules:
* Build links only with `Routes.*` (`Routes.siteDetail(id)`, `Routes.addReceipt(siteId: …)`, `Routes.forbidden(reason: 'locked')`).
* Missing record → `redirectIfMissing(kind, param:)` on the route. Not allowed → `context.go(Routes.forbidden(reason: …))`.
* Global redirect: unreadable data → `/forbidden?reason=corrupt`; first run → `/setup`. `/more`, `/setup`, `/forbidden` are exempt.
* Back: sub-pages pop first; then the tab history (opening a tab pushes the previous one, Home clears it); on Android at Home the first Back shows "Press back again to exit", the second exits.
* Nav badges: `NavBadgesCubit` (unmarked attendance, pending pays) is refreshed on every repository change and each minute.
* Crashes in build → `AppErrorScreen` (copy data / backup / try again / 2-step reset); async errors are only logged.

## 5. Adding a screen
1. `lib/features/foo/{viewmodel,view,widgets}`; `FooCubit(repo)` exposes an immutable `Equatable` state; the page is `BlocProvider(create: …, child: FooView())`.
2. `PageScaffold.list(title: context.t('Foo'), icon: …, children: …)`; use only the widgets above and `context.sp` colors.
3. Replace the placeholder in `foo_routes.dart` (keep the same paths); add `redirectIfMissing` for `:id` routes.
4. Every `context.t('literal')` needs a Malayalam entry in `lib/core/l10n/ml_foo.dart` (`test/i18n_test.dart` enforces it). Inside callbacks use `context.t` or global `t()` – both are safe.
5. Tests: widget test with `pumpApp(tester, location: '/foo')` from `test/support/app_harness.dart`, a bloc_test for the cubit, and compare numbers against `test/golden/*.json`.
6. Verify at 360 px, dark mode and Malayalam (no overflow, ≥ 48 dp targets).
