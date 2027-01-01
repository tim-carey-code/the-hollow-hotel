# Phase 6d: Every Guest Matters (build plan)

**Status:** planned 2026-12-22, not built. Two things need Tim's OK first: section 2, and the dialogue in `PHASE6D_DIALOGUE.md`.
**Starts after:** sound slices S1 and S2 are merged (`AUDIO_PLAN.md` section 9), because 6d adds its sounds to S1's list and edits the same flows.
**Already drafted:** `data/guests.json` (65 requests, 12 guests, 12 rumours, 3 stories) and `data/dialogue_f_stories.json` (40 scene nodes). The game doesn't use them yet.

## 1. What the player gets
- Guests ask for one to three things per stay, of six kinds, instead of always one fetch.
- `R` opens a board that shows who wants what, where to find it, and by when.
- Every story the player finishes becomes a rumour. Six of the rumours bring a new guest.
- Ivy, Theo and Harold come back three times each, and their stories move on one step per visit.
- Eight new guests. Players meet seven in 6d. Rosalind is built and tested now but arrives after the lighthouse mystery in 6e.

Nothing in the main story depends on any of this. Every request can be ignored or missed without a penalty.

## 2. For Tim to decide
Already approved (2026-12-22): "meet" as a kind of request, dinner as a normal dinner service, suitcases as a separate +5 bonus, Rosalind built now, and two sample guests before the rest are drawn.

These are new since the outline, and I recommend yes to all five:

| # | Proposal | Why |
|---|---|---|
| 1 | **A lost-property box** under the reception desk, where you can put down whatever you're carrying | Fixes a bug in today's game. Buy a fish on day 1 and nothing takes it back until Vivienne arrives on day 5, so until then you can't carry a request or a suitcase |
| 2 | **Wrong advice can be corrected straight away** (the outline said the next day) | Guests stay one night. Each wrong answer has its own reply with a hint in it |
| 3 | **Theo sells fish until 18:00** once his story ends (Nell closes at 15:00) | You can see how his story turned out, and fish is easier to buy after the 13:30 arrivals |
| 4 | **Ivy wrote the bottle letter to "Mother"** that washes up from day 30. She had come back alone for the Lantern Ball, and the storm caught her there | The letter is already in the game, signed "Ivy" |
| 5 | **The objective line stops repeating every request.** It mentions one only when you're holding what they want or the time is nearly up | The board lists them all, and requests stop hiding the main story |

Two small corrections: Ambrose's rumour now says forty years (the outline said fifty, but the storm night was forty years ago), and Eleanor's now says she *kept* a letter, which is what happened.

## 3. Requests

### 3.1 The six kinds
| Kind | What you do | Until | It's done when |
|---|---|---|---|
| **fetch** | Bring an item from its source, or a beach find from the satchel | They leave | You hand it over |
| **find** | Pick up something they lost, at a fixed spot. Two are "go and look" instead (`look: true`) | They leave | You bring it, or tell them what you saw |
| **wake** | Knock at their door between 07:00 and 09:00 | 09:00 | You knock, or speak to them in the room |
| **post** | Collect a letter from them and put it in the harbour mailbag while the boat is in | 09:00, when the boat leaves | You tell them it's gone |
| **recommend** | Pick one of four places for them | Its `to` time | The right answer. A wrong one gets a hint, and you can pick again |
| **meet** | Join them somewhere in a set window, or hold the dinner or ballroom evening they asked for | Its `to` time | You speak to them there, or the service runs |

A suitcase (+5) stays separate and never counts as a request.

### 3.2 States
Each request is saved as `{id, state}` on the stay:

| State | Meaning |
|---|---|
| `waiting` | Not asked yet |
| `open` | Asked, and on the board |
| `taken` | You've picked up the lost item or been handed the letter |
| `ready` | You've looked or posted it. Go and tell them |
| `done` | Paid. This happens once, and nothing can undo it |
| `missed` | The window closed. They say one kind line about it the next time you speak |
| `dropped` | It could no longer be asked. The player never hears about it |

### 3.3 When they ask
- **At check-in, 16:00 or 19:00** (`at`). A guest who checks in after one of those hours asks at check-in instead. Miss Finch's check-ins work the same way.
- **At most two are open in the whole hotel** (`open`, `taken` and `ready` all count). Others wait, and the next one opens when one is finished.
  - Wake-up calls don't count, because there's nothing to do until morning.
  - A story's key request always opens, so the limit can't hold a story back.
- **Nothing new is asked from 21:00 to 07:00**, unless a guest checks in that late, so nights belong to the hauntings. At 21:00 a waiting `post`, `recommend` or `meet` is dropped. A waiting `fetch` or `find` is asked at 07:00.
- Opening a request shows a toast and plays `board_pin`. The guest says the line itself when you speak to them.

### 3.4 Which requests a guest brings
- Ordinary guests work through their `stays` list, one set per visit, then start again. Story visits don't count, so Harold carries on from where day 1 left him.
- A nested list means "the first of these that can be met".
- A request that can't be met is left out at check-in. If that empties the set, the next set is used. It can't be met when:
  - its `when` condition is false (for example, the library isn't restored),
  - its window has already closed, or today's dinner or ballroom evening has already been held,
  - it needs the boat (post and newspapers) and no boat runs today,
  - it's the Long Night and the request isn't indoors. The town, stall and Shore don't count that day.
- `tools/story_sheet.py` checks that every guest always has something to ask for, even on the Long Night.

### 3.5 Rewards
- **12 coins** per request, and **20** for a story's key request. Anything you had to buy is paid back on top at its list price: pastry 8, packed lunch 6, sheet music 10, fish 6.
- A stay counts as satisfied for the star rating when any request is done.

I tried this on the current game's rules with the new arrivals and requests:

| Reward | Requests done | Basement opens |
|---|---|---|
| Today: one request, 20 coins | all | day 34 |
| **12, or 20 for story requests** | all | **day 34** |
| | 60% of ordinary ones | day 36 |
| | story ones only | day 40 |
| 15 / 25 | all | day 32 |
| 20 / 20 | all | day 30 |

The target is day 30 to 45. `test_economy_soak` has to confirm it on the finished code.

### 3.6 Hands, lost property and presents
Two bugs in today's game are fixed first, because more items would make them worse:
1. **Hands that can't be emptied.** Only candles and tea can be put back. The reception desk gets a "Lost property" choice that holds one of each item. Suitcases still go back to the trolley.
2. **The suitcase as a present.** Today you can give a guest's suitcase to a candidate for +1 affinity, and it's gone. Only items on the `giftable` list can be given.

- **Lost belongings** are carried like any other item.
- **When a guest leaves,** anything of theirs in your hands or in lost property is handed over and paid, also when the bill settles itself overnight. An unposted letter goes home with them and counts as missed.
- **Beach finds** come straight out of the satchel. If a guest wants one you don't have, it lies at a third tideline spot, (478, 220), until you pick it up. It isn't one of the day's finds.
- **New presents:** Morgan likes sea glass and Isolde likes driftwood, both from the satchel, and anyone can be given Harold's signed book.

### 3.7 Wake-up mornings
- A guest who asked for a knock isn't at the desk until you've knocked or 09:00 comes, whichever is first.
- Their door offers "Knock", "Go in" and "Leave them". Room doors in the west wing work the same way.
- You always wake at 07:00, so there's always time. The farthest door, in the west wing, is about 35 game minutes from your bed.

### 3.8 Advice
The four answers change order from day to day, so the right one moves. The journal shows what each guest prefers ("Oswin Tate: acquaintance, prefers elegant").

## 4. Who arrives, and when
`Guests.for_day(s, day)` picks today's guest, always in this order:
1. The fixed guest on days 1 to 3.
2. A candidate who is due.
3. A story guest who is due. At most one a day, and only when the boat runs.
4. A guest from a rumour who hasn't been before.
5. Whoever has been away longest.

- The same guest never returns within two days. The second place, once Room 107 is open, uses the same order from step 3, and then falls back to step 5 (away longest) like the first: returning regulars can fill it on ordinary days (playtest 2026-12-31).
- Harold and Ivy join step 5 only after their stories end. Theo never does.
- The choice depends only on the save, so reloading can't change it. The ledger's "Expected tomorrow" uses the same function (today it ignores candidates and can name the wrong guest).
- Miss Finch holds story guests for you, as she does candidates. A story guest who gets no room that day tries again three days later.

Earliest arrivals, if the player does everything as soon as possible:

| Guest | Day | Guest | Day |
|---|---|---|---|
| Ivy's story | 4, 13, 22 | Silas | 8 |
| Theo's story | 7, 15, 26 | Agnes | 16 |
| Harold's story | 10, 21, 33 | Basil | 28 |
| Dorothea | 6 | Fennimore | 35 |

A second guest a day starts around day 35.

## 5. Word gets out
- A rumour is true when its `when` condition holds. Nothing about that is saved, so old saves catch up on their own: Nell tells one a day, and new guests come one at a time.
- **Nell** tells the first rumour she hasn't told you, one a day, before her usual gossip. A flag, `heard_<id>`, remembers it.
- **The harbour board** shows the one Nell will tell next, or else the last on the list.
- **The new guest** mentions it in their first greeting.

| After | Brings | After | Brings |
|---|---|---|---|
| Eleanor's memory | Dorothea | Harold's story | Fennimore |
| Ambrose's story | Silas | The lighthouse (6e, haunting id `keeper`) | Rosalind |
| The piano haunting | Agnes | Ivy, Theo, the dumbwaiter, the well, the landing, the ending | Talk only |
| The kitchen restored | Basil | | |

6e must use `keeper` as the id of the Keeper's Count, or Rosalind never arrives.

## 6. The three stories
| Story | Visit 1 | Visit 2 | Visit 3 | Leaves behind |
|---|---|---|---|---|
| **Ivy, "The Honeymoon Room"** (from day 4) | **Find her spectacles.** Leaving, she asks for Room 101 with the candle lamp and the seascape | **Find the initials** in Room 101's window frame | **Bring tea to Ned's bench** at dusk | *Ivy's photograph* (wall, warm) |
| **Theo, "First Holiday"** (from day 7) | **Wake him** for the boat | **Send him to the Shore,** where he ends up helping Nell | **Post his resignation** | *Framed ferry timetable* (wall, quiet), and himself, at the fish stall |
| **Harold, "The Island Guide"** (from day 10) | **Bring a gull's feather** | **Wake him** at dawn for the sea birds | **Bring a candle** to sign his book by | A signed *Birds of Hollowwick*, waiting in lost property |

The bold request is the visit's `key`.

- **A visit counts once,** when the bill is settled with the key request done. The next visit comes after the visit's `gap`, 6 to 8 days later.
- **If the key wasn't done,** they come back a week later, say `greeting_again`, and ask again. There's no penalty and no limit.
- **The goodbye can't be lost.** Settling the bill saves which scene is owed (`leave` or `again`) and plays it. If the bill settled itself overnight, the scene plays in the morning, before anything else.
- **Ivy's room.**
  - The ledger shows her booking and what she asked for. The lamp costs 15 coins in the room's decor menu, and the seascape is already owned.
  - Decor can only change in an empty room, so set it up before giving her the key.
  - In any other room, or if Room 101 isn't set up, she's kind about it, asks only for tea, says her ordinary goodbye, and tries again in a week.
- **Ivy's bench.** If you come without the tea, she repeats what she asked for.
- **Ivy's bottle.** Once you've read the letter to "Mother", she talks about it the next time you see her, from visit 2 on.
- **Theo afterwards** stands at the stall from 09:00 to 18:00 at (262, 118), beside Nell. After 15:00 he sells the fish and buys the finds.

## 7. The data
`data/guests.json` is loaded over `content.json`. In the same commit, the four regulars and all `request` blocks move out of `content.json`, so each line lives in one place.

| Key | Holds |
|---|---|
| `items`, `giftable`, `sources` | Names of new carried items, what can be a present, and where the board says to look. The first source whose `when` is true applies. `cost` is what gets paid back |
| `guests` | `pref`, `from` (start, story, rumour), `greetings` (the first once, then the others in turn), `luggage_line`, `room_line`, `farewell`, `stays` |
| `candidates` | `stays` only. Everything else about them stays in `content.json` |
| `requests` | `guest`, `kind`, `at`, `ask`, `thanks`, `missed`, plus what the kind needs: `item`; `what` and `where` (board text); `map` with `pos` or `prop`; `look_text`; `options`; `from` and `to`; `service`; `with` (bring this along); `scene` (plays instead of `thanks`); `when`; `needs_boat` |
| `rumours`, `rumour_wrap` | `when`, `unlocks`, and `line` or `by_choice` (keyed by the choice saved on the haunting) |
| `stories` | `first_day`, three `visits`, `extra` scenes, `keepsake`, `afterwards` |
| `satchel_gifts` | Affinity for finds given as presents |

- `pos` is where the thing touches the floor. Every spot was checked on the real maps with the player's own collision box: it can be walked to in every wing state, tide and phase, and its prompt wins over its neighbours. The check is `tests/check_spots.gd`.
- **After editing the data, run `python3 tools/story_sheet.py`.** It checks every link and rewrites `PHASE6D_DIALOGUE.md`.

## 8. The board, the HUD and saying thank you
- **The board:** a panel at the right, (412, 56) and 220 px wide, clear of the captions on the left. It toggles with `R` or a "Requests (n)" button. The clock keeps running and you can walk with it open. It has no buttons, so nothing needs focus.
- **Each row:** a 32x32 crop of the portrait at full size, the name and room, what they want, where to look, and any deadline ("by 09:00", "17:00-21:00"). Five rows, then "+2 more in the ledger". Empty: "Nothing on the board. Guests ask when they check in, at 16:00 and at 19:00."
- **Where to look:** `sources` for a fetch, `where` for a find or a meeting, "Knock at their door", "Their room, then the harbour mailbag", or "Talk to them". Once a request is `ready`, it says "Tell them".
- **Order:** what you're holding, then the soonest deadline, then the oldest.
- **Top bar:** "Carrying: ..." moves to the bottom right to make room for the button.
- **Ledger:** the REQUESTS section uses the same rows, plus booked story visits.
- **Objective line:** 1. the desk, 2. tonight's haunting, 3. what's in your hands, 4. a request with under two hours left, 5. the main story, 6. any other request, 7. housekeeping. A wake-up call due this morning comes before the desk.
- **Thank-you:** their line with portrait, "+12" floating up from the player, a few gold motes (none with Reduce flashes), and `thank_you` instead of the coin sound.

## 9. Code and save

| File | Change |
|---|---|
| `scripts/world/flow_desk.gd` (new) | Desk, check-in, check-out, room guest, item sources, tea and dinner, moved out of `hotel.gd` (lines 772-890 at `1babbc2`, except `_wallpaper`) |
| `scripts/core/requests.gd` (new) | All of section 3. One `refresh(s)` opens, closes and drops requests in order of time, so a long rest gives the same result as waiting |
| `scripts/core/guests.gd`, `word.gd`, `guest_story.gd` (new) | Sections 4, 5 and 6 |
| `scripts/ui/request_board.gd` (new) | Section 8 |
| `content.gd`, `cond.gd` | Load `guests.json`. New conditions `{"story": id}` (finished) and `{"bottle": id}` (read) |
| `clock.gd`, `balance.gd` | Events `asks_afternoon` (16:00) and `asks_evening` (19:00), and the new numbers |
| `game_state.gd` | Check-in creates the requests, checkout settles them, plus the objective, ledger and save fields. `pending_checkouts()` still settles everyone at night. The desk uses a new list that leaves out sleepers |
| `wings.gd`, `relationships.gd`, `staff.gd`, `shore.gd` | Satisfied stays, `give_gift` (list and satchel), Miss Finch, and stall hours with the third tideline spot |
| `flows5.gd`, `flows6.gd`, `maps.gd`, `maps_p5.gd` | Lost items, guests at meeting places (and not in their rooms meanwhile), and the new sources: linen cupboard, library shelves, mailbag, stove, cafe |
| `hud.gd`, `game.gd` | The button and the `R` key. `window.__hh` gains `requests`, `board_open` and `lost_property` |

If someone wants a blanket on a night when the linen cupboard opens onto the corridor, it asks first: take a blanket, or open the door.

**Save v6:**

| Field | What an older save gets |
|---|---|
| `stays[].requests: [{id, state}]` | `request_item` and `request_done` become that guest's first request: `done`, `open`, or `missed` if they've already left |
| `guest_stories: {id: {visit, again, next_visit, scene}}` | Empty. Stories that are overdue come one a day |
| `guest_log: {id: last arrival day}` | Filled from the check-in days |
| `lost_property: []` | Empty |
| `fired_today` | The two new hours, if they've already passed |

An unknown request id is ignored, never a crash.

## 10. Art and sound
**Eight guests,** each with a sheet (side views included) and a 64x64 portrait, made the 6b way. `validate_art.py` fails any two outlines that look alike.

| Guest | Look |
|---|---|
| Ivy Penhallow | Widow; feathered hat, cane |
| Theo Lark | Young clerk; bowler hat a size too big, suitcase |
| Dorothea Pembrook | Lilac shawl, tuning fork |
| Silas Wren | Long coat, satchel of papers |
| Agnes Thrale | Veiled hat, lace gloves |
| Basil Crump | Portly; napkin tucked in |
| Rosalind Kemp | Smock, beret, easel on her back |
| Fennimore Gale | Deerstalker, binoculars |

- **Approval gate:** Ivy and Theo first, shown in the lobby at 1x and 2x with their portraits. They arrive first, and they test the two hardest outlines (a big hat over a skirt, and an oversized bowler with a case). The other six start after Tim's OK.
- **Props:** spectacles, thimble, cufflink, page, notebook, tuning fork, glove, a board pin, and two wall pictures the size of the seascape. The initials and the register need no art.
- **Sounds:** `knock` (captioned), `thank_you` and `board_pin`, added to `data/audio.json` and `tools/gen_audio.py`.

## 11. Build order
Each step is at least one commit with every test green.

| # | Step | Gate |
|---|---|---|
| 1 | Branch from `main`. Save `save_v5_*` fixtures from that build: morning, guest waiting, open request, checkout due, night haunting, finds in the satchel | |
| 2 | Draw Ivy and Theo (alongside steps 3 to 6) | **Tim approves the samples** |
| 3 | Move the desk flows into `flow_desk.gd`, with no change in behaviour | `run_all.sh` and `playthrough.mjs` unchanged |
| 4 | Save v6, `guests.json` loaded, the request rules with today's single requests, lost property, and the present fix | Old saves load |
| 5 | All six kinds for the regulars and candidates | **Tim's dialogue changes are in** |
| 6 | Board, HUD, thank-you, sounds | |
| 7 | Rumours and `Guests.for_day` | |
| 8 | Ivy, Theo and Harold | |
| 9 | The other six guests, each switched on when their art is in | |
| 10 | `phase6d.mjs`, every older e2e script, `FEATURES.md`, and the tuning table in `GAME_PLAN.md` | Tim plays it |

## 12. Tests
**Rules (`tests/run.gd`):**

| Test | Proves |
|---|---|
| `test_migration_v5_v6` | Every fixture from v1 up loads, and nothing is lost |
| `test_request_kinds_pay_once` | Each kind pays once, also after a reload |
| `test_request_open_cap` | Two at most, except wake-ups and key requests, and the next one opens when one is done |
| `test_request_hours` | 16:00, 19:00, a late check-in, 21:00 drops, and a rest that skips past them all |
| `test_request_unavailable` | Wing shut, no boat, Long Night, dinner already held |
| `test_wake_missed_no_penalty` | Not at the desk before 09:00, no cost, one kind line |
| `test_find_spots_authored`, `test_wanted_find` | Fixed spots, and a wanted beach find is always there |
| `test_post_needs_boat`, `test_recommend_hint_retry`, `test_meet_windows` | Each kind's own rule |
| `test_checkout_hands_over` | Their things go home with them, paid, by hand and overnight |
| `test_lost_property`, `test_gift_only_giftable` | Hands can always be emptied, and suitcases can't be given away |
| `test_word_unlocks`, `test_no_guest_before_rumour`, `test_nell_tells_once` | Section 5 |
| `test_guest_pool_deterministic` | Same guests after a reload, none within two days, never an empty first place, and "Expected tomorrow" is right when nothing changes overnight |
| `test_story_beat_once`, `test_story_missed_reschedule`, `test_story_priority_after_candidates` | Section 6 |
| `test_story_scene_survives_sleep`, `test_ivy_room_101`, `test_theo_stall_hours` | Goodbyes are never lost, the room check, the stall |
| `test_objective_order` | Section 8's order |
| `test_economy_soak` | Basement between day 30 and 45 |

**`run_all.sh` also runs** `python3 tools/story_sheet.py --check` and `tests/check_spots.gd`.

**Browser (`tests/e2e/phase6d.mjs`, prepared saves):** a stay with two requests; the board filling and clearing; a lost item; a wake-up call; a letter; wrong then right advice; tea on the bench; Ivy from visit 1 to 2; a rumour bringing Dorothea; and hands emptied into lost property. `responsive.mjs` adds the board at all four sizes, including 844x390.

**Existing tests that change:** the first candle now pays 12, so `playthrough.mjs:79,86` and `fullgame.mjs:85,92` expect 112 and 177 coins instead of 120 and 185 (line numbers at `1babbc2`). `tests/run.gd` and `tests/make_save.gd` use the old request fields in a few places.

**Main risk:** hospitality turning into chores. Two open at most, one or two presses at each source, no penalties, and the board says where everything is. Tune it with the playtester.

## 13. Goal text
> Build Phase 6d per `docs/PHASE6D_PLAN.md`. Done when: (1) `save_v5_*` fixtures are committed first, and the desk flows live in `scripts/world/flow_desk.gd` with no behaviour change; (2) stays carry 1-3 requests of six kinds (fetch, find, wake, post, recommend, meet) from `data/guests.json`, at most 2 open, each paying once even across a reload; (3) hands can always be emptied into lost property, and only giftable items can be given; (4) finished stories become rumours, told by Nell and the harbour board, that bring new guests deterministically and never before their rumour; (5) Ivy, Theo and Harold return for three visits that advance once each, repeat without penalty when missed, never lose a goodbye scene, and leave their keepsakes; (6) the board (R) lists every open request with portrait, item, place, room and deadline, and each delivery gets a thank-you; (7) the eight new guests have approved sheets and portraits, and Rosalind is proven with a prepared save; (8) Tim's dialogue changes are in and `tools/story_sheet.py --check` passes; (9) save v6 migrates every older version from real fixtures; (10) the soak reaches the basement between day 30 and 45, and the section 12 tests and every earlier e2e script pass. Update FEATURES.md and commit per step.
