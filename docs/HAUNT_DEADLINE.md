# Haunting nights and the 01:00 deadline

> **Update (2026-12-21, 6c):** Tim moved the warning from 23:30 to **23:00** (`Balance.HAUNT_WARN := 1380`), because the walk from the far Shore takes 89 of the 90 minutes that 23:30 left. It now leaves 120. The caption is "[A clock somewhere strikes eleven]". Sections 1-7 keep the original 23:30 analysis.

**Status:** built (6a follow-up, branch `phase6a`, PR #2). Option (c) below shipped as described in `PHASE6_PLAN.md` section 1.11: the `walked` resume fix, `Haunting.pending_tonight`, night and daytime objectives, the 23:30 `late` event, a cue sound and caption for every haunting, the morning miss toast, the Room 103 guard, and `objective` plus `caption` in the `window.__hh` feed. `SAVE_VERSION` stays 4. The sections below keep the original analysis; section 4 ends with the measured numbers.

## Recommendation (short)

Keep the deadline, make it **soft**: option (c).

- The night still ends at 01:00 and the player dozes off as now.
- At **23:30** a pending haunting gives one gentle warning (sound, caption, toast, HUD clock tint).
- A missed haunting **loses nothing**. Its `tonight` cue clears, its stage, clues and relics stay, and it returns at the next 21:00. The morning after a miss, a toast says so.
- Before any of this, fix the **existing soft-lock** found while tracing: the piano and the dumbwaiter cannot be resumed from stage `walked` (below). That's a bug today, with or without a deadline.
- No save format change. `Balance.SAVE_VERSION` stays 4.

Why: the deadline only spends time the player spends walking, since every set piece stops the clock. The longest walk to a haunting is about a fifth of the night. A miss already costs no progress, so what's missing is **telling the player**, not more time.

## 1. Should a haunting night have a deadline?

**For a deadline**
- `GAME_PLAN.md` §3 already describes one: "night for supernatural events" and "Authored ghost events have repeatable windows until completed". A window that repeats every night until done is exactly that.
- "The clock never runs while the player can't act" (`PHASE6_PLAN.md` §1.3) holds. Dialogue, the memory, the corridor, the undercroft, guided walks and map fades all stop the clock (`scripts/hotel.gd:355`). The deadline can't cut off a set piece; only free movement uses the night.
- "Haunting nights never require standing about" (`PHASE6_PLAN.md` §1.4) is about resting to 21:00, and that stays true. Freezing the clock instead would put the waiting back: the night would last until the player acts.
- The running clock is the playtest response (D-016). Each exception weakens it. Night content also needs time to pass: the waiting guest leaves at 22:00, the festival shops close at 23:00, Ambrose and Isolde follow schedules.
- Tone: a gothic night with an hour that matters is a small, safe tension, as long as missing it is harmless.

**Against a hard, silent deadline (as built)**
- §3 says time gives structure "without forcing speedrunning". A haunting that silently disappears at 01:00 reads as failing, even though nothing is lost.
- Accessibility: slow movers and players who step away with the window focused (the clock keeps running) lose the night without warning. The Phase 5 hauntings announce themselves with a 5-second toast only: no sound and no objective line.
- After a miss, the player who doesn't know about the armchair waits a whole day (12.6 real minutes, or 25 Relaxed) for the next try.

**Verdict:** a deadline is fine if it is announced, forgiving and can never soft-lock. Those three things are what option (c) adds.

## 2. What happens on a miss today (traced)

At 01:00 `Clock.jump` fires `doze` → `GameState.doze_off()` → `sleep()` (`scripts/core/game_state.gd:305-331`) → `_start_day()` (`:111-133`).

| State | On a miss | Lost? |
|---|---|---|
| `haunt_tonight` (Eleanor) | cleared by `_start_day` (`:127`). Re-set at the next 21:00 while `haunt_ready()` (`:187`, `:281-283`) | no |
| `memory_stage` | `active` → `none` in `sleep()` (`:325`). It can't be `active` at 01:00 anyway, as the clock is stopped in `memory_103`. Clues are kept | no |
| Porter `tonight` | cleared by `Haunting.clear_tonight` (`scripts/core/haunting.gd:36`); re-set at 21:00 while `Porter.unlocked` (`porter.gd:8`) | no |
| Porter stage | kept. `active` restarts the corridor walk; `walked` puts Ambrose at the cellar door (`maps.gd:156`, `hotel.gd:1010`) | no |
| piano, dumbwaiter, well, landing `tonight` | cleared; re-armed by `Haunting.on_night` (`haunting.gd:26`) while unlocked and unresolved | no |
| their stages, clues, relics | untouched by `sleep()` | no |
| cash, items, stays | untouched (`test_doze_off_no_loss`) | no |

**Catch-up already works** for every haunting except one case, and the player can retry within seconds: they wake in the owner's quarters, next to the armchair that rests until 21:00.

**Soft-locks and stalls found**
1. **Piano and dumbwaiter stuck at `walked` (real, pre-existing, blocks the endgame).** `reach_end` runs inside the dialogue chain (`piano_waltz_7`, `dumb_walk_5`), *before* the choice. `piano_choice` offers "Step back into the hall." and `dumb_choice` offers "Not yet." (the content contract asks for these). Both leave the stage `walked`. But `Flows5.piano()` (`flows5.gd:83`), `Flows5.dumbwaiter()` (`:305`) and the `eleanor_piano` prop (`maps_p5.gd:86`) only accept `none`/`active`. The haunting never offers its choice again, the dumbwaiter never unlocks (it needs piano `resolved`), and `Endgame.missing_clues` keeps `clue_dumbwaiter` and `clue_well` forever. Not caused by the deadline, but it is exactly a "resume on a later night" failure. Well and landing have no non-resolving choice, and the Porter handles `walked`.
2. **Room 103 occupied.** `haunt_tonight` is set, but `can_enter_memory()` needs 103 vacant (`:193`). A guest can't be moved at night, so the haunting is lost for that night only. Stays last one night, so 103 is free (dirty is fine) the next night. Nothing is locked. The objective "Room 103 must be empty for Eleanor to appear." gives the player no way forward that night; it should say "tomorrow night".
3. **Concierge filling 103 (edge case).** `Staff.evening` (`staff.gd:56`) seats waiting guests in any ready room at 17:00, including 103. With three stars before Eleanor is resolved (possible: 101, 103 and 105 open, plus a satisfied guest), Miss Finch could fill 103 every evening. Guard it.
4. **Unlocking after 21:00.** `tonight` is decided only at the 21:00 event. A photo placed at 22:00 waits for the next night. The objective says "Visit Room 103 at 21:00", so that's honest. Leave it.
5. No quest or date depends on a haunting happening on one particular night. Isolde's landing needs her introduced, not present. Seasonal deadlines belong to romance (`Rel.season_*`), not to hauntings.

## 3. Options compared

| | (a) Hard deadline, as built | (b) Night waits while a haunting is pending | (c) Soft deadline: 23:30 cue + catch-up **(recommended)** | (d) Deadline scales with a setting |
|---|---|---|---|---|
| Player experience | Silent cutoff; P5 cues easy to miss | No pressure, but time looks broken (the clock stops at e.g. 21:40 with nothing open) | One clear warning, a calm night, a clear "it will return" | Relaxed already doubles the night (5.6 min); a separate "haunt grace" adds a setting few need |
| On a miss | Re-arms next night, but the player isn't told; piano/dumbwaiter `walked` soft-lock | Can't miss without going to bed; but Eleanor with 103 occupied freezes the night (needs an exemption) | Re-arms next night, a morning toast says so; soft-lock fixed | Same as (a) or (c) |
| Code | none | `hotel.gd:_tick_clock` gate + a scene-free `Haunting.pending_tonight()` + exemptions for blocked hauntings; 22:00/23:00 events stall | `Clock.EVENTS` + `Balance.HAUNT_WARN`, `on_clock_event`, `objective()`, `sleep()` result, `_play_clock_cue`, HUD tint, flows5 resume fix, `Staff.evening` guard | `settings` key + menu row in `hotel.gd:_menu`, speed lookup in `_tick_clock` |
| Save impact | none | none (derived) | none: `late` lives in `fired_today` (already `Array[String]`); reload skips past events (`clock.gd:44`) | new `settings` key, defaulted by `DEFAULT_SETTINGS` merge; no bump needed |
| Tests | existing | pause tests + exemptions | section 6 | setting round trip, cadence ratio in `phase6a.mjs` |

(b) is worth keeping in reserve as an **accessibility toggle** ("Night waits for ghosts", default off) if the playtester still misses hauntings after (c). (d) is already covered by Relaxed, since the warning time and the night both scale with clock speed.

## 4. Is 2.8 minutes enough?

The night is 240 game minutes: 168 s at Normal, 336 s at Relaxed. Only free movement spends it.

**Set pieces (clock stopped):** reading time at about 180 words a minute.

| Haunting | Dialogue | Reading time | Clock-free walk | Game minutes spent |
|---|---|---|---|---|
| Eleanor (mirror, memory) | 145 words + the letter | ~1-1.5 min + exploring the memory | `memory_103` paused | 0 (asserted by `haunt.mjs`) |
| Porter (corridor) | 327 | ~2 min | 560 px corridor, paused | 0 |
| Piano | 523 | ~3 min | none | 0 |
| Dumbwaiter | 352 | ~2 min | 220 px `walk_gate` | 0 |
| Well | 266 | ~1.5 min | 170 px `walk_gate` | 0 |
| Landing | 438 | ~2.5 min | 250 px `walk_gate` | 0 |

The piano's reading time alone is longer than the whole night, so stopping the clock during set pieces is essential; it's already there (`hotel.gd:355`, `flows5.gd:16`).

**Getting there (clock running):** player speed is 90 px/s (`player.gd:6`), maps are 640 px wide, and doors fade with the clock stopped. Horizontal path lengths, from the doors' and props' positions in `maps.gd`/`maps_p5.gd`:

| Haunting | From the owner's armchair | From the far end of the seafront (worst) |
|---|---|---|
| Porter (cupboard) | ~980 px, 11 s, 16 game min | ~1,600 px, 18 s, 25 min |
| Eleanor (Room 103 mirror) | ~1,340 px, 15 s, 21 min | ~1,470 px, 16 s, 23 min |
| Piano | ~1,170 px, 13 s, 19 min | ~1,300 px, 15 s, 21 min |
| Dumbwaiter | ~1,380 px, 15 s, 22 min | ~1,500 px, 17 s, 24 min |
| Well | ~1,500 px, 17 s, 24 min | ~1,620 px, 18 s, 26 min |
| Landing (longest) | ~2,300 px, 26 s, 36 min | ~2,560 px, 28 s, **41 min** |

Add ~25% for vertical moves and imperfect paths: the worst case is about **35 s, or 50 game minutes**, a fifth of the night at Normal and a tenth at Relaxed. Clearing Room 103 isn't possible at night at any speed (see §2.2). These are estimates from code; the measurements below replace them.

**Measured (`tests/e2e/haunt.mjs`, part D, real keyboard, real clock, Normal speed).** The bot holds the move keys down like a player and uses the real doors, which fade with the clock stopped.

| Measurement | Result |
|---|---|
| Worst-case night walk: owner's armchair to the west wing landing (owner → lobby → Grand Hall → courtyard → west wing → landing) | **about 59-61 game minutes, 43 s real** at Normal. A quarter of the 240-minute night, and inside the 90 minutes the 23:30 warning leaves (the estimate above was 50) |
| Longest haunting through the real UI: the landing, walk-gate and Isolde's choice | about 47 s real and **1 game minute** (the clock is stopped in dialogue and the guided walk; the 1 is the tick at the first keypress) |
| 23:30 → 01:00 with nothing pending (`phase6a.mjs`) | 63 s real, 703 ms per game minute against a measured 718 ms Normal cadence |
| Eleanor's mirror → `memory_103` (`haunt.mjs`) | the clock does not move for 2.3 s inside the memory |
| **Re-measured in 6c** (`haunt.mjs` D1): owner's armchair to the west wing landing | 63 game minutes, 45.4 s real |
| **New worst case in 6c** (`phase6c.mjs` F): the far end of the Shore to the west wing landing (Shore → Harbour → square → hotel → Grand Hall → courtyard → west wing → landing) | **89-90 game minutes, 64.3 s real**. The old 23:30 warning left 90 minutes, a margin of one. The 23:00 warning leaves 120, a margin of 31 game minutes (about 22 s at Normal). |

The estimates above were about 20% optimistic because the real route has doors, fades, a lane change in each room and the bot's polling; the margin is still comfortable. The piano's 523 words are the longest haunting by reading time, but its cost in game time is zero like the others.

**So:** time is not the problem; attention is. A warning at 23:30 leaves 90 game minutes (63 s Normal, 126 s Relaxed), almost double the worst-case route inside the hotel. Since 6c the Shore is the far end of the map and the margin from there is one game minute at Normal; Relaxed doubles the real time but not the game minutes. Tim therefore moved the warning to 23:00 (`Balance.HAUNT_WARN`), which leaves 120 game minutes (84 s Normal, 168 s Relaxed).

## 5. What tells the player a deadline exists

**Today**
- Eleanor: bell + shake + `haunt_bell` dialogue at 21:00 (`hotel.gd:485`); objective "Something is wrong in Room 103. Check the mirror."
- Porter: creak sound + caption + toast (`hotel.gd:489`); objective line (`porter.gd:56`).
- Piano, dumbwaiter, well, landing: **a 5-second toast only**, and no objective line. After Eleanor, `Rel.objective` takes the slot (`game_state.gd:216`).
- The HUD clock shows the time and a moon icon. Nothing says 01:00 matters. Open requests outrank the haunting objective at night.

**Proposed**
- 21:00: every night cue gets a sound and caption (reuse `bell`/`creak` at low volume), not just Eleanor and the Porter.
- Objective at night, above requests: "A piano is playing in the ballroom. Go before 01:00." (one line per haunting, from data: add `objective` to each `content.json` haunting).
- 23:30, only if something is pending: soft clock-chime sound, caption "[A clock somewhere strikes half past eleven]", toast "The night is getting on. The piano won't play past one." HUD clock text turns amber (`hud.gd:87`) until 01:00.
- Morning after a miss: toast after "You wake in your own bed…": "The piano played to an empty ballroom. It will try again tonight." The daytime objective says "Tonight from 21:00: the ballroom piano."
- Room 103 occupied: "Room 103 is occupied tonight. Keep it free and Eleanor will come tomorrow night."

## 6. Implementation tasks (in order)

1. **Resume from `walked`** (bug fix, first). Add scene-free `Haunting.resume_point(s, id) -> String` (`"open"`, `"choice"` or `""`). In `flows5.gd` `piano()` and `dumbwaiter()` and in `maps_p5.gd:86`, accept `walked` and jump straight to `piano_choice` / `dumb_choice`. GAME_PLAN §3: "An interrupted story event resumes from a valid checkpoint."
2. **`Haunting.pending_tonight(s) -> Array[String]`** (scene-free): Eleanor (`haunt_tonight` and not resolved), the Porter (`Porter.tonight`), and every generic haunting with `Haunting.tonight`. Feeds tasks 3-6.
3. **Objective:** in `GameState.objective()`, at night a pending haunting outranks requests. Add the occupied-103 wording. Add a daytime "Tonight from 21:00" line for unlocked hauntings. Text comes from a new `objective` field per haunting in `data/content.json`.
4. **23:30 event:** `Balance.HAUNT_WARN := 1410`; add `[Balance.HAUNT_WARN, "late"]` to `Clock.EVENTS` (keep it time-sorted, after `festival_shop_close`). `on_clock_event("late")` returns a note only when `pending_tonight` is non-empty. In `hotel.gd`, `_has_clock_cue`/`_play_clock_cue` play the chime and caption. HUD amber tint while pending and `minute >= HAUNT_WARN`.
5. **21:00 sound for Phase 5 cues** in `_play_clock_cue` (today only Eleanor and the Porter get one).
6. **Miss note:** `sleep()` computes `pending_tonight` before `_start_day()` and returns `missed: [...]`; `hotel.gd:_doze_off` (and the bed) show the morning toast. Not saved.
7. **Guard Room 103:** `Staff.evening` skips `room_103` while `haunt_ready()`.
8. **E2E feed:** add `objective` and the current caption to the `window.__hh` feed (`game.gd:85`) so tests can read them.
9. **Docs:** `PHASE6_PLAN.md` §1.2 (23:30 row) and §1.4 (miss rule), `PHASE6_PLAN.md` §9 decision 12 (already added; promote to a `GAME_PLAN.md` D-017 row once Tim approves), `FEATURES.md`.

No `SAVE_VERSION` bump and no `SaveManager.migrate` step: nothing new is stored. A v4 save loaded after 23:30 won't replay `late` (`clock.gd:44`); `test_clock_reload_no_refire` covers it.

## 7. Tests to add

**`tests/run.gd`** (add each to `_initialize`):
- `test_haunt_miss_keeps_progress`: for Eleanor, the Porter and each generic haunting: arm at 21:00, `Clock.jump` to `DAY_END`. Day +1, `tonight` false, stage, clues, relics and cash unchanged. Jump to `NIGHT_START`: `tonight` true again.
- `test_haunt_resume_walked`: piano and dumbwaiter at `walked` → `resume_point` is `"choice"` the same night and the next; `choose` then resolves and the dumbwaiter unlocks.
- `test_haunt_late_warning`: `late` fires once at 23:30, notes only when something is pending, silent after resolving, not refired on reload; `fired_today` stays time-ordered.
- `test_haunt_objective_tonight`: the objective names the place and "01:00" for each pending haunting and outranks an open request at night; the daytime line appears after a miss.
- `test_room_103_occupied_waits`: a guest in 103 → `haunt_tonight` true, `can_enter_memory` false, objective says tomorrow; after sleep and checkout, next night `can_enter_memory` true.
- `test_concierge_skips_103`: with the concierge on duty and `haunt_ready()`, the waiting guest goes to another ready room, or waits.
- `test_sleep_reports_missed`: `sleep()` returns the pending ids; an empty list when all are resolved.

**`tests/e2e/haunt.mjs`:** add a second pass on the night-2 save. Seed `minute: 1400` and assert the 23:30 caption and toast. Seed `1496`, doze, assert the morning toast, Tab to night and assert `haunt_tonight` with the mirror still opening `memory_103` (catch-up works through the real UI).

**`tests/e2e/phase6a.mjs`:** in the existing late-doze segment (no haunting pending), assert **no** 23:30 cue. Add a check that `1410 → 1500` takes about `90 × normalCadence` ms.

**`tests/e2e/fullgame.mjs`:** at the piano, choose "Step back into the hall." first, re-interact and assert the choice is offered (resume from `walked`). Around every haunting flow, assert `minute` is unchanged from the first `E` to the end of the choice, which proves the §4 claim that set pieces cost no game time.
