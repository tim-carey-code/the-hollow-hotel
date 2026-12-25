# Audio plan

**Status:** approved 2026-12-21 (section 13). S1 is built (section 9). The music cues exist as MIDI drafts in `art_src/audio/midi/`.

Four roles audited every current sound: sound designer, composer, game designer, and accessibility/QA. **None of them could hear anything.** Verdicts come from the synthesis code, call sites, measurements, spectrograms and an instrumented browser run. Items marked **EAR** need Tim to listen.

## 1. The plan in short

| Question | Answer |
|---|---|
| Was there a sound plan? | Only a paragraph of direction (`docs/GAME_PLAN.md` section 6) and lists of sound names in the Phase 5 and 6 plans, many never built |
| What's wrong today? | One sound stands for many meanings, scares are far louder than the music, and one short tune plays everywhere |
| Different ambience per area? | **Yes.** Each area gets its own background sound |
| Different music per area? | **By state and story, not by room.** The hotel has one theme that changes with time and danger. Outdoors has ambience only at release |
| Where does it fit? | **Phase 6.** Two slices before 6d, one alongside 6d and 6e, and the final mix in 6f |
| Can we make sounds on this PC? | Yes. Stable Audio 3 runs locally. It suits textures and natural sounds, not footsteps or the main theme |

Steps A-E from the first discussion map to the slices like this:

| Step | What | Slice |
|---|---|---|
| A | Volume groups, sliders, safe scares, ducking | S1 |
| B | One list of every sound, with tests | S1 |
| C | Variation, and never dropping a story sound | S1 (system), S2 (recordings) |
| D | Fill the gaps | S2, S3, and inside 6d and 6e |
| E | Listen, mix and sign off | A check at the end of each slice; final pass in 6f |

## 2. What the audit found

### Release blockers

1. **No "reduce sudden loud sounds" setting.** `docs/GAME_PLAN.md` section 4 requires one. Today the only choice is muting everything.
2. **Nothing checks captions.** The 6f gate requires a caption on every new sound. A haunting with no `cue_sound` silently plays an uncaptioned creak (`scripts/hotel.gd`, `_play_clock_cue`).
3. **Clue sounds mislead.** `bell` has five meanings and `creak` has six, plus a layer inside every door. After night 1, "bell" means Room 103, yet the same bell announces the 23:30 deadline, the piano and the west wing.
4. **Cues hide each other.** Several can fire in one frame at 21:00, and the caption line shows only the last.
5. **The Undercroft has no sound of its own.** The game's peak plays the hotel theme and rain, inside a sea cave.
6. **The ballroom gives away its own haunting.** Once the piano is repaired, the waltz plays every evening, so "the piano begins to play by itself" isn't news.

### Other main problems

| Problem | Evidence |
|---|---|
| Loudness is upside down | Files are matched by peak, not loudness. The reception bell, creak and sting reach about 13 LU over the day music; coin and pickup about 10 |
| Footsteps barely exist on small speakers | 97% of the energy is below 150 Hz |
| The music repeats constantly | The 25.3 s day loop repeats at least 23 times per game day, on every map |
| The waltz isn't in three | It's the 4/4 tune played faster; the story says "Count in threes" |
| Night music can't build | The drone and clashing notes never stop, even with nothing pending |
| Rain probably clicks every 8 s (**EAR**) | The loop seam jumps 0.47 of full scale, larger than any step inside the file |
| Some sounds are cut short | `coin`, `pickup`, `click`, `gulls`; `shingle_step` peaks at +0.9 dBTP |
| Sounds can vanish | A seventh simultaneous effect is dropped, even if it's a scare |
| Captions are easy to miss | Fixed 4 s, 11 px, no background, drawn under the white flash |
| Settings live in the save | They can't be reached from the title, and New Game can reset them |

### Verdict on every current file

| File | Verdict | What happens | Slice |
|---|---|---|---|
| `bell` | Replace | New brass reception bell, still an **A** because Adrian names the note. The old file becomes `chime_far` | S2 |
| `creak` | Replace | Split into one sound per meaning | S2 |
| `step` | Replace | Recorded wood footsteps, several takes | S2 |
| `door` | Replaced 2026-12-22 (Stable Audio latch and close) | Then a small door family | S2 |
| `rain` | Fix, then replace | Repair the seam in S1; separate indoor and outdoor rain later | S1, S3 |
| `gulls` | Replace | Single calls scattered over a sea background | S3 |
| `shingle_step` | Fix, then replace | Lower the peak in S1; recorded gravel later | S1, S3 |
| `music_day` | Replace | Keep the melody; longer, played with real dynamics | S3 |
| `music_night` | Replace | A quiet base plus a separate unease layer | S3 |
| `music_waltz` | Replace | True 3/4, in unfinished and finished versions | S3 |
| `music_memory` | Fix, then replace | 2.5 dB quieter in S1; a real music box later | S1, S3 |
| `sting` | Fix | Mirror only, quieter, softer ending | S1 |
| `ferry_horn` | Fix | More midrange, so laptops can play it | S2 |
| `coin`, `pickup`, `click` | Fix | Clean endings, quieter; a few variants later | S1, S3 |
| `harbour_bell` | Keep | Tell low water from high water by strike count | S2 |
| `fire` | Keep | Longer loop later | S3 |

## 3. Different sound for different areas

**Ambience says where you are. Music says how the hotel feels.**

The composer proposed separate town and waterfront themes. The game designer argued for no music outdoors. This plan takes the second option for release:

- **Story:** the tune is Eleanor's unfinished piece. It belongs to the house, so hearing it again in the lobby means "home".
- **Memory:** long music is expensive in a browser (section 7).
- **It stays open:** town and waterfront versions can be added later without changing the system.

### Music states

| State | When | Music |
|---|---|---|
| Hotel, day | 07:00-21:00 | `hotel_day` |
| Hotel, quiet night | 21:00 on, nothing pending | `night_base`: sparse and warm |
| Hotel, haunted night | While `Haunting.pending_tonight()` isn't empty | `night_base` plus `night_unease`, stronger near the haunting |
| Lobby and owner's quarters | Any night | `night_base` only; these stay safe |
| Ballroom | Someone is playing, or the piano haunting has begun | `waltz` |
| Memories | Memory rooms | `memory` |
| Porter's corridor, lighthouse | Always | None |
| Undercroft | Always | No score: tide, drone, and `theme_reversed` as lamps are lit |
| Outdoors and shops | Always | None at release |

So the music answers the playtester's question, "is anything left tonight?" The objective text still says it too.

### Every map

| Map | Background sound | Signature detail |
|---|---|---|
| `lobby` | Rain on windows | Clock tick, which stops whenever game time stops |
| `room_101`, `room_105`, `room_109` | Rain on windows, quieter | |
| `room_103` | Rain, thinner until Eleanor is at peace | |
| `room_107`, `room_111` | Rain on windows, quieter | Dog and applause cues (6e) |
| `owner` | Fire and muffled rain | |
| `hall` | Large-room air, distant rain | A pending haunting leaks faintly from its doorway |
| `ballroom` | Large-room air | Chandelier movement |
| `library` | Rain on windows | Clock tick, page turns |
| `kitchen` | Range and pans; bustle at dinner | Rope rattle while its haunting is pending |
| `west` | Draught | Steps below the floor while its haunting is pending |
| `courtyard` | Wind | The well breathing, very faintly |
| `corridor` | Silence during the Porter's scene | Your footsteps, and his when you stop |
| `memory_103` | Distant storm rain | |
| `undercroft` | `tide_loop` and `undercroft_drone` | One held note per lamp |
| `town` | Street air and wind | Voices by day, near-silence at night |
| `cafe`, `antique`, `repair` | Quiet room air | Cups; many clocks; small tools |
| `harbour` | Water on stone, rigging | Ferry horn, tide bell, scattered gulls |
| `seafront` (the Shore) | Waves on shingle | The cave at night at low tide |
| Lighthouse interior and gallery (6e) | Wind on glass | Lamp mechanism |

Weather follows the season: rain in autumn, wind and snow hush in winter, birds in spring, gulls and voices in summer. **The Long Night has no rain.**

### Silence on purpose

- The Porter's corridor stays silent. Lamps gutter and pop one by one, with no musical chord.
- The title screen keeps the current music cue but fades out room ambience and the night unease layer; starting a game restores its map's beds.
- Half a second of quiet before and after the mirror scare.
- The waltz stops mid-bar at midnight, then one low note answers from the floor.
- Hotel sound fades out on the Undercroft stair, so the tide arrives alone.
- Voices stop mid-word before the Hollow speaks.
- No interface clicks during a haunting scene.
- Once "Let It Rest" is chosen, the unease layer never returns.
- The theme never fully resolves until the ceremony or "Let It Rest".

## 4. One sound, one meaning

| Meaning | Sound | Current caption, or proposed |
|---|---|---|
| The hotel calls | `reception_bell` | [The reception bell rings, once] |
| Time is running out (23:30) | `clock_half_strike` | [A clock somewhere strikes half past eleven] |
| Linen cupboard | `cupboard_latch` | Proposed: [A latch lifts on the linen cupboard] |
| Ballroom | `piano_note_far` | [A single piano note sounds far below] |
| Kitchen | `dumbwaiter_bell` with rope rattle | Proposed: [A small bell and shifting ropes in the kitchen wall] |
| Courtyard | `well_breath` | Proposed: [A long, slow breath from the courtyard well] |
| West wing | `steps_below` | Proposed: [Slow footsteps on a stair below the west wing] |
| Something is wrong | `sting` | [A low, wrong chord. The air goes cold] |

**Rules**
- **The reception bell is saved for the hotel's call.** Real guests don't ring it until the endgame. The epilogue's "This time someone is there" then pays it off.
- `bell_behind`, at the eleventh lamp, is the **same bell** heard from far away. Players must recognise it.
- Cues due together play 2-3 seconds apart.
- Voices are abstract tones with captions, never synthesized speech.

## 5. Every sound to add

**P0** blocks the browser release, **P1** should ship with it, **P2** is polish and the first thing to cut. "Plan 5" and "Plan 6" mark sounds the phase plans already named.

### Hauntings and story

| Sound | Trigger | Caption | Priority | Slice |
|---|---|---|---|---|
| `reception_bell`, `clock_half_strike`, `cupboard_latch`, `piano_note_far` | Section 4 | Yes | P0 | S2 |
| `dumbwaiter_bell`, `well_breath` (Plan 5), `steps_below` | Section 4 | Yes | P0 | S2 |
| `door_opens_itself` | Room 103 | Yes | P0 | S2 |
| `tide_loop`, `undercroft_drone` (Plan 5) | Undercroft | On entry | P0 | S2 |
| `bell_behind` (Plan 5) | Eleventh lamp | Yes | P0 | S2 |
| Waltz condition; then `piano_detuned` (Plan 5) | Someone plays, or the haunting begins | Yes | P0 condition, P1 sound | S2, S3 |
| `lamp_out` | Each corridor lamp | Yes, once | P1 | S2 |
| `steps_other` | The silhouette, only while you stand still | Yes, once | P1 | S2 |
| `cupboard_wrong` | Cupboard opens onto the corridor | Yes | P1 | S2 |
| `ghost_appear`, `ghost_dissolve` | Eleanor and later ghosts | Yes | P1 | S2 |
| `lamp_light` with rising notes | Each Undercroft lamp | No | P1 | S3 |
| `voice_tones`, `theme_reversed` (Plan 5) | Undercroft voices | Voices only | P1 | S3 |
| `floor_note` | Midnight in the piano story | Yes | P1 | S3 |
| `memory_enter`, `memory_exit` | Memories | No | P1 | S3 |
| `long_breath` | "Open the House" ending | Yes | P1 | S3 |
| `waltz_complete` | Ceremony, "Let It Rest" | Yes | P1 | S3 |
| `cave_breath` | Shore cave open | Yes | P1 | S3 |
| Adrian's performance | His story scene | Yes | P1 | S3 |
| `tide_rise`, `hollow_presence` | Undercroft | No | P2 | S3 |

### Hotel life

| Sound | Trigger | Caption | Priority | Slice |
|---|---|---|---|---|
| `clue_noted` (pen on paper) | Any clue found | No | P1 | S2 |
| `story_done` | A story completes | No | P1 | S3 |
| `guest_arrives`, `guest_leaves` | 13:30 and 22:00 | Yes | P1 | S2 |
| `repair_done` | A room or wing is repaired | No | P1 | S2 |
| `clock_one` | Dozing off at 01:00 | Yes | P1 | S2 |
| `clock_tick` | Lobby and library | No | P1 | S3 |
| `knock`, `thank_you` (Plan 6) | Requests | `knock` only | P1 | 6d |
| `board_pin` | Request board | No | P2 | 6d |
| `kitchen_bustle`, `festival_murmur`, `cat_purr`, `camera_shutter` (Plan 5) | Their scenes | No | P2 | S3 |
| `ledger_sign`, `bed_made`, `furniture_place`, `gift`, `letter`, `kettle` | Daily actions | No | P2 | S3 |
| `applause`, `ceremony_bells`, `morning` | Ceremonies, day start | No | P2 | S3 |

### Doors, footsteps and places

| Sound | Where | Priority | Slice |
|---|---|---|---|
| `step_wood`, 8 takes | Hotel | P0 | S2 |
| `step_stone`, `step_wet_stone`, `step_shingle`, 6 each | Kitchen and outdoors; Undercroft; Shore | P1 | S3 |
| `step_carpet`, `step_sand`, `step_stairs` | Rugs, low tide, stairs | P2 | S3 |
| `door_latch`; no door sound outdoors, into memories, or after a story sound | All maps | P1 | S2 |
| `door_front`, `door_shop_bell`, `door_cellar` | Entrance, shops, sealed stair | P1 | S3 |
| `door_locked` | Locked doors | P2 | S3 |
| `sea_waves` (Plan 5) | Harbour and Shore | P0 | S2 |
| `rain_indoor`, `gull_call` ×4-6 | Section 3 | P1 | S3 |
| `amb_town`, `wind_outdoor`, `snow_wind` (Plan 5) | Section 3 | P1 | S3 |
| Shop, kitchen, large-room and draught backgrounds | Section 3 | P2 | S3 |
| Season layers, `rain_outdoor`, `storm` | Section 3 | P2 | S3 |
| Luggage, bottle cork, beach find | Harbour and Shore | P2 | S3 |
| `lighthouse_turn`, `dog_scratch`, `applause_faint` (Plan 6), captioned | Night cues | P0 if 6e ships | 6e |

### Interface

All P2 in S3, except pages at P1: `ledger_open` and `page_turn`, `ui_move`, `ui_confirm`, `ui_back`, `denied`, `toast`, `purchase`. "Continue" in dialogue becomes silent. `moon_theme` (Plan 5) isn't a new file: Isolde's scenes use `night_base`.

## 6. The sound system (steps A-C)

### Volume groups (A)

```text
Master
  Music      <- MusicDuck    lowered briefly under story sounds
  Ambience                   rain, fire, sea, rooms
  SFX                        steps, doors, story cues, scares
  UI                         clicks, pages
```

- **Browsers skip bus effects** in Godot's default web playback, so a limiter can't protect the web build. Levels must stay safe without one. Native builds can add a limiter in Phase 8.
- **Ducking is a volume tween** on `MusicDuck`, for the same reason.
- **Any echo or muffling is baked** into the file.
- Keep Godot's default web playback. The build has no threads, and the alternative risks crackling.
- Avoid `AudioStreamSynchronized` and `AudioStreamInteractive`, which the default web playback can't play. Use plain players: two for music, one for the unease layer, one for stingers.

### One list of sounds (B)

`data/audio.json` holds every sound, so levels and captions stop being scattered through scripts:

```json
"reception_bell": {
  "files": ["reception_bell_1"], "bus": "SFX", "db": -6.0,
  "caption": "[The reception bell rings, once]",
  "class": "story", "startle": true, "max_voices": 1,
  "pitch_semitones": 0.0, "volume_jitter_db": 0.0
}
```

A sound with no caption must say why, for example `"nocaption": "visible player action"`. `music` and `maps` sections hold the tables from section 3.

### Variation and priority (C)

| Class | Voices | When all are busy |
|---|---|---|
| Scare | 1 | Takes the least important voice; never dropped |
| Story cue | 1 | Takes a lower-priority voice |
| Feedback, doors | 2 | Replaces the oldest copy |
| Ambient one-shot | 1 | Skipped if already playing |
| Interface | 1 | Restarts |
| Footstep | 1 | Replaces the last step |

- Eight voices in total. The same sound twice in one frame plays once.
- Repeated sounds never play the same take twice running. Pitch varies up to ±0.7 semitone for steps, ±2 for gulls and creaks, and 0 for bells, horns and stings.
- Variants are picked in script, until `AudioStreamRandomizer` is proven on the web.

### Transitions

- Moving between rooms never restarts the music. A cue resumes where it left off.
- Music crossfades use equal power; today's dips in the middle. Ambience fades over 0.5-2 s instead of jumping.
- After two passes, daytime music rests for 20-60 s. That roughly halves the repetition at no cost.
- Before a haunting scene, music fades out. Afterwards, at least 10 s without it.
- When the browser tab is hidden, sound mutes by default. Today the music carries on while the game clock stops.

### Settings

- **A "Sound and captions" page** in the pause menu and on the title: Master, Music, Ambience, Effects and Interface volume; captions; caption size; mute when hidden; **reduce sudden loud sounds**.
- **Stored in `user://settings.cfg`, not in the save.** New Game and Import then keep the player's choices. `SAVE_VERSION` doesn't change, so v6 stays free for 6d. It also keeps one device's volume out of `docs/CLOUD_SAVES_PLAN.md` syncing.
- Audio, caption, flash and shake settings move there, seeded once from an existing save. `clock_speed` stays in the save because it changes play.
- **Reduce sudden loud sounds** makes scares 6 dB quieter, adds a 150 ms fade-in, keeps a faint background under them, and separates them by at least 1 s. Off by default, and offered before the first game.

### Captions

- Up to three at once, each with its own timer: 1.5 s plus 0.07 s per character, between 3 and 8 s.
- Drawn above flashes and fades, on a dark panel, following the 6f text-size setting.
- Repeats within 10 s refresh the existing line. Gulls are captioned at most once per map per day.
- When silence is the cue, caption it: "[The rain falls silent]".
- Shown even when sound is muted.

## 7. Budgets

### Browser memory is the tight limit

Two auditors disagreed about this, so I checked the exported engine code. Godot's web sample player always stores **two channels at the browser's own rate**, even for a mono 22 kHz file. At 48 kHz that's **about 23 MB per minute of audio**. Today's 488 KB of files becomes about 55 MB. The composer's full 11.4 minutes would take about 260 MB, so that proposal is cut down here.

| Budget | Limit |
|---|---|
| Decoded audio held at once, desktop web | 96 MB |
| All audio files | 3 MB total (original planning split: music 1.7, ambience 0.8, effects 0.5 MB) |
| Any one background loop | 20 s, about 8 MB decoded |

| Music | Length | Decoded |
|---|---|---|
| `hotel_day` | 75.79 s | 29 MB |
| `night_base` | 67.92 s | 26 MB |
| `night_unease` | 37.92 s | 15 MB |
| `waltz` | 54.33 s | 21 MB |
| `memory` | 36.57 s | 14 MB |
| `waltz_complete`, once per scene | 62.99 s | 24 MB |

The S3 encoded allocation is 1,963,475 bytes of music, 336,353 of ambience, and 643,516 of effects (2,943,344 bytes total). Music and effects use some of the original ambience allocation; the total ceiling is unchanged. The longest background is 4.80 s. The validator's worst-case bound is 90 MB: the two largest music cues, every cached background, and the eight largest effect voices. `Audio` releases unused score samples from the web driver; the night layer waits for any outgoing score to finish fading before it starts.

**Prerequisite:** `build/web/index.pck` is 68.7 MB because the export picks up `third_party/`. The fix is already described in `docs/CLOUD_SAVES_PLAN.md` section 9. Do it first, or no audio size check means anything.

### Loudness

Starting points, for Tim's ears to overrule. LUFS measures perceived loudness; closer to zero is louder.

| Category | File target | Heard in game | Today |
|---|---|---|---|
| Day music | -18 LUFS | -26 | -26 |
| Sparse night music, `memory` | -20 | -28 | -27, -24 |
| Night unease layer, over `night_base` | -24 | -32 | -32 |
| Indoor background | -23 | -34 | -30 |
| Outdoor or Undercroft background, no music | -23 | -28 | Rain at -30, plus music |
| Footsteps, while walking | -20 | -34 | -36, mostly inaudible bass |
| Interface | -20 peak moment | -32 | -31 |
| Coin, pickup, doors | -16 peak moment | -28 | -16 to -21 |
| Story cues | -16 peak moment | -22 | -13 to -23 |
| Scares | -16 peak moment | -18, never above -16 | -13 to -14 |
| Scares, reduced | | -24 | Not available |

- Whole session: -24 LUFS ±2.
- True peak: -1 dBTP or lower per file, and -1 dBFS or lower for the worst stack in the browser.
- Captioned sounds keep at least 30% of their energy above 300 Hz.

## 8. Making the sounds

### What's on this PC

| Tool | State | Use |
|---|---|---|
| Stable Audio 3 small SFX | Works; about 2-3 s for a 3 s clip on CPU | Creaks, gulls, rain, sea, wind, breath |
| Stable Audio 3 small music and medium | Work; about 3-8 s for 20 s | `night_unease`, reversed swells, mood references |
| Stable Audio Open Small | Works | Backup |
| `tools/gen_audio.py` | Works | Horns, stings, chimes, tones |
| Stable Audio 3 encoder | **Not downloaded** | Needed to restyle existing audio, and for seam repair |

The GPU isn't visible inside this session's sandbox. The CPU is fast enough.

**Pilot results:** a guidance strength of 3 plus a negative prompt removed most of the low rumble. Gulls, window rain, door and floor creaks, and a desk bell look promising (**EAR**). Single footsteps failed. None of the three night clips came out in the requested A minor, and no music clip loops as generated.

### Source for each kind

| Kind | Source | Why |
|---|---|---|
| Footsteps, latches, paper | CC0 libraries | The model can't make clean single hits |
| Reception bell | A CC0 recording of a real desk bell, tuned to **A** | It's the game's signature sound |
| Creaks, gulls, rain, sea, wind | Stable Audio 3, edited | Good pilot results |
| Theme music | Written once as MIDI, played by sampled piano and cello in Reaper | Every version must carry the same melody |
| Unease layer, drones | Stable Audio 3 or synthesis | No melody to protect |
| Horn, sting, chimes, lamp notes | `tools/gen_audio.py` | Already suits the uncanny sounds |

**Making a sound**
1. Keep raw takes in `build/audio_lab/`, which git ignores.
2. Keep the recipe in the repo: prompt, negative prompt, model, seed and edits in `art_src/audio/<name>.json`, or the MIDI and Reaper project. Exclude that folder from the export.
3. Trim, filter, fade, match loudness, and export mono Ogg Vorbis.
4. For a CC0 recording, note the page URL, author, licence and download date in the same recipe file.
5. Run the validator, get Tim's ear check, then add the row to `assets/ASSETS.md`.

### Licence

Stable Audio 3 uses the [Stability AI Community License](https://huggingface.co/stabilityai/stable-audio-3-optimized/raw/main/LICENSE.md). This is my reading, not legal advice.

- Free for commercial use while annual revenue is under US$1M, but **commercial use requires registering** with Stability AI.
- You own the outputs, as far as the law allows.
- Products that use the model carry a notice and "Powered by Stability AI". Whether that covers sound files alone isn't clear, so credit it anyway.
- Stores may ask you to disclose AI-generated content. Check their rules before release.
- `assets/ASSETS.md` says every asset is original. Update it before any generated or library sound ships.

## 9. Where it fits: slices

| Order | Slice | Depends on |
|---|---|---|
| 1 | 6c finishes and merges | |
| 2 | **S1: Sound foundation** | The package-size fix |
| 3 | **S2: Clear clues** | S1, Tim's first ear check |
| 4 | 6d, with its own sounds | S1 |
| 5 | **S3: Places and music**, alongside 6d and 6e | S2 |
| 6 | 6e, with its own sounds | S1; its rooms use the S3 area table |
| 7 | **S4: Final mix**, inside 6f | Everything above |

**Why before 6d:** 6d and 6e both add captioned sounds. If the list and tests exist first, those sounds are checked from the start and nothing is wired twice.

**If time runs short,** cut P2 first, then S3's extra footsteps and doors. Don't cut S1 or S2.

### S1: Sound foundation
**Scope:** prove memory release and `play(from_position)` in the browser; buses; `data/audio.json`; priorities; settings page and file; caption stack; fades; tab muting; the quick fixes from section 2; the validator and tests. No new sounds.

**Done when:**
1. Every sound plays from `data/audio.json`, on a bus other than Master.
2. Sliders and "reduce sudden loud sounds" work from the title and the pause menu, and survive reload, New Game and Import.
3. Two cues in one frame give two captions, and a scare is never dropped.
4. The validator passes on every shipped file, except spectrum exceptions listed for sounds S2 replaces.
5. The browser test finds no audio errors and no peak above -1 dBFS.
6. Existing saves load, with `SAVE_VERSION` unchanged.

**Built 2026-12-22. What we learned:**
- **Unloading works, but not through Godot.** Freeing the player and stream leaves the decoded track in browser memory, and `unregister_stream_as_sample` isn't available to scripts in 4.8. `Platform.release_sample` asks the engine's own web driver to drop it (`GodotAudio.sample_driver.removeStream`). Recheck this after any engine upgrade; `tests/e2e/audio.mjs` fails if it stops working.
- `play(from_position)`, nested buses, mute and volume all work in the browser. Bus effects don't, so ducking is a volume tween.
- A track is decoded in one go the first time it plays. Watch for a hitch when S3 adds longer pieces.
- Measured in the browser: worst stack -1.5 dBFS peak (limit -1), a scare -8.7, a reduced scare -14.7, and one music track in memory at a time.
- That worst stack plays both scares, which still share one file, plus six other sounds. S2 adds louder moments only inside this limit.

**Moved to S2, with the recordings they need:** staggered cues, music fading out before a haunting and the quiet after it, captions for a sound stopping, and a separate sound for the corridor lamps (they still share the mirror's).

### S2: Clear clues
**Scope:** every row marked S2. Undercroft and sea backgrounds, the waltz condition, staggered cues, and no hotel music in the Undercroft.

**Done when:**
1. Each night cue has its own sound and caption.
2. The reception bell plays only for the hotel's call.
3. The Undercroft plays no hotel music or rain.
4. The waltz plays only when someone is playing or the haunting has begun.
5. Tim can name each cue's place without looking.

**Built 2026-12-22.** Done-when 1 to 5 satisfied; Tim signed off on the blind night-cue listening check on 2026-12-22.
- The S2 Stable Audio takes in `tools/audio_sources/` are provisional picks by spectrum and level, not by ear. To choose again: `sfx.py audition` on `tools/audio_sources/sfx_s2.json`, replace the take's `.wav` and `.json`, rerun `tools/gen_audio.py`.
- The late warning stays "strikes eleven": the game warns at 23:00 (`Balance.HAUNT_WARN`), not 23:30 as sections 4 and 5 say.
- Seasonal weather and the remaining place backgrounds are S3.

### S3: Places and music
**Scope:** every row marked S3, the area table in section 3, and the six music pieces.

**Order:** `theme.mid`, then `hotel_day` for Tim's approval, then the rest. Nothing else is arranged until he likes that one.

**Done when:**
1. Every map follows section 3.
2. The unease layer plays only while something is pending.
3. The waltz is in 3/4 with both versions.
4. The memory and file budgets pass.
5. Every P1 row is built, or listed in `FEATURES.md` as a gap Tim accepted.

**Built 2026-12-22 (places and ambience); all six music cues shipped from Tim's Reaper performances 2026-12-23; awaiting Tim's ear checks.** All map music states and area beds follow section 3 in `scripts/core/sound_rules.gd`, with per-map rules tests and the audio checker; clock tick pauses with game time; the unease layer is allowed only while something is pending and never in the lobby, owner's quarters, corridor, Undercroft or memories; the Undercroft/memories/corridor take no seasonal weather. Every P1 place sound is built and captioned (including stone, wet-stone and shingle steps, doors, Undercroft voices/notes, `floor_note`, `long_breath`, `cave_breath`, Adrian's performance, `piano_detuned`, `clock_tick`, and the season beds). The P2 cuts Tim accepted on 2026-12-22 remain listed in `FEATURES.md`. On 2026-12-23 Tim supplied his Reaper performances; the source stems and render provenance are recorded in `assets/ASSETS.md`. Final mono Vorbis game masters were made here from those sources, with provenance in `tools/audio_sources/*_reaper_master.json` and `night_base_reaper.json`: `music_day.ogg` -18.1 LUFS, -1.4 dBTP, 75.79 s (approved `hotel_day` loop); `music_night.ogg` -20.1 LUFS, -2.3 dBTP, 67.92 s; `music_night_unease.ogg` -24.0 LUFS, -9.5 dBTP, 37.92 s (52 bpm, 8-bar 4/4 draft; the rendered loops are not phase-locked); `music_waltz.ogg` -18.5 LUFS, -1.1 dBTP, 54.33 s (true 3/4 unfinished); `music_memory.ogg` -20.0 LUFS, -2.7 dBTP, 36.57 s; `music_waltz_complete.ogg` -18.0 LUFS, -1.8 dBTP, 62.99 s (true 3/4 completed, non-looping ceremony cue with a clean ending). `python3 tools/validate_midi.py` checks all seven score drafts: `waltz` and `waltz_complete` are 3/4 and the rest (including `night_unease`) are 4/4. `python3 tools/validate_audio.py` passes with 118 files, 2.98 MB, 90 MB decoded at worst (96 MB budget); all S1–S3 sounds are live in `data/audio.json` with no pending entries. **Built 2026-12-23 (S4 automation):** `tests/e2e/audio.mjs` passes on Chromium (34 captions, scare -8.7 dBFS reduced -14.7, worst-case peak -4.0 dBFS, hidden-tab and mute silence, max 44 MB decoded), and sound-on `smoke.mjs`/`playthrough.mjs` pass on Chromium, Firefox and WebKit with no console errors. **Next:** Tim's listening/ear checks on the six masters (section 11) and the playtester's fresh run with sound on. No synthesized music is substituted at any point.

### S4: Final mix (part of 6f)
**Done when:**
1. Tim completes the listening checklist in section 11.
2. Audio tests pass on Chromium, Firefox and WebKit.
3. Credits and `assets/ASSETS.md` name the source of every sound.
4. The playtester has played with sound on and her notes are recorded.

Later phases: Phase 8 adds a native limiter. Phase 9 needs a smaller memory budget, a phone mix and recovery after calls.

**Suggested `/goal` text for S1:**
> Build slice S1 per `docs/AUDIO_PLAN.md` sections 6, 7 and 9. First exclude `third_party/` from the export, then prove in a browser that music can be unloaded and resumed. Done when the six S1 "Done when" points hold and every earlier test still passes. Add no new sounds. Update FEATURES.md and commit per feature.

## 10. Tests

| Check | Covers |
|---|---|
| `tests/check_audio.gd`, in `tests/run_all.sh` | Every referenced sound exists. Every sound has a caption or a reason. Every haunting with a `night_cue` has `cue_sound` and `cue_caption`. Buses exist, scares are never dropped, bad settings are repaired |
| `tools/validate_audio.py`, in `tests/run_all.sh` | Format, loudness, true peak, clean endings, loop seams, share of midrange, budgets, a row in `assets/ASSETS.md` |
| `tests/e2e/audio.mjs` | Silence before the first key press, mute, sliders, captions for each cue, worst-case peak, hidden tab, quit-to-title ambience, memory, console errors |
| Existing e2e scripts | Update any that expect a single caption |

QA's working prototypes are in `build/audio_lab/qa/`.

## 11. Listening checklist

Use a laptop's speakers and headphones, at half system volume.

**Now, before any building** (`build/audio_lab/pilot/preview/`)
- [ ] `gulls_neg_s2_hp250.ogg`: do they sound like gulls?
- [ ] `rain_window_loop.ogg`: rain, or frying?
- [ ] `creak_door_s1_full.ogg`, `creak_door_s2_full.ogg`, `creak_floor_s1.ogg`: old wood?
- [ ] `desk_bell_s1.ogg`, `desk_bell_s2.ogg`: good enough, or use a CC0 recording?
- [ ] In the current game: does the rain tick every 8 seconds?

**At the end of each slice**
- [ ] Can you tell every night cue apart?
- [ ] Are scares startling but not painful? Do they still work when reduced?
- [ ] Are footsteps audible on laptop speakers?
- [ ] Does any loop click, or get tiring after 20 minutes?
- [ ] Is the theme recognisable in every version?
- [ ] Are captions readable during the mirror flash?
- [ ] In Safari, does sound return after the laptop sleeps?

## 12. Risks

| Risk | Response |
|---|---|
| The browser doesn't release unused music | Test it first in S1; shorten the loops if it fails |
| No composer or instrument library is chosen | Fixed versions of today's music stay in until replacements are approved |
| Generated sounds feel out of style | Tim approves each one; synthesis or CC0 as a fallback |
| The plan delays 6d | S1 adds no sounds, and S2 is limited to its table |
| Other work changes the same settings code | Check `docs/CLOUD_SAVES_PLAN.md` before S1 |

## 13. Decisions (Tim, 2026-12-21)

1. **Outdoors at release:** ambience only, no music.
2. **Order:** S1 and S2 come before 6d.
3. **Stable Audio 3 sounds may ship** for textures and effects, credited, once Tim has registered with Stability AI. Never for the main theme.
4. **Music:** `tools/gen_midi.py` writes the cues to `art_src/audio/midi/`, Tim plays them with instruments in Reaper and makes a rough mix, and the agent does the final mix and master. Start with `hotel_day`.
5. **Desk bell and footsteps:** CC0 (public domain) recordings, not Tim's own.
6. **The reception bell** is saved for the hotel's call until the endgame.
7. **Comfort settings** live outside the save file.

**Only Tim can do:** the ear checks, the Stability AI registration, and the Reaper performances and rough mixes. Downloading the Stable Audio encoder needs network and cache access that this session's sandbox blocks.

The slices are scheduled in `docs/PHASE6_PLAN.md` section 7 and tracked in `FEATURES.md`.

## Sources

- Full audit reports, in `build/audio_lab/audit/reports/`: `sound_designer.md`, `composer.md`, `game_designer.md`, `qa_accessibility.md`. Git ignores that folder, so copy them elsewhere if you want to keep them.
- Godot: [web export](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html), [web samples and bus effects](https://github.com/godotengine/godot/issues/95991), [composite streams on the web](https://github.com/godotengine/godot/issues/109728)
