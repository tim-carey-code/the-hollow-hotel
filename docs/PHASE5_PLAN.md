# Phase 5 plan: "The House Remembers" (Expansion)
Status: APPROVED by Tim (2026-12-20); every recommended default in section 9 stands unless amended below. Build starts with slice 5a. All characters, names and plot are original working proposals. Numbers are placeholders to be tuned by play.

**Already decided by Tim:** (a) plan all of Phase 5 now, build it in four slices; (b) optional commitment/marriage is retrofitted for Vivienne only in the first slice, to prove the mechanic; (c) a simple calendar (season derived from the day number, 28-day seasons) lands in the first slice.

**Section 9:** Tim approved the doc as written, so each recommended default is adopted. Note decision 6 revises the Phase 4 line "the morning never came for him": Ambrose's ghost is the part of him the Hollow kept, so no existing corridor dialogue needs to change, but later scenes must not contradict it.

## The idea in one paragraph
The hotel was built on top of something that cannot forget. Under the cliff is a sea cave the town is named after, the **Hollow**: a place where sound and memory never fade. It is not wicked. It is lonely, and in the dark it calls people down to the water. The hotel's warmth, its full rooms and its lit lamps keep it quiet. On the storm night the lamps failed during the Lantern Ball. The architect who designed the lamp ring went down with a light, the owner sealed the stair behind her, and the night porter was told to keep everyone out until morning. The Hollow kept that whole night, and that is why the ledger still signs itself. The owner kept the lamps lit alone for forty years. When she died the lamps went out, and on the player's first evening the front-desk bell rang. **Restoring the hotel has been the ritual all along.** Phase 5 opens the rest of the building, brings three new people into it, and ends in the cellar with a choice about what the hotel should be.

## New cast
| Who | Role |
|---|---|
| **Adrian Thorne** | Traveling pianist, adult romance candidate. Charming, self-deprecating and melancholy at the keys. He is Thomas Thorne's grandson. Thomas is the "Dear Thomas" in Eleanor's unsent letter, and he never reached the hotel because the road was closed. |
| **Morgan Reed** | Paranormal photographer, nonbinary (they/them), adult romance candidate. Adventurous, curious and fond of overlooked places. Their great-uncle kept the Hollowwick lighthouse, and his last glass plate shows a light *inside the cliff* on the storm night. |
| **Isolde Fairfax** | Spectral night guest, adult romance candidate. Reserved, precise and evasive. Signs the ledger as a guest "waiting for her room". In truth she was the hotel's architect: she designed the west wing and the lamp ring, and she went down on the storm night and did not come back up. |
| **Honora Pell** | The previous owner (offstage until the endgame). Owner on the storm night and for every year after it. Left the hotel to the player, a distant relative who once asked her as a child why the lamps were lit in an empty hotel. Appears only as the Hollow's echo of her. |
| **Beatrice Finch** | Retired concierge (from the plan's cast), hireable staff. Insists the hotel still has reservations, and she is right: her old book lists the storm night's guests. |
| **Hettie Moss** | Housekeeper, hireable staff. Brisk, kind, sings hymns badly. |
| **Pip** | Black cat. Lives in the courtyard and later in the whole hotel. Sits near the nearest unresolved clue. |
| Rowan, Lucien | Existing townspeople. Rowan does every wing's restoration work; Lucien sells parts and appraises finds. Neither is a candidate in Phase 5 (see decision 12). |

## Intensity and pacing across Phase 5
Phase 5 keeps the plan's mix of about 70% cozy, 20% mystery and 10% horror. Each slice has **one** intensity-3 set piece, and the phase's only intensity-4 moment is saved for the basement in 5d.

| Slice | Beat | Intensity | Where |
|---|---|---|---|
| 5a | Lantern Festival in the square, names written on lanterns | 1 | Town |
| 5a | The restored piano plays itself at midnight; the storm-night ball replays | 3 | Ballroom |
| 5b | Honora's lamp-oil accounts: forty years of oil for an empty hotel | 1 → 2 | Library |
| 5b | The dumbwaiter bell rings at night; a tray comes up from below with a warm teacup | 2 | Kitchen |
| 5b | Morgan's prints show things that weren't there | 2 | Anywhere |
| 5c | The well breathes with the tide, and Pip will not go near it | 2 | Courtyard |
| 5c | The stair landing with no door appears at night; Isolde walks down three steps and remembers | 3 | West wing |
| 5d | The Undercroft: relighting the lamp ring while the Hollow replays your own first night | **4** | Basement |
| 5d | The legacy choice, then the climb back to a warm lobby with every lamp lit | Recovery | Lobby |

---

## 1. Technical prerequisites (start of 5a, before any content)

### 1.1 What is hard-wired to Vivienne and the Porter today
| Where | Hard-wiring |
|---|---|
| `scripts/core/romance.gd` | `const ID := "vivienne"`, `const CLUES`, quest flags `"vq_" + id`, the `corridor` step derived from `porter_stage`, dialogue ids built as `"viv_first"`, `"viv_talk_%d"`, `"viv_letter_%d"` and `"viv_gift_"+item`, cadence `3 if visits odd else 4`, `objective()` strings naming Vivienne |
| `scripts/core/game_state.gd` | `_start_day()` checks only `Romance.is_visit_day`; `_guest_leaves()` and `checkout()` compare `guest == Romance.ID`; `objective()` offers gifts "to Vivienne"; `ledger_lines()` special-cases `Romance.ID`; `new_game()` seeds only `relationships[Romance.ID]`; `repair_cost()` is a two-entry dict |
| `scripts/core/porter.gd` | `porter_stage`, `porter_choice` and `porter_tonight` are top-level `GameState` fields; `unlocked()` reads `Romance.v(s)["hint_given"]` |
| `scripts/hotel.gd` (928 lines) | `_vivienne()` menu, `_action()` match on `viv_*` and `porter_*` strings, `_panel()` and `_sketch()` write Vivienne's quest flags, corridor tick and reveal flow, every shop and NPC menu |
| `scripts/world/maps.gd` | one `match` per map; the lobby's back wall is already full from x=24 to 248 and from x=434 to 638 |
| `GameState.arrival` | **one arrival per day.** Two candidates due on the same day would collide. |

### 1.2 Data-driven candidate model
New `scripts/core/relationships.gd` (`class_name Rel`). Every rule takes `(s, id)` and reads its tuning from `Content.candidate(id)`. During 5a, `Romance` stays as a thin wrapper (`Romance.talk(s)` calls `Rel.talk(s, "vivienne")`) so that every existing test and `tests/e2e/phase4.mjs` passes unchanged. The wrapper is deleted in 5b.

| Goes in `data/content.json` → `"candidates": {id: {...}}` | Stays in code |
|---|---|
| `name`, `prefix` (`viv`, `adr`, `mor`, `iso`), `kind` (`guest` or `spirit`) | Anti-grind gates: one talk and one gift per day; story events count once |
| `presence`: `stay` (books a room), `night` (present at night only, no room), `resident` (after commitment) | Affinity numbers (`Balance`): talk 5, quest +10/+15, date +10, seasonal date +10 once |
| `intro`: a condition (see `Cond` below) plus a delay in days | `Cond.check(s, cond)`, a small predicate evaluator shared by candidates, hauntings, wings, staff and festivals |
| `cadence: [3, 4]`, `reschedule_days`, `missed_days`, `stay_nights` | Visit collision rule (below) |
| `gifts: {item: value}` (replaces `gift_prefs`) | Commitment state machine (section 5.0) |
| `talks: 5`, `love_talks: 5`, `letters: 3` | Set-piece walk logic (corridor, basement) and map layouts |
| `quest: {id, steps: [{id, source}]}`, where `source` is a `Cond` such as `{"flag": "adr_page1"}`, `{"haunting": "porter", "at_least": "walked"}`, `{"wing": "ballroom"}` or `{"clue": "clue_x"}` | |
| `date: {map, phase}`, `season` (featured seasonal date), `commit: {kinds, venue, after}` | |

**Dialogue id convention**, checked by an extended `test_dialogue_graph`: `<prefix>_first`, `_talk_1..N`, `_love_1..N`, `_gift_<item>`/`_gift_other`, `_quest_start`, `_quest_end`, `_invite`, `_accept`, `_decline`, `_date`, `_friend_end`, `_letter_1..N`, `_season`, `_future`, `_ceremony`, `_after_1..N`. Vivienne's existing `viv_*` ids already fit this convention.

**Actions move to core.** New `scripts/core/actions.gd` with `Actions.run(s, "rel:accept:adrian")`, using generic verbs `rel:<verb>:<id>`, `haunt:<verb>:<id>[:arg]` and `wing:<verb>:<id>`. The old strings (`viv_accept`, `porter_stay`, ...) stay as aliases so that `content.json` keeps working. Headless tests can then drive dialogue actions without the scene.

**Presence becomes a function of the model**: `Rel.is_present(s, id)` checks stays for `stay`, the night phase and the cadence for `night`, and "not an away day" for `resident`. A resident partner does not occupy a guest room.

**Visit collisions**: if a candidate's `next_visit` lands on a day another candidate already holds, the one introduced later moves to the next free day. This is deterministic and carries no penalty. Pool guests always yield to candidates, as they do today. The single `arrival` slot is replaced in 5c (section 3).

### 1.3 Hauntings generalize
New `scripts/core/haunting.gd`, with state in `GameState.hauntings = {id: {stage, choice, tonight}}` and definitions in `content.json` → `"hauntings"`: `unlock` (a `Cond`), `night_cue` text, `stages`, `rewards` per stage, and `choices` with rewards (clues, relics, flags). The Porter becomes the first data-driven haunting. `GameState.porter_stage`, `porter_choice` and `porter_tonight` become property getters and setters that forward to `hauntings.porter`, so tests, `window.__hh` and the e2e scripts keep working. **Eleanor's prototype fields (`memory_stage`, `haunt_tonight`) stay as they are**, because migrating them buys nothing. The bespoke "tick" for each intensity-4 walk (`_corridor_tick`, later `_undercroft_tick`) stays in world code; only the state and rewards are data.

Phase 5 hauntings: `piano` (5a), `dumbwaiter` (5b), `well` (5c), `landing` (5c, Isolde), `undercroft` (5d).

### 1.4 Save version 3 (5a) and migration from v2
**Before touching the schema**, commit v2 fixtures generated by `tests/make_save.gd` from the current build. This mirrors commit `237350d`, which did the same for v1. The fixtures: `save_v2_dating.json` (Vivienne `ending: "dating"`, affinity about 90), `save_v2_friend.json`, `save_v2_declined.json`, `save_v2_midquest.json` (`vq_sketch` set), `save_v2_porter_stay.json` and `save_v2_porter_leave.json` (`lamp_key`).

`SaveManager.migrate` step `v < 3`:

| Field | v2 | v3 |
|---|---|---|
| `version` | 2 | 3 |
| `porter_stage`, `porter_choice`, `porter_tonight` (top level) | present | moved into `hauntings.porter.{stage, choice, tonight}`; top-level keys removed |
| `hauntings` | absent | `{"porter": {...}}` (other ids are created on first use) |
| `relationships.vivienne.steps` | absent | built from `flags.vq_sketch` and `flags.vq_panel`, e.g. `["sketch"]` (`corridor` stays derived). The `vq_*` flags are left in place, unread. |
| `relationships.vivienne` new keys | absent | `dates: []`, `commit: ""`, `commit_kind: ""`, `commit_day: 0`, `ceremony_day: 0`, `presence: "stay"` (any missing default is also filled by `Rel.ensure`, as `Romance.ensure` does today) |
| `partner` | absent | `""` |
| `wings` | absent | `{ballroom, library, kitchen, courtyard, west_wing, basement}`, each `{"state": "sealed", "parts": []}` |
| `staff` | absent | `{}` (5b fills it) |
| `stars_best` | absent | computed on load (section 4) |
| `festivals_seen` | absent | `[]` (keys like `"lantern_y1"`) |
| `endgame` | absent | `{"stage": "none", "legacy": ""}` |
| Adrian, Morgan and Isolde relationships | absent | **not added by the migration.** They are created by `Rel.ensure` at their introduction, so "not met yet" is explicit. |

The calendar needs **no** save field because the season is derived from `day`. `validate()` keeps its rules, and wages can never push `cash` below 0 (section 4).

Later bumps: **v4 in 5c** (`arrival` becomes `arrivals: []`, plus Rooms 107, 109 and 111 locked) and **v5 in 5d** only if the endgame needs a transform; otherwise new keys default in `from_dict`.

### 1.5 Split `scripts/hotel.gd` (928 lines) before adding wings
| New file | Takes from `hotel.gd` |
|---|---|
| `scripts/hotel.gd` (~300 lines) | `_ready`, map build, props, lights, tint, input, `_interact` as a dispatch table `{prop_id: Callable}` |
| `scripts/world/flow_people.gd` | `_candidate(id)` (generic replacement for `_vivienne()`), `_lucien`, `_rowan`, shops |
| `scripts/world/flow_haunt.gd` | Eleanor memory, cupboard and corridor tick and reveal, later the piano, dumbwaiter, well, landing and undercroft |
| `scripts/world/flow_desk.gd` | Check-in and check-out, desk, ledger, menu, import, staff hiring |
| `scripts/world/maps.gd` → `maps_hotel.gd` + `maps_town.gd` | Same API (`Maps.props`, `Maps.lights`, `Maps.spawn_from`), split by area |

Do this as a no-behaviour-change commit, verified by `tests/run_all.sh` and `playthrough.mjs`, before 5a content starts.

---

## 2. Calendar and seasons
New `scripts/core/calendar.gd` (`class_name Calendar`), all static and derived from `day`:
`season(day) = ["autumn", "winter", "spring", "summer"][((day - 1) / 28) % 4]`, `day_of_season = (day - 1) % 28 + 1`, `year = (day - 1) / 112 + 1`, `festival(day) -> id or ""`. **Day 1 is Autumn 1**, so the first Lantern Festival lands on day 21, inside the first real play session. The ledger header changes from "Day 23, Afternoon" to "Day 23 · Autumn 23, Year 1 · Afternoon".

| Season | Days (year 1) | Tint and look (8-colour palette only, via `CanvasModulate` and props) | Festival | Featured seasonal date |
|---|---|---|---|---|
| Autumn | 1-28 | Amber afternoons; evening dims earlier; leaves prop on the town square | **Lantern Festival**, autumn day 21: anniversary of the storm night. Lantern strings from day 15. Evening in the square: write a name on a lantern (any resolved spirit or met candidate) for a one-line reaction. Shops stay open at night that day. | Vivienne |
| Winter | 29-56 | Cooler day tint; the night tint starts at evening; parchment-colour snow props | **The Long Night**, winter day 21 (days 20-22 snowed in): the road closes, an echo of the storm night. Town shops closed for those 3 days. One stranded walk-in guest; the errand becomes "clear the steps". | Adrian |
| Spring | 57-84 | Fresher grey-green; longer evenings | **Spring Reopening**, spring day 7: flea market in the square (Lucien's rare decor at half price). If the courtyard is restored, a reopening party there. | Isolde |
| Summer | 85-112 | Bright; short night (night tint is lighter) | **Summer Visitors**, summer days 15-21: one extra walk-in guest a day if a room is ready | Morgan |

**Interaction with the 4-phase day:** the phases are unchanged. Seasons only change the tint curve (`Calendar.tint(season, phase)` multiplies the existing `_apply_tint`), props and festival events. Festival events happen in the evening phase. No festival may block required progress for more than 3 days, and the reception errand always exists.

**Seasonal dates:** each candidate has **one** featured seasonal date in their season (table above). It is available on any visit in that season once `route == "dating"` and the first date is held. It gives +10 affinity the first time only; repeats in later years are flavour (`dates` records `"winter_y1"`). Any candidate present on a festival day, at friend level or above, gets a one-line festival cameo, so festivals reward friendship as well as dating.

**Cadence interaction ("the season-end pull"):** if a seasonal date is pending and the candidate's `next_visit` falls after the season's last day, set `next_visit = season_end - 2` ("I would hate to miss the lanterns"). This is deterministic and testable. A missed pulled visit is rescheduled by letter as usual; if the season still ends without the date, it waits for next year. **Commitment never requires a seasonal date.** Ceremonies never land on a festival day; they shift by +1.

---

## 3. Wings and progression
The lobby's back wall is full, so 5a adds a **Grand Hall** map: an archway on the free span of lobby wall between Room 105's door and the town door (x≈250-430). The hall is the hub for the ballroom, library and tea room, kitchen and dining room, and the courtyard. The west wing opens off the courtyard, and later through Room 105's panel. The basement is reached through the lobby's existing `door_stair` (revealed by Eleanor).

Economy reminder: today one arrival a day gives about 65 net, plus up to 20 for a request and 20 for the errand, so roughly 105 coins on a good day. Room 103 costs 150 and Room 105 costs 200.

| Wing | Unlock condition | Cost | Adds to the daily loop | Gates | Slice |
|---|---|---|---|---|---|
| **Ballroom** | Room 105 repaired and Ambrose resolved (Phase 4 done) | 400 (Rowan) + piano: strings 60 (Lucien) + action and tuning 80 (Rowan) = **540** | **Evening event**, once a day in the evening, if any guest is staying: +5 per staying guest, +10 each if Adrian is staying and plays. Festival indoor venue. | Clue W1 (piano memory), Adrian's introduction, **proposal and ceremony venue** | 5a |
| **Library and tea room** | Ballroom restored | **350** | **Afternoon tea**: take tea from the tea-room urn to the tea table, +10 per staying guest (max 2). The library lends a "library book" (gift value 4; Lucien's book stays at 8). Reading-nook decor (quiet). | Clue W2 (lamp accounts), Morgan's introduction, Vivienne's date moves here once built | 5b |
| **Kitchen and dining room** | Ballroom restored | **450** | **Dinner service**: pick one of 3 dishes per staying guest (broth for quiet, pie for warm, fish for elegant, black bread for mysterious): +15 matched, +8 otherwise. Bake a free pastry once a day. | Clue W3 (dumbwaiter), Morgan's darkroom (scullery) | 5b |
| **Courtyard** | Library *or* kitchen restored | **250** | 3 outdoor decor slots (planter, bench, lantern); "fresh air" counts as an amenity for stars; Pip | Clue W4 (well), Isolde's introduction (she signs the ledger), the spring party, the route to the west wing | 5c |
| **West wing** | Courtyard restored | **500** (corridor + Room 107), Room 111 +200 | Two more guest rooms; **a second daily arrival** from the day after Room 107 opens | Clue W5 (lamp-ring drawing in Room 109), Isolde's quest, Vivienne's study behind the 105 panel | 5c |
| **Basement and sealed stairwell** | Clues W1-W5, plus Ambrose's three clues, the silver key, and *either* the lamp-key *or* Ambrose on duty | **0** (Rowan won't take money for it) | None until the legacy choice; afterwards depends on the outcome (section 7) | The endgame and the legacy choice | 5d |

Totals: about 2,290 coins of required work (540 + 350 + 450 + 250 + 500 + 200), plus optional decor. With income rising (ballroom +5-25, tea +20, dinner +30, a second arrival +65 from 5c), a first full run reaches the basement around **day 32-40**. That is late Autumn to mid Winter, so the player sees the Lantern Festival and usually the Long Night before the ending. Room 109 is Isolde's drafting room. It is not rentable while she is there; if she moves on, it becomes "The Architect's Room" (elegant).

**v4 arrivals (5c):** `arrival` becomes `arrivals: Array` with at most `1 + (1 if Room 107 restored)` per day. Candidates take a slot first and pool guests fill the rest. The lobby shows up to two waiting guests (`guest_waiting_0`, `guest_waiting_1`).

---

## 4. Staff and upgrades
| Staff | Unlock | Wage | Does | Never does |
|---|---|---|---|---|
| **Hettie Moss**, housekeeper | 2 stars | 15/day | Each morning cleans and restocks up to 2 dirty, unoccupied rooms (dirty → ready) | Change decor, enter occupied rooms, touch quest props |
| **Beatrice Finch**, concierge | 3 stars | 20/day | At the start of evening, seats a waiting **pool** guest in the best ready room (preference match, then lowest number). Holds waiting **candidates** in the lobby until night so they are never "missed". Her old book gives the optional storm-night reservations clue `ctx_storm_register`. | Auto-check-in a romance candidate; talk or gift for you |
| **Ambrose Quill**, night porter | Only if he stayed (Phase 4) | none ("I was never paid, and I see no reason to start.") | Existing ledger hint; from 5d, lights the lamps each night under the Keep legacy | Work by day ("Miss Finch has the day. We have an understanding.") |

**Wages, without softlocks:** wages are charged in `sleep()` after checkouts settle. If the hotel can't pay a wage, that person takes the next day off, unpaid, with no debt, no quitting and no penalty. Cash never goes below 0 (the existing `validate()` rule). Hiring and dismissing at the reception desk are free and can be undone at any time. Every chore staff do remains doable by hand.

**Ambrose's two endings stay equal:** if he left, nothing is missing from staffing (night isn't a service shift), and the lamp-key's perk mirrors his. In 5d it lights the hotel's lamps on its own, "warmer than it ought to be".

**Reputation stars (1-5)**, computed and deterministic: 1 base; +1 for 3 or more guest rooms restored; +1 for 2 or more amenities (ballroom evening, tea, dinner, courtyard); +1 if 6 of the last 10 settled stays matched the guest's preference or had their request met; +1 for 5 or more guest rooms. Unlocks use **`stars_best`** (a high-water mark), so a weak week never re-locks anything. Unlocks: 2★ housekeeper, 3★ concierge, 4★ Summer Visitors walk-ins plus a "grand" decor tier at Lucien's, 5★ a newspaper write-up (flavour). **Stars never touch affinity**, and a rules test says so.

---

## 5. Romance roster

### 5.0 The commitment mechanic, designed once
**Gate (all of these):** `route == "dating"`, `ending == "dating"` (first date held), `quest_done`, `affinity == 100`, `partner == ""`, no haunting active. Seasonal dates are not required.

1. **"The future" talk.** The objective line reads "Adrian wants to talk about the future." The player raises it from the candidate's menu. The player chooses: **Ask to marry** / **Ask to make it permanent, your own way** (partnership) / **"I'm happy as we are"** (stays dating, a complete ending; the talk can be reopened later) / **"Not yet"** (nothing changes, no penalty).
2. **Response.** Authored per candidate. It is always a yes at this point, because mutual interest was established on the dating route, but each candidate shapes it (see each route). No candidate is ever "won" by affinity alone; the talk is the explicit choice.
3. **Ceremony scheduled** on the partner's next visit (or in 3 days for night/resident presence), in the venue (default: the restored ballroom), in the evening phase. A missed ceremony visit is rescheduled like any visit. Ceremonies never fall on festival days.
4. **Ceremony.** A short scene with guests: resolved companions (Ambrose if on duty, friend-ended candidates, Pip from 5c) each get one line. One flavour choice for the vows.
5. **Afterwards:** `commit = "committed"`, `commit_kind = "marriage" | "partnership" | "vow"`, `partner = id`. The partner's own presence model, shared space, own project and one small daily help (never money) switch on. Five `_after_N` talk topics, and one anniversary line per season.
6. **One partner at a time.** While `partner != ""`, other candidates' invitations and future talks are closed. Their friendship content continues. If the player is dating someone else at the moment of commitment, that route turns to friendship with an authored kind scene ("I saw it coming. I'm glad.") and keeps its friendship ending.
7. **Parting.** "Talk about us" in the owner's quarters lets the player end it gently. The relationship goes to `commit = "parted"` and friend status; `partner = ""`. No hotel or story progress is lost (decision 2).

Stage names for the journal: acquaintance, friendship, close bond, dating, together, engaged, married, partners, vow (Isolde), parted (shown as "friends").

### 5.1 Adrian Thorne: "Eleanor's Last Piece"
**Voice:** warm, quick and self-mocking; he deflects with jokes and goes quiet at the keys. Sample lines: *"I play other people's music very well. It's the perfect place to hide."* At the broken piano: *"Half the hammers are gone. It isn't a piano, it's an opinion about one."*

**Introduction:** Lucien mentions "a pianist asking after the hotel's piano". Adrian arrives 2 days after the ballroom is restored. **Cadence:** every 5 days, a 1-night stay; he plays the ballroom evening event when present. **Gifts:** sheet music (new shop item, 10), tea 4, pastry 3, candle 2.

**Why he came:** his grandfather Thomas's diary says *"Road closed. Couldn't reach the Hollow. She will have played without me."* He wants to play the piano his grandfather never heard. He does not know about Eleanor. The player does.

**Personal quest at 50, "Eleanor's Last Piece":**
1. Talk: he has her melody from the diary, but only the first bars.
2. **Page 1**, in the restored piano's bench (requires the piano restored, which is wing work open to everyone). The bench also holds **Eleanor's real letter**, yellowed: the one the player promised in Phase 1 to "carry where it was always meant to go".
3. **Page 2**, in Room 103's bedside drawer. It appears once the quest has started (`adr_page2`).
4. **Page 3 is missing.** Adrian spends a visit writing the ending himself, the first music of his own he has finished. This is the turn in his character.
5. **Performance**, at night in the ballroom. This is the `piano` haunting's Adrian variant (intensity 3): the storm-night ball fills the room, and for one bar Eleanor is at the keys beside him. Choice: give him the letter now, or later. There is no wrong answer, and the letter stays deliverable from his menu.

**Friendship ending:** "Thursdays." He keeps a standing booking as the hotel's visiting pianist, and his letter says the road is easier when one place is fixed.

**Dating invitation (75)**, after the quest: *"I'd like to play something for one person. I'm told that's called a date."* **Date:** a private candlelit performance in the ballroom (from the plan).

**Seasonal date (Winter):** the Long Night. He plays for the snowed-in guests and asks the player to dance, badly.

**Commitment variant:** he raises his own question, whether to keep touring. Player preference is asked, and both answers are complete. **Settle:** he becomes `resident`, with a shared suite and away every 5th day for a concert. **Tour:** he keeps a pre-booked visit every 4 days that the concierge always holds, a long-distance commitment. Marriage or partnership is offered either way. At the ceremony the piano plays Eleanor's completed piece by itself.

**Mystery tie:** W1 is richer with him, but the piano memory also happens **without** him (5a); the clue never depends on the route. In the Let It Rest ending, Eleanor's completed piece is the lullaby. If his route reached the performance, he plays it; otherwise the piano plays alone.

### 5.2 Morgan Reed: "Long Exposure"
**Voice:** bright, nerdy about lenses and light, and suddenly sincere. Sample lines: *"Nobody photographs the back stairs. That's where buildings keep the truth."* and *"I don't hunt ghosts. I keep them company for about a thirtieth of a second."*

**Introduction:** 2 days after the library or kitchen is restored (whichever is first). **Cadence:** alternating 3 and 5 days, 1-night stays. **Every visit brings a print from the last visit**, a letter-like item read at the desk. **Gifts:** film (new café-counter item, 8), pastry 5, tea 3, candle 2. Books are 1 ("I only read captions").

**Their fear:** for years people have called their photographs tricks. Underneath that, they are afraid that what they photograph is lonely and that they are the only one who sees it.

**Personal quest at 50, "Long Exposure":** their great-uncle kept the lighthouse. His last plate, from the storm night, shows every hotel window dark and **one light inside the cliff below the hotel**. Morgan wants to know what that light was. Three optional night investigations, each a short walk with Morgan; the print arrives on the next visit:
1. **Library:** the print shows Honora's portrait wearing the porter's lamp-key on a chain (`ctx_honora_key`).
2. **Kitchen:** the print shows the dumbwaiter tray holding eleven lit candles (`ctx_eleven`).
3. **Seafront at dusk** (a new compact town map; see 5b): the print shows a lit opening in the cliff, the Hollow's sea mouth (`ctx_sea_mouth`).
4. **The exhibition choice**, made together: show the prints in the tea room (public) / give them to the ledger (private) / keep one back that shows a face they won't name. Every option is valid, and the choice flavours the legacy epilogues.

**Friendship ending:** a darkroom in the old scullery as a standing arrangement. The hotel becomes their base between trips.

**Dating invitation (75):** *"Come to the lighthouse with me at night. Purely for photography. Also not."* **Date:** a seaside walk on the seafront at dusk.

**Seasonal date (Summer):** a lighthouse walk on the shortest night. They also get a Lantern Festival cameo.

**Commitment variant:** if marriage is proposed, Morgan says yes and asks to do it their way: *"A wedding feels like a photo I'm in instead of taking."* They offer the lighthouse at dawn as the venue, and the player can choose it or the ballroom. Presence: `resident` with away trips (2 days in every 5). The darkroom becomes a gallery, their own project.

**Mystery tie:** only optional context clues (`ctx_*`), which change ending dialogue. The great-uncle's plate is the only outside witness that the lamp ring was relit that night: the light in the cliff was Isolde.

### 5.3 Isolde Fairfax: "The Drawings"
**Voice:** reserved, elegant and precise. She speaks in an architect's terms and answers questions with questions. Sample lines: *"I'm waiting for my room. They tell me it isn't finished. I'm inclined to agree with them."* and *"You keep the lamps lit. Good. Someone should."* When given tea: *"I can't drink it. I like holding it. Thank you."*

**Introduction:** once the courtyard is restored, the ledger begins signing *"I. Fairfax, Room 109"*. Room 109 is in the still-sealed west wing (intensity 2). She appears at night in the courtyard. **Cadence:** `presence: night`, every third night; no room used and no missed visits (she is simply there next time). **Gifts:** candle 8 (light matters to her), pencil (new antique-shop item, 6), book 3, tea 1.

**Truth:** she designed the west wing and the eleven-lamp ring in the Undercroft. On the storm night she went down to relight it and told Honora to seal the stair behind her. She does not remember the last hour, because the Hollow kept it. **Unfinished business:** she does not know whether it worked, or whether anyone followed the voices into the sea because her ring failed.

**Personal quest at 50, "The Drawings"** (finding her four drawings):
1. The stair-landing sketch at Lucien's. This is Vivienne's quest clue too, so the step is shared and already done for players who finished Vivienne's quest. Isolde recognises her own hand.
2. The ballroom ceiling counterweight plan, in the ballroom's chandelier winch (5a content, found in 5c).
3. The well plan in the courtyard, after the `well` haunting.
4. The ring plan in Room 109's drafting table, which is also clue W5.

Then comes **the landing** (the `landing` haunting, intensity 3). At night in the west wing, the doorless landing from the sketch appears. She walks down three steps, remembers relighting the ring, and asks: *"Did anyone else go down?"* The player answers from the library's storm-night register (W2 area) or Beatrice's book: **every guest checked out the next morning, except one line, "I. Fairfax, Room 109, no checkout."** Nobody followed. The ring held.

**Her freedom never depends on dating.** After the quest she can **move on** or **stay by choice**. The conversation is available whenever the player raises it ("What do you want now?"). Isolde chooses after hearing the player's view; the player's line is advice, never a command (decision 4). Both outcomes are reachable at friendship or dating level.
- **Moves on (friendship or romance):** dawn in the courtyard. She leaves a drawing of the hotel as it is now, signed. Room 109 becomes rentable. The relationship ends as "remembered": complete, not failed, and the partner slot stays free.
- **Stays (friendship):** Room 109 stays hers. She redraws the west wing's lighting, which gives night tint warmth in the west wing (her project).

**Dating invitation (75), only if she has not moved on:** *"Walk the west wing with me tonight. I'd like to show you what it was supposed to be."* **Date:** the west wing as she designed it (a memory tint of the same map).

**Seasonal date (Spring):** the moonlit courtyard, when the hotel briefly shows its past (from the plan).

**Commitment variant:** **a vow, not a marriage** (`commit_kind: "vow"`). It is held at the lamp ring after 5d, or in the courtyard by moonlight before 5d. She stays, present every night. If she later chooses to move on, the commitment ends as "remembered", not "parted"; that is her choice, and the player can't block it. **Alternate ending:** in romance, moving on after the vow is a bittersweet complete ending with its own scene.

**Mystery tie:** she is the storm night's missing hour. If her route is not done, she is revealed in the basement anyway, at the eleventh lamp (section 7), so the main story is never gated on her route.

### 5.4 Vivienne in Phase 5 (beyond the retrofit)
Her rooms leaked from the Hollow: it has been "writing" to the one guest who listens. In 5d her newest pages describe a twelfth room, a cave with a ring of lamps, before the player has seen it (an optional hint). In 5c the room behind Room 105's panel becomes her **study** in both her friendship and committed endings, which pays off "a standing arrangement".

---

## 6. Vivienne commitment retrofit (5a)
- **Getting to 100:** after her first date she sits at about 85-95. New dating-stage content: `viv_love_1..5` talks (still +5 once a day) and dating-tone gift lines. That is two or three visits of ordinary, freely chosen interaction. No new grind.
- **The gate:** section 5.0, unchanged. A v2 save already at 100 with `ending: "dating"` sees the future talk on its next visit after migration.
- **Explicit choice:** `viv_future` offers the four options. She answers marriage with *"I have opinions about weddings. Most of them are about the food."* and partnership with *"Yes. Write it down somewhere I can't edit it."*
- **Proposal in the restored ballroom:** if the player chose marriage, they ask her in the ballroom on her next evening visit (`viv_proposal`). Her line: *"This is the only room in the hotel I never dreamed first. I would like us to write this one ourselves."* If the ballroom isn't restored yet, the option still exists and its objective says so. The proposal waits; nothing is lost.
- **Ceremony:** next visit, evening, in the ballroom (5.0, step 4).
- **Afterwards:** presence becomes `resident`. She is at the hotel every evening except every 5th day, when she visits her publisher. Shared space: her writing desk and a second chair by the owner's fireplace (owner's-quarters props). Own project: her novel *The Hollow*, with one chapter shared each season through the existing letter slot. In 5c her study behind the panel opens. Small help: each morning she writes the day's welcome card, which names the arriving guest's preference in the objective line (information, never coins).
- **Survives save/load and migration:** all state lives in `relationships.vivienne` and `partner`. Tests: `test_commit_reload` (commit, save, load, same stage and `partner`, no second ceremony); `test_migration_v2_v3` (the dating fixture keeps affinity, ending and steps, and gains `commit: ""`); `test_commit_gate_friend_never` (the friend and declined fixtures at 100 never see `viv_future`).

---

## 7. Endgame mystery: "Below the Lamps" (5d)

### 7.1 What Ambrose's threads pay off
| Phase 4 thread | Payoff |
|---|---|
| The cellar was sealed on orders | Isolde asked Honora to seal it behind her, so that nobody would follow the voices down |
| The lamps were lit to keep something quiet | The Hollow sleeps in steady light and a full house; in the dark it listens, replays and calls |
| The owner was protecting something beneath the building | Both ways. Honora protected the town from the Hollow, and the Hollow from the town: the council wanted to blast the cave after the storm. She kept the lamps lit alone for forty years. |
| The storm night | The Lantern Ball. At midnight the ballroom lamps were dimmed for Eleanor's last piece, the storm blew out the west-wing lamps, and the Hollow woke. |
| Eleanor's sealed stairwell | Leads down to the Undercroft. The silver key opens its inner gate; the porter's light gets you across. |
| The bell on your first evening | Honora died and the lamps went out, and the Hollow rang for someone. Reopening the hotel has been keeping it quiet ever since. |

### 7.2 Authored clue chain (required clues come from wings, never from romance)
| Clue | Source | Content |
|---|---|---|
| `clue_floorplan` | Eleanor (done) | The sealed stairwell exists |
| `clue_porter`, `clue_cellar_orders`, `clue_lamps_ritual` | Ambrose (done) | Sealed on orders; lamps keep something quiet |
| **W1** `clue_midnight_waltz` | Ballroom: the `piano` haunting, the first night after the piano is restored | Lamps dimmed at midnight for Eleanor's piece; the floor answered; guests heard their names called from below |
| **W2** `clue_lamp_accounts` | Library: restore the catalogue (shelve 3 boxes) | Forty years of lamp oil for a closed hotel. Margin note in Honora's hand: *"It sleeps when the house is full."* |
| **W3** `clue_dumbwaiter` | Kitchen: the `dumbwaiter` haunting at night | A tray comes up from below with a warm cup and a ticket: *"Undercroft. 11 lamps."* |
| **W4** `clue_well_breath` | Courtyard: the `well` haunting | The well breathes with the tide. A dropped candle sinks still lit, and far below there is a ring of dark lamps. |
| **W5** `clue_lamp_ring` | West wing, Room 109's drafting table | Isolde's plan: eleven lamps around "the Hollow". *"If the ring fails, someone must go down with a light. Seal the stair behind them."* |
| Optional `ctx_*` | Morgan's prints, Beatrice's book, Isolde's landing | Change ending dialogue only |

When all of these are held, the ledger's floor plan redraws the stair going *down*, and the objective becomes "Ask Rowan to open the stairwell." Rowan does it for free: *"Not charging for this one. I'd rather not have been paid for it."*

### 7.3 The basement sequence
**Both Ambrose endings stay valid.** The stair is dark, and the Hollow listens in the dark. You need a light it knows: the porter's.
- **Ambrose stayed:** he walks you to the stair foot with his lantern and stops there. *"I was told to keep everyone out. I'll make one exception. I'll keep the lamps lit up here, so you can find your way back."* The lamps behind you stay lit.
- **He clocked off:** the lamp-key fits the porter's lantern hanging by the stair, and it lights itself in your hand, warm. The lamps behind you stay lit "because someone is still minding them".
- Same information either way; only the tone changes, as in Phase 4.

1. **Cozy (day):** Rowan opens the stair. Pip sits on the top step. Any candidate present at friendship level or above gets one line of encouragement.
2. **Uncanny:** the stair has more steps than the floor plan allows. At the bottom is the cellar door from Ambrose's corridor, seen from the other side.
3. **Haunting:** the Undercroft, a sea cave. Eleven dead sconces stand in a ring around a black pool, and the last one is on a causeway across the water. The music is replaced by the tide.
4. **Horror (intensity 4): "The Hollow plays you back."** This is deliberately different from the corridor:

| | Porter's Corridor (Phase 4) | Undercroft (Phase 5) |
|---|---|---|
| The player's task | Walk forward | Relight the ring: hold to light each sconce |
| What pushes back | Standing still lets the silhouette gain ground | Familiar voices call from off the lit path, toward the water |
| Light | Lamps go out ahead | You carry the only light; each lamp you light is safe ground |
| What gets worse | Distance closes | Each step toward a voice shrinks your light and raises the tide by one visible notch |
| The peak | A silhouette at the end | At the eleventh lamp the front-desk bell rings behind you. Across the pool the Hollow replays **your own first evening**: you, at the desk, answering the bell. |
| Sound | Music drops out | Tide, plus the hotel's theme reversed (`reversed_bell` already exists) |

At the third tide notch the scene fades, and you are at the stair foot with every lamp you lit **still lit**. Progress is kept, nothing is lost and there is no fail state. Retreat up the stair works at any time. Voices are captioned text with abstract tones, never synthesized speech, and never anything a character didn't plausibly say (*"You left the kettle on."*, *"Room 103 is asking for you."*). Lighting the last lamp means turning your back on the voices and holding for 3 seconds. A new setting, "hold-to-interact off", makes it a single press. "Reduce flashes" and "reduce shake" apply as in the corridor.

5. **Turn:** with all eleven lamps lit, the pool stills. The Hollow speaks once, in **Honora's** voice, because it kept her too: *"It is not wicked. It is only a place that cannot forget, and it was alone for a very long time before we built a house on it."* If Isolde's route isn't done, she is standing at the eleventh lamp, and her identity is revealed here. If it is done, she stands beside you.
6. **The legacy choice**, at the water's edge.
7. **Recovery:** the climb back up to a lobby with every lamp lit, staff and present friends waiting, and a ledger entry in the player's own hand.

### 7.4 The closing choice: the hotel's legacy (permanent, none bad, play continues)
| Outcome | What it means | What changes afterwards |
|---|---|---|
| **Keep the Lamps** | Take up Honora's pact: a warm, full house above a sleeping Hollow | A one-press nightly lamp round at the stair, done by Ambrose if he's on duty or by the lamp-key if he isn't. The ledger occasionally signs a new echo, so small seasonal "visiting spirit" stories continue as post-game content. |
| **Open the House** | Tell the town the truth. The Undercroft becomes the Listening Room, where people come to hear the echoes of those they lost, and the Hollow, no longer alone, stops calling. | A new guest type (listeners) with short repeatable requests; reputation +1★ (cap 5); Morgan's exhibition becomes part of it; Lucien and Rowan react |
| **Let It Rest** | Play Eleanor's completed piece (by Adrian if his performance happened, otherwise the piano) with all eleven lamps lit, and sing the Hollow to sleep for good. Unclaimed echoes, like the ledger's storm-night crowd, are released. | Nights are quieter and the lamps become optional. The Lantern Festival becomes a memorial. **Spirits who chose to stay (Ambrose, Isolde) stay**, because they are anchored by choice, not by the Hollow; the choice never overrides an earlier one. |

No outcome closes a romance route, a friendship ending or hotel progression. Epilogue lines vary by who was resolved and how (Ambrose stay or leave, each candidate's ending, Morgan's exhibition choice). `endgame.legacy` is stored once; the `undercroft` haunting can't be re-run.

---

## 8. Build slices

### 5a: Foundation, ballroom, Adrian, Vivienne commitment
**Scope:** v2 fixtures; `hotel.gd` split; `Rel`, `Cond`, `Actions` and `Haunting` (Porter migrated); save v3; `Calendar` with season tints and the **Lantern Festival**; the Grand Hall; ballroom restoration and the piano (3 purchases); the `piano` haunting (W1); Adrian's full route, including the winter seasonal date; the generic commitment mechanic; Vivienne's retrofit, including the proposal and ceremony.

**New rules:** visit-collision bump; season-end pull; seasonal date gives affinity once; the commitment state machine with one-partner exclusivity; ballroom evening event once a day; wing purchase pays once.

**Headless tests (`tests/run.gd`):** `test_calendar_seasons`, `test_festival_days`, `test_candidate_defs_valid`, `test_dialogue_graph` (extended to every candidate prefix), `test_migration_v2_v3`, `test_porter_after_refactor`, `test_visit_collision`, `test_season_end_pull`, `test_seasonal_date_once`, `test_wing_restore_once`, `test_piano_parts`, `test_piano_memory_once`, `test_ballroom_event_once_per_day`, `test_adrian_cadence`, `test_adrian_routes` (friend, dating, declined), `test_letter_delivery_once`, `test_commit_gate`, `test_commit_not_yet_and_as_we_are`, `test_commit_exclusive`, `test_commit_reload`, `test_commit_gate_friend_never`, `test_ceremony_reschedule`, `test_review_not_romance` (extended to Adrian).

**Playwright:** `tests/e2e/phase5a.mjs` with the scenarios "hall and ballroom restore", "piano memory at night", "adrian friendship route", "adrian dating and winter date (fixture at day 48)", "vivienne proposal from a migrated v2 dating save, ceremony, reload" and "lantern festival (fixture at day 20)"; `tests/e2e/phase4.mjs` must stay green.

**Art (`tools/gen_art.py`, 8-colour palette):** `bg_hall`, `bg_ballroom`, `bg_ballroom_memory` (palette swap), `piano_broken`, `piano_restored`, `chandelier`, `char_adrian`, `lantern_string`, `festival_stall`, `leaves_prop`, `snow_prop`, `viv_desk` (owner's quarters).
**Audio (`tools/gen_audio.py`):** `music_waltz` (Eleanor's piece in the existing A-minor theme), `piano_detuned`, `festival_murmur`, `snow_wind`.

**Risk:** this slice is mostly refactor. Hidden coupling (`window.__hh` fields, e2e selectors, `porter_stage` reads) can break Phase 4 quietly. Mitigation: keep the `Romance` wrapper and the porter getters, and run `phase4.mjs` after every refactor commit.

**Suggested `/goal` text for 5a:**
> Build Phase 5a per `docs/GAME_PLAN.md` and `docs/PHASE5_PLAN.md` (sections 1, 2, 3 ballroom, 5.0, 5.1, 6). Done when: (1) v2 save fixtures are committed first, `scripts/hotel.gd` is split with no behaviour change, and relationships and hauntings are data-driven (`Rel`, `Cond`, `Actions`, `Haunting`) with Vivienne and the Porter running on them and every Phase 4 test and `tests/e2e/phase4.mjs` still green; (2) a calendar derives 28-day seasons from the day number, changes the tint, shows the season in the ledger, and holds the Lantern Festival on autumn day 21; (3) the Grand Hall and the ballroom can be restored through Rowan and Lucien, the piano restored in parts, and its night memory gives its clue exactly once; (4) Adrian Thorne is introduced after the ballroom opens and his route works end to end: cadence, one talk and one gift a day, his personal quest including delivering Eleanor's letter, friendship-only and dating endings chosen in dialogue, and his winter seasonal date; (5) optional commitment works for Vivienne at affinity 100 through an explicit "future" talk, with marriage, partnership, "as we are" and "not yet", a proposal and ceremony in the restored ballroom, one partner at a time, and nothing blocked if the player declines; (6) headless tests cover season maths, the seasonal date and wing purchase paying once, commitment surviving reload, friend and declined routes never seeing a proposal, and v2 → v3 migration of real fixtures; (7) Playwright plays the ballroom memory, both Adrian routes and Vivienne's proposal from a migrated v2 save in the browser; (8) saves from the current build still load (version bump plus migration). Update FEATURES.md and commit per feature.

### 5b: Library and tea room, kitchen and dining room, Morgan, staff
**Scope:** both wings and their daily services; W2 and W3 (the `dumbwaiter` haunting); the seafront town map (from the plan's first town expansion: a compact cliff path with the lighthouse in the background); Morgan's full route with prints delivered on the next visit; housekeeper, concierge and stars; the Long Night and Summer Visitors festivals; Vivienne's date upgrades to the library; the `Romance` wrapper is removed.

**New rules:** afternoon tea and dinner once a day; a print delivered exactly once and never twice on reload; wages never take cash below 0; a missed wage means a day off; stars use the high-water mark; the concierge never seats candidates.

**Headless tests:** `test_library_restore_clue`, `test_tea_service_once`, `test_dinner_match_once`, `test_dumbwaiter_once`, `test_morgan_intro_either_wing`, `test_morgan_routes`, `test_print_next_visit_once`, `test_exhibition_choice_each`, `test_staff_wage_no_debt`, `test_staff_dismiss_rehire`, `test_concierge_skips_candidates`, `test_housekeeper_skips_occupied`, `test_stars_high_water`, `test_stars_no_affinity`, `test_snowed_in_no_block`.

**Playwright:** `tests/e2e/phase5b.mjs` with "tea and dinner service", "dumbwaiter night", "morgan investigation → print next visit → reload", "morgan dating seafront", "hire and dismiss staff with low cash".

**Art:** `bg_library`, `bg_tearoom`, `bg_kitchen`, `bg_dining`, `bg_seafront`, `bookcase`, `tea_urn`, `range`, `dumbwaiter_open` and `dumbwaiter_shut`, `char_morgan`, `char_hettie`, `char_beatrice`, `print_frame`.
**Audio:** `dumbwaiter_bell`, `camera_shutter`, `sea_waves`, `kitchen_bustle`.

**Risk:** two service mini-loops can turn "make the hotel yours" into chores (the plan warns about this). Keep each service to one or two presses, and let staff do the routine part from 2★.

### 5c: Courtyard, west wing, Isolde
**Scope:** save v4 (`arrivals`, Rooms 107, 109 and 111); courtyard decor slots, Pip and the `well` haunting (W4); the Spring Reopening; the west wing, Room 109 and W5; a second daily arrival; Isolde's full route, including the `landing` haunting and stay or move on; Vivienne's study behind the panel.

**New rules:** at most two arrivals a day, candidates first; `night` presence without a room; Isolde's freedom available after her quest regardless of route; moving on frees Room 109 and the partner slot; Pip sits by the nearest unresolved clue (a deterministic lookup, never random).

**Headless tests:** `test_migration_v3_v4`, `test_two_arrivals`, `test_candidate_priority_arrivals`, `test_courtyard_decor`, `test_well_once`, `test_pip_points_at_clue`, `test_isolde_night_presence`, `test_isolde_freedom_without_romance`, `test_isolde_stay_or_move_on` (each at friend and dating level), `test_isolde_vow_then_move_on`, `test_room_109_after_move_on`, `test_shared_sketch_step` (Vivienne and Isolde share the Lucien sketch).

**Playwright:** `tests/e2e/phase5c.mjs` with "courtyard and pip", "two guests waiting", "isolde landing (prepared save)", "isolde moves on as a friend", "isolde vow and reload".

**Art:** `bg_courtyard`, `well`, `planter`, `bench`, `garden_lantern`, `char_pip` (a small 4-direction sheet), `bg_west_wing`, `bg_west_wing_memory`, `drafting_table`, `char_isolde` (spectral `#83C0BA` palette), `landing`.
**Audio:** `well_breath`, `cat_purr`, `moon_theme` (the day theme, sparse).

**Risk:** Isolde is the hardest writing in the phase. A spectral romance must read as bittersweet and adult, never as the player keeping a ghost. Her choice must be visibly hers. Have Tim review her draft dialogue before it is wired in.

### 5d: Basement endgame and the legacy choice
**Scope:** the clue gate; Rowan opening the stair; both porter-light variants; the `undercroft` haunting with its intensity-4 relight loop; Honora's echo; the legacy choice and its three post-game states; epilogue variants; the "hold-to-interact off" setting; a FEATURES.md Phase 5 summary.

**New rules:** gate on W1-W5 and Ambrose's clues plus the silver key plus the lamp-key or Ambrose on duty; lit lamps persist across retreat and reload; the tide resets to the stair with no loss; the legacy is set exactly once; post-legacy, all routes are still completable.

**Headless tests:** `test_basement_gate_porter_stay`, `test_basement_gate_porter_leave`, `test_basement_gate_missing_clue`, `test_lamps_persist_retreat_reload`, `test_tide_reset_no_loss`, `test_legacy_keep`, `test_legacy_open`, `test_legacy_rest_spirits_stay`, `test_legacy_once`, `test_routes_after_legacy`, `test_full_phase5_arc` (a rules-only simulation from day 1 to the legacy choice with one candidate committed).

**Playwright:** `tests/e2e/basement.mjs` (prepared save; both Ambrose variants; retreat mid-ring; tide reset; reduce-flashes on) and `tests/e2e/legacy.mjs` (three outcomes from one prepared save, with a reload after each).

**Art:** `bg_stair`, `bg_undercroft`, `sconce_dark` and `sconce_lit`, `causeway`, `pool_tiles`, `char_honora_echo`, `char_player_echo` (a palette swap of the player sheet), `porter_lantern`.
**Audio:** `tide_loop`, `undercroft_drone`, `theme_reversed`, `voice_tones` (abstract, captioned), `bell_behind`.

**Risk:** the intensity-4 peak relies on the player recognising their own first evening. If the replay reads as a generic jump scare, it fails. Prototype it as a graybox before the art, and play it with sound captions only, to check that it still works without audio.

### Not in Phase 5
Rowan, Lucien or Mara as candidates; the cemetery and woodland trail; a continuous clock; grid furniture; more than one save slot.

---

## 9. Decisions needed from Tim
1. **Commitment shape.** Offer both marriage and partnership to every candidate except Isolde, who is vow only? *Recommend: yes.*
2. **Breakups.** Can a committed relationship be ended from the owner's quarters, and can the player recommit with the same person later? *Recommend: yes, ending returns the relationship to friendship with no loss; recommitting with the same person is allowed after one season.*
3. **Dating more than one person before commitment.** *Recommend: allowed. Committing closes the other romances with a kind authored scene and keeps their friendship endings.*
4. **Can Isolde's route end with her leaving, even in romance and even after a vow?** *Recommend: yes. She decides after hearing the player's view, and the player can never forbid it.*
5. **Adrian as Thomas's grandson.** Is delivering Eleanor's letter a satisfying payoff, or too neat a coincidence? *Recommend: keep it. It closes the Phase 1 promise.*
6. **Who died on the storm night?** *Recommend: only Isolde. Ambrose lived a long life, and his ghost is the part of him the Hollow kept. That stays consistent with "the silhouette is his own memory".*
7. **How dark the basement goes.** Familiar voices calling the player toward the water, and the player's own first evening replayed. *Recommend: yes to both. Never show anyone drowning; the tide stays abstract (a water line). The reduce-intensity setting swaps voices for bell tones.*
8. **Basement gate.** Require all five wing clues, or any four? *Recommend: all five. The wings are the point of the phase, and the costs total about 2,300 coins, roughly 35 in-game days.*
9. **Staff wages and unlock levels.** *Recommend: housekeeper 15/day at 2★, concierge 20/day at 3★, with no debt ever (a day off instead).*
10. **The legacy choice.** Permanent, or revisitable once a year at the pool? *Recommend: permanent, like Ambrose's choice, with post-game content for each outcome.*
11. **Honora Pell and the player's link to her** (a distant relative who once asked why the lamps were lit). *Recommend: keep it light. It appears only in her echo's last line.*
12. **Local candidates.** Rowan, Lucien and Mara are named as relationship candidates in the plan. *Recommend: friendship only in Phase 5; revisit after the four routes ship.*
