#!/usr/bin/env bash
# Fast checks (no browser): rules, textures, art palette, sound catalogue and files (needs ffmpeg and numpy). Exit non-zero on any failure.
set -e
cd "$(dirname "$0")/.."
godot --headless --import >/dev/null 2>&1 || true
# Rules tests exercise user:// saves and settings. Keep them in a throwaway
# profile so they never touch real saves and work in restricted sandboxes.
TEST_PROFILE="$(mktemp -d "${TMPDIR:-/tmp}/hollow-hotel-tests.XXXXXX")"
trap 'rm -rf "$TEST_PROFILE"' EXIT
export XDG_DATA_HOME="$TEST_PROFILE/data"
export XDG_CONFIG_HOME="$TEST_PROFILE/config"
godot --headless --path . --script res://tests/run.gd 2>&1 | grep -E "Results|FAIL" ; test ${PIPESTATUS[0]} -eq 0
godot --headless --path . --script res://tools/audit_bindings.gd 2>&1 | grep -E "Binding audit|BINDING" ; test ${PIPESTATUS[0]} -eq 0
godot --headless --path . --script res://tests/check_textures.gd 2>&1 | grep -E "texture check|missing" ; test ${PIPESTATUS[0]} -eq 0
godot --headless --path . --script res://tests/check_maps_reachable.gd
godot --headless --path . --script res://tests/check_spots.gd
godot --headless --path . --script res://tests/check_audio.gd 2>&1 | grep -E "audio check|ERROR" ; test ${PIPESTATUS[0]} -eq 0
python3 tools/validate_art.py
python3 tools/validate_audio.py
python3 tools/validate_midi.py
python3 tools/story_sheet.py --check
# Native (non-headless) check: real display, GPU renderer and audio driver.
# Skips itself when no display or audio server is reachable, or with HH_HEADLESS=1.
./tests/run_native.sh
echo "ALL CHECKS PASSED"
