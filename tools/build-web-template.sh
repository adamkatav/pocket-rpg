#!/usr/bin/env bash
# Build the smaller Godot web export template (Godot 4.7.2, Emscripten 4.0.20) into
# ~/.local/share/godot/custom-templates/web_nothreads_release.zip.
# Needs: ~/dev/godot-build/godot (tag 4.7.2-stable), ~/dev/godot-build/emsdk (4.0.20 active), scons.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
src=~/dev/godot-build/godot
source ~/dev/godot-build/emsdk/emsdk_env.sh >/dev/null
cd "$src"
scons profile="$here/web-template.py" platform=web target=template_release -j"$(nproc)"
out=~/.local/share/godot/custom-templates
mkdir -p "$out"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$out/web_nothreads_release.zip"
unzip -l "$out/web_nothreads_release.zip" | grep -E 'wasm|js$'
