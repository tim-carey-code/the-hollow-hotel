#!/usr/bin/env bash
# Fast checks (no browser): rules, textures, art palette, sound catalogue and files (needs ffmpeg and numpy). Exit non-zero on any failure.
set -e
cd "$(dirname "$0")/.."
godot --headless --import >/dev/null 2>&1 || true
godot --headless --path . --script res://tests/run.gd 2>&1 | grep -E "Results|FAIL" ; test ${PIPESTATUS[0]} -eq 0
godot --headless --path . --script res://tests/check_textures.gd 2>&1 | grep -E "texture check|missing" ; test ${PIPESTATUS[0]} -eq 0
godot --headless --path . --script res://tests/check_audio.gd 2>&1 | grep -E "audio check|ERROR" ; test ${PIPESTATUS[0]} -eq 0
python3 tools/validate_art.py
python3 tools/validate_audio.py
python3 tools/validate_midi.py
echo "ALL FAST CHECKS PASSED"
