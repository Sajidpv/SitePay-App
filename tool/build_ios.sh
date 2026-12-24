#!/usr/bin/env bash
# Hardened iOS release (run on a Mac with Xcode + signing set up).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/symbols
flutter build ipa --release --obfuscate --split-debug-info=build/symbols "$@"
