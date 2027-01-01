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
| Four phases and one settlement per day (phases are now derived from the running clock, Phase 6a) | done |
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
| Pixel-art backgrounds, props, characters on the plan palette, asset manifest + validator (`tools/`, `assets/ASSETS.md`) | done (Aseprite for the 6b cast, 6c exteriors and 6e interiors; remaining generated drafts are listed in `assets/ASSETS.md`) |
| Depth sorting (y-sort), 4-direction 4-frame walk cycles, fireplace flicker, Eleanor bob | done |
| Day/evening/night tint, warm lamp and cool window glow, spectral memory look, map fades | done |
| Audio: rain, fire, bell, steps, creak, door, UI, coin, haunt sting; music cues in day/night/memory/waltz moods (S3 replaced the synthesized theme with Tim's Reaper performances); starts only after the title-screen input | done (synthesized SFX; music performances not yet reviewed by ear) |
| Accessibility: reduce flashes, reduce screen shake, sound captions, volume sliders, mute, softer sudden sounds; kept in `user://settings.cfg`, outside the save | done |
| Responsive layout: letterboxed integer scaling, dialogue and ledger fit at 800x600, 844x390, 1280x720, 1920x1080 | done |
| Web performance recorded (`docs/PERFORMANCE.md`) | done (software GL and first-load size recorded; real-GPU sample remains a human check) |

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

## Phase 5: expansion, staff, seasons, wider cast, the endgame
Plan: `docs/PHASE5_PLAN.md`. Content contract: `docs/CONTENT_CONTRACT.md`. Rules: `scripts/core/{relationships,wings,staff,haunting,endgame,actions,calendar,cond}.gd`. World: `scripts/world/maps_p5.gd`, `scripts/world/flows5.gd`. Dialogue fragments: `data/dialogue_*.json` (about 700 nodes, all first drafts for Tim to rewrite).
| Feature | Status |
|---|---|
| Data-driven relationships for four candidates (Vivienne, Adrian, Morgan, Isolde); `Romance` is a thin wrapper | done, unit-tested |
| Calendar: 28-day seasons, ledger shows the date, Lantern Festival, Long Night, Spring Reopening, Summer Visitors; one seasonal date per candidate | done (festival scenes play on entering the Grand Hall in the evening) |
| Grand Hall and wings: ballroom (piano parts, hosting evenings), library and tea room, kitchen and dining room, courtyard with Pip and the well, west wing (Rooms 107, 109, 111), seafront | done (generated art) |
| Hauntings: piano waltz, dumbwaiter, well, landing (each a short guided walk: the scene waits until you walk to the marked spot, then ends in a choice; no jump scares above the plan's intensity) | done |
| Staff: housekeeper (2 stars) and concierge (3 stars), wages paid nightly, an unpaid wage is a day off, never debt; reputation stars are a high-water mark and never touch affinity | done |
| Adrian, Morgan and Isolde routes: quests, friendship and dating endings, seasonal dates, letters, keepsake delivery, Isolde stays or moves on | done |
| Commitment: Vivienne (marriage or partnership), Adrian and Morgan (marriage or partnership), Isolde (vow); one partner at a time, proposals and ceremonies at the right venue, other routes become complete friendships, parting available | done (ceremonies play in the venue map; Morgan's lighthouse variant is chosen by a flag) |
| Second daily arrival once Room 107 is open | done |
| Endgame "Below the Lamps": five wing clues plus Ambrose's three, the silver key, and the lamp-key or Ambrose on duty; relight eleven lamps; the Hollow; three legacies (Keep the Lamps, Open the House, Let It Rest); play continues afterwards | done |
| Save version 3 with migration from versions 1 and 2 (real fixtures) | done |
| Tests: 2098 rules assertions including a full game-loop soak (new game to legacy choice and every route ending, then ten more days, then save and load); `tests/e2e/fullgame.mjs` is the **total game loop in one browser session**: title screen, the 3-day opening, Room 105 via Rowan, Vivienne arriving, Ambrose in the real corridor, ballroom and piano parts and the piano haunting, library, kitchen and courtyard and west wing, housekeeper and concierge hired, proposal and ceremony, register, ring plan, dumbwaiter and well hauntings, Adrian, Morgan and Isolde met, the basement with eleven lamps, the legacy choice and epilogue, a further day, and a reload. Six logged time shortcuts (coins, Vivienne affinity, two arrivals) skip slow grinding; everything else is played with the keyboard. `phase5.mjs`, `phase4.mjs` and `playthrough.mjs` also pass | done |

## Phase 6: "Word Gets Out" (playtest response, then the browser release)
Plan: `docs/PHASE6_PLAN.md` (approved 2026-12-20). Prompted by the first outside playtest: she loved guest errands and Eleanor's mystery. She found the characters alike, the ghost not ghostly, the seafront empty, and moving time on with Tab a chore.
| Feature | Status |
|---|---|
| 6a Running clock with timed arrivals, shop hours and night cues; pauses during UI, fades, set pieces and when unfocused or hidden. Rest on the lobby bench or owner's armchair, or wake in bed after dozing off at 01:00 with no extra penalty. HUD clock replaces Advance; Relaxed speed persists. Save v4 migrates real v1–v3 saves. Tests: 2313 rules assertions (incl. economy soak and v3 fixture migration); `tests/e2e/phase6a.mjs` plus phase4, phase5, phase5b, playthrough and fullgame all pass | done |
| 6a follow-up: haunt deadline. Soft 01:00 deadline with a 23:00 warning (23:30 until 6c), night objectives and cues for every haunting, a morning note after a miss (nothing lost), Room 103 guard, and the piano/dumbwaiter `walked` resume fix. Plan: `docs/HAUNT_DEADLINE.md`, `PHASE6_PLAN.md` section 1.11 | built |
| 6b Aseprite pipeline (`art_src/` -> `tools/export_art.py` -> `assets/art`, manifest, gen_art skips drawn art), style board approved by Tim, the whole cast redrawn with its own silhouette (look-alike guard; Pip a cat, the Hollow a water column, the barista named Tilly Penn), spectral shader with glow, motes, fade-in, dissolve and Reduce-flashes pulse, footless spirits, 64x64 portraits in a framed 9-slice dialogue box (hidden below 400 px height), runtime drop shadows, Eleanor's reflection in the Room 103 mirror. Tests: `tests/e2e/looks.mjs`, responsive, fps | built |
| 6c Hollowwick as an island (dialogue rewrites), Harbour and Shore maps, ferry with optional luggage, tides, beachcombing and satchel, messages in bottles, Nell's stall, save v5 | built |
| 6c details: the square's Harbour door leads to the Harbour (quay, sailings board, Nell's stall, luggage trolley, mailbag) and down a cliff stair to the Shore (tideline, rock pools at low tide, lighthouse, Ned's bench, Morgan's tripod, the cave mouth at night at low tide; Morgan's investigation and date moved here). Guests come on the 13:00 boat, which stays at the quay overnight and leaves in the morning; none runs on the Long Night. Carrying a guest's suitcase to the right room tips +5 once and never touches affinity. A derived tide changes the Shore; finds are deterministic, once a day each, into a satchel capped at 5 per kind; authored bottles are read once; Nell buys finds and sells fish. Four captioned sounds (gulls, ferry horn, shingle steps, harbour bell). Save v5 migrates v1-v4 from real fixtures. Worst-case night walk from the far Shore to the west wing landing: 89-90 game minutes against the 120 the 23:00 warning leaves (moved from 23:30 on 2026-12-21) (`docs/HAUNT_DEADLINE.md`). Exterior art (PHASE6_PLAN 3.8): tileset, Harbour (busier quay with solid clutter), Shore at both tides, town square, props and find icons all drawn in Aseprite; Tim approved the harbour style board on 2026-12-21. Tests: section 7 rules tests, `tests/e2e/phase6c.mjs`, gate shots `tests/e2e/gate_harbour.mjs` | built |
| S1 Sound foundation: volume groups and settings kept outside the save, `data/audio.json`, stacked captions, tests. Plan: `docs/AUDIO_PLAN.md` | done (browser-measured; **not reviewed by ear**) |
| S2 Clear clues: a separate sound and caption for each night cue, reception bell saved for the hotel's call, Undercroft and sea backgrounds, waltz only when played, recorded footsteps | done (Tim signed off; checks and browser tests pass) |
| S3 Places and music: area table and music states mapped for every map, ambience per area, no music outdoors/shops/corridor/undercroft, new place sounds and captions, tests and validator coverage, provenance | done: all map rules, every P1 place sound, and all six music cues from Tim's Reaper performances are integrated; audio validator passes (112 files, 2.94 MB, 90 MB decoded at worst); awaiting Tim's ear checks (see Known gaps) |
| S4 Final mix, inside 6f | built: validator, measured Chromium audio, and sound-on smoke/playthrough on Chromium, Firefox and WebKit pass; awaiting Tim's ear checks and the playtester's fresh run |
| 6d Request catalogue (fetch, find, wake, post, recommend, meet), 1–3 requests per stay, 8 new guests (6 through rumours), 3 returning-guest stories (Ivy, Theo, Harold), request board (R), lost property, and save v6 with v1–v5 fixture migrations. Plan: `docs/PHASE6D_PLAN.md` | built; rules, `tests/e2e/phase6d.mjs` and board layout at four sizes verified. Draft dialogue, cast art and player playtest await Tim’s review. Rosalind’s natural unlock follows the Keeper’s Count in 6e. |
| 6e Interiors redrawn from a kit with decor dressing and a reachability test; room-mystery engine; the Keeper's Count (lighthouse), the Dog Who Waited (Room 107), the Conjuror's Last Trick (Room 111) | built; rules 3593 pass, reachability and art/audio checks pass, and `tests/e2e/phase6e.mjs` verifies all three mysteries with retreat, wrong-choice hints and one-time rewards. Tim’s review of the three drafts and fresh playtest remain for 6f. |
| 6f Browser release: migration chain, Chromium/Firefox/WebKit, real-GPU numbers, accessibility pass, restricted itch.io page, fresh playtest | built (automated checks): 22 v1–v5 fixtures migrate and load as v6; smoke and playthrough pass on Chromium, Firefox and WebKit; `phase6f.mjs` covers text size, board focus, Reduce flashes and save file pickers; compressed serving, responsive, measured audio and fullgame pass; 59.9 FPS headless software GL; size 4.1 MB pck and 12.9 MB gzip total (budgets 5/15 MB). Pending human gates: Tim's draft/ear review, Safari by hand, real-GPU number, restricted itch.io page, fresh playtester run |

## Phase 7: "Everything Reads" (UI/UX pass)
Plan: `docs/PHASE7_PLAN.md` (approved 2026-12-24). Desktop browser UI/UX polish; no gameplay, story or content changes.
| Feature | Status |
|---|---|
| 7a Menu stack and focus defaults: pause opens on Resume; Quit to title asks Save and quit / Cancel; dialogue scroll hint has its own label for every scrollable text; Requests button keeps its count and shows (R); back-path audit; `MenuRules` pure helpers and e2e focus/round-trip assertions | built |
| 7b Responsive and letterbox: fractional scaling (`scale_mode="fractional"`); HUD prompt bounded/ellipsized before carry text; captions 320 px wide, wrapped and clear of the request board; five-viewport `responsive.mjs` and `ui_audit.mjs` layout assertions; `tools/audit_pixels.py` checks fill and title centre | built |
| 7c Title and save flow: Import Save File demoted below primary actions, smaller/muted and clear of the visual centre; title message line; import cancel feedback on web (cancel event + focus fallback) and native plus invalid-file feedback on title; copy/order review | built |
| 7d Final validation and docs: fast checks (3666 rules) and full browser e2e green (ui_audit, pixel checker, responsive, audio, phase4–6f, looks, migrations, compressed, playthrough, fullgame); UI audit findings all fixed; `docs/GAME_PLAN.md` Phase 7 row; supervised playtest passed 2026-12-24; native non-headless check added (`tests/run_native.sh`: real GPU renderer, keyboard-started new game, every map rendered, real-GPU FPS, device-level audio; 26/26) | done |
| Title audio fix: quitting to the title keeps the current music cue but fades out room ambience (owner's fire and rain, etc.) and the night unease layer; `Audio.enter_title()`/`enter_game()`, measured and state-asserted in `tests/e2e/audio.mjs` section G | built |

## Cloud saves (standalone web pilot)
| Feature | Status |
|---|---|
| Firebase Spark backend: Hosting, passwordless email-link Auth, Firestore one slot per verified pilot account; previous snapshot preserved; revision-checked transactions with idempotent retry | built and emulator-tested (`tests/firebase/*.test.mjs`); not yet provisioned/deployed |
| Existing-save flow: signed-out JSON import stays guest; after sign-in explicit Upload this device's save; fresh-browser sign-in and Continue; conflict choice shows both days; signed-in import asks before replacing; invalid/cancel leaves saves unchanged | built; Chromium and Firefox browser flows pass (`tests/e2e/cloud_saves.mjs`); WebKit flow awaits system `libicu74` or CI |
| Sync safety: account-scoped IndexedDB cache after verified identity, Web Lock one-writer guard, coalesced checkpoints, manual flush, backoff retry, offline durable/memory labels, conflict re-read, sign-out warning, JSON export | built; deterministic rules tests and browser offline/competing-update steps pass |
| Pilot operations: rules/default-deny, `pilotAccess` enrollment/revoke, `tools/firebase_pilot.mjs` enroll/revoke/delete/status, `docs/CLOUD_SAVES_RUNBOOK.md` | built; provider project, rules and hosted synthetic smoke pending explicit provisioning authorization |

## Phase 8: native desktop (first slice: Steam Deck)
Goal: a native Linux build one player runs on a Steam Deck with its own controls. Ruling: status lives here (AGENTS.md names this file the status index); `docs/GAME_PLAN.md` Phase 8 keeps the full forward plan.
| Feature | Status |
|---|---|
| 8a Gamepad bindings for every gameplay action (left stick + D-pad movement with 0.2 deadzone, A interact, B cancel, L1 requests, R1 ledger); `ledger`/`requests` promoted from runtime registration into `project.godot`; `tools/audit_bindings.gd` (in `run_all.sh`) enforces keyboard + gamepad bindings and no conflicts | done |
| 8a Device-aware prompt glyphs (`scripts/core/glyphs.gd`): HUD shortcut labels, `[E]` interact prompt and the dialogue scroll hint follow the last input device; keyboard labels byte-identical to the pre-gamepad strings (e2e ui_audit asserts them); unit-tested in `tests/run.gd` | done |
| 8a Native check gamepad section: stick movement through the real input path, glyph flip, HUD relabel, L1/B request-board loop, return to keyboard labels (`tests/native_check.gd`) | done |
| 8a Linux export preset (single-file x86_64, embedded PCK, same exclusions as Web); export + headless and headed 1280x800 smoke runs of the binary error-free | done |
| Deck delivery: copy `build/linux/the-hollow-hotel.x86_64` to the Deck, add as a non-Steam game, play in Game Mode | todo (manual, on-device check pending) |
| Windows/macOS presets and packaging; portable-save import on native (file dialog, mouse-driven); Steam distribution decision | todo |

## Playtest follow-up (2026-12-31)
Plan: `/home/tim/.claude/plans/coming-out-of-the-rippling-hanrahan.md`; notes and triage: `docs/playtests/2026-12-31-tim.md`.
| Feature | Status |
|---|---|
| Leaving the lighthouse returns you to the lighthouse door on the shore (Maps5.spawn_from seafront case); `test_spawn_from` | built |
| Morning checkout waits for the wake-up knock: the bill cannot be settled while a 07:00–09:00 wake request is open, the lobby "(leaving)" actor waits until 09:00, the toast gives the guest's first missed line, and the room shows the full authored `missed` line when the knock goes unanswered | built |
| Slot 2 falls back to returning regulars once Room 107 is open; ledger explains that a second guest needs the west wing and names tomorrow's second arrival | built |
| Recurring Market Day (`Calendar.is_market_day`, days 5, 12, 19, 26 of each season — clear of the lantern, long night and spring reopening festivals): stalls and two vendors in the square 09:00–close, finds bought at twice Nell's price, a half-price deal rotating daily from the antique stock, one line of gossip a day, and a once-a-day shift at the Hollow's own stall (+20 coins); day-start note on waking; generated stall and vendor art | built |
| Morning town life: cafe (3) and square (2) tables with 1–3 seated patrons 09:00–13:00 derived from the day (nothing saved, nothing migrated) each with a once-a-day line; villagers Mira Todd (square), Bram Cotter (harbour, passes on the day's rumour) and June Hale (shore) on 07:00–13:00 rounds; Tilly, Lucien and Rowan rotate 3–4 lines of small talk by day | built |
| Visible staff: with Hettie hired, the rooms she tidied at day start show her tidying them 07:00–10:00 (she has a line; `Staff.tidying`, `Staff.tidy_rooms`); no Hettie when she is not hired or after 10:00 | built |
| Tests: rules 3910 pass (market days/trade, townsfolk mornings, shop talk rotation, wake/checkout gates, slot-2 regulars, slot-2 income budget over a week of two-guest days, Hettie's visible tidy, spawn_from); reachability (including market-day and ordinary-morning town, harbour/shore morning villagers and Hettie's tidy room), spots, textures, art and audio checks pass headless. Browser e2e green: new `tests/e2e/morning.mjs` (lighthouse exit spawn, Market Day stalls/deal/gossip/hotel stall, cafe and square patrons, before-09:00 square) and `tests/e2e/wake.mjs` (Theo's checkout morning: lobby actor waits for the knock, knock then settle; missed knock gives the short toast and the full line in the room), plus `haunt.mjs`, `responsive.mjs`, `audio.mjs`, `fps.mjs` (60.0 avg) and the full 3-day `playthrough.mjs`. | built (automated) |

## Known gaps
- **S3 music ear checks await Tim.** All six cues are now shipped from Tim's Reaper performances, mixed/mastered here as final mono Vorbis game masters (provenance in `tools/audio_sources/*_reaper_master.json` and `night_base_reaper.json`): `music_day.ogg` -18.1 LUFS/-1.4 dBTP 75.79 s (approved `hotel_day` loop); `music_night.ogg` -20.1/-2.3 67.92 s (from his two `night_base` stems); `music_night_unease.ogg` -24.0/-9.5 37.92 s (52 bpm, 8-bar 4/4 draft; the rendered loops are not phase-locked); `music_waltz.ogg` -18.5/-1.1 54.33 s (true 3/4 unfinished); `music_memory.ogg` -20.0/-2.7 36.57 s; `music_waltz_complete.ogg` -18.0/-1.8 62.99 s (true 3/4 completed, non-looping with a clean ending). `data/audio.json` has no `pending` entries, `tools/validate_audio.py` passes (112 files, 2.94 MB, 90 MB decoded at worst against the 3 MB/96 MB budgets), and `tools/validate_midi.py` passes all seven drafts (`waltz`/`waltz_complete` 3/4, rest 4/4). **Next:** Tim's ear checks on the six masters (listening checklist, section 11); no synthesized music is substituted, and S3 code/tests are complete.
- **S3 P2, accepted as cut by Tim on 2026-12-22** (P2 is the first thing to cut; all P1 place rows are built): `kitchen_bustle`, `festival_murmur`, `cat_purr`, `camera_shutter`, `ledger_sign`, `bed_made`, `furniture_place`, `gift`, `letter`, `kettle`, `applause`, `ceremony_bells`, `morning`, `step_carpet`, `step_sand`, `step_stairs`, `door_locked`, `tide_rise`, `hollow_presence`, luggage/bottle-cork/beach-find sound, and the P2 interface sounds (`ui_move`, `ui_confirm`, `ui_back`, `denied`, `toast`, `purchase`). The P2 shop/kitchen/large-room/draught beds, season layers, `rain_outdoor`/`storm`, pages and ledger are built.
- All story text, portraits and place art are first drafts. Aseprite sources cover the 6b cast, 6c exteriors and 6e interiors; generated draft art (including the three 6e mystery casts/memories and older backgrounds/props) is listed in `assets/ASSETS.md` and awaits review. The music is Tim's Reaper performances (both waltz versions shipped), awaiting his ear checks.
- The browser total-loop (`tests/e2e/fullgame.mjs`, about 40 minutes under software GL) plays all four routes key by key but takes six logged time shortcuts (coins, affinities, arrivals) because the real calendar would need weeks of game days. `tests/e2e/phase5b.mjs` covers, from prepared saves, Adrian's and Morgan's invitation, date and seasonal dates (winter and summer), Isolde staying, and the Open the House and Let It Rest legacies. Isolde's spring date, vow and vow ceremony are also played in the browser.
- Guided walks are simple (walk to a marked spot); only Ambrose's corridor has the full lamps-and-silhouette dread.
- Morgan's lighthouse ceremony plays on the seafront map with no dedicated art. Seasonal tint is a light wash outdoors only.
- Touch controls and native/mobile builds (Phases 8-9); gamepad and the Linux build are done (Phase 8 first slice above), but the on-device Steam Deck session is still unverified. Save export/import pickers are browser-verified in Chromium by `tests/e2e/phase6f.mjs`, including cancel and invalid-file feedback; Firefox/WebKit smoke and playthrough run sound-on. Human release gates still open: Tim's ear checks on the six masters, Safari by hand on the M1 MacBook, a real-GPU `fps.mjs --gpu` run, a restricted itch.io page, and the playtester's fresh run from the hosted build.
- Phase 7 playtest follow-up notes (accepted, non-blocking): review whether "Look in your satchel" belongs in the pause menu, and consider a deeper visual polish pass for the title and menus.
