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

## Phase 4: town, first romance route, second haunting
Story: `docs/PHASE4_STORY.md`. Rules: `scripts/core/romance.gd`, `scripts/core/porter.gd`. Dialogue drafts live in `data/content.json` (edit freely).
| Feature | Status |
|---|---|
| Town hub: square, cafe (tea, pastry), antique shop (decor, book, Lucien, sketch clue), repair shop (Rowan: Rooms 103 and 105) | done |
| Room 105 (locked until repaired; hides the third room from Vivienne's pages) | done |
| Vivienne Ashcroft returns every 3-4 days, missed visits are rescheduled (no penalty; write from the desk), letters, stays in a real room | done |
| One conversation and one gift per day, affinity from personal interaction only (never prices, tips or reviews) | done, unit-tested incl. reload |
| Personal quest "The Rooms I Haven't Seen Yet" (corridor, sketch, panel) | done |
| Invitation answered in dialogue, date, friendship-only ending; declining keeps the story playable | done |
| Second haunting: the Porter's Corridor (intensity 4: music drops out, lamps go out ahead, silhouette gains ground only while you stand still, retreat always works), Ambrose's stay-or-clock-off choice | done |
| Reduce flashes / shake apply to the corridor; the dread also works through light and sound alone | done |
| Save version 2 with migration from version 1 (tested against real v1 fixtures in `tests/fixtures`) | done |
| Playwright: `tests/e2e/phase4.mjs` (both Ambrose endings, retreat, friend and dating routes, reload, town and quest) | done |

## Known gaps (not Phase 4 scope)
- All new story text, the Vivienne and Ambrose portraits and the town art are first drafts for Tim to rewrite.
- Vivienne is the only romance candidate; Phase 5 adds the others and the marriage scenes.
- Quest rooms 2 and 3 are found without Vivienne's sketches being a world object beyond the antique-shop wall frame.
- Shops are closed at night (purchases refused; walking in is still allowed).

- Touch controls, gamepad, native/mobile builds (Phases 7-8).
- Save export/import pickers are untested in a real browser (logic is unit-tested).
- Firefox/Safari/Edge not tested; no real-GPU frame rates recorded.
- Expansion wings, staff, the wider cast (Phase 5).
