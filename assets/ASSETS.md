# Asset manifest

All assets are original (no third-party art, audio or fonts shipped; the UI uses Godot's built-in default font under the MIT licence). Characters, portraits and the dialogue frame (Phase 6b), and the exterior tileset, the Harbour, Shore and town backgrounds, their props and the find icons (Phase 6c) are **Aseprite sources** in `art_src/`; every other sprite, background and prop is still a generated **draft** in the intended style until redrawn by hand.

| Path | Source | Licence |
|---|---|---|
| `art_src/**/*.aseprite` | Authored in Aseprite (bootstrapped by `tools/draw_*.py` / `tools/draw_cast.py` / `tools/draw_scenes.py`, then owned by hand); cast sources INDEXED to `art_src/hollow.gpl`, exterior sources RGB in the same palette | Project-owned, original |
| `assets/art/char_*.png`, `portrait_*.png`, `ui_*.png`, `bg_harbour.png`, `bg_shore.png`, `bg_shore_low.png`, `bg_town.png`, `find_*.png` and every prop with a source in `art_src/props/` | `python3 tools/export_art.py` (Aseprite batch CLI) from the sources above | Project-owned, original |
| Interior backgrounds listed in `assets/interior_manifest.json` | Phase 6e: hand-placed pixel motifs drawn with Aseprite MCP on 2026-12-23 in the indexed `art_src/interior_kit.aseprite`. Export frame 1 at 1× to `art_src/interior_kit.png`; `python3 tools/gen_art.py` decodes it with ffmpeg and composites palette variants into the existing 640×360 maps. `validate_art.py` checks the source, export, compositor and composed PNG hashes. Draft pending in-game and human review. | Project-owned, original |
| other `assets/art/*.png` | `python3 tools/gen_art.py` (stdlib pixel canvas, ffmpeg for atlas decoding); it skips every asset the manifest marks `aseprite` | Project-owned, original |
| `assets/art_manifest.json` | Written by `export_art.py`: per asset its source kind, Aseprite path, `hash` (of the `.aseprite` source) and `export_hash` (of the exported PNG); `validate_art.py` checks both, so an edited-but-unexported source and a hand-edited PNG both fail | n/a |
| `assets/audio/*.ogg` | `python3 tools/gen_audio.py` (additive synthesis, plus the takes below; ffmpeg/libvorbis encode) | Project-owned; files built from a take keep that take's terms |
| `tools/audio_sources/{door_latch,door_close,door_opens_itself,cupboard_latch,rope_rattle,well_breath,pen_note,sea_waves,tide_loop}.wav` | Stable Audio 3 Small-SFX, run locally; prompt and seed in the `.json` beside each; `door_latch` and `door_close` picked by ear by Tim, the S2 takes are provisional picks by measurement, not yet heard; not shipped | AI-generated; Stability AI Community License and Gemma terms (**read before release**, declare on Steam) |
| `tools/audio_sources/{desk_bell,wood_tap,wood_steps,wood_step_extra}.wav` | Third-party recordings; source URL, author and date in the `.json` beside each; not shipped | CC0 1.0 |
| `tools/audio_sources/hotel_day_approved_loop.wav` | Tim's approved `hotel_day` Reaper performance and seamless 25.1.00 loop, supplied 2026-12-23; metadata in the `.json` beside it; mono Vorbis master in `assets/audio/music_day.ogg`, source not shipped | Project-owned, original |
| `tools/audio_sources/night_base_reaper_{001,002}.wav` | Tim's `night_base` Reaper stems, supplied 2026-12-23; format, hashes, mix settings and report in `night_base_reaper.json`; final mono Vorbis master in `assets/audio/music_night.ogg`, stems not shipped | Project-owned, original |
| `tools/audio_sources/waltz_reaper_master.wav` | Tim's `waltz` Reaper performance master, supplied 2026-12-23; metadata and hash in `waltz_reaper_master.json`; final mono Vorbis master in `assets/audio/music_waltz.ogg`, source not shipped | Project-owned, original |
| `tools/audio_sources/memory_reaper_master.wav` | Tim's `memory` Reaper performance master (single music box), supplied 2026-12-23; metadata and hash in `memory_reaper_master.json`; final mono Vorbis master in `assets/audio/music_memory.ogg`, source not shipped | Project-owned, original |
| `tools/audio_sources/night_unease_reaper_master.wav` | Tim's `night_unease` Reaper performance master, supplied 2026-12-23; metadata and hash in `night_unease_reaper_master.json`; final mono Vorbis master in `assets/audio/music_night_unease.ogg`, source not shipped | Project-owned, original |
| `tools/audio_sources/waltz_complete_reaper_master.wav` | Tim's `waltz_complete` Reaper performance master, supplied 2026-12-23; metadata and hash in `waltz_complete_reaper_master.json`; final mono Vorbis master in `assets/audio/music_waltz_complete.ogg`, source not shipped | Project-owned, original |
| `art_src/audio/midi/*.mid` | `python3 tools/gen_midi.py` (theme read from `gen_audio.py`); sources for the Reaper versions, not shipped | Project-owned, original |

## Art rules (enforced by `python3 tools/validate_art.py`)
- 32x32 world grid; characters are 32x48 frames, bottom-centre foot anchor, sheets 128x192 (4 walk frames x down/left/right/up).
- Backgrounds are 640x360 (the logical viewport). Sprites sit at native pixel size, nearest-neighbour filtering, integer scaling.
- Colours: the 8 plan palette colours plus fixed derived shades (see `tools/pixel.py`). Transparency is 0 or 255 only; no anti-aliasing.
- Translucency (Eleanor, lights, fades) is applied at runtime, not baked into pixels.

## Audio
The score is performed in Reaper. Most rain, fire and other cues are synthesized; sounds that use Stable Audio or CC0 takes are built from the sources above. Story sounds also appear as captions (Menu > Sound and captions).

### Sound files
All are mono Ogg Vorbis. `tools/gen_audio.py` builds effects and ambience; the music encoding recipes are in `tools/audio_sources/`. Loudness targets and budgets are in `docs/AUDIO_PLAN.md` section 7; `python3 tools/validate_audio.py` checks every file and that it has a row here. Which event plays which file, and how loud, is in `data/audio.json`.

| File | Use |
|---|---|
| `music_day` | Day theme, Tim's approved Reaper performance and loop, final mono Vorbis master (loop) |
| `music_night` | Quiet night base, Tim's `night_base` Reaper stems mixed and mastered here, final mono Vorbis master (loop) |
| `music_night_unease` | Haunted-night unease layer, Tim's `night_unease` Reaper performance, final mono Vorbis master (loop, only while a haunting is pending) |
| `music_waltz` | Ballroom waltz, Tim's `waltz` Reaper performance, true 3/4 unfinished version, final mono Vorbis master (loop) |
| `music_memory` | Memory rooms, Tim's `memory` Reaper performance (music box), final mono Vorbis master (loop) |
| `music_waltz_complete` | Ceremony completed waltz, Tim's `waltz_complete` Reaper performance, true 3/4 finished version, final mono Vorbis master (non-looping, clean ending) |
| `rain` | Rain background (loop) |
| `fire` | Fire in the owner's room (loop) |
| `sea_waves` | Waves at the harbour and Shore (loop, Stable Audio) |
| `tide_loop` | Undercroft water (loop, Stable Audio) |
| `undercroft_drone` | Undercroft held tone (loop) |
| `reception_bell` | The hotel's call (CC0 desk bell tuned to A) |
| `bell_behind` | The same bell, far away, at the eleventh lamp |
| `clock_half_strike` | Late-night warning clock strike |
| `clock_one` | Dozing off at 01:00 |
| `cupboard_latch` | Linen cupboard cue (Stable Audio) |
| `piano_note_far` | Ballroom cue |
| `piano_starts` | The piano begins on its own |
| `dumbwaiter` | Kitchen cue: ropes and a small bell (Stable Audio take) |
| `well_breath` | Courtyard cue (Stable Audio) |
| `steps_below` | West wing cue (CC0 steps) |
| `door_opens_itself` | Room 103 door (Stable Audio) |
| `cupboard_wrong` | Cupboard opens onto the corridor (Stable Audio takes) |
| `corridor_shift` | Something moves in the corridor (CC0 tap) |
| `lamp_out` | Each corridor lamp |
| `steps_other` | The Porter's steps when you stop (CC0) |
| `sting` | Mirror scare |
| `ghost_appear` | A ghost appears |
| `ghost_dissolve` | A ghost leaves |
| `ferry_horn` | Ferry horn |
| `harbour_bell` | Tide bell, two strikes: low water |
| `harbour_bell_high` | Tide bell, three strikes: high water |
| `step_wood_1`, `step_wood_2`, `step_wood_3`, `step_wood_4`, `step_wood_5`, `step_wood_6`, `step_wood_7`, `step_wood_8` | Footstep indoors, eight takes (CC0) |
| `door` | Player opens an innermost door (Stable Audio) |
| `guest_arrives` | 13:30 arrival (Stable Audio door, CC0 steps) |
| `guest_leaves` | 22:00 departure (same) |
| `clue_noted` | Clue found (Stable Audio) |
| `repair_done` | Room or wing repaired (CC0 tap) |
| `coin` | Money earned |
| `pickup` | Item picked up |
| `click` | Menus and dialogue |

### S3 additions: places and music
Place sounds and ambience are generated by `python3 tools/gen_audio.py` using synthesis (oscillators, shaped noise and envelopes); no external recordings, all original project-owned sound. Music performance files are Tim's Reaper performances/masters, supplied 2026-12-23 in the approved order, never synthesized or substituted. All six music states are shipped and listed in `data/audio.json` with no pending entries; ear checks by Tim remain the next step.

`music_day.ogg` is the final mono Vorbis master cut here from Tim's approved Reaper performance and seamless 25.1.00 loop, supplied 2026-12-23 as `tools/audio_sources/hotel_day_approved_loop.wav` (original project-owned performance; no third-party source). It measures -18.1 LUFS and -1.4 dBTP over 75.79 s, and the audio validator passes.

`music_night.ogg` is the final mono Vorbis master cut here from Tim's two `night_base` Reaper stems, supplied 2026-12-23 as `tools/audio_sources/night_base_reaper_001.wav` and `_002.wav` (original project-owned performance; no third-party source). The stems were mixed and mastered here at -20 LUFS (report: -20.0 LUFS, 17.2 LU LRA, -2.0 dBFS peak, 0 clipped, 0 NaN), then cut to the mono game master at -20.1 LUFS and -2.3 dBTP over 67.92 s; the audio validator passes. No performance was synthesized or substituted.

`music_night_unease.ogg`, `music_waltz.ogg`, `music_memory.ogg` and `music_waltz_complete.ogg` are final mono Vorbis masters cut here from Tim's Reaper masters supplied 2026-12-23 as `tools/audio_sources/{night_unease,waltz,memory,waltz_complete}_reaper_master.wav` (original project-owned performances; source hashes and commands in the `.json` beside each). They measure -24.0 LUFS/-9.5 dBTP over 37.92 s (52 bpm score draft; rendered loops are not phase-locked), -18.5 LUFS/-1.1 dBTP over 54.33 s (true 3/4 unfinished), -20.0 LUFS/-2.7 dBTP over 36.57 s, and -18.0 LUFS/-1.8 dBTP over 62.99 s (true 3/4 completed, non-looping, clean ending) respectively. The audio validator passes; all six cues are under the 3 MB file and 96 MB decoded budgets.

| File | Use |
|---|---|
| `adrian_performance` | Adrian at the ballroom piano (short phrase before the ceremony) |
| `piano_detuned` | The piano heard wrong, once per day when the waltz starts |
| `floor_note` | The low note from under the ballroom floor |
| `theme_reversed` | The theme played backwards, undercroft as the lamps are lit (loop) |
| `voice_tones_1`, `voice_tones_2`, `voice_tones_3` | The kept voices under the lamps (undercroft, three takes) |
| `lamp_light_1`, `lamp_light_2`, `lamp_light_3`, `lamp_light_4`, `lamp_light_5`, `lamp_light_6`, `lamp_light_7`, `lamp_light_8`, `lamp_light_9`, `lamp_light_10`, `lamp_light_11` | One rising note per lamp lit |
| `long_breath` | The Hollow lets out a long breath (Open the House) |
| `cave_breath` | Swell at the cave mouth before the tide returns |
| `memory_enter`, `memory_exit` | Entering and leaving a memory |
| `story_done` | A quest's last line is finished |
| `ledger_open`, `page_turn` | Guest ledger open and page turn |
| `door_front`, `door_shop_bell`, `door_cellar` | Lobby street door, shop bell, undercroft stair |
| `step_stone_1`, `step_stone_2`, `step_stone_3`, `step_stone_4`, `step_stone_5`, `step_stone_6` | Footsteps on stone (kitchen, town, courtyard, harbour, lighthouse) |
| `step_wet_stone_1`, `step_wet_stone_2`, `step_wet_stone_3`, `step_wet_stone_4`, `step_wet_stone_5`, `step_wet_stone_6` | Footsteps in the undercroft |
| `step_shingle_1`, `step_shingle_2`, `step_shingle_3`, `step_shingle_4`, `step_shingle_5`, `step_shingle_6` | Footsteps on the seafront shingle |
| `rain_indoor` | Rain heard through an autumn window (loop) |
| `clock_tick` | Lobby clock (loop) |
| `amb_town` | Town air and low voices by day (loop) |
| `town_voices` | Distant town voices, summer days (loop) |
| `gulls_loop`, `gull_call_1`, `gull_call_2`, `gull_call_3`, `gull_call_4`, `gull_call_5` | Harbour and seafront gull bed and calls |
| `wind_outdoor` | Wind outdoors in winter and spring (loop) |
| `snow_wind` | Winter snow hush indoors and out (loop) |
| `birds` | Spring birds, faint indoors (loop) |
| `large_room`, `room_air`, `kitchen_amb` | Room tone per space (loops) |
| `draught`, `storm` | Draught in the passage, the Long Night storm (loops) |

### Phase 6d additions: request sounds
| `knock` | A knock at a guest's door (three knocks, captioned) |
| `thank_you` | A guest thanks you: two rising warm notes, replacing the coin sound |
| `board_pin` | The request board opens: a short pin tick |

## Phase 5 additions
Backgrounds: hall, ballroom, library, kitchen, courtyard, west wing, undercroft, seafront. Props: piano (broken/restored), chandelier, well, stove, dumbwaiter, drafting table, lamp ring (on/off), hollow pool, arch door, easel, lantern stall. Characters: Adrian, Morgan, Isolde, Hettie, Beatrice, Pip. Audio: the ballroom waltz is now shipped from Tim's Reaper performance (unfinished and completed versions). All generated by the same tools and validated by `validate_art.py`.

## Phase 6a additions
Generated draft props: wooden lobby bench (`rest_bench`, 64×32) and upholstered owner's armchair (`rest_chair`, 40×40), bottom-centre anchors. HUD: `clock_sun`, `clock_lamp` and `clock_moon` (12×12 each), with labels for time and phase.

## Phase 6b additions: faces
- **Pipeline.** `art_src/hollow.gpl` is generated from `tools/pixel.py` `PAL`. Sources: `art_src/characters/<id>.aseprite` (INDEXED, 32x48, layers body/outfit/hair/headwear/prop, tags down/left/right/up x4), `art_src/portraits/<id>.aseprite` (64x64), `art_src/ui/<id>.aseprite`. Palette index 0 is a reserved transparent slot so an outline in any palette colour survives; colours are 1..22 in PAL order. `python3 tools/export_art.py` writes the PNGs and the manifest (`--check` lists exports older than their source); the Aseprite CLI is at `third_party/aseprite-install/bin/aseprite` (or `ASEPRITE_CLI`). The `tools/draw_*.py` scripts only bootstrap a source once and refuse to overwrite one that exists (use `--force`), because Tim edits them by hand.
- **Characters** (own silhouette each): player, Vivienne, Eleanor (style board), Harold Pike, Margaret Soames, Oswin Tate, Clara Dunn, Adrian, Morgan, Isolde, Ambrose, Lucien, Rowan, Tilly Penn (the barista), Hettie, Beatrice, Honora's echo, the Hollow (a column of dark water-light, not a person) and Pip (a real cat drawn low in the same 4x4 sheet). Sheet format is unchanged (128x192). Spirits (Eleanor, Isolde, Ambrose, Honora, the Hollow) have no feet: the hem tapers to a wisp and the walk is a float.
- **Portraits:** 64x64 busts, one neutral expression, for every named speaker (`content.json` `portraits` maps speaker name to portrait id; narration and object titles show none). Pip has no portrait.
- **UI frame:** `ui_frame.png` (24x24, 9-slice margin 8) and `ui_nameplate.png` (32x14) are drawn in Aseprite and applied with `StyleBoxTexture` in `scripts/ui/ui_theme.gd`.
- **Spectral look (runtime):** `assets/shaders/spectral.gdshader` remaps brightness to the spectral ramp (#5A8A86, #83C0BA, #F7F0E0), fades the bottom third, adds a 1 px glow, a sub-pixel shimmer and a slow pulse (off with "Reduce flashes"). `CharacterSprite` applies it to every texture listed in `content.json` `spirits`, adds an additive glow and at most 12 motes, fades in over 1 s (only when the spirit is new to the map, never on a state-change rebuild) and dissolves into motes on exit. Spirit sheets keep a 1 px transparent border in every cell (the glow and shimmer sample neighbours); `python3 tools/pad_margin.py <id>` fixes a sheet and `validate_art.py` enforces it.
- **Drop shadows:** one shared 32x10 ellipse (`Art.shadow()`), alpha applied at runtime, under every grounded actor and solid prop.
- **Look-alike guard:** `validate_art.py` compares down-idle silhouettes of every pair of `char_*` sheets (IoU above 0.9 fails; the cast's worst pair is about 0.8). Draft-draft pairs are skipped while draft sheets remain.

## Exteriors (Phase 6c, `docs/PHASE6_PLAN.md` section 3.8)
- `art_src/tiles/exterior.aseprite`: 48 16x16 tiles on one 128x96 sheet (order in `tools/draw_scenes.py` `TILES`). Drawn in RGB because the Aseprite MCP pixel tools write RGB values; every colour is a `PAL` colour.
- `art_src/scenes/bg_<id>.aseprite`: 640x360, layers sky and far (painted), ground and structures (tilemaps over a copy of the sheet; `tools/draw_scenes.py scene <id>` lays them out from the gameplay map) and detail (painted). Exported flattened to `assets/art/bg_<id>.png`.
- `art_src/props/<id>.aseprite`: one frame exports `<id>.png`, N frames export `<id>_0..N-1.png` (the ferry's smoke).
- A scene with a `tide` layer (the Shore) also exports `bg_<id>_low.png` with that layer hidden. The deep-water blocker at high tide has no sprite.
- `art_src/icons/find_<item>.aseprite`: the 16x16 find icons.
- **Provenance (AI disclosure).** The 6c exterior art was drawn on 2026-12-21 by an AI coding agent (Claude) scripting Aseprite through its MCP server, from Tim's written direction and `docs/PHASE6_PLAN.md` section 3.8; no image generator and no third-party art was used. Tim approved the harbour style board that day; he approved the Shore, town, props, icons and the cast's side-profile walk frames after playing them the same day.
- The doors on the exterior maps are the shared generated door sprites.

## Phase 6e additions: memories and the lighthouse
Generated draft art in `assets/art` by `python3 tools/gen_art.py`: lighthouse interiors and memory backgrounds (`bg_lighthouse`, `bg_memory_lighthouse`, `bg_memory_107`, `bg_memory_111`), memory props (`lamp_desk`, `gallery_window`, `memory_quay`, `storm_boat`, `lead_hook`, `beatrice_book`, `lucien_poster`, `stage_trunk`, `dressing_table`, `silk`, `lantern`, `dove_cage`), the three memory cast sheets and drafts (`char_ned`, `char_lazenby`, `char_bramble`, `portrait_ned`, `portrait_lazenby`, `portrait_bramble`), keepsake pictures (`lamp_lens_lamp`, `picture_spaniel_portrait`, `picture_lazenby_hat`) and ambient animation frames (`rain_window_0..2`, `dust_motes_0..3`, `lighthouse_beam_0..7`, `fireplace_2..3`). All are project-owned, generated locally by the same stdlib-only pixel tool as the earlier draft art; no image generator or third-party source was used.


## Playtest 2026-12-31 additions: Market Day and morning town life
Generated draft art in `assets/art` by `python3 tools/gen_art.py`, project-owned and original (no image generator or third-party source): market stalls (`market_stall`, `market_stall_deal`, `market_stall_hotel`), tables (`cafe_table`, `town_table`), market vendors (`char_vendor_maud`, `char_vendor_otis`), cafe/square patrons (`char_patron_basket`, `char_patron_paper`, `char_patron_knitting`, `char_patron_seafarer`, `char_patron_farmer`) and morning villagers (`char_mira_todd`, `char_bram_cotter`, `char_june_hale`). The character sheets are generated drafts awaiting Aseprite redraw like the other draft casts.

| Sound | Use |
|---|---|
| `lighthouse_turn` | Night cue at the lighthouse; the lamp turns without a keeper (captioned) |
| `dog_scratch` | Night cue at Room 107; claws scratch behind the door (captioned) |
| `applause_faint` | Night cue at Room 111; faint applause from the conjuror's memory (captioned) |
