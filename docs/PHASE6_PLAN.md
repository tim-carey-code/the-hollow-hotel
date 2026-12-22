# Phase 6 plan: "Word Gets Out"
Status: APPROVED by Tim (2026-12-20). Every recommended default in section 9 stands unless Tim amends it. Build starts with slice 6a. All new characters, names, stories and numbers are working proposals, to be tuned by play and rewritten by Tim where they are dialogue.

**Already decided by Tim:**
- (a) **One Phase 6.** It does the playtest work first and ends with the desktop browser release (the original Phase 6 in `docs/GAME_PLAN.md`). Native desktop and mobile stay Phases 7 and 8.
- (b) **Art.** Claude draws in **Aseprite** through an MCP server (diivi/aseprite-mcp), and Tim can open the same files and touch them up by hand.
- (c) **Setting.** **Hollowwick is an island**, and the town is on it with the hotel. Guests cross from the mainland by boat.
- (d) **Meeting the boat is optional.**
- (e) **Guests come because of the stories.** Each story the player resolves spreads on the mainland and brings new kinds of guests.
- (f) **The seafront gets** beachcombing, a lighthouse mystery, a harbour stall, tides and the ferry.
- (g) **The guest loop gets** more guests and requests, returning-guest stories, a request board, and more mysteries in Eleanor's style.
- (h) **Time runs by itself**, as in Stardew Valley, instead of the player pressing Tab.

## Why this phase: the first outside playtest (2026-12-20)
Tim's partner played the browser build from a fresh start.
- **What she loved:** running errands for guests, and the mystery of Eleanor in Room 103.
- **What fell flat:** everything in this table.

| Finding | Cause in the code |
|---|---|
| Moving time on is a chore | The day is four phases that the player advances with Tab (`GameState.advance_phase`, `scripts/core/game_state.gd`). About 40 code sites read `s.phase`. |
| The characters all look the same | All 20 character sheets come from one `character()` in `tools/gen_art.py`, which swaps 4 colours on one 16 px-wide body. Pip is the same human body drawn in black (`cat()`). "The Hollow" reuses `char_ambrose` (`scripts/world/maps_p5.gd`). There are no dialogue portraits (`scripts/ui/dialogue_box.gd`). |
| The ghost doesn't look like a ghost | Eleanor is that body in teal, with alpha 0.8 and a 2 px bob (`scripts/hotel.gd`, `_rebuild_props`). She wears shoes. The project has no shaders. |
| The graphics need an upgrade | Every background is one striped wall, planks and a rug, so rooms are about 60% bare floor. Nothing casts a shadow. The UI is a flat default panel. |
| Not much to do at the seafront | It opens from the square on day 1 and holds only a door and Morgan's tripod. The tripod does something only during Morgan's quest. |
| (loved) Guest errands | There are 4 pool guests, each with one fixed request (a candle or tea, both from the lobby), and one request per stay. Everything has been seen by day 4. |

## The idea in one paragraph
Hollowwick is a small island a ferry ride from the mainland, and the hotel sits on its cliff above the town. On the storm night the crossing stopped: nobody could leave, and nobody who was expected could arrive. Now the boat comes every afternoon, and the people on it have heard things. A lady in Room 103 waited forty years for a letter. The night porter still does his rounds. A piano plays itself at midnight. **Every story the player resolves becomes a rumour on the mainland, and rumours fill rooms.** Phase 6 makes the day run like a real day. It gives every face its own shape and makes the dead look like light. It opens the harbour and the shore, deepens the errands the playtester loved, and adds three more mysteries in Eleanor's mould. Then it opens the doors for the season: the first public browser release.

## New cast
| Who | Role |
|---|---|
| **Nell Garrick** | The fisher who runs the harbour stall. Dry, weathered and kind. Sells fish, buys beach finds, and gives one line of island gossip a day. As a girl she knew the lighthouse keeper. |
| **Edwin "Ned" Reed** | The lighthouse keeper on the storm night (Morgan's great-uncle; his plaque already exists in `seafront_intro`). Appears only as an echo in the Keeper's Count. |
| **Bramble** | A storm-night guest's spaniel, and the ghost of Room 107. |
| **Winifred Ashby** | Bramble's owner. In the chaos of the storm-night morning she left on the first boat without him. Appears in letters and in the memory. |
| **The Great Lazenby** (Ernest Lazenby) | A stage conjuror booked for the Lantern Ball, and the ghost of Room 111. |
| **Eight new guests** | Section 4.4. Two of them are returning-story guests from day 1. |
| The harbour boy | Offstage. Carries up luggage nobody else fetched. |

## Intensity and pacing across Phase 6
The plan's mix stays about 70% cozy, 20% mystery and 10% horror. Phase 6 has **no intensity-4 moment**; the basement stays the game's peak.

| Slice | Beat | Intensity | Where |
|---|---|---|---|
| 6b | Eleanor's new entrance: she fades in, and her reflection stands behind you in the mirror | 3 (existing beat, new look) | Room 103 |
| 6c | At night at low tide, a lit opening shows in the cliff under the hotel | 2 | Shore |
| 6c | Messages in bottles | 1 → 2 | Shore |
| 6d | Returning-guest stories | 1 | Hotel |
| 6e | The lighthouse lamp turns by itself, and its beam finds the storm-night boat that never sailed | 3 | Lighthouse |
| 6e | Scratching at Room 107's door at night; Pip won't go in | 2 → 3 | West wing |
| 6e | Playing cards turn up where nobody put them | 2 → 3 | Hotel |

---

## 1. The running clock (6a)

### 1.1 Rules (new `scripts/core/clock.gd`, `class_name Clock`, scene-free)
- **The clock:** `GameState.minute` holds minutes since midnight, from 420 (07:00) to 1500 (01:00). The day runs **07:00 → 01:00** at **10 game minutes per 7 real seconds** (Stardew Valley's rate), which is about 12.6 real minutes a day. That's in line with the plan's 10-12 minutes per day. Constants live in `Balance`: `DAY_START := 420`, `DAY_END := 1500`, `SECONDS_PER_GAME_MINUTE := 0.7`.
- **Phases:** Morning 07:00-12:00, Afternoon 12:00-17:00, Evening 17:00-21:00, Night 21:00-01:00. They are **derived** from `minute`.
  - `phase` becomes a property. Its getter returns the phase for the current minute, so every existing read of `s.phase`, `Balance.EVENING`, `Balance.NIGHT` and `is_night()` keeps working.
  - Its setter jumps the clock to that phase's start, through `Clock.jump`, so events still fire in order. Tests and `tests/make_save.gd` that set `g.phase` keep working.
- **Ticking:** `Clock.tick(s, minutes)` advances time and fires every timed event whose time is crossed, in time order, **once per day**. Fired ids go into `GameState.fired_today`, which is saved and cleared by `_start_day`. Both the scene's `_process` and the rest action call it.
- **Moving time in tests:** `advance_phase()` stays as "jump to the next phase start". The tests and the e2e Tab hook use it.

### 1.2 Timed events (one table; the times live in `Balance`)
| Time | Event | Replaces today's |
|---|---|---|
| 07:00 | Day starts (after sleeping) | phase 0 |
| 09:00 / 18:00 | Shops open and close. On the Lantern Festival day they stay open to 23:00 (promised in the Phase 5 plan but never built; 6a adds it). | `SHOP_NIGHT_PHASE` |
| 13:00 | The boat docks (from 6c) | none |
| 13:30 | Arriving guests reach the desk. The handler acts only on `status == "none"`. | `ARRIVAL_PHASE` in `advance_phase` |
| 17:00 | Evening begins. Miss Finch seats a waiting pool guest, and the festival note shows. | the `EVENING` branch of `advance_phase` |
| 21:00 | Night begins. Night cues fire (Eleanor, the Porter, `Haunting.on_night`), and in 6c unfetched luggage goes up. | the `NIGHT` branch |
| 22:00 | A guest still waiting gives up; candidates are rescheduled as today (`_guest_leaves`) | the `NIGHT` branch (was 21:00) |
| 23:00 | Late warning (`late`): only if a haunting is still pending tonight, a chime, caption and toast, and the HUD clock turns amber (section 1.11). | none |
| 01:00 | Doze off (section 1.4) | none |

Every handler is idempotent. Firing twice can't double anything, so the `fired_today` record is a second guard, not the only one.

### 1.3 When the clock stops
The clock stops for:
- dialogue and choices (`Game.ui_open > 0`),
- the ledger, menus and decor menus,
- map fades,
- every haunting and memory set piece (the corridor, the undercroft, guided walks),
- a hidden tab or an unfocused window (`NOTIFICATION_APPLICATION_FOCUS_OUT`, plus `visibilitychange` on the web).

This is the `GAME_PLAN.md` §3 rule. The clock never runs while the player can't act.

### 1.4 Ending the day, and resting
- **Sleep** in the owner's bed at any hour, as now. `sleep()` still settles the day exactly once (`last_settled_day`).
- **Doze off at 01:00.** Wherever the player is, the screen fades, `sleep()` runs, and they wake in the owner's quarters: *"You wake in your own bed. Someone put a blanket over you."* Nothing is lost: no coins, no items, no progress. A set piece can't be cut off, because the clock is stopped during one.
- **Rest** in the new armchair in the owner's quarters or on the new bench in the lobby. It offers "Rest until evening (17:00)" and "Rest until night (21:00)", each shown only while it lies ahead. Time runs through `Clock.tick` behind a fade, so every event fires in order, exactly as if the player had waited. Haunting nights never require standing about.
- **A missed haunting loses nothing.** If the night ends with a haunting still waiting, its `tonight` cue clears, its stage, clues and relics stay, and it returns at the next 21:00. A morning toast says so (section 1.11).

### 1.5 Clock speed (setting)
**Normal** is 0.7 s per game minute. **Relaxed** is 1.4 s, which makes days twice as long. It is stored in `settings.clock_speed` next to the existing accessibility settings.

### 1.6 Schedules
Where people are becomes data: `content.json` → `schedules: {npc_id: [{from: "09:00", to: "18:00", map, spot}]}`, read by `Clock.where(s, npc_id)`. In 6a it replaces the existing phase checks only:
- shopkeepers in their shops during opening hours,
- Ambrose on duty from 21:00 (`maps.gd`),
- staying candidates in the ballroom from 17:00 (`maps_p5.gd`),
- Isolde's night presence (`Rel.is_present`).

6c to 6e add Nell, the ferry and the new ghosts. People appear at their scheduled spot. Walking between maps is out of scope.

### 1.7 Daily limits stay daily
The errand, a candidate's talk and gift, afternoon tea, dinner service and the ballroom evening stay **once per day**, each within an hour window:
- tea 14:00-17:00,
- dinner 17:00-20:00,
- the ballroom 17:00-21:00.

Making time continuous doubles nothing.

### 1.8 HUD and input
- The HUD's "Advance (Tab)" button (`scripts/ui/hud.gd`) becomes a **clock**: the time, plus a sun, lamp or moon icon for the phase.
- **Tab** stays only as a test hook under `?e2e=1`, calling `advance_phase()`. `tests/e2e/playthrough.mjs` and `fullgame.mjs` (`tab()`, `advanceTo()`) keep working, with small edits where they expected an arrival at the start of the afternoon.

### 1.9 Save version 4
- **First** commit `save_v3_*` fixtures generated by `tests/make_save.gd` from the current build:
  - `save_v3_morning`,
  - `save_v3_waiting` (a guest waiting at the desk),
  - `save_v3_night_haunt` (Eleanor tonight),
  - `save_v3_midgame` (ballroom restored, Adrian met).
- Migration step `v < 4` in `SaveManager.migrate`:
  - `minute` is mapped from `phase`: Morning 480 (08:00), Afternoon 720, Evening 1020, Night 1260.
  - `fired_today` gets every event at or before that minute.
  - The `phase` key is removed.
  - `settings.clock_speed` defaults to `"normal"`.
- `Balance.SAVE_VERSION` becomes 4.

### 1.10 Tests (`tests/run.gd`)
- `test_clock_phase_from_minute`
- `test_clock_event_once`
- `test_clock_jump_in_order`
- `test_clock_reload_no_refire`
- `test_clock_paused`
- `test_doze_off_no_loss` (01:00 runs `sleep()` once, and cash, carrying, clues and stays are unchanged)
- `test_rest_same_as_wait`
- `test_daily_limits_hold`
- `test_migration_v3_v4` (on the real fixtures)
- `test_economy_soak` (a scripted diligent player reaches the basement gate between day 30 and day 45; the Phase 5 estimate was 32-40)
- the haunt-deadline tests in section 1.11

### 1.11 Haunting nights and the 01:00 deadline (6a follow-up)
Full analysis: `docs/HAUNT_DEADLINE.md`. The deadline stays, but it is **soft**: announced, forgiving and never a soft-lock.
- **The rule.** Only free walking spends the night (set pieces stop the clock), so the longest route to a haunting is about a fifth of the night. A miss already costs no progress; the gap was that the player wasn't told.
- **Warning.** `Balance.HAUNT_WARN := 1380` (23:00; it was 23:30 until 6c lengthened the longest walk) fires the timed event `late`. It speaks only while `Haunting.pending_tonight(s)` is non-empty: a chime, the caption "[A clock somewhere strikes eleven]", a toast ("The night is getting on. The piano won't play past one."), and the HUD clock turns amber until 01:00.
- **Night cues.** Every haunting's 21:00 cue gets a sound and caption (today only Eleanor and the Porter do), and the night objective names the place and "before 01:00", outranking open requests. Text lives in a new `objective` field per haunting in `content.json`.
- **On a miss.** `sleep()` returns `missed: [ids]`; the morning toast says "The piano played to an empty ballroom. It will try again tonight." and the daytime objective reads "Tonight from 21:00: the ballroom piano." Nothing is saved for this.
- **Room 103 occupied.** Eleanor waits for tomorrow night; the objective says so, and `Staff.evening` never seats a guest in 103 while `haunt_ready()`.
- **Resume bug fixed first.** Piano and dumbwaiter stages left at `walked` ("Step back into the hall." / "Not yet.") resume at their choice, through `Haunting.resume_point`. Without this a missed night could lock the endgame.
- **No save change.** `SAVE_VERSION` stays 4; `late` is recorded in `fired_today`.
- **Tests (`tests/run.gd`):** `test_haunt_miss_keeps_progress`, `test_haunt_resume_walked`, `test_haunt_late_warning`, `test_haunt_objective_tonight`, `test_room_103_occupied_waits`, `test_concierge_skips_103`, `test_sleep_reports_missed`.
- **Playwright:** `haunt.mjs` (23:00 warning, then a miss and a catch-up through the real UI), `phase6a.mjs` (no warning when nothing is pending; 23:00 → 01:00 takes about 120 × cadence), `fullgame.mjs` (the piano choice resumes after stepping back; `minute` is unchanged across each haunting).

---

## 2. Faces: the art pipeline and how the cast looks (6b)

### 2.1 Aseprite over MCP (Tim sets this up during 6a)
- **Install:**
  - Aseprite 1.3 or later (about $20, or compile it from source for personal use).
  - diivi/aseprite-mcp, following its README, with `ASEPRITE_PATH` set. Register it with `claude mcp add`.
- **Check:** Claude makes a test sprite with the project palette, draws, and exports it through `tools/export_art.py`.
- **Live editing (optional):** Aseprite Live MCP lets Tim watch the drawing as it happens.

### 2.2 The pipeline
| Piece | What |
|---|---|
| `art_src/hollow.gpl` | The palette, generated from `tools/pixel.py` `PAL`, which stays the single source of colours |
| `art_src/characters/<id>.aseprite` | **Indexed colour mode** with the project palette, so an off-palette pixel can't happen. Layers: body, outfit, hair, headwear, prop. Tags `down`, `left`, `right`, `up`, 4 frames each, 32x48 |
| `art_src/portraits/<id>.aseprite` | 64x64 busts, same palette |
| `tools/export_art.py` | Runs Aseprite's batch CLI: frames in tag order, a rows sheet 4 columns wide (exact flags checked against `aseprite --help`). Writes `assets/art/char_<id>.png` (128x192) and `portrait_<id>.png`. `--check` reports exports older than their source |
| `assets/art_manifest.json` | Per asset: source kind (`aseprite` or `generated`), source path, source hash |
| `tools/gen_art.py` | Skips every asset whose manifest source is Aseprite, so regenerating never overwrites drawn art |
| `tools/validate_art.py` | Existing checks (palette, 0/255 alpha, sizes) plus: portraits are 64x64, every named speaker has a portrait, every asset is in the manifest, and the **look-alike guard**. The guard compares the down-idle silhouette masks of every pair of `char_*` sheets and fails when two overlap by more than 90% |
| CI | Has no Aseprite. It keeps validating the committed PNGs, as now |

### 2.3 The style board (an approval gate)
Before the full set:
- the player, Vivienne and Eleanor (as a ghost), drawn at 32x48,
- their three portraits,
- one framed dialogue box.

The board is shown in game over the real lobby at 1x and 2x. Tim and the playtester approve it before the rest are drawn.

### 2.4 Character rules
- **Silhouette first:** each character must be recognisable as a solid black shape at 1x. Ways to differ:
  - height (40-46 px),
  - build (use the full 32 px width),
  - hair or headwear,
  - garment shape (long coat, dress, apron, waistcoat, cape),
  - one signature prop,
  - a primary colour no one else uses.
- **Finish:** a 1 px selective outline, and 3 tones per material lit from the top left.
- **Sheet format:** unchanged (4x4 at 32x48, bottom-centre feet), so `CharacterSprite` needs no change.

| Character | Visual identity (draft) |
|---|---|
| Player | Waistcoat, rolled sleeves, ring of owner's keys at the belt; deliberately neutral gender |
| Vivienne | Tall; black high-collared dress; updo with a pencil through it; manuscript under her arm |
| Adrian | Tousled hair, loosened cravat, long coat, rolled sheet music |
| Morgan | Short asymmetric hair, many-pocketed jacket, camera on a strap, scarf, boots |
| Isolde (spirit) | Gown of the storm-night era, drafting tube, hair pinned with a pencil |
| Eleanor (spirit) | Storm-night evening gown, a flower in her hair |
| Ambrose (spirit) | Porter's cap and coat, brass buttons, lantern |
| Lucien | Waistcoat, watch chain, jeweller's loupe on a headband |
| Rowan | Broad; tool apron, rolled sleeves, flat cap, a plank on the shoulder |
| Hettie | Stout; mob cap, apron, feather duster |
| Beatrice | Tiny and very old; immaculate concierge jacket, reservation book, half-moon glasses |
| Harold Pike | Tall and stooped; tweed; cane; spectacles |
| Margaret Soames | Short and round; knitted shawl, white bun, carpet bag |
| Oswin Tate | Top hat, burgundy frock coat, cravat, monocle; very upright |
| Clara Dunn | Wide-brimmed hat, cape, notebook |
| The barista | Apron and headscarf; gets a name (decision 7) |
| Nell Garrick (6c) | Oilskins, knitted cap, rope over one shoulder |
| Pip | **A real cat**: a quadruped drawn low in the same 4x4 sheet, so it plays with no code change |
| The Hollow | Not a person: a tall column of dark, rippling water-light (replaces the reused Ambrose sheet) |
| Honora's echo | An elderly woman holding a lamp |

### 2.5 The ghost look
- **Sprites:** spirits have no feet. The hem or coat tapers into a 3-4 px wisp. The walk cycle becomes a float with no leg swap, and the hair and hem drift between frames.
- **Shader:** new `assets/shaders/spectral.gdshader` (canvas_item; the Compatibility renderer supports it). It does five things:
  1. alpha about 0.65, fading to 0 over the bottom third,
  2. the sprite's brightness remapped onto the spectral ramp (`#5A8A86` → `#83C0BA` → `#F7F0E0`), so a ghost looks made of light, not like a teal person,
  3. a 1 px outer glow (alpha-blended in the shader; the additive part is the glow sprite below),
  4. a sub-pixel sideways shimmer,
  5. a slow pulse, switched off by "Reduce flashes".
- **Presence:** a soft glow sprite through the existing additive `Art.glow()`, plus at most 12 drifting motes (`CPUParticles2D`).
- **Entrances and exits:** a 1 s fade-in, and a dissolve into motes on leaving.
- **Mirror beat:** in Room 103, Eleanor's reflection appears in the mirror sprite, standing behind the player.
- **Wiring:** spirits are listed in `content.json` → `spirits`. `CharacterSprite.setup()` applies the shader to them, replacing the hard-coded `char_eleanor` check in `hotel.gd`.
- **Applies to:** Eleanor, Isolde, Ambrose's ghost, Honora's echo, the Hollow, the corridor silhouette (`_sil`), the player's echo in the undercroft, and the 6e ghosts (Ned, Bramble, Lazenby).

### 2.6 Portraits and readability
- **Portraits:** 64x64, one neutral expression each, for every named speaker (about 18 in 6b, plus each new character after that).
  - `DialogueBox` gets a portrait slot on the left. It is looked up from the speaker name (`Content.portrait_for(speaker)`), and narration shows none.
  - Below 400 px of window height the portrait hides, so the 844x390 check in `tests/e2e/responsive.mjs` still passes.
- **Drop shadows:** one shared ellipse texture under every actor and solid prop. Alpha is applied at runtime (the art rule "translucency is applied at runtime, not baked").
- **Frames:** the dialogue box gets a 9-slice parchment and dark-wood frame plus a name plate (`StyleBoxTexture` in `scripts/ui/ui_theme.gd`). The 6a HUD clock uses the same frame.

---

## 3. The Crossing: island, harbour and shore (6c)

### 3.1 The island, and the dialogue it changes
- **`GAME_PLAN.md`:** §1 and §5 say the hotel stands on the island's cliff above the island town, a ferry ride from the mainland. "A storm isolated Hollowwick" now means the crossing stopped.
- **The audit:** `grep -i -w "road\|roads\|train\|trains\|coach\|drive\|drove" data/*.json` found 20 lines when this plan was written: 19 in Adrian's and Vivienne's file and 1 in the endgame.
  - Trains on the mainland can stay, since Adrian tours by train.
  - "The drive" up to the hotel can stay.
  - Only lines about reaching the hotel or crossing to the island change.
  - Claude drafts each rewrite and Tim approves them before they're merged. The key ones:

| Where | Today | Becomes |
|---|---|---|
| Thomas's diary (Adrian's route) | "Road closed. Couldn't reach the Hollow." | "No boat tonight. Couldn't reach the Hollow." |
| Eleanor's letter | "the storm has closed the road" | "the storm has stopped the boats" |
| Eleanor in the undercroft echo | "He will come by the coast road." | "He will come on the last boat." |
| Adrian, committed | "every fourth day the train brings me home" | "every fourth day the boat brings me home" |
| The Long Night (`fest_long_night`) | "Snow has closed the coast road." | "Ice in the sound has stopped the ferry." |

"Coast road" stays wherever it means a road on the island itself.

### 3.2 Maps (`scripts/world/maps_p5.gd`)
The square's "Seafront" door becomes **Harbour**. The current one-screen seafront splits in two.

| Map | Holds |
|---|---|
| **Harbour** | The ferry quay (the boat is in from 13:00 until 09:00 the next morning), a board (today's arrivals and departures, and tide times), Nell's stall (07:00-15:00), the luggage trolley, the ferry's mailbag, the path to the Shore |
| **The Shore** | The tideline (finds), rock pools (low tide only), the lighthouse on the point (rusted shut until 6e), Edwin Reed's bench and plaque, Morgan's tripod spot, and at night at low tide the lit cave mouth under the hotel |

Morgan's seafront investigation and date venue move to the Shore (`scripts/world/flows5.gd`, the `seafront` step and venue). The Shore gives Morgan's lighthouse ceremony its own art, closing a `FEATURES.md` known gap.

### 3.3 The ferry (`scripts/core/ferry.gd`)
- Arriving guests come on the 13:00 boat and reach the desk at 13:30 (section 1.2). `assign_guest` doesn't change, and nobody has to meet the boat.
- **Luggage (optional):**
  - Each arriving guest's luggage waits on the quay trolley until 21:00.
  - Carrying it (hands) to the guest's room after check-in pays **+5** once, plus one line of their story.
  - It never touches affinity (Phase 4 rule: tips and prices never move a relationship).
  - At 21:00 the harbour boy takes up anything left, with no tip and no penalty.
- **No boat runs on the Long Night days** (winter 20-22). Only the stranded walk-in arrives, as now.
- **Departures:** checking out in the morning gives a line about the 09:00 boat. Flavour only.

### 3.4 The shore (`scripts/core/shore.gd`)
- **Tide (derived, no save field):** two highs and two lows a day on a 12-hour cycle, each day 50 minutes later than the one before. High water is at 07:00 on day 1. It counts as "low" within 2 hours of a low point. The HUD clock and the harbour board show the next change. [ASSUMPTION: a simplified tide; tune if it feels wrong]
- **Finds:**
  - 2 a day at fixed tideline spots, chosen deterministically from (day, season, tide), plus 1 in the rock pools at low tide.
  - Items: sea glass, cockle shell, driftwood and gull feather all year, plus a seasonal find each season:
    - autumn: a lantern scrap after the festival,
    - winter: a piece of amber,
    - spring: a gull's egg shell,
    - summer: a starfish.
  - Taken finds are recorded per day in `shore.taken`, so nothing comes back on reload.
- **Messages in bottles:**
  - 5 authored bottles on fixed days, each read once (`shore.bottles_read`) and never required.
  - Fragments of storm-night letters: some funny, some sad, and one that says "the lights have gone out up at the hotel".
- **Sell values:** sea glass 4, driftwood 3, shell 2, feather 2, seasonal finds 6. [ASSUMPTION]

### 3.5 The satchel
- Finds go into a **satchel** (`satchel: {item: count}`, at most 5 of each kind), separate from the player's one-item hands (`carrying`), so beachcombing never means walking back and forth with one shell.
- **Uses:** satchel items work in guest requests (6d) and as candidate gifts (Morgan likes sea glass, Isolde likes driftwood). They also sell to Nell or Lucien.
- **Never required:** no required clue depends on a find (`GAME_PLAN.md` decision D-007).

### 3.6 Nell's stall
- **Sells:** fish (6 coins, into the hands). Fresh fish used in the kitchen's fish dish adds +5 to that guest's dinner payment.
- **Buys:** finds, at the values in section 3.4.
- **Talks:** one line of gossip a day. From 6d these lines carry the rumours, and on her first meeting she mentions Ned.
- **Hours:** 07:00-15:00, from the schedule.

### 3.7 Save version 5
- **First** commit `save_v4_*` fixtures.
- New keys: `satchel: {}`, `shore: {day: 0, taken: [], bottles_read: []}`, and `arrival.luggage` / `arrival2.luggage` (`""`, `"quay"`, `"carried"` or `"sent"`).
- The migration fills these defaults.

### 3.8 Exterior art in Aseprite (D-013, widened 2026-12-21)
Exteriors are **authored in tiles inside Aseprite and exported as flat backgrounds** (option A, chosen by Tim on 2026-12-21). This is how tile-based pixel games build maps, but the runtime doesn't change: each map still shows one 640x360 `bg_<id>.png`. Whether interiors move to Godot `TileMapLayer` at runtime (option B, the original `GAME_PLAN.md` intent) is decided when 6e starts.

| Piece | What |
|---|---|
| `art_src/tiles/exterior.aseprite` | The exterior tileset, 16x16 tiles (two per 32-px world tile), indexed to the project palette: shingle, sand, wet-sand edge, sea and surf edge, cliff rock (faces, tops, corners), quay stone and planks, steps, railing, harbour wall, cobbles, town shopfronts, roofs and windows. Tested as a 3x3 repeat for seams. 6e's interiors tileset will sit beside it |
| `art_src/scenes/bg_<id>.aseprite` | One 640x360 indexed file per exterior. **Tilemap layers** (`ground`, `structures`, `tide`) are placed from the shared tileset. **Painted layers** (`sky`, `far` for the distant sea, mainland and skyline, and `detail` for hand-placed wear, highlights and anything that shouldn't look tiled) are drawn directly. `tools/draw_scenes.py` bootstraps a scene once, copying the tileset in and laying out a first map from the map's layout in `scripts/world/maps_p5.gd`. It refuses to overwrite an existing file without `--force`. Claude finishes it through the MCP, and Tim can rearrange tiles or repaint by hand |
| `art_src/props/<id>.aseprite` | Props that are interactable, animated or cast a shadow stay separate sprites rather than painted into the background: ferry (tag `smoke`, 2 frames), lighthouse, Nell's stall, harbour board and sign, rock pools, trolley (empty and full), mailbag, gulls (flap frames), Ned's bench, the cave mouth glow, bottles |
| `art_src/icons/<id>.aseprite` | 16x16 find icons |
| `tools/export_art.py` | Gains scenes, props and icons. A scene flattens to `assets/art/bg_<id>.png`. The `tide` layer exports the Shore's tide variants in whatever form the map code uses (two backgrounds or a high-water overlay), so a tide change only swaps a texture |

- **Placeholders while the gameplay is built:** `gen_art.py` drafts of the Harbour, Shore, town and props may stand in while the maps, interactions and tests are built, because they fix the layout (walkable ground, door and prop positions). Each drawn scene must keep that layout. Every draft is replaced before 6c is done.
- **Exterior style board (an approval gate):** `bg_harbour`, with the ferry, stall and Nell, shown in game at 1x and 2x beside the drawn cast. Tim approves it before the Shore and the town are drawn.
- **This slice:** `bg_harbour`, the Shore with its tide variants, and a redrawn `bg_town`. `bg_seafront` retires when the Harbour and Shore replace it. Any other exterior still generated goes to 6f.
- **Checks:** `validate_art.py` already covers palette, alpha, sizes and the manifest. Scenes add one check: an exported background is exactly 640x360 and fully opaque.

---

## 4. Every Guest Matters: requests, guests, stories (6d)

### 4.1 Refactor first
Move the desk, check-in, check-out and request flows out of `scripts/hotel.gd` (944 lines) into `scripts/world/flow_desk.gd`.
- This is a no-behaviour-change commit, verified by `tests/run_all.sh` and `playthrough.mjs`.
- It finishes part of the split that Phase 5 §1.5 planned.

### 4.2 The request catalogue
Requests become data: `content.json` → `requests: {id: {kind, item, text, source_hint, reward}}`. The rules live in `scripts/core/requests.gd`.

| Kind | Example | Rule |
|---|---|---|
| fetch | Tea, candle, pastry, library book, blanket (from the linen cupboard), fish, newspaper (off the ferry), or a satchel find | Carried in hands as now, or taken from the satchel |
| find | "I've lost my spectacles somewhere in the Grand Hall." | While the request is open, a findable prop appears at the request's **authored** spot. Never random |
| luggage | A trunk on the quay (section 3.3) | Optional; +5 |
| wake | "Knock for me at eight tomorrow?" | Done by knocking at their door 07:00-09:00 the next morning. Missed: no reward and a kind line ("I'd have slept through the end of the world"). No penalty |
| post | "Would you put this letter on the ferry?" | The harbour mailbag, while the boat is in (13:00-09:00) |
| recommend | "Where should I spend the afternoon?" | Answer in dialogue from what you know of the guest (their preference; the journal shows it). Right: reward. Wrong: a gentle hint, and they ask again the next day |

- **Requests per stay:** 1-3. The first comes at check-in and later ones at authored hours. **At most 2 are open at once.**
- **Rewards:** **12** per request (was 20), and **20** for a story request. [ASSUMPTION, held by `test_economy_soak`]
- **Pays once:** every request pays exactly once, and reload can't duplicate it.

### 4.3 Word gets out (`scripts/core/word.gd`, derived from state, no save field)
- **Rumours:** each resolved story becomes a **rumour** (`content.json` → `rumours: {id: {when: Cond, line, unlocks: [guest ids]}}`).
- **Where rumours show:** Nell's gossip, the harbour board, and the greetings of guests who came because of them.
- **Guest choice:** `Content.guest_for_day` becomes `Guests.for_day(s, day)`:
  - deterministic,
  - the base pool plus unlocked guests,
  - no repeat within 2 days,
  - candidates and story guests first.
- **Days 1-3** keep their fixed reservations, so the opening is unchanged.

| Rumour (draft line) | Comes from | Unlocks |
|---|---|---|
| "They say a lady at the Hollow Hotel waited forty years for a letter, and the new owner finally helped her send it." | Eleanor resolved | Dorothea Pembrook |
| "The Hollow's night porter still does his rounds, they say. Fifty years after his last shift." | Ambrose's story resolved | Silas Wren |
| "There's a piano up at the Hollow that plays itself at midnight." | `piano` haunting resolved | Agnes Thrale |
| "The Hollow serves dinner again, and the fish is fresh off the boat." | Kitchen restored | Basil Crump |
| "Somebody's lit the old Hollowwick lighthouse." | Keeper's Count resolved (6e) | Rosalind Kemp |
| *Birds of Hollowwick*, by H. Pike (a slim new book on the mainland) | Harold's story finished | Fennimore Gale |

Later stories add rumour lines with no unlock yet: the dumbwaiter, the well, the landing, the undercroft, Ivy, Theo, Room 107, Room 111. Every story the player resolves is still heard about.

### 4.4 New guests (working names; each gets a sheet and portrait through the 6b pipeline)
| Guest | Pref | Arrives after | Look | Signature requests |
|---|---|---|---|---|
| Ivy Penhallow | warm | day 1 (story) | Widow; feathered hat, cane | Her room as it was, find the carved initials, tea |
| Theo Lark | quiet | day 1 (story) | Young clerk; bowler hat a size too big, suitcase | Wake-up call, recommend, a newspaper |
| Dorothea Pembrook | warm | Eleanor's rumour | Retired music teacher; lilac shawl, tuning fork | Sheet music, an evening in the ballroom |
| Silas Wren | mysterious | Ambrose's rumour | Local historian; long coat, satchel of papers | Find his notebook, the storm-night register |
| Agnes Thrale | mysterious | piano rumour | Ghost-story collector; veiled hat, lace gloves | Candle, recommend (a "cold spot") |
| Basil Crump | elegant | kitchen rumour | Food critic; portly, napkin tucked in | Dinner service, fresh fish, pastry |
| Rosalind Kemp | quiet | lighthouse rumour | Painter; smock, beret, easel on her back | Driftwood, sea glass, the Shore at dusk |
| Fennimore Gale | quiet | Harold's book | Birdwatcher; deerstalker, binoculars | Gull feather, packed lunch, wake-up call |

### 4.5 Returning-guest stories (`scripts/core/guest_story.gd`, data-driven, intensity 1)
- **Mechanics:**
  - Three visits each. A story moves on one beat per visit, when that visit's key request is done.
  - After checking out, the guest returns in 6-8 days (deterministic).
  - Story guests take an arrival slot after candidates and before pool guests, at most one story visit a day.
  - A missed visit is rescheduled with no penalty, as candidates' visits are.
  - **Reward:** a unique keepsake plus a rumour.
- **State:** `guest_stories: {id: {visit, beat_done, next_visit}}`.

| Story | Visit 1 | Visit 2 | Visit 3 and reward |
|---|---|---|---|
| **Ivy, "The Honeymoon Room"** | She stayed in Room 101 fifty years ago. At checkout she asks: next time, could it have candlelight and the sea on the wall? (Before she returns, the player sets Room 101 to the candle lamp and the seascape.) | The room is as it was. She asks the player to **find** the initials she and her husband carved in the window frame | Tea on the Shore bench at dusk. She leaves *Ivy's photograph* (wall decor, warm) |
| **Theo, "First Holiday"** | Terrified of missing the boat home: a **wake-up call** | Braver: **recommend** him an afternoon. The right answer for a quiet guest is the Shore, where he meets Nell | He asks you to **post** a letter to his office on the mainland: his resignation. He stays, and works at Nell's stall from then on. Reward: *a framed ferry timetable* (wall decor, quiet) |
| **Harold, "The Island Guide"** | He's writing a birdwatching guide: a gull **feather** from the satchel | A dawn **wake-up call** for the sea birds | He leaves a signed *Birds of Hollowwick* (a gift item: Vivienne likes it, Morgan doesn't) and his rumour unlocks Fennimore Gale |

### 4.6 The request board
- **HUD panel**, toggled with `R` and an on-screen button. One line per open request:
  - the guest's portrait at small size,
  - what they want,
  - where to find it,
  - their room,
  - any deadline ("by 09:00").
- **Ledger:** its REQUESTS section is rebuilt to match.
- **On delivery:** a thank-you line with the guest's portrait, a coin pop, and a small sparkle (off with "Reduce flashes").
- **Objective line:** `GameState.objective()` handles several open requests, and the nearest one is offered first.

### 4.7 Save version 6
- **First** commit `save_v5_*` fixtures.
- The migration converts each stay's `request_item`/`request_done` into `requests: [{id, kind, item, done, due}]` (the old single request becomes a `fetch`) and adds `guest_stories: {}`.

---

## 5. Rooms With Stories: interiors and three mysteries (6e)

### 5.1 Interiors first
- **The kit (drawn in Aseprite):** damask wallpaper tiles, wainscot panels, crown moulding, curtained windows, planks with grain and shadow where they meet the walls, and rug motifs.
- **Assembly:** `gen_art.py` composites the kit into every interior: lobby, guest rooms, owner's quarters, corridor, hall, ballroom, library, kitchen, west wing, undercroft, memory variants, cafe, antique shop, repair shop. Each guest room gets its own wallpaper colour and pattern, so a player knows which room they're in.
- **Dressing:**
  - Non-interactive props: plants, a coat stand, side tables, paintings, and clocks that show the real game time.
  - They're added through a new `kind: "decor"` in `Maps._p`, solid where they should be.
  - New `test_maps_reachable`: a grid search over the solids confirms every interaction spot is reachable from every door. This enforces the plan rule "a room's path from door to interactables must remain usable".
- **Small animations:** rain on the windows (3 frames), a 4-frame fire, dust motes in lamplight.

### 5.2 One engine for room mysteries
- **Refactor first:** move Eleanor's flows into `scripts/world/flow_memory.gd`, as a no-behaviour-change commit.
- **The mystery schema:** each new mystery is data in `content.json` → `hauntings` with `kind: "memory"`. It holds:
  - `room`, `ghost`, `unlock` (a `Cond`),
  - `clues`, each with a source,
  - `object` (the item to place and the prop it goes on),
  - `night_cue` (fires at 21:00 once the object is placed),
  - `memory_map` (a recoloured version of the room),
  - `memory_props`,
  - `choices`, with a hint for each wrong answer,
  - `rewards` (relic, keepsake decor, rumour).
- **State:** the existing `Haunting` stage, choice and tonight, so **no save change** is needed.
- **Eleanor:** her prototype fields (`memory_stage`, `haunt_tonight`) stay as they are (Phase 5 decision 1.3).
- **The shared pattern:** clue, then restore or place the object, then night, then an uncanny beat, then the memory, then a choice. **Retreat always works, and clues are kept.** A wrong choice gives a hint and changes nothing else. The reward is given once.

### 5.3 The Keeper's Count (the Lighthouse) — opens early, right after Eleanor
Ned Reed counted the hotel's lit windows every hour of the storm night, until midnight, when they all went dark at once. His echo is still counting.
- **Unlock:** Eleanor resolved, and the Shore visited.
- **Clues:**
  1. the plaque ("He counted our lights"),
  2. Nell's memory of him,
  3. log page 1, washed up in a bottle,
  4. log page 2.
  - Each page appears at the next low tide after the step before it and stays until picked up. Authored, never missable.
- **Restore:** Rowan repairs the lamp mechanism (**120**), and Lucien sells a lens (**40**). [ASSUMPTION]
- **Object:** the gathered log, placed on the lamp-room desk.
- **Night:** "Out on the point, the lighthouse lamp is turning. Nobody lit it."
- **Uncanny beat:** the beam sweeps the sound and lights the storm-night boat that never sailed, rocking at an empty quay.
- **Memory:** the lamp room on the storm night, with Ned at the gallery rail.
  - From the glass you **count the hotel's lit windows**: one for every restored guest room and wing in your own save. Tell him the number.
  - A miscount gets a hint ("Count again. The west wing has its own row").
  - The right count lets him log *"All lights accounted for."*
  - If the player holds `ctx_sea_mouth` (Morgan's print) or has relit the ring, he adds: "There was one more that night. Low down, in the cliff." The player can answer. Optional.
- **Rewards:**
  - the relic *the keeper's tally* (the ledger shows the hotel's window count),
  - the keepsake *a lighthouse-lens lamp* (lamp, quiet),
  - the lighthouse stays lit every night,
  - Rosalind Kemp's rumour.
- **Morgan:** if met, gains lines and a print. Never required.

### 5.4 The Dog Who Waited (Room 107) — opens with the west wing
- **The story:** Winifred Ashby came to the Lantern Ball with her spaniel, Bramble. In the chaos of the storm-night morning she was put on the first boat, and Bramble was left waiting at the door of Room 107.
- **Night cue:** scratching at Room 107's door. Pip sits outside and won't go in.
- **Clues:**
  - a lead on the hook behind the door,
  - "Mrs W. Ashby and spaniel, Room 107" in Beatrice's old book,
  - a bundle of letters from a mainland estate sale at Lucien's (15). One reads: *"I looked for him every summer."*
- **Object:** the lead, placed at the foot of the bed.
- **Memory:** Room 107 on the storm night. Bramble waits at the door.
  - **Choice:** call him / sit with him / show him the lead. Showing the lead is right, and he follows you through the memory to the quay, where Winifred waits.
  - Wrong choices: he whimpers and goes back to the door (a hint).
- **Rewards:**
  - the relic *Bramble's collar tag*,
  - the keepsake *a portrait of a spaniel* (wall, warm),
  - on some nights afterwards, a ghost dog asleep by the owner's fire,
  - a rumour.

### 5.5 The Conjuror's Last Trick (Room 111) — opens when Room 111 is repaired
- **The story:** the Great Lazenby was booked for the Lantern Ball. The storm put the lights out before his finale, and his assistant never made the crossing.
- **Clues:** playing cards turn up where nobody put them:
  - one in the ledger,
  - one under a guest's teacup (a find request),
  - one in the piano bench,
  - plus his poster at Lucien's ("One night only").
  - The three cards open the trunk in Room 111.
- **Object:** the deck, placed on his dressing table.
- **Night cue:** candlelight under the door, and faint applause from an empty room.
- **Memory:** his dressing room. He's lost his assistant, so you're it.
  - He shows three props in order (silk, lantern, dove cage), and you repeat the order.
  - A wrong order gets a hint ("No, no. The silk always goes first").
  - When it works, the lights come back on, he takes a bow and vanishes in motes.
- **Rewards:**
  - the relic *the trick card*,
  - the keepsake *the Great Lazenby's top hat* (wall, elegant),
  - a rumour.

---

## 6. Open for the Season: the browser release (6f)
- **Content complete:** every "Known gaps" line in `FEATURES.md` is closed or explicitly cut.
- **Saves:**
  - the migration chain v1 → v6 is tested on real fixtures of every version,
  - save export and import are played in a real browser.
- **Browsers:**
  - Playwright runs `smoke` and `playthrough` on Chromium, Firefox and WebKit,
  - Tim checks Safari by hand on the M1 MacBook with a written checklist.
- **Performance:**
  - real-GPU frame rates (`fps.mjs --gpu` on Tim's machine),
  - first-load size against `docs/PERFORMANCE.md` (game data under 5 MB, under 15 MB gzipped in total),
  - compressed serving.
- **Accessibility:**
  - captions for every new sound,
  - "Reduce flashes" covers the ghost shader and sparkles,
  - keyboard focus works on the request board,
  - the board has enough contrast,
  - the clock-speed setting,
  - a text-size setting (decision 9).
- **Hosting:**
  - itch.io with butler (the `itch-publish` skill),
  - first as a **restricted, password-protected** page for playtesters,
  - going public is Tim's call.
- **One art style:** every background, prop, icon and HUD sprite the player sees is drawn in Aseprite, or is listed in `FEATURES.md` as a known gap that Tim has accepted. This covers whatever 6c to 6e didn't reach, such as the courtyard, outdoor props, item icons and the HUD clock icons.
- **Release materials:** credits, and `assets/ASSETS.md` with provenance for every asset (drawn, generated or synthesized).
- **Release gate:** the playtester plays from a fresh start on the hosted build, and her notes go into `FEATURES.md`.

---

## 7. Build slices

### 6a: Time Flows
**Scope:**
- the `save_v3_*` fixtures,
- `Clock` and the derived `phase`,
- timed events with `fired_today`,
- pauses,
- doze-off,
- resting (armchair and bench props),
- the clock-speed setting,
- schedules for the existing people,
- the HUD clock,
- the e2e Tab hook,
- save v4.

**New rules:** events fire once per day and in order; reload never refires; the clock never runs while the player can't act; dozing off loses nothing; resting equals waiting; daily limits hold.

**Headless tests:** section 1.10.

**Playwright:** `tests/e2e/phase6a.mjs`:
- the clock runs and stops in dialogue,
- it stops while the page is hidden (emulated `visibilitychange`),
- a guest reaches the desk at 13:30,
- rest until night,
- doze off at 01:00,
- reload mid-day.

Plus `playthrough.mjs`, `phase4.mjs`, `phase5.mjs`, `phase5b.mjs`, and `fullgame.mjs` before merge.

**Art:** armchair, bench, HUD clock icons (sun, lamp, moon), made by `gen_art.py` until the 6b pipeline exists.

**Risk:** about 40 call sites assume discrete phases, and e2e scripts expect arrivals at the start of the afternoon. Mitigation: `phase` keeps its getter and a setter that jumps, `advance_phase()` stays for tests, and the e2e hook keeps Tab.

**Suggested `/goal` text for 6a:**
> Build Phase 6a per `docs/PHASE6_PLAN.md` section 1. Done when: (1) `save_v3_*` fixtures are committed before any schema change; (2) a scene-free `Clock` runs the day from 07:00 to 01:00 at 10 game minutes per 7 real seconds, with Morning, Afternoon, Evening and Night derived from the minute so every existing `phase` read still works; (3) timed events (13:30 arrivals, 17:00 evening and Miss Finch, 21:00 night cues, 22:00 a waiting guest leaves, shop hours) fire once per day in time order and never again on reload; (4) the clock stops in dialogue, menus, the ledger, set pieces, map fades and a hidden tab; (5) at 01:00 the player dozes off and wakes in the owner's quarters having lost nothing, and an armchair and a lobby bench rest until evening or night, firing the same events as waiting; (6) a Relaxed clock-speed setting is saved; (7) the HUD shows a clock instead of the Advance button, and Tab survives only under `?e2e=1`; (8) save v4 migrates v1-v3 saves (real fixtures); (9) headless tests cover section 1.10 including the economy soak, and Playwright `phase6a.mjs` plus every earlier e2e script pass. Update FEATURES.md and commit per feature.

#### 6a follow-up: haunt deadline (on `phase6a`, before PR #2 merges)
**Scope**, in this order, one commit each:
1. fix the piano and dumbwaiter `walked` soft-lock with `Haunting.resume_point` (a Phase 5 bug; safe to land on `main` alone if PR #2 stalls),
2. the soft deadline of section 1.11: `Haunting.pending_tonight`, night objectives, the 23:30 `late` event and HUD tint, sounds for every night cue, the morning miss toast, the Room 103 guard, and `objective` plus the current caption in the `window.__hh` feed,
3. docs: this plan, `FEATURES.md`, and `docs/HAUNT_DEADLINE.md` marked built.

**Tests:** section 1.11. No save version bump.

**Suggested `/goal` text for the 6a follow-up:**
> On branch `phase6a`, per `docs/PHASE6_PLAN.md` section 1.11 and `docs/HAUNT_DEADLINE.md`, in three commits. Done when: (1) a piano or dumbwaiter left at stage `walked` offers its choice again on the same night and every later night, and the dumbwaiter then unlocks; (2) every pending haunting appears in the night objective (place plus "before 01:00", above open requests) and has a 21:00 sound and caption; (3) at 23:30 a chime, caption, toast and amber HUD clock appear only while a haunting is pending, never refire on reload, and never appear when nothing is pending; (4) missing a haunting loses nothing, returns it at the next 21:00, and shows a morning toast naming it; (5) `Staff.evening` never seats a guest in Room 103 while Eleanor is due, and the occupied-103 objective says tomorrow night; (6) `SAVE_VERSION` stays 4; (7) the seven section 1.11 headless tests pass with the existing suite, and `haunt.mjs`, `phase6a.mjs` and `fullgame.mjs` are extended and pass with every earlier e2e script. Update `FEATURES.md` and commit per task.

### 6b: Faces
**Scope:**
- Aseprite and MCP verified,
- `art_src/` and the palette file,
- `export_art.py`, the manifest, the extended validator with the look-alike guard,
- the style board (gate),
- every character in section 2.4 redrawn,
- Pip as a cat, the Hollow,
- the spectral shader and ghost sprites,
- portraits,
- drop shadows,
- the framed dialogue box and HUD.

**New rules:** spirits come from data; every speaker has a portrait.

**Haunt-deadline note:** the 23:30 cue is a colour tint plus a caption, so the new HUD and framed dialogue box can restyle it without touching the logic.

**Headless tests:** `test_spirits_have_art`, `check_textures.gd` covering `portrait_*`, and `validate_art.py` (look-alike guard, portrait size, manifest coverage).

**Playwright:** `tests/e2e/looks.mjs`:
- Eleanor in `memory_103`,
- a dialogue with a portrait at 4 viewport sizes,
- Pip in the courtyard,
- a lobby with two guests,
- no shader errors in the console.

Plus `responsive.mjs`, and `fps.mjs` within 10% of the recorded floor (about 33 FPS in software GL).

**Risk:**
- **Character drift across 20 hand-drawn sheets.** Mitigation: every sheet starts from an approved body template on its own layer, and the look-alike guard plus a contact sheet are reviewed per batch.
- **The Aseprite MCP's quality is unknown until tried.** If drawing through it proves too slow, fall back to a parts-based generator writing `.aseprite` files for Tim to touch up. The validator and pipeline don't change.

**Suggested `/goal` text for 6b:**
> Build Phase 6b per `docs/PHASE6_PLAN.md` section 2. Done when: (1) Aseprite sources in `art_src/` (indexed to the project palette) export through `tools/export_art.py` into `assets/art`, recorded in `assets/art_manifest.json`, and `gen_art.py` never overwrites them; (2) the style board (player, Vivienne, Eleanor, their portraits, a framed dialogue box) has been approved by Tim before the rest are drawn; (3) every character in section 2.4 has its own silhouette and passes the look-alike guard in `validate_art.py`, Pip is a cat and the Hollow is not a person; (4) spirits listed in data float without feet and use `spectral.gdshader` with glow, motes, a fade-in and a dissolve, and "Reduce flashes" removes the pulse; (5) every named speaker shows a 64x64 portrait in a framed dialogue box, hidden below 400 px of height; (6) actors and solid props cast a runtime drop shadow; (7) `looks.mjs`, `responsive.mjs` and `fps.mjs` pass within budget. Update FEATURES.md and ASSETS.md and commit per feature.

### 6c: The Crossing
**Scope:**
- the island in `GAME_PLAN.md`,
- the dialogue audit and rewrites (Tim-approved),
- `save_v4_*` fixtures,
- Harbour and Shore maps,
- the ferry with luggage,
- tides, finds, bottles, the satchel,
- Nell,
- Morgan's venue moves,
- save v5.

**New rules:**
- luggage pays once and never affects affinity,
- no boat on the Long Night,
- tide is derived,
- finds are taken once per day,
- satchel cap 5,
- finds are never required.

**Haunt-deadline note:** the Harbour and Shore lengthen the route to a haunting. Re-measure the worst-case night walk (about 50 game minutes today) against the 23:30 warning (done: 89 minutes, so the warning moved to 23:00); the low-tide cave is not a haunting and gets no warning.

**Headless tests:** `test_migration_v4_v5`, `test_luggage_once`, `test_luggage_sent_up_no_penalty`, `test_no_boat_long_night`, `test_tide_deterministic`, `test_finds_once_per_day`, `test_satchel_cap`, `test_bottles_read_once`, `test_nell_trade`, `test_tip_never_affinity`, `test_dialogue_graph` (still passes after the rewrites).

**Playwright:** `tests/e2e/phase6c.mjs`:
- square → Harbour → Shore,
- the boat docks at 13:00,
- luggage tip once (and after reload),
- beachcomb at low and high tide,
- trade with Nell,
- the satchel survives reload,
- no boat on the Long Night (fixture at day 48).

**Art:**
All drawn in Aseprite (section 3.8); nothing new in this slice comes from `gen_art.py`.
- the exterior tileset (`art_src/tiles/exterior.aseprite`),
- `bg_harbour` (the exterior style board, approved by Tim first), `bg_shore` and `bg_shore_low`, a redrawn `bg_town`,
- ferry (2 smoke frames), lighthouse, stall, rock pools, trolley, mailbag, gulls,
- finds icons (16x16),
- Nell's sheet and portrait.

**Audio:** `gulls`, `ferry_horn`, `shingle_step`, `harbour_bell`, all captioned.

**Risk:** the island changes lore lines Tim wrote. Mitigation: every rewrite is a draft he approves before it merges.

**Suggested `/goal` text for 6c:**
> Build Phase 6c per `docs/PHASE6_PLAN.md` section 3. Done when: (1) `GAME_PLAN.md` describes Hollowwick as an island reached by ferry and every road, train and drive line found by the audit has a Tim-approved rewrite; (2) the square leads to a Harbour (quay, board, Nell's stall, luggage trolley, mailbag) and a Shore (tideline, rock pools, the lighthouse, Ned's bench, Morgan's tripod spot, the cave mouth at night at low tide), with Morgan's investigation and date moved there; (3) guests come on the 13:00 boat, their luggage can optionally be carried up for a one-time +5 that never affects affinity, and no boat runs on the Long Night; (4) a derived tide changes the Shore, finds appear deterministically and can be taken once a day into a satchel capped at 5 per kind, and authored bottles are read once; (5) Nell sells fish and buys finds; (6) save v5 migrates every older version from real fixtures; (7) the Harbour, Shore (high and low tide), town, props and find icons are drawn in Aseprite per section 3.8 from a shared exterior tileset, with `bg_harbour` approved by Tim as the exterior style board before the rest; (8) the section 7 6c headless tests and `phase6c.mjs` pass, with every earlier e2e script still green. Update FEATURES.md and ASSETS.md and commit per feature.

### Sound slices S1-S4 (approved 2026-12-21)
Scope, tests and "Done when" points are in `docs/AUDIO_PLAN.md` section 9.

| Slice | What | When |
|---|---|---|
| S1 Sound foundation | Volume groups, settings, one list of every sound, tests; no new sounds | After 6c, before 6d |
| S2 Clear clues | Each night cue gets its own sound and caption; the Undercroft gets its own background | After S1 and Tim's first ear check, before 6d |
| S3 Places and music | Sound per area, and the six music pieces | Alongside 6d and 6e |
| S4 Final mix | Listening checklist, browsers, credits | Inside 6f |

6d and 6e add their sounds through S1's list.

### 6d: Every Guest Matters
**Scope:**
- the `flow_desk.gd` refactor,
- `save_v5_*` fixtures,
- the request catalogue (6 kinds) with 1-3 requests per stay,
- reward rebalance,
- `Word` and rumours,
- `Guests.for_day`,
- 8 new guests with art and portraits,
- 3 returning stories,
- the request board,
- save v6.

**New rules:**
- each request pays once,
- at most 2 open,
- a missed wake-up call has no penalty,
- find spots are authored,
- the unlocked pool is deterministic,
- no guest arrives before their rumour,
- a story advances once per visit and missed visits reschedule.

**Headless tests:** `test_migration_v5_v6`, `test_request_kinds_pay_once`, `test_request_open_cap`, `test_wake_missed_no_penalty`, `test_find_spots_authored`, `test_post_needs_boat`, `test_recommend_hint_retry`, `test_word_unlocks`, `test_no_guest_before_rumour`, `test_guest_pool_deterministic`, `test_story_beat_once`, `test_story_missed_reschedule`, `test_story_priority_after_candidates`, `test_economy_soak`, and `test_dialogue_graph` extended to the guest and story prefixes.

**Playwright:** `tests/e2e/phase6d.mjs`:
- a stay with several requests,
- a find request,
- a wake-up call,
- the board listing and clearing,
- Ivy from visit 1 to visit 2 (prepared saves),
- a rumour bringing Dorothea.

**Art:** 8 guest sheets and portraits; keepsakes (Ivy's photograph, ferry timetable).

**Audio:** `knock`, `thank_you` (a soft chime).

**Risk:** more requests can turn hospitality into chores, which the plan warns about. Mitigation:
- at most 2 open requests,
- every request is one or two presses at its source,
- the board always says where things are,
- tune with the playtester.

**Suggested `/goal` text for 6d:**
> Build Phase 6d per `docs/PHASE6_PLAN.md` section 4. Done when: (1) desk and request flows live in `scripts/world/flow_desk.gd` with no behaviour change, and `save_v5_*` fixtures are committed first; (2) stays carry 1-3 requests of six kinds (fetch, find, luggage, wake, post, recommend) defined in data, at most 2 open, each paying once even across reload; (3) resolved stories become rumours that unlock new guests deterministically, shown by Nell, the harbour board and guest greetings; (4) eight new guests with their own sheets and portraits arrive only after their rumour; (5) Ivy, Theo and Harold return for three-visit stories that advance once per visit, reschedule when missed, and end in a keepsake and a rumour; (6) a request board (R) lists every open request with portrait, item, source, room and deadline, and delivery shows a thank-you; (7) save v6 migrates every older version from real fixtures; (8) the economy soak still reaches the basement between day 30 and 45, and the section 7 6d headless tests and `phase6d.mjs` pass with every earlier e2e script green. Update FEATURES.md and commit per feature.

### 6e: Rooms With Stories
**Scope:**
- the interiors kit and every interior redrawn,
- decor dressing with `test_maps_reachable`,
- small animations,
- the `flow_memory.gd` refactor,
- the mystery engine,
- the Keeper's Count, the Dog Who Waited, the Conjuror's Last Trick.

**New rules:**
- each mystery's clues are recorded once and its rewards granted once,
- retreat keeps clues,
- wrong choices only hint,
- the window count follows the save,
- the lighthouse log pages never go missing.

**Haunt-deadline note:** room mysteries reuse the Haunting state, so each must appear in `pending_tonight`, the night objective and the 23:00 warning, and its `walked` stage must resume (extend `test_haunt_resume_walked`).

**Headless tests:** `test_maps_reachable`, `test_memory_engine_once`, `test_memory_retreat_keeps_clues`, `test_memory_wrong_choice_hint`, `test_keeper_window_count`, `test_keeper_pages_persist`, `test_dog_unlock_west_wing`, `test_conjuror_cards`, `test_eleanor_unchanged` (her prototype fields and rewards are untouched by the engine).

**Playwright:** `tests/e2e/phase6e.mjs`:
- each mystery from a prepared save,
- retreating mid-memory,
- reload.

`fullgame.mjs` still passes.

**Art:**
- the interiors kit,
- lighthouse interior and gallery,
- Room 107 and 111 memory variants,
- Ned, Bramble and Lazenby (ghost treatment) with portraits,
- the storm-night boat,
- keepsakes (lens lamp, spaniel portrait, top hat),
- decor props.

**Audio:** `lighthouse_turn`, `dog_scratch`, `applause_faint`, captioned.

**Risk:** three mysteries make this the heaviest writing in the phase. Mitigation: Tim reviews each mystery's draft dialogue before it is wired in. If the slice runs long, split it into 6e-1 (interiors) and 6e-2 (mysteries).

**Suggested `/goal` text for 6e:**
> Build Phase 6e per `docs/PHASE6_PLAN.md` section 5. Done when: (1) every interior is rebuilt from an Aseprite-drawn kit with each guest room recognisable, dressed with decor that `test_maps_reachable` proves never blocks a door-to-interactable path; (2) Eleanor's flows live in `scripts/world/flow_memory.gd` with no behaviour change; (3) room mysteries are data in `content.json` hauntings with `kind: "memory"` and reuse the Haunting state (no save change); (4) the Keeper's Count opens after Eleanor and asks the player to count the hotel's lit windows from their own save, the Dog Who Waited plays in Room 107 once the west wing opens, and the Conjuror's Last Trick plays in Room 111 once it is repaired; each has an uncanny beat, a retreat that keeps clues, hints for wrong choices, and a relic, keepsake and rumour granted once; (5) the section 7 6e headless tests and `phase6e.mjs` pass and `fullgame.mjs` stays green. Update FEATURES.md and commit per feature.

### 6f: Open for the Season
**Scope:** section 6.

**Playwright:** `smoke.mjs` and `playthrough.mjs` on Chromium, Firefox and WebKit, plus a full migration-chain load test.

**Gate:** the playtester's fresh run on the hosted build.

**Haunt-deadline follow-up:** include the 23:00 caption in the captions check. If the playtester still misses hauntings, add an optional "Night waits for ghosts" setting (default off) that stops the clock while a haunting is pending and reachable.

**Suggested `/goal` text for 6f:**
> Release Phase 6 per `docs/PHASE6_PLAN.md` section 6. Done when: (1) every FEATURES known gap is closed or explicitly cut; (2) the migration chain loads real fixtures of every save version and export/import works in a real browser; (3) smoke and playthrough pass on Chromium, Firefox and WebKit and Tim has checked Safari by hand; (4) real-GPU frame rates and first-load size are recorded in `docs/PERFORMANCE.md` within budget; (5) captions, Reduce flashes, the clock-speed and text-size settings and board focus are verified; (6) the build is on a restricted itch.io page with credits and full asset provenance; (7) every background, prop, icon and HUD sprite is drawn in Aseprite or is a known gap Tim has accepted; (8) the playtester has played it from a fresh start and her notes are in FEATURES.md.

---

## 8. Not in Phase 6
- People walking between maps (pathfinding schedules); they appear at their scheduled spot.
- A character creator, or a choice of player appearance.
- New romance candidates; Rowan, Lucien and Mara stay friendship-only (Phase 5 decision 12).
- The cemetery and woodland trail.
- Random weather.
- Grid furniture.
- More than one save slot.
- Controller, touch, native builds (Phases 7-8).

**Optional, small:** a project skill `.claude/skills/cozy-sim/SKILL.md`, written with `skill-creator`, plus a router routing-table row. No installed or upstream skill covers cozy life-sim or management games. It would hold this game's genre rules:
- the running clock and its pauses,
- no permanent failure,
- anti-grind and once-per-day limits,
- deterministic content and authored clues,
- the intensity scale,
- errands that stay short.

---

## 9. Decisions (Tim approved the recommended defaults with the plan; amend any)
1. **Palette.** Extend it by about 8 derived shades: a 4-tone skin ramp (only 2 skin tones exist today), a sea and moss green ramp, and a brass highlight. The 8 plan colours stay the identity. *Recommend: yes.*
2. **Satchel.** Beach finds go in a satchel separate from the one-item hands. *Recommend: yes, capped at 5 per kind.*
3. **Request rewards.** 12 per request instead of 20, now that stays carry up to 3, with the basement's day range held by the soak test. *Recommend: yes.*
4. **Player look.** One neutral player sprite and no character creator in Phase 6. *Recommend: yes; revisit later.*
5. **The ghost dog in Room 107.** *Recommend: keep it. It's cozy, distinct, and shows the ghost look on a non-human.*
6. **The lighthouse mystery opens right after Eleanor,** giving the early game a second mystery of the kind the playtester loved. *Recommend: yes.*
7. **Names.** The barista gets a name, and every new name in this plan is a working name. *Recommend: Tim renames freely.*
8. **Portraits.** 64x64 with one expression each. *Recommend: yes; candidates' expressions later.*
9. **Text size.** A text-size setting in 6f. *Recommend: yes, two sizes.*
10. **UI font.** Keep Godot's default font unless the style board shows an OFL pixel font reads better at 844x390. *Recommend: try it on the board and decide there.*
11. **The clock.** 07:00-01:00 at Stardew's rate, a Relaxed speed setting, an armchair and bench to rest until evening or night, and dozing off at 01:00 with no penalty. *Recommend: yes to all; tune the speed after the playtester's first day on it.*
12. **Haunting deadline (proposed, needs Tim's yes).** Keep the 01:00 end of the night, but soft: a 23:30 warning while a haunting is pending, nothing lost on a miss, the haunting back at the next 21:00, a morning toast, and the `walked` resume fix. The "Night waits for ghosts" option is held for 6f if needed. Analysis: `docs/HAUNT_DEADLINE.md`. *Recommend: yes.*
