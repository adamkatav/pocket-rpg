#!/usr/bin/env bash
# Check GDScript formatting and lint rules (gdtoolkit: gdformat, gdlint).
set -euo pipefail
cd "$(dirname "$0")/.."
files=$(git ls-files '*.gd')
gdformat --check $files
gdlint $files
