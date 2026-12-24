# The Hollow Hotel

*Every room has a story. Some of them never checked out.*

A cozy supernatural hotel-management mystery. You inherit an abandoned Victorian
hotel above the seaside town of Hollowwick; by day you restore rooms, welcome
guests and earn your keep, and after sundown some of those rooms remember their
former occupants. Cozy gothic with occasional horror — warm hospitality,
melancholic ghosts, and genuinely unsettling moments you can always walk away
from.

Built with **Godot 4.8** (typed GDScript, Compatibility renderer), targeting
desktop browsers first. Pixel art is drawn in Aseprite or generated locally
with the project's own tools; music is Tim's Reaper performances, with
synthesized ambience and sound effects. Every asset's source is recorded in
[`assets/ASSETS.md`](assets/ASSETS.md).

## Getting started

Requirements: Godot 4.8, Python 3, Node.js (for browser E2E tests), and the
Godot 4.8 export templates for web builds.

```sh
# first checkout — build the class cache and import assets
godot --headless --import

# run the editor / game
godot -e
```

## Playing

- **Move:** WASD or arrow keys
- **Interact:** E or Space
- **Request board:** R
- **Ledger:** J
- **Back / pause:** Escape

Mouse/trackpad works for menus. The clock runs from 07:00 to 01:00; rest on the
lobby bench or in the owner's armchair, or doze off at 01:00 with no penalty.
The title screen offers Continue (when a save exists), New Game, Import Save
File, Sound and settings, Credits and a Reduce sudden loud sounds toggle.
Sound and settings has the volume sliders, sound and caption toggles, Larger
captions, Larger text and Mute when the tab is hidden. In game, Escape opens
Pause: Save game, Export save file, Import save file, Reduce flashes, Reduce
screen shake, Sound and settings, Clock speed (normal or relaxed), Look in
your satchel, Quit to title and Resume. There is no text-speed control.

For a full run you can play in the browser, or build a release:

```sh
godot --headless --export-release Web build/web/index.html
python3 tools/serve_web.py --root build/web --port 8000
# open http://127.0.0.1:8000/
```

`serve_web.py` serves gzip-compressed files and sets the COOP/COEP headers
that threaded Web exports need. This single-threaded export also runs on a
static host without those headers; itch.io HTML5 uploads work directly.

## Project layout

| Path | What it is |
|---|---|
| `docs/GAME_PLAN.md` | Design spec (tone, pillars, core loop, roadmap) |
| `FEATURES.md` | Feature index with per-phase status |
| `scripts/core/game_state.gd` | Scene-free rules — the heart of the game logic |
| `data/content.json` | Dialogue and content drafts (edit freely) |
| `scenes/` | Godot scenes |
| `assets/` + `assets/ASSETS.md` | Art/audio and their provenance manifest |
| `art_src/` | Indexed Aseprite source files and style boards |
| `data/` | Authored content, audio catalogue, dialogue and save-independent data |
| `tools/` | Art/audio generators, validators and local static server |
| `tests/` | Headless rules tests and browser E2E |
| `docs/` | Design, phase plans, audio plan, content contract, performance record |

## Testing

Fast checks (rules tests, texture existence, interior reachability, art/audio
and MIDI validation — no browser):

```sh
./tests/run_all.sh
```

On a desktop with a display and PulseAudio/PipeWire, `run_all.sh` also runs
`tests/run_native.sh`. That check is **not** headless: it boots the real game
with the GL Compatibility renderer, starts a new game through keyboard input,
renders every map to `build/native/*.png`, measures real-GPU frame rate while
walking, and plays sounds into a private null sink, recording its monitor to
measure real device output (levels against `data/audio.json`, reduced scares,
the worst-case stack and mute). It skips itself when no display or audio server
is reachable. `HH_HEADLESS=1 ./tests/run_all.sh` forces the headless-only run,
and `tests/run_native.sh` runs the native check alone; override driver choice
with `HH_DISPLAY_DRIVER=wayland|x11` or `HH_AUDIO_DRIVER=PulseAudio|ALSA`.

Full browser tests (export first, then run; the playthrough is ~5–10 minutes
under software GL):

```sh
godot --headless --export-release Web build/web/index.html
node tests/e2e/smoke.mjs          # boot smoke test
node tests/e2e/playthrough.mjs    # full 3-day keyboard playthrough
node tests/e2e/phase6f.mjs        # settings, accessibility and save file pickers
node tests/e2e/migrations.mjs     # 22 v1–v5 fixtures migrate to v6
node tests/e2e/compressed.mjs     # gzip/COOP/COEP serving
node tests/e2e/fullgame.mjs       # total game loop (~40 min software GL)
```

Set `HH_BROWSER=firefox` or `HH_BROWSER=webkit` for the same smoke/playthrough
scripts with Playwright's other engines. Install the Playwright browsers with
`npx playwright install chromium firefox webkit`. WebKit on headless Linux may
need `libicu74` and the GStreamer PulseAudio plugin from the system packages.
`HH_WEB_ROOT=build/web-next` runs a test against a separate export without
touching `build/web`.

The phase 6d/6e/6f and responsive tests read prepared saves from
`build/saves/` (ignored by git). Generate them after exporting:

```sh
godot --headless --path . --script res://tests/make_save.gd -- p6d_ivy_visit1 build/saves/p6d_ivy_visit1.json
godot --headless --path . --script res://tests/make_save.gd -- p6e_keeper build/saves/p6e_keeper.json
```

E2E pages need `?e2e=1`, which exposes state at `window.__hh` and accepts
`window.__hh_cmd = 'load:<save json>'`.

## Conventions

- Game rules live in scene-free `scripts/core/`; add a test to `tests/run.gd`
  for every rule change.
- Regenerate assets with `python3 tools/gen_art.py` / `python3 tools/gen_audio.py`
  and validate with `python3 tools/validate_art.py` / `tools/validate_audio.py`.
- Do not overwrite Aseprite-drawn assets: `gen_art.py` skips anything the art
  manifest marks `aseprite`.
- Save-affecting changes: bump `Balance.SAVE_VERSION` and add a step to
  `SaveManager.migrate`.
- Agent/AI-assistant instructions live in `AGENTS.md`.

## License

MIT — see [LICENSE](LICENSE).
