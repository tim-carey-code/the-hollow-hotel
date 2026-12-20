# Feature index
Status: done / in progress / todo. Verified by `godot --headless --path . --script res://tests/run.gd` (rules) and `node tests/e2e/playthrough.mjs` (real browser, needs `godot --headless --export-release Web build/web/index.html` first).

## Phase 0: browser foundation
| Feature | Status |
|---|---|
| Godot 4.8 project, Compatibility renderer, 640x360 integer scaling, single-thread web export | done |
| Web smoke test (`tests/e2e/smoke.mjs`) | done |

## Phase 1: core loop
| Feature | Status |
|---|---|
| Rooms, guests, check-in, request, checkout pays exactly once (60 + 15 tip - 10 = 65 net) | done |
| Clean/restock preparation, decor slots (bed, lamp, wall) with preference matching | done |
| Repair Room 103 (150 coins), reception errand fallback (20/day) | done |
| Four-phase day clock, day end settles checkouts once | done |
| Eleanor haunting (bell, door, mirror, memory, letter, wrong-choice hints, retreat, relic) | done |

## Phase 2: first playable demo
| Feature | Status |
|---|---|
| Versioned JSON saves, atomic write, previous-save fallback, validation | done |
| Manual export/import of saves (web download/file picker, native dialog) | done (logic tested; picker UI untested in browser) |
| Three-day arc, epilogue, play continues afterwards | done |
| Owner's quarters, ledger and journal, relationship field reserved | done |
| JSON dialogue with stable IDs and actions | done |

## Phase 3: atmosphere and polish
| Feature | Status |
|---|---|
| Pixel-art backgrounds, props, characters on the plan palette, asset manifest + validator (`tools/`, `assets/ASSETS.md`) | done (generated drafts; replace with hand-made art later) |
| Depth sorting (y-sort), 4-direction 4-frame walk cycles, fireplace flicker, Eleanor bob | done |
| Day/evening/night tint, warm lamp and cool window glow, spectral memory look, map fades | done |
| Audio: rain, fire, bell, steps, creak, door, UI, coin, haunt sting; one theme in day/night/memory moods; starts only after the title-screen input | done (synthesized; levels checked, **not reviewed by ear**) |
| Accessibility: reduce flashes, reduce screen shake, sound captions, sound mute, all persisted in the save | done |
| Responsive layout: letterboxed integer scaling, dialogue and ledger fit at 800x600, 844x390, 1280x720, 1920x1080 | done |
| Web performance recorded (`docs/PERFORMANCE.md`) | done (software GL only; real-GPU and other browsers not measured) |

## Known gaps (not Phase 3 scope)
- Touch controls, gamepad, native/mobile builds (Phases 7-8).
- Save export/import pickers are untested in a real browser (logic is unit-tested).
- Firefox/Safari/Edge not tested; no real-GPU frame rates recorded.
- Town, relationships/romance, expansion (Phases 4-5).
