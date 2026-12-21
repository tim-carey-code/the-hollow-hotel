# 6c dialogue audit: Hollowwick as an island

Status: **draft, awaiting Tim's approval.** Nothing here is applied to `data/` until approved.

Audit (2026-12-21): `road|roads|train|trains|station|coach|bus|drive|drove|car|taxi|coast|seafront|ferry|boat|island|mainland` across `data/*.json` and string literals in `scripts/**/*.gd`. `GAME_PLAN.md` already describes the island (v0.4, §1, §5, D-014), so no edit is needed there.

Rules from `PHASE6_PLAN.md` §3.1: trains on the mainland stay (Adrian tours by train); "the drive" up to the hotel stays; "on the road" meaning touring stays; only lines about reaching the hotel or crossing to the island change. "Coast road" stays only where it means a road on the island; every current use means the way in, so all change.

Mark each row **OK**, **edit** (with your wording) or **keep as is**.

## A. Must change (they contradict the island)

| # | Node (file) | Today | Proposed |
|---|---|---|---|
| A1 | `adr_first_3` (dialogue_a) | 'Road closed. Couldn't reach the Hollow. She will have played without me.' | 'No boat tonight. Couldn't reach the Hollow. She will have played without me.' |
| A2 | `adr_keepsake_3` (dialogue_a) and `LETTER` (`scripts/hotel.gd:5`, same letter) | 'Dear Thomas, the storm has closed the road, and they say the hotel will close with it. …' | 'Dear Thomas, the storm has stopped the boats, and they say the hotel will close with it. …' (rest unchanged) |
| A3 | `base_echo_eleanor_2` (dialogue_d) | "He will come by the coast road. I'll play it again properly when he is here. This is only practice." | "He will come on the last boat. I'll play it again properly when he is here. This is only practice." |
| A4 | `adr_love_5` (dialogue_a) | "I keep thinking about my grandfather at that closed road, watching it rain. …" | "I keep thinking about my grandfather on that quay with no boat, watching it rain. …" (rest, including "shorter on the train", unchanged) |
| A5 | `adr_season` (dialogue_a) | "Snow has closed the coast road. Lucien says the town calls any night like this a Long Night. …" | "Ice in the sound has stopped the ferry. Lucien says the town calls any night like this a Long Night. …" |
| A6 | `adr_season_2` (dialogue_a) | "… Nobody is late. Nobody is on the wrong side of the road. Everyone who's coming is already here." | "… Nobody is late. Nobody is on the wrong side of the water. Everyone who's coming is already here." |
| A7 | `adr_season_6` (dialogue_a) | "My grandfather spent a night like this on the wrong side of the road. I'm on the right side. …" | "My grandfather spent a night like this on the wrong side of the water. I'm on the right side. …" |
| A8 | `adr_future_tour` (dialogue_a) | "Then I keep the road, and you keep the hotel, and every fourth day the train brings me home. …" | "Then I keep the road, and you keep the hotel, and every fourth day the boat brings me home. …" ("keep the road" = touring, stays) |
| A9 | `fest_long_night` (dialogue_a) | "Snow in the night has closed the coast road. The town is shut, its shops are dark, and the hotel is cut off, as it was on the storm night forty years ago. …" | "Snow fell in the night, and ice in the sound has stopped the ferry. The town is shut, its shops are dark, and the hotel is cut off, as it was on the storm night forty years ago. …" |
| A10 | `fest_summer` (dialogue_a) | "Summer Visitors. The coast road is busy with day-trippers, and the guesthouse in town hung out its NO ROOMS sign by ten in the morning. Every few hours someone comes up the hill with a suitcase and a hopeful look." | "Summer Visitors. Every ferry is full of day-trippers, and the guesthouse in town hung out its NO ROOMS sign by ten in the morning. Every few hours someone comes up the hill from the harbour with a suitcase and a hopeful look." |

## B. Optional (they still work, but could nod to the crossing)

| # | Node | Today | Proposed |
|---|---|---|---|
| B1 | `adr_first` | "… I'm afraid I was on a train before he'd finished the sentence." | "… I'm afraid I was on a train, and then a boat, before he'd finished the sentence." |
| B2 | `adr_letter_2` | "… I'm putting it toward the train fare. Your way. A." | "… I'm putting it toward the ferry fare. Your way. A." |
| B3 | `adr_ceremony_5a` | "… I'm here. I've stopped looking for the train. I'll keep being here." | "… I'm here. I've stopped checking the ferry times. I'll keep being here." |

## C. The Shore (Morgan's seafront scenes move there with the map split, §3.2)

These change with the Harbour/Shore maps, not the audit, but they are your lines, so here are the drafts. Node ids stay (`seafront` remains the internal step id so saves and tests keep working).

| # | Node (dialogue_b) | Today | Proposed |
|---|---|---|---|
| C1 | `seafront_intro` | "A cliff path drops from the square to the seafront: a slipway, a run of shingle, upturned boats and a bench with a brass plaque nobody has polished in years. Out on the point the old lighthouse stands dark. Above you, the hotel sits on its cliff and looks out to sea." | "Past the harbour wall the path runs down to the shore: a run of shingle, rock pools, upturned boats and a bench with a brass plaque nobody has polished in years. Out on the point the old lighthouse stands dark. Above you, the hotel sits on its cliff and looks out to sea." |
| C2 | `mor_inv_seafront` | "Dusk on the seafront. … Morgan counts paces up from the slipway, stops, and plants the tripod in the shingle." | "Dusk on the shore. … Morgan counts paces up from the tideline, stops, and plants the tripod in the shingle." |
| C3 | `mor_date` | "The seafront at dusk. The tide is out, …" | "The shore at dusk. The tide is out, …" (the scene already says the tide is out; the date will be offered at low tide or the line becomes "The tide is turning") |
| C4 | `mor_quest_start_5`, `mor_invite`, `mor_accept`, `epi_morgan_keep` | "the seafront" | "the shore" (word swap only) |

## D. Keep as is (mainland or touring; checked)

- `adr_love_1` "rehearsed this conversation on the train", `adr_after_3` "wherever the train stopped", `adr_gift_book` "read it on trains … between stations", `adr_letter_3` "writing from a station cafe", `adr_future_road` "a man on a train": all mainland touring.
- `adr_friend_end_3` "Eleven years on the road": touring.
- `adr_letter_1` "a hotel up the coast": a mainland hotel.
- `adr_first_2` "all weather and train times": Thomas's diary on the mainland.
- `mor_after_3`, `mor_friend_end_2`, `mor_future_notyet`, `mor_part_2` "down the coast": Morgan's mainland work trips.
- `viv_season_3` "Leaves blow in circles on the drive": the hotel's own drive.
- `mor_love_5` "A harbour, a church with a lean": somewhere Morgan visited.

No other file (`content.json`, `dialogue_c_isolde.json`, `dialogue_e_glad.json`) has a line about reaching the hotel.
