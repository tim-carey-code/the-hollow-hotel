# The Hollow Hotel
For any game-development task, load the router skill first and follow the skill it points to.

- Engine: Godot 4.8, typed GDScript, Compatibility renderer. Spec: `docs/GAME_PLAN.md`. Status: `FEATURES.md`.
- Fresh checkout: `godot --headless --import` first (class cache and imported assets). Web export needs the Godot 4.8 export templates installed.
- Fast checks (no browser): `tests/run_all.sh` (rules tests, texture existence, art palette, sound catalogue and files; needs ffmpeg and numpy). Rules live in scene-free `scripts/core/game_state.gd`; add a test to `tests/run.gd` for every rule change.
- Browser: `godot --headless --export-release Web build/web/index.html`, then `node tests/e2e/playthrough.mjs` (full 3-day keyboard playthrough, ~5 min under software GL), `tests/e2e/haunt.mjs` (fast mirror-beat repro from a prepared save), `tests/e2e/audio.mjs` (measures real output), `tests/e2e/responsive.mjs`, `tests/e2e/fps.mjs`. E2E pages need `?e2e=1`; this exposes state at `window.__hh` and accepts `window.__hh_cmd = 'load:<save json>'`.
- Assets are generated: `python3 tools/gen_art.py`, `python3 tools/gen_audio.py`; MIDI score drafts: `python3 tools/gen_midi.py`. Validate with `python3 tools/validate_art.py`, `python3 tools/validate_audio.py` and `python3 tools/validate_midi.py`. Manifest: `assets/ASSETS.md`. Every sound is listed in `data/audio.json` and played with `Audio.sfx(id)`; levels and captions live there.
- Save-affecting changes: bump `Balance.SAVE_VERSION` and add a step to `SaveManager.migrate`.
