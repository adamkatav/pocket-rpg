#!/usr/bin/env bash
# Export the PWA to build/web.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
# build number shown on the title screen
printf '{"build": %s, "commit": "%s"}\n' "$(git rev-list --count HEAD)" "$(git rev-parse --short HEAD)" > data/version.json
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Web" build/web/index.html
# Browsers fetch the manifest without cookies unless told otherwise; behind a login (for example Cloudflare Access)
# redirected to the login page and the app could not be installed.
sed -i 's|<link rel="manifest" href="\([^"]*\)">|<link rel="manifest" href="\1" crossorigin="use-credentials">|' build/web/index.html
grep -q 'crossorigin="use-credentials"' build/web/index.html || { echo "manifest link not patched" >&2; exit 1; }
du -sh build/web | cut -f1 | xargs echo "build/web size:"
# GitHub Pages refuses files over 100 MB.
big=$(find build/web -type f -size +95M)
if [ -n "$big" ]; then echo "too big for GitHub Pages (100 MB per file): $big" >&2; exit 1; fi
