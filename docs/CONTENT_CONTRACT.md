# Phase 5 content contract (writers and code both follow this)

Dialogue lives in fragment files `data/dialogue_<name>.json`: one JSON object, `{ "<id>": node, ... }`.
Ids must be unique across ALL files (the loader logs an error on a duplicate; `tests/run.gd` fails).
Node shape (same as data/content.json "dialogue"):
```
{"speaker": "Adrian", "text": "...", "next": "other_id"}                          // linear; "" or absent next = end
{"speaker": "", "text": "...", "choices": [{"text": "...", "next": "id", "action": "verb"}]}   // choice node
{"speaker": "...", "text": "...", "next": "", "action": "verb"}                  // action runs after the line
```
`speaker` "" is narration. Keep a node's text under ~450 characters (split longer beats into chained nodes).
All characters are adults. No gore; dread comes from light, sound, absence and memory. Keep the established voices
(docs/PHASE4_STORY.md, docs/PHASE5_PLAN.md). Every `next` and choice `next` must exist. A choice node must offer a
no-pressure option ("Not yet", "Let me think", "I'm happy as we are") wherever the story allows.

## Action verbs (the ONLY actions allowed; the game runs them through `Actions.run`)
`rel:quest_start:<id>`  `rel:quest_finish:<id>`  `rel:accept:<id>`  `rel:decline:<id>`  `rel:date:<id>`
`rel:season_date:<id>`  `rel:friend_end:<id>`  `rel:future:<id>:<kind>` (kind = marriage|partnership|vow|as_we_are|not_yet)
`rel:propose:<id>`  `rel:ceremony:<id>`  `rel:keepsake:<id>`  `rel:step:<id>:<step>`  `rel:stay:<id>`  `rel:moveon:<id>`  `rel:part`
`haunt:reach_end:<haunting>`  `haunt:choose:<haunting>:<choice>`  `flag:<name>`  `clue:<clue_id>`  `festival:<festival_id>`
`endgame:legacy:<keep|open|rest>`  `endgame:stage:<stage>`
Candidate ids: vivienne, adrian, morgan, isolde. Prefixes: viv, adr, mor, iso.

## Per-candidate dialogue ids (prefix p; N = counts below). A missing id fails `test_content_contract`.
`p_first` (+ chain)  `p_talk_1..5`  `p_love_1..5` (dating-stage talks)  `p_after_1..5` (after commitment)
`p_gift_book|tea|pastry|candle|sheet_music|film|pencil|other` (write all eight for every candidate; unused items may be short)
`p_quest_start`  `p_quest_end`  `p_invite` (choice: accept -> p_accept with `rel:accept:<id>`, decline -> p_decline with `rel:decline:<id>`, "let me think" -> end)
`p_accept`  `p_decline`  `p_date`  (ends with `rel:date:<id>`)  `p_season`  (ends with `rel:season_date:<id>`)
`p_friend_end`  (ends with `rel:friend_end:<id>`)  `p_letter_1..3`  (letters; Isolde's are notes left in the ledger)
`p_future`  (choice: marriage / partnership / "I'm happy as we are" / "Not yet"; isolde: vow / as we are / not yet; each runs `rel:future:<id>:<kind>` and continues to a reply node `p_future_marriage`, `p_future_partnership`, `p_future_vow`, `p_future_asis`, `p_future_notyet`)
`p_proposal`  (marriage only: ends with `rel:propose:<id>`)  `p_ceremony`  (ends with `rel:ceremony:<id>`; contains one vows flavour choice)
`p_part`  (ends with `rel:part`)  `p_festival` (a one-line cameo shown on a festival day when present)
Isolde also: `iso_moveon_ask` (choice "What do you want now?": stay -> `rel:stay:isolde`, move on -> `rel:moveon:isolde`, "Give me time"), `iso_moveon_scene`, `iso_stay_scene`.
Spirit remarks about being unable to drink or touch are fine; she holds a gift rather than consuming it.

## Quest steps (found by `rel:step:<id>:<step>` or derived)
vivienne: corridor (derived from the Porter), sketch, panel (existing)
adrian: page1 (piano bench; also `flag:eleanor_letter_found`), page2 (Room 103 bedside drawer), finale (the performance)
morgan: library, kitchen, seafront, exhibit (the exhibition choice, flags `exhibit_public|exhibit_private|exhibit_keep`)
isolde: sketch (shared with Vivienne), winch, well, ring, landing

## Scene ids (hauntings, places, set pieces). Prefix lists are exact unless marked "(+)" = extra nodes welcome.
- piano haunting: `piano_open`, `piano_waltz` (+ chain), `piano_choice` (choice -> `haunt:choose:piano:listen`), `piano_bench` (finds page 1 and the real letter: `rel:step:adrian:page1` and `flag:eleanor_letter_found`), `piano_alone` (the memory when Adrian is not around), `adr_performance` (the Adrian variant; ends `rel:step:adrian:finale`), `adr_keepsake` (hands over Eleanor's letter; `rel:keepsake:adrian`), `adr_drawer` (page 2: `rel:step:adrian:page2`)
- ballroom/hall: `hall_intro`, `ballroom_intro`, `ballroom_event`, `rowan_ballroom`, `lucien_strings`, `lucien_pianist`
- festivals: `fest_lantern_intro`, `fest_lantern_eleanor`, `fest_lantern_ambrose`, `fest_lantern_generic`, `fest_long_night`, `fest_reopening`, `fest_summer` (each festival scene ends with `festival:<id>` where id = lantern|long_night|reopening|summer_visitors)
- ceremony cameos: `cer_ambrose_stay`, `cer_ambrose_leave`, `cer_friend`, `cer_pip`
- Vivienne extras: `viv_study` (her study behind the 105 panel), `viv_twelfth` (her pages describe a cave with a ring of lamps)
- library/kitchen/staff: `lib_intro`, `lib_register` (the storm-night register: W2 `clue:clue_register`), `lib_portrait` (Honora, lamp-key on a chain: `clue:ctx_honora_key`), `kit_intro`, `kit_dumbwaiter`, `beatrice_intro`, `beatrice_book` (`clue:ctx_storm_register`), `hettie_intro`, `dinner_intro`
- dumbwaiter haunting: `dumb_open`, `dumb_walk` (+), `dumb_choice` (choice -> `haunt:choose:dumbwaiter:carry` / `...:leave`), morgan investigations `mor_inv_library`, `mor_inv_kitchen`, `mor_inv_seafront` (each ends `rel:step:morgan:<step>`), `mor_exhibit` (choice with `flag:exhibit_*` actions then `rel:step:morgan:exhibit`), `seafront_intro`
- courtyard/west wing: `court_intro`, `pip_1`..`pip_5`, `west_intro`, `room109_intro`, `rowan_west`, `well_open`, `well_walk` (+), `well_choice` (`haunt:choose:well:listen` / `...:cover`), `landing_open`, `landing_walk` (+), `landing_choice` (`haunt:choose:landing:answer`), `iso_winch`, `iso_well`, `iso_ring`, `iso_landing_answer`
- endgame (basement/undercroft): `base_door`, `base_stair`, `base_uncanny`, `base_ring_1..11` (one per lamp), `base_echo_honora`, `base_echo_eleanor`, `base_echo_player` (replays the player's first evening), `base_isolde_eleventh` (if she is not resolved), `base_hollow` (the Hollow speaks), `legacy_choice` (choice -> `endgame:legacy:keep|open|rest`), `legacy_keep`, `legacy_open`, `legacy_rest`, plus epilogue variants `epi_ambrose_stay`, `epi_ambrose_leave`, `epi_adrian`, `epi_morgan_public`, `epi_morgan_private`, `epi_morgan_keep`, `epi_isolde_stay`, `epi_isolde_moved`, `epi_partner`, `epi_generic`

Run `godot --headless --path . --script res://tests/run.gd` to validate the graph (do not run other Godot commands that write to assets/ or build/).
