#!/usr/bin/env bash
# Release web build + service-worker manifest. Output: build/web (upload its CONTENTS).
# usage: tool/build_web.sh [--base-href /sub/]   (extra args are passed to `flutter build web`)
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f /home/claude/sdk/env.sh ] && source /home/claude/sdk/env.sh
flutter build web --release --no-web-resources-cdn "$@"
# web/ files are copied by flutter (index.html, .htaccess, _headers, _redirects, 403/404/500.html,
# manifest.json, icons, sitepay_sw.js) – make sure the dot-files really arrived:
for f in .htaccess _headers _redirects 403.html 404.html 500.html sitepay_sw.js; do
  [ -f "build/web/$f" ] || cp "web/$f" "build/web/$f"
done
python3 tool/harden_web.py build/web
python3 tool/gen_sw_manifest.py build/web
echo "OK → build/web  (serve with: python3 tool/serve.py 8099)"
