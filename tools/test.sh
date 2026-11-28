#!/usr/bin/env bash
# Run the GDScript tests headless. Exit code 1 if a test fails.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 || true   # first run: import assets
godot --headless --path . -s tests/run_tests.gd
