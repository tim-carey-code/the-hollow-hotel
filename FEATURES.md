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
| Pixel-art tiles/props/characters on the 32x32 grid and plan palette, asset manifest | todo |
| Depth sorting, walk animations | todo |
| Night/day lighting and memory-state look | todo |
| Audio: rain, bell, piano, creaks, night dissonance (baked ogg), starts after first input | todo |
| Accessibility: flash/shake settings honored by effects, captions for sounds | todo |
| Responsive UI at other window sizes, no clipped dialogue | todo |
| Web performance recorded (load size, FPS) | todo |
