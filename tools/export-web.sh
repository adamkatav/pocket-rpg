#!/usr/bin/env bash
# Export the PWA to build/web and make it work behind Cloudflare Zero Trust Access.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Web" build/web/index.html
# Browsers fetch the manifest without cookies unless told otherwise; behind Access that fetch would be
# redirected to the login page and the app could not be installed.
sed -i 's|<link rel="manifest" href="\([^"]*\)">|<link rel="manifest" href="\1" crossorigin="use-credentials">|' build/web/index.html
grep -q 'crossorigin="use-credentials"' build/web/index.html || { echo "manifest link not patched" >&2; exit 1; }
du -sh build/web | cut -f1 | xargs echo "build/web size:"
