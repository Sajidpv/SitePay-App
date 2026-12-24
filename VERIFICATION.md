# SitePay Flutter – verification record

Method: release web build (`tool/build_web.sh`) served by `tool/serve.py`; real UI driven with Playwright (headless Chrome,
software GL, 390x844 touch, Flutter semantics on), en + ml, light + dark. Numbers compared with the original web app
running on the same data (ST seed `test/fixtures/st_state.json`, and a dense dataset: 4 sites, 20 employees, 824 attendance,
22 payouts, 32 expenses). "Yes" = observed in the browser against the running build.

| Feature | Browser-verified | How |
|---|---|---|
| Offline start / service worker (cache, SPA fallback, cache cleanup) | Yes | Offline reloads of `/`, `/sites`, `/pay/history`, `/estimates/new` boot with seeded data |
| Update banner ("New version available / Reload") | Yes | Copy served with a changed hash: waiting worker detected, banner shown, Reload swapped caches |
| No white frame splash→app | Yes | Screencast ~110–120 frames per theme: 0 white/bright frames |
| PWA installability | Yes | CDP `getInstallabilityErrors` = [] in a persistent context |
| Home numbers / parity with web app | Yes | Same ₹ figure sets (ST and dense). Dense: Flutter additionally exposes a chart a11y label "₹95,186 in total" |
| Home money buttons (received, expense, pay supplier, pay employee) | Yes | Values after each action checked |
| Attendance: toggle, presets, overrides, extras, OT amount/hours, absent/remove dialogs, site-for-new-ticks, calendar day detail, daily prompt, reload persistence | Yes | `att_full/att_p2` scripts |
| Nav badges (Attendance not-marked, Pay pending) | Yes | Change live after actions (2 → …, 3 → 2) |
| Pay: full/partial/extra wages, advance, supplier full/partial/extra, hero numbers, dark hero | Yes | Messages and balances checked |
| Pay history: filters, row sheet, receipt PDF, copy, WhatsApp, history report (PDF/WhatsApp/Copy), undo payment | Yes (WhatsApp: only the wa.me request observed) | PDFs downloaded and rendered with pdftoppm |
| Estimates: material/contract/fixed rows, edit/cancel/delete, pending-entry prompt, save, detail, PDF, copy, duplicate, new-site flow | Yes | |
| Sites: add/edit, status change, filters, site report + PDF, delete cascade, deleted-site URL | Yes | |
| Staff: add, duplicate-name confirm, tabs, report PDF/copy, inactive/reactivate, delete cascade; **tab re-entry returns to list** | Yes | |
| Reports: 6 sections each + PDF, site filter, period menu, letterhead | Yes | |
| More: UI restore (paste), backup download/copy, re-import by file, business details persist, language & theme persist, erase-all two-step | Yes | |
| First-run setup wizard | Yes | 5 steps |
| 404 / 403 / record-not-found pages, deep link with spaces, browser Back chain, reload keeps URL | Yes | |
| Dense dataset restore + render | Yes | 6.8 s; no console errors |
| Malayalam layouts (Report button, stat tiles) | Yes (after fix) | Screenshots |
| `/forbidden?reason=corrupt` flow, "Setup guide" button | No (covered by widget tests only) | |
| Android back double-tap | No (widget tests only) | |
| Apache `.htaccess` / nginx config | No – no server available; statically reviewed; `tool/serve.py` emulates fallback | |
| Print dialog, Web Share sheet | No | |
| Real Android/iOS devices, APK/IPA builds | No | No SDK/macOS here; see ANDROID_IOS_BUILD.md |
| Screen-reader behaviour | Partial | Single-button cards (More → Business details / Erase) merge the button into the card's semantics node; toasts not exposed |

## Load times (headless Chrome, software GL, localhost; ms; last run)
| Scenario | First frame | Splash gone |
|---|---|---|
| First online load (light / dark) | 1132 / 1006 | 1697 / 1578 |
| Repeat load with worker | 648 / 676 | 1133 / 1194 |
| Offline `/` | 851 / 757 | 1464 / 1394 |
| Offline `/pay/history` | 647 / 612 | 1152 / 1126 |
| Offline, 4x CPU throttle `/` | 1862 / 1686 | 2888 / 2702 |

## Quality gate
* `flutter analyze`: 0 issues. `flutter test`: 1102 passed, 0 failed. No `setState(` (architecture test). i18n test: no missing strings.
* `tool/golden/roundtrip.py st`: bytes_identical, home_equal, web_reload_stable → OK.
* `flutter build web --release --no-web-resources-cdn` OK (via `tool/build_web.sh`).

## Known remaining defects (minor)
"1 supplier payments" not singularised in erase dialog; "Delete estimate" and "Change to On hold" labels wrap to two lines.
The donut-legend fix (stack under 420 px, 2-line labels) passed tests but was not seen in a screenshot.
