# The Hollow Hotel

*Every room has a story. Some of them never checked out.*

A cozy supernatural hotel-management mystery. You inherit an abandoned Victorian
hotel above the seaside town of Hollowwick; by day you restore rooms, welcome
guests and earn your keep, and after sundown some of those rooms remember their
former occupants. Cozy gothic with occasional horror — warm hospitality,
melancholic ghosts, and genuinely unsettling moments you can always walk away
from.

Built with **Godot 4.8** (typed GDScript, Compatibility renderer), targeting
desktop browsers first. Original generated pixel art and synthesized audio.

## Getting started

Requirements: Godot 4.8, Python 3, Node.js (for browser E2E tests), and the
Godot 4.8 export templates for web builds.

```sh
# first checkout — build the class cache and import assets
godot --headless --import

# run the editor / game
godot -e
```

## Project layout

| Path | What it is |
|---|---|
| `docs/GAME_PLAN.md` | Design spec (tone, pillars, core loop, roadmap) |
| `FEATURES.md` | Feature index with per-phase status |
| `scripts/core/game_state.gd` | Scene-free rules — the heart of the game logic |
| `data/content.json` | Dialogue and content drafts (edit freely) |
| `scenes/` | Godot scenes |
| `assets/` + `assets/ASSETS.md` | Generated art/audio, with a manifest |
| `tools/` | Asset/audio generators and the art validator |
| `tests/` | Headless rules tests and browser E2E |
| `docs/` | Content contract, performance notes, phase story docs |

## Testing

Fast checks (rules tests, texture existence, art palette — no browser):

```sh
./tests/run_all.sh
```

Full browser tests (export first, then run; ~5 min under software GL):

```sh
godot --headless --export-release Web build/web/index.html
node tests/e2e/playthrough.mjs   # full 3-day keyboard playthrough
node tests/e2e/haunt.mjs         # fast mirror-beat repro from a prepared save
node tests/e2e/responsive.mjs
node tests/e2e/fps.mjs
```

E2E pages need `?e2e=1`, which exposes state at `window.__hh` and accepts
`window.__hh_cmd = 'load:<save json>'`.

## Conventions

- Game rules live in scene-free `scripts/core/`; add a test to `tests/run.gd`
  for every rule change.
- Regenerate assets with `python3 tools/gen_art.py` / `python3 tools/gen_audio.py`
  and validate with `python3 tools/validate_art.py`.
- Save-affecting changes: bump `Balance.SAVE_VERSION` and add a step to
  `SaveManager.migrate`.
- Agent/AI-assistant instructions live in `AGENTS.md`.

## License

MIT — see [LICENSE](LICENSE).
