# SitePay – security notes

SitePay is **local-first**: no server, no accounts, no analytics. All records live on the device
(Android/iOS app storage, or the browser's storage for the web build). The only network use is opening
`https://wa.me/...` and the system share sheet when the user asks to share.
That removes most server-side OWASP risks (auth, access control, SQL injection, SSRF) by design.
What remains is client-side hygiene, which is what this file tracks.

## OWASP Top 10 (2021) – how each item applies

| # | Risk | Status here |
|---|------|-------------|
| A01 Broken access control | No accounts/server. Deep links only open screens; they never perform writes (forms open empty, user must press Save). Unknown/missing ids → 404/forbidden pages. | Covered |
| A02 Cryptographic failures | Nothing is sent. Data at rest is not encrypted by the app (see "Not done"). Android cloud/device backup is disabled so records are not copied to Google. HTTPS-only network config. | Partly |
| A03 Injection | Flutter draws on a canvas: no HTML/DOM injection from data. Share text is `Uri.encodeComponent`-encoded into a fixed `https://wa.me` host. Backup restore is parsed as JSON and re-sanitised (types, lengths, row caps, dates). Fuzz test in `test/security`. | Covered |
| A04 Insecure design | Restore asks for confirmation, caps file size, drops unknown/invalid rows and reports how many. | Covered |
| A05 Security misconfiguration | Android: `allowBackup=false`, no cleartext, system CAs only, single permission (INTERNET), R8 minify. iOS: no ATS exceptions, no file sharing. Web: CSP (script-src uses SHA-256 hashes, no `unsafe-inline`), frame-ancestors none, nosniff, referrer none, COOP/CORP, permissions-policy, dotfile/source blocking, no source maps. | Covered |
| A06 Vulnerable components | Direct dependencies are current at build time (`dart pub outdated`). There is no offline advisory database here – run `dart pub outdated` + review pub.dev advisories before each release. | Process |
| A07 Auth failures | No authentication exists (no app lock – see "Not done"). | N/A |
| A08 Software/data integrity | Releases are signed by your keystore; the web service worker only serves files listed in its build-time manifest; CSP blocks foreign scripts. | Covered |
| A09 Logging failures | No data is logged; release builds strip `Log` calls (R8). | Covered |
| A10 SSRF | No server. | N/A |

OWASP Mobile Top 10 (M1 credentials – none stored; M3 auth – none; M5 insecure communication – HTTPS only;
M7 binary protection – obfuscation below; M8 misconfiguration – above; M9 insecure data storage – see below).

## Build for release (hardened)

* Web: `tool/build_web.sh` (runs `tool/harden_web.py`: removes source maps, writes CSP script hashes, adds CORP).
  Serve over HTTPS and enable the `Strict-Transport-Security` line in `.htaccess` / `_headers`.
* Android: `tool/build_android.sh` → `--obfuscate --split-debug-info=build/symbols` + R8. Keep `build/symbols` private.
* iOS: `tool/build_ios.sh` (on a Mac).
* Keep `android/key.properties` and the `.jks` out of version control and out of zips.

## Reverse engineering and cloning – what is and is not possible

Be realistic: **no client app can be made copy-proof.**
* The web build is JavaScript running in the visitor's browser. It can be minified (it is) but not hidden.
* Android/iOS: obfuscation and R8 make casual decompiling and string searching much harder. A determined person
  with tools can still analyse the app. Do not rely on it to protect secrets – the app contains none by design.
* Anyone (or any AI) can rebuild a look-alike from screenshots. That cannot be blocked technically.

What actually protects you: keep the **brand and content yours** (name, logo, text, store listing – trademark/copyright;
`LICENSE` states all rights reserved), report copies to the store/hosting provider (takedown), and keep anything
that must stay private or paid on a server you control (accounts, licence checks, cloud sync). SitePay has no server today,
so a copy of the app is a working copy.

## Not done (needs your decision – each changes how the app behaves)

1. **App lock (PIN / biometric)**: protects records if someone borrows the phone. Not present.
2. **Encryption at rest / encrypted backup file**: records and backup files are plain JSON. Anyone with the file can read it.
3. **Root/jailbreak or tamper detection, Play Integrity / App Attest**: need a server to be meaningful.
4. **Android auto-backup is OFF**: switching phones needs More → Download backup → Restore. To allow Google backup,
   edit `res/xml/data_extraction_rules.xml` and `allowBackup`.
5. Custom URL scheme `sitepay://` can be claimed by other apps. It only opens screens (no actions), so impact is low;
   prefer the verified https App Link once your domain is set (`app.sitepay.example` is a placeholder).
