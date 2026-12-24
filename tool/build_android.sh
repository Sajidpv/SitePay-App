#!/usr/bin/env bash
# Hardened release builds. Needs the Android SDK + android/key.properties (see ANDROID_IOS_BUILD.md).
# --obfuscate + --split-debug-info: Dart symbols are renamed; KEEP build/symbols (private!) to read crash stack traces.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f /home/claude/sdk/env.sh ] && source /home/claude/sdk/env.sh
mkdir -p build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols "$@"   # Play Store (.aab)
# flutter build apk --release --obfuscate --split-debug-info=build/symbols --split-per-abi   # side-load APKs
echo "OK. Store build/symbols somewhere private (NOT in the public repo / zip)."
