# SitePay (Flutter) – architecture

SitePay is a small building contractor's app: sites, staff, attendance, wages,
expenses, suppliers, payments, estimates and reports, in English and Malayalam.
This project is the Flutter rewrite (web, Android, iOS) of the React/localStorage
web app in `/home/claude/app` (never edit that folder – it is the SPEC).

Everything below is already built and tested. Feature agents add **screens**
(`view`), **view-models** (`viewmodel`) and **widgets**; they do not touch the
accounting, the storage format or the i18n scheme.

```bash
source /home/claude/sdk/env.sh        # PATH, PUB_CACHE, git safe.directory
cd /home/claude/sitepay_flutter
flutter pub get
flutter analyze                       # must stay at 0 issues
flutter test                          # all green (~15 s)
flutter run -d chrome                 # debug view proves the repository loads
flutter build web --release           # compile check of the web-only code paths
```

> **Material note.** Flutter 3.50 split Material out of the framework. Import
> `package:material_ui/material_ui.dart` (what `flutter create` generates), not
> `package:flutter/material.dart` (deprecated). `GlobalMaterialLocalizations`
> (incl. Malayalam) comes from `material_ui` as well – do **not** add
> `flutter_localizations` (it clashes with the same names).

## 1. Layers (dependencies point downwards only)

```
lib/features/<feature>/{view,viewmodel,widgets}   UI: screens, Bloc/Cubit, widgets
lib/platform/                                      FileService, ClipboardService, ShareService, BackupService
lib/data/{models,repositories,sanitizer,backup_codec,local_data_source}   storage + the one repository
lib/domain/                                        PURE DART accounting / filters / reports (no Flutter)
lib/core/{utils,l10n,constants,storage,state,widgets}
```

| layer | may import | must not import |
|---|---|---|
| `domain` | `core/utils`, `core/l10n/l10n.dart` (`t`), `data/models` | Flutter, repository, platform |
| `data` | `core`, `domain` (inputs/validation) | Flutter, features |
| `platform` | `core`, `data` | features |
| `features/*/viewmodel` | `data/repositories`, `domain`, `platform`, `core` | widgets/Flutter UI |
| `features/*/view`, `widgets` | its own viewmodel, `core`, `domain` (pure formatting only) | the repository directly for writes |

Enforced by `test/architecture_test.dart`: **no `setState(` anywhere in `lib/`**,
no `StatefulBuilder`, `lib/domain` + `lib/data` are Flutter-free, each feature
has its routes file / l10n file / sub-folders, required dependencies present.

State management is **Bloc/Cubit only** (`flutter_bloc`). The only
`StatefulWidget` is `SitePayApp` (app lifecycle observer that flushes pending
writes when the app is paused – no UI state).

## 2. Folder contract (parallel agents never collide)

Each feature owns exactly:

```
lib/features/<f>/<f>_routes.dart        final List<RouteBase> <f>Routes   (already exists, placeholder builder)
lib/features/<f>/view/…                 screens (pages)
lib/features/<f>/viewmodel/…            Bloc/Cubit + state classes
lib/features/<f>/widgets/…              feature-private widgets
lib/core/l10n/ml_<f>.dart               const Map<String,String> ml<F> – Malayalam strings of this feature
```

Features: `home attendance sites estimates staff pay reports more setup`.
`lib/app_router.dart` spreads every `<f>Routes`; unknown URLs go to the 404
`NotFoundPage`. Add `redirect:` guards / a forbidden page there (not done yet).
Current paths: `/` `/attendance` `/sites` `/estimates` `/staff` `/pay` `/reports`
`/more` `/setup` – keep them stable (deep links, web URL navigation); nested
routes are the feature's business.

Shared code (anything used by 2+ features) goes to `lib/core/widgets` or
`lib/core/utils` – only add, never rewrite what exists. Domain/data changes need
a golden re-run (see §7).

## 3. Dependency injection (decision: constructor injection + `flutter_bloc` providers; no get_it)

`main()` builds `AppDependencies` once (store, repository, FileService,
ClipboardService, ShareService, BackupService, device language) and hands it to
`SitePayApp`, which exposes:

* `RepositoryProvider`: `SitePayRepository`, `FileService`, `ClipboardService`,
  `ShareService`, `BackupService`
* `BlocProvider` (app-wide): `LocaleCubit`, `ThemeCubit`, `AppStateCubit`
  (mirror of the repository state, for `context.select`), `SaveStatusCubit`
  (storage write failures → banner)

Tests build the same thing with `MemoryKeyValueStore` and fakes
(`test/support/fakes.dart`), see `test/app_boot_test.dart`.

## 4. Writing a feature Bloc (how a view-model consumes the repository)

The repository is the single owner of `AppState`:

```dart
final repo = context.read<SitePayRepository>();
repo.state;            // current AppState (immutable, Equatable)
repo.stream;           // Stream<AppState>, emits after every change
repo.update((s) => …); // low level; prefer the named use-cases below
```

Pattern (read side): emit the current state **first**, then listen to the stream;
derive screen data with the pure `domain` functions; never mutate.

```dart
class PayCubit extends Cubit<PayState> {
  PayCubit(this._repo) : super(PayState.from(_repo.state, Filters.forKey('pay'))) {
    _sub = _repo.stream.listen((s) => emit(PayState.from(s, state.filters)));
  }
  final SitePayRepository _repo;
  late final StreamSubscription<AppState> _sub;
  void setFilters(Filters f) => emit(PayState.from(_repo.state, f));
  Result<void> pay(PayGroup g, double amount) => _repo.markPaid(g, amount); // write side
  @override Future<void> close() { _sub.cancel(); return super.close(); }
}
// PayState.from(...) calls domain: toPayView(state, filters), navBadges(state) ...
```

Write side = repository use-cases (they mirror the web actions, validate with the
exact web messages, return `Result<T>`; `result.error` is an **English i18n key**
you show with `context.t(result.error!, result.errorVars)`):

* attendance: `toggleAttendance`, `markLeave`, `clearLeave`, `patchAttendance`, `setAttendanceSite`,
  `toggleAllowance`, `setAllowanceAmount`, `addExtraAllowance`, `setExtraAllowanceAmount`,
  `removeExtraAllowance`, `setOtMode/Hours/Amount`, `clampOt`, `attendanceHasExtras`
* sites: `addSite`, `editSite`, `deleteSite` (cascade), `setSiteStatus`, `reopenSite`, `expenseCountForSite`
* money: `addReceipt/editReceipt/deleteReceipt`, `addExpense/editExpense/deleteExpense/toggleExpenseBillable`,
  `addSupplierPayment/editSupplierPayment/deleteSupplierPayment`
* staff: `employeeNameExists`, `addEmployee`, `editEmployee`, `setEmployeeActive`, `deleteEmployee` (cascade)
* pay: `markPaid(PayGroup, amount, {siteIds, note})`, `undoPayout(id)`
* estimates: `nextEstimateNo`, `saveEstimate(EstimateDraft, siteId:, existing:)`, `duplicateEstimate`,
  `deleteEstimate`, `estimatePrefs`, `saveEstimatePrefs`
* backup: `exportBackup`, `prepareRestore(text)` → `RestorePlan`, `applyRestore(plan)`, `backupMeta`,
  `markBackup`, `snoozeBackup`, `backupReminder()`; first run: `needsSetup`, `markSetupDone`,
  `promptSeenToday`, `markPromptSeen`; `eraseAll`

Inputs are **typed text** like the web forms (`SiteInput`, `EmployeeInput`,
`ReceiptInput`, `ExpenseInput`, `SupplierPaymentInput`, `EstimateDraft` …, in
`lib/domain/inputs.dart`), so validation (`parseNum` strictness, caps, trimming)
is identical to the web.

Persistence: every change is written (debounced 150 ms, one atomic string
`sitepay_v1`); `repo.flush()` on pause. `repo.saveFailed(+Stream)` drives the
"could not save" banner. Dirty counter / backup banner rules / 6 h snooze are in
the repository (`backupMeta`, `backupReminder()`).

**Today** is injectable: `AppClock.now = () => DateTime(...)` in tests; domain
functions also accept `today:`. **Ids**: `Ids.next` (uuid v4, replaceable).

### Domain functions (pure, `lib/domain`)

`calc.dart` `calcRec`, `Books(state).calc` · `wages.dart` `balanceMap`, `payInfo`, `paidOf`, `wagesDue`,
`allUnpaidGroup`, `toPayView`, `PayGroup`, `applyPayout/applyUndoPayout` · `figures.dart` `siteFigures`,
`overallFigures`, `siteStats`, `costSlices` · `filters.dart` `Filters`, `periodRange`, `recMatch`,
`expMatch`, `filterSummary` · `suppliers.dart` `supplierLedger`, `suppliersDue`, `supDates` ·
`history.dart` `histRows`, `receiptText` · `reports.dart` `workReport`, `expensesReport`, `weeklyReport`,
`siteReport`, `supplierDetail`, `employeeReport` · `home.dart` `homeSummary`, `todayData`, `homeData`,
`navBadges`, `shouldPrompt` · `lists.dart` `attendanceDay`, `calendarMonth`, `dayDetail`, `sitesList`,
`staffList` · `estimates.dart` `estimateTotals`, `estTotals`, `estNext`, `estText` · `inputs.dart` (forms).

Money maths uses `r2(x) = jsRound(x*100)/100` with JS `Math.round` semantics
(`core/utils/js_compat.dart`) – never use `.round()` / `toStringAsFixed` for
money; use `r2`, `inr`, `estMoney`, `parseNum`.

## 5. Data model & storage

`lib/data/models/*` mirror the web JSON schema **exactly** (same keys, same key
order in `AppState.toJson`), so a web backup restores here and vice versa
(verified byte-for-byte, §7). Storage keys are in `core/constants/storage_keys.dart`
(`sitepay_v1`, `sitepay_lang`, `sitepay_theme`, …). On web a raw `localStorage`
store (`key_value_store_web.dart`) is used so the Flutter web build reads the
old web app's data in place (`shared_preferences` would prefix keys and
JSON-encode values). Mobile uses `SharedPreferences`.

`sanitizeState` (`data/sanitizer.dart`) is a faithful port: numbers clamped,
strings trimmed/capped, ids made safe (`__proto__`, `constructor` …), duplicate
and orphan rows dropped, arrays capped at 20 000 rows, estimates ≤ 200. The
stored state is sanitised on load; a corrupt string is kept in `sitepay_v1_corrupt`.

## 6. i18n (the web scheme: the English text IS the key)

```dart
context.t('Mark absent?')                         // widgets (rebuilds on language change)
t('{name} will be marked absent on {date}.', {'name': n, 'date': d})   // anywhere else
fmtDate('2026-02-25', weekday: true)  inr(105000)  // ₹1,05,000
```

* `core/l10n/ml_base.dart` is **generated** from the web `i18n-ml.js`
  (`node tool/gen_ml.js /home/claude/app/i18n-ml.js lib/core/l10n/ml_base.dart`, 1 016 keys). Do not edit by hand.
* New strings of a feature go into `lib/core/l10n/ml_<feature>.dart`
  (`const Map<String,String> ml<Feature> = {'English text': 'മലയാളം'};`), already
  registered by `registerFeatureL10n()` (called in `main()` and in tests).
  `{var}` placeholders must be kept in the translation.
* An untranslated key shows English and is recorded in `L10n.missing`.
  `test/i18n_test.dart` fails if any `t('literal')` in `lib/` has no Malayalam entry.
* `LocaleCubit` (key `sitepay_lang`, falls back to the device language) sets `L10n.lang`.
* Validation errors / use-case messages are English keys: translate at display time.

## 7. Verification: golden tests prove Dart == web

`tool/golden/` (needs Chrome + Playwright, already installed):

| script | what |
|---|---|
| `make_datasets.py` | seeded stress datasets → `tool/golden/out/inputs/*.json` (`st` = seed, `s1…s7`) |
| `patch_web.py` | scratch copy of the web app in `/home/claude/tmp_golden/app` with `window.__sp` (pure functions) / `__cap` (values the screens compute) / `__ctx` exposed. **Never touches `/home/claude/app`.** |
| `extract_web.py` | runs the real web app per dataset (clock frozen 2026-12-20 10:30, TZ Asia/Kolkata) and writes `test/golden/<name>.json`, `_misc.json`, `_corpus.json`. `PARTS=siteRep` / `PARTS=corpus` re-run one part |
| `roundtrip.py` + `roundtrip.dart` | web backup → Dart restore+export → web restore |

Regenerate (≈12 min): `python3 tool/golden/extract_web.py` (then `flutter test`).

Tests (all in `test/`): `golden_domain_test` (calcRec per record, paidOf, balances, wagesDue, payInfo,
overall/site figures for ~25 filters, rec/exp matchers, filter summaries, supplier ledger/due/dates,
history rows/totals/filters + receipt texts en+ml, estimate totals/texts/numbering),
`golden_ui_test` (nav badges, Home summary/today/insights/30-day chart/slices, attendance day, calendar,
sites list, staff list, employee report, Pay screen incl. shops due, Labour / Materials / Weekly / Site P&L /
Supplier reports), `golden_misc_test` (parseNum, inr, estMoney/estQty, fmtDate en/ml, `t`, dateOk,
localeCompare), `golden_sanitizer_test` (17 malformed inputs), `golden_roundtrip_test` (byte-identical
backups), `hand_checked_test` (the numbers worked out by hand), `repository_test`, `platform_test`,
`app_boot_test`, `i18n_test`, `architecture_test`.

Datasets: ST seed + 7 stress sets (OT hours/amount, allowance overrides/extras, partial/extra payouts with
carries, undo, absent leaves, supplier credit/cash and advances, billable expenses, cancelled/completed
sites, periods, and a deliberately dirty set).

## 8. Platform services (`lib/platform`, interfaces + fakes in `test/support/fakes.dart`)

`FileService` (`saveBytes/saveText/pickTextFile/canShareFiles`: web download or Web Share; mobile temp file +
share sheet), `ClipboardService`, `ShareService` (`whatsApp` via `wa.me`, `shareText`),
`BackupService` (download / share / copy / pick-and-restore with confirm plan).
Conditional imports (`_web` / `_io` / `_stub`) keep the domain testable on the VM.

## 8b. Reports tab and the document engine (`lib/features/reports`)

* **Reports tab** (`/reports`, `/reports/:section?site=&staff=&supplier=&cat=&period=&from=&to=&status=&paidBy=&group=&sort=`):
  `ReportsCubit` (state = section + `Filters` + grouping + `computeReport()` result) over the shared
  `FilterCubit('rpt')`; `ReportsScope` keeps both alive per repository so filters survive tab switches (web
  behaviour). Numbers come only from `lib/domain` (`workReport`, `expensesReport`, `weeklyReport`, `overallFigures`,
  `suppliersDue`); `test/reports/reports_golden_test.dart` ties every section to the web fixtures.
* **Documents** (`documents/`): Dart `pdf` cannot shape Malayalam, so a `DocModel` (pure data: letterhead, title,
  parties, tables, totals, amount in words, signatures) is built by a *builder* (`builders/*_doc.dart`), laid out as
  Flutter widgets in an off-screen tree (A4 794×1123 logical px, forced light theme, bundled Manrope +
  NotoSansMalayalam), measured atom by atom, paginated (`paginator.dart`: rows never split, table headers repeat,
  keep-with-next), rasterised per page (`RenderRepaintBoundary.toImage`, pixelRatio 2.5) → JPEG (canvas on web,
  `image` elsewhere) → one image per page in a `pdf` document. Footer on every page: "Page n of N", document
  number, generated-on date. `DocumentService` (build / share / print) + `DocumentCubit` (busy, per-page progress,
  toast notices) are the view-model; `PrintService` wraps `Printing.layoutPdf`.
* **Hooks**: features expose static DOC-HOOK points (`EstimatePdf`, `SiteReportPdf`, `PayDocHooks`,
  `EmployeeReportHooks`); `DocumentHooks.install()` wires them in `main()` (not in `SitePayApp`, so widget tests
  without a hook keep the old "no PDF button" behaviour).
* **Business details** (More → Business details, key `sitepay_business`): optional letterhead data; empty = default
  name "SitePay" and no extra lines.
* Document numbers are deterministic (`PREFIX-YYYYMMDD-XXXX`, FNV-1a of the record id), file names
  `sitepay-<stem>-<date>.pdf` (non-ASCII names fall back to a generic stem).
* Limitations: PDF pages are images (text is not selectable/searchable); the A5-style receipt is a bordered card on
  an A4 page.

## 9. Known divergences and not-yet-built pieces

Divergences (deliberate):
1. Web `siteStatus` lets Object.prototype names (`constructor`, `toString`…) through as a site status by
   accident; Dart maps every unknown status to `active`. (The sanitizer golden test normalises exactly this.)
2. `localeCompare` is an approximation of ICU root collation (`jsLocaleCompare`): verified on a 69-word corpus
   (case, accents, digits, punctuation, ß/æ/ø, Malayalam) and all 435 pairs, but exotic scripts could differ.
3. Random ids (new uuids for rows that lacked one) differ per run by nature; tests normalise them.

Not built / limitations: see `VERIFICATION.md` (what was verified in a real browser and what only in unit/widget tests) and
`ANDROID_IOS_BUILD.md` (real Android/iOS devices were never available). Everything else described in this file is built:
all screens, theme/design system and motion (DESIGN.md), guards and error pages, PDF/print documents (§8b), the web
loader splash, `.htaccess`, and the offline service worker with its update banner (HOSTING.md).
