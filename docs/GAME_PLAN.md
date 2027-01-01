# The Hollow Hotel
*Every room has a story. Some of them never checked out.*

**Game design and development plan · v0.4 · 2026-12-20**

Status: creative direction confirmed; detailed systems are proposed and ready for a first prototype. Tim confirmed cozy gothic with occasional horror, desktop browsers as the first platform, eventual full native desktop and mobile releases, and romance options with certain hotel guests. All character names, story details, mechanics, tuning values and scope below are original working proposals. No game has been built or validated yet.

## 1. Game design overview

You inherit an abandoned Victorian hotel on the cliff above Hollowwick, a small island town a ferry ride from the mainland. The hotel has been closed for decades, but on your first evening the front desk bell rings. A guest appears asking for a room that no longer exists.

During the day, you restore guest rooms, run the hotel, meet the townspeople and earn enough to expand. Guests cross from the mainland on the afternoon boat, drawn by the stories they have heard about the hotel; every story you resolve brings new kinds of visitors. Recurring guests can become friends or romantic partners over their visits. After sundown, certain rooms reveal memories of their former occupants. You follow clues, help restless spirits and discover what really happened the night the hotel closed.

| | Proposal |
|---|---|
| Genre | Cozy supernatural hotel management, life simulation, mystery adventure |
| View | 2D top-down, three-quarter perspective; original pixel art |
| Setting | Rainy, foggy New England-inspired island town, reached by ferry from the mainland, with a Victorian hotel on its cliff as your home base |
| Audience | Players who enjoy relaxed progression, decoration, character relationships and eerie stories |
| Platform | Desktop browser first, single player. Eventual native Windows, Linux, macOS, Android and iOS releases; mobile landscape proposed |
| Engine | Godot 4, GDScript, Compatibility renderer (provisional until a browser spike proves suitability) |
| Session | One in-game day in about 10–12 minutes of active play; pause or save between tasks |
| First deliverable | A small playable loop contained in the hotel |
| Tone | Cozy gothic with occasional horror: warm hospitality, melancholic ghosts, genuinely unsettling moments and a recognizable safe home base |

### Design pillars

1. **Make the hotel yours.** Every renovation visibly changes the building, improves revenue or guest happiness, and may uncover history.
2. **Every guest matters.** Guests have wants, personalities and sometimes unfinished business. The player learns their stories through gameplay.
3. **Night transforms familiar spaces.** A room that you decorated in daylight can reveal a hidden past after dark.
4. **Let players choose their pace.** Players can concentrate on hospitality, exploration, relationships or the mystery without permanently missing a required clue.
5. **Make rare scares count.** Familiar routines and returning to a warm lobby make the genuinely frightening moments meaningful. A player who retreats from a haunting can return when ready.

### Core loop

Wake up → prepare rooms and check reservations → welcome guests and explore town → earn money and renovate → investigate strange events after dark → record discoveries and sleep → unlock more rooms and meet new guests.

The long-term loop is restoration → reputation → new visitors → new mysteries → expanded hotel. The main story can be resolved while the hotel continues operating.

### Feature index

| Feature | Status | Scope | Summary |
|---|---|---|---|
| Hotel hospitality and renovations | designed | Prototype | Prepare rooms, assign a guest, fulfill a request, earn payment, repair a new room |
| Time and daily progression | designed | Prototype | A clock and day/night transition determine bookings, NPCs and hauntings |
| Hauntings and the guest ledger | designed | Prototype | Explore a restored room's memory, collect clues and help its spirit |
| Movement and interactions | idea | MVP | Walk, inspect, talk, enter rooms and use doors |
| NPCs and conversations | idea | MVP | A small roster of authored guests with schedules and branching dialogue |
| Save and continue | idea | MVP | Versioned browser-local saves and manual backup/import |
| Furniture and appearance | idea | MVP | A small set of decoration choices with readable room and guest traits |
| Town hub | idea | Later | Shops, historical locations, weather and local characters |
| Relationships and romance | designed | Later | Friendship, recurring guest visits, correspondence, personal quests, optional dating and long-term commitment |
| Hotel expansion | idea | Later | New wings, amenities, employees and increasingly unusual guests |
| Seasonal calendar | idea | Later | Festivals, tourism, visiting spirits and seasonal decor |
| Island crossing and shore | designed | Later | Ferry arrivals, optional luggage, harbour stall, tides, beachcombing and the lighthouse (`docs/PHASE6_PLAN.md`) |

## 2. Core feature design: hospitality and renovations

**Status: designed.** The player makes a small number of satisfying, visible decisions about the hotel each day. Restoration is the main economic progression system.

### Rules

- Rooms have a condition (locked, dirty, ready, occupied or needing preparation), a fixed ID and furniture slots. Restoring a locked room requires the listed cost and unlock conditions. Furniture and condition are separate from occupancy.
- Guests arrive with a reservation, a preference (quiet, warm, elegant, mysterious, etc.) and an optional request. Assign a ready vacant room. One room can have one active stay at a time.
- Prepare rooms through a short context interaction. Restock and clean via one or two actions per room; avoid a long list of repetitive chores.
- Matching preferences earns a tip; optional tasks provide additional rewards or clues. Requests include delivering an item, finding a keepsake or arranging a comforting space.
- Checkout grants payment exactly once per stay. Money is spent on repairs, decor and later services. Reception also provides a repeatable small paid errand so mistakes cannot permanently stop progression.
- Furniture uses fixed slots in the first build (bed, lamp, wall decoration); items can later support grid placement and rearrangement. A room's path from door to interactables must remain usable.

### Initial tuning proposal [ASSUMPTION]

| Variable | Starting value |
|---|---:|
| Starting cash | 100 coins |
| Available guest rooms | 1 ready |
| First locked guest room | 1, repair price 150 coins |
| Standard completed stay | 60 coins revenue |
| Room preparation | 10 coins operating cost per stay |
| Matched guest preference | 15 coin tip |
| Optional guest request (6d) | 12 coins, or 20 for a story’s key request, plus reimbursement for eligible purchases |
| Reception fallback errand | 20 coins, once per day |

Example: one completed stay plus a preference tip produces 65 coins net (60 + 15 − 10), giving the player 165 coins before other optional expenses. They can afford the first repair. These values are design placeholders intended to make early progress feel achievable.

No permanent failure from a low review or an unmet request. A dissatisfied guest leaves, but another booking can arrive. Required story items remain recoverable. If cash is too low to prepare the room, the reception errand remains available without payment.

### Later opportunities

- Stars based on room quality, guest experiences and reputation, which unlock amenities.
- Restaurant, tea room, ballroom, library and gardens as new service loops.
- Hire a housekeeper or concierge to automate routine chores and free time for exploration.
- Design themed rooms; unusual furniture may also attract supernatural guests.

## 3. Core feature design: the hotel clock

**Status: designed.** Time gives each day structure without forcing speedrunning.

- Morning is for preparation and checkout, afternoon for guests and exploration, evening for socializing, and night for supernatural events.
- A first prototype day uses four player-advanced phases. Introduce a continuous clock only after the loop is enjoyable. The initial full game proposal was an 08:00–24:00 clock compressed into about 12 minutes of active play. Phase 6 replaces the player-advanced phases with a running clock (D-016): phases are derived from the hour, the player can rest until evening or night, and staying up too late ends the day with no penalty. Times and speeds: `docs/PHASE6_PLAN.md` section 1.
- Pause world time during dialogue, inspection, menus and decoration; do not advance while the tab is hidden. A player can retire early and continue tomorrow.
- Events read the in-game clock and explicit flags rather than the real-world date. Authored ghost events have repeatable windows until completed.
- End of day settles any remaining completed checkouts, updates reservations, records progress and advances the calendar once.
- Never apply revenue or a day transition twice when the player reloads. An interrupted story event resumes from a valid checkpoint.

## 4. Core feature design: hauntings and the guest ledger

**Status: designed.** This is the hotel's signature mystery mechanic, and should be proven before building the town.

Certain rooms contain a memory of a past guest. Prepare or restore the room, find a meaningful object, then return after dark. A quiet spectral version of the room appears, revealing what is missing from the guest's story. The hotel changes around the player through subtle lighting, rearranged objects, footsteps and music.

### Rules

1. A particular room must be restored and its trigger discovered. The ledger hints at a place, object or time; the player chooses when to investigate.
2. Inspect an interactive clue; each clue has a stable ID and is recorded only once.
3. At night, a matching room and trigger start a memory encounter. The player can leave and return another night.
4. In the memory, examine objects and make a conversation or restoration choice to resolve the guest's request. A wrong choice provides a hint or a different reaction; essential progression remains possible.
5. Completion grants a memorable relic, new information and a persistent hotel change. Some later resolutions can branch the story, but the first one has one satisfying ending.
6. Record the mystery as resolved in both the ledger and world state. Reloading or revisiting cannot award its reward again.
7. When fear escalates, retreat is always possible. The owner's quarters are a reliable refuge. Essential clues remain recoverable, and exploration setbacks do not erase hotel earnings.

### Horror design and pacing

The confirmed tone is cozy gothic with occasional horror. The proposed balance is roughly 70% cozy life simulation and hotel management, 20% mystery and 10% concentrated horror in a representative session or sequence of days; tune the mix based on play. A quiet evening is often simply quiet. Some ghosts want companionship. A rare event should make a familiar room feel wrong.

| Intensity | Design | Example |
|---|---|---|
| 1 — Cozy | Familiar, safe, routine | Warm lobby, talking to guests, decorating and listening to rain |
| 2 — Uncanny | Something is slightly out of place | Reception bell rings with no one present; an empty room shows up as occupied |
| 3 — Haunting | Authored supernatural encounter | A mirror reflects a previous version of Room 103; a voice comes from a disconnected telephone |
| 4 — Horror | Short, rare, escalating danger or dread; reserved for important story moments | An unfamiliar corridor appears behind a known door, the music drops out and a silhouette waits at the far end |
| Recovery | Restore familiarity and reward curiosity | Return to a lit lobby, document the clue, resolve the guest's story and resume hotel life |

Use arrival warnings and environmental cues rather than making routine chores unsafe or flooding the screen with jump scares. Horror is primarily psychological, produced by lighting, sound, impossible architecture and changes to recognizable spaces. The proposed initial design has no combat, health bar, permanent death or mandatory chase sequences. Provide settings for sudden loud effects, flashes and screen shake; key clues should remain available through text, captions or visible interaction. Let players exit a scary encounter, retain discovered clues, and try again later. No paid or random escape mechanic.

### Prototype haunting: The woman in Room 103

A guest named Eleanor signs the ledger every evening but leaves her room empty. An old photograph in a damaged wallpaper section depicts Eleanor playing piano in a ballroom. When you restore Room 103 and place her photograph on the bedside table, the ghost appears after dark. She remembers a letter she never got to send. The player finds the letter in a memory version of the room, reads it with her and decides how to honor it. 

The horror beat comes before the resolution: the reception bell rings with nobody there, Room 103's door opens on its own, and its mirror reflects Eleanor standing behind the player. Turning around reveals an empty room. Soon the memory takes shape and the player can speak with her. The encounter is eerie, then compassionate.

At the end she vanishes peacefully. A floor plan materializes in the guest ledger, showing a sealed stairwell. The player can keep a collectible silver room key. Eleanor's story teaches the player how future hauntings work. Save the first truly frightening scene for a later chapter after the player is comfortable with the hotel's ordinary routines.

### The broader mystery (provisional)

Decades earlier, a storm cut the island of Hollowwick off from the mainland during a hotel celebration. The hotel closed that same night, yet some people still appear in its ledger. Each resolved room reveals another perspective. The hotel, and its previous owner, may have been protecting something beneath the building. The eventual story asks what the player wants the hotel's legacy to become. Keep the truth authored and discoverable; major clues must not depend on random spawns.

## 5. World and characters

### Hotel layout

| Area | Purpose | Availability |
|---|---|---|
| Lobby and reception | Meet guests, register bookings, consult ledger | Prototype |
| Ground-floor corridor | Access guest rooms | Prototype |
| Room 101 | Basic hospitality room | Prototype |
| Room 103 | First repair and haunting | Prototype |
| Owner's quarters | Home decor, rest, continue the day | MVP |
| Courtyard | Fresh air, pets, outdoor decor | Later |
| Library and tea room | Collect lore, host guests | Later |
| Kitchen and dining room | Special orders and new services | Later |
| Ballroom and west wing | Major restoration and story chapters | Later |
| Basement and sealed stairwell | Endgame mystery and hidden history | Later |

First town expansion: town square with repair shop, antique shop and café; the harbour with the ferry quay; the shore with the lighthouse; historical cemetery and small woodland trail. Add coherent compact areas with clear doorways and landmarks. Keep the hotel interior the center of gameplay.

### Example cast

| Character | Role and story hook |
|---|---|
| Beatrice Finch | A dry-witted retired concierge who insists the original hotel still has reservations |
| Rowan Vale | Carpenter who repairs the west wing; relationship candidate |
| Lucien Blackwood | Antique shop owner who recognizes objects recovered from hauntings; relationship candidate |
| Mara Bell | Local historian searching for a missing ancestor; relationship candidate |
| Eleanor | First spectral guest; teaches the player how to recover a memory |
| Pip | Black cat who appears near important points of interest and can become a permanent companion |

The prototype needs only one regular guest and Eleanor. The full game can expand on the townspeople and recurring romanceable guests below. Villagers and returning guests have stable IDs, authored schedules, likes, dislikes and relationship thresholds. Dialogue uses authored conditions and flags. No generative dialogue at runtime.

### Relationships and romance

**Status: designed (proposed details).** Romance is an optional life simulation pillar. Selected recurring guests and certain townspeople can become close friends, partners and eventually romantic companions or spouses. A stay introduces a character; future visits, correspondence and off-duty time build their story. Because guests sometimes leave and return days later, the player can anticipate their next arrival and experience a relationship that evolves as the hotel grows.

#### Romanceable guest concepts

All romance candidates are adults. These are proposed original characters in addition to existing local candidates Rowan, Lucien and Mara.

| Guest | Occupation or nature | Personality and romantic story hook |
|---|---|---|
| Vivienne Ashcroft | Gothic novelist | Witty, introverted and dry-humored. Visits the hotel to write her next book, but her stories describe rooms that have never existed. Bond over books, tea, and exploring the hotel's history. |
| Adrian Thorne | Traveling pianist | Charming but melancholy. His late-night melodies awaken memories in the ballroom. Music, candlelit evenings and restoring the piano unlock his story. |
| Morgan Reed | Paranormal photographer | Nonbinary, adventurous and curious, with a soft spot for overlooked places. Returns with photographs that reveal impossible details; dates involve seaside walks and optional investigations. |
| Isolde Fairfax | Mysterious spectral guest | Reserved, elegant and initially evasive. Appears at night, has an unusual connection to the hotel, and can become a bittersweet supernatural romance after her true identity is revealed. She can stay by choice or pursue her own future; helping her is also possible through friendship. |

Non-romanceable regular guests, visiting families and spirits have their own stories and can still become friends. Romance is limited to an authored set of eligible adults, rather than treating every visitor as a candidate. Proposed routes are open to player characters of any gender.

#### How relationships progress

| Stage | Proposed progression | What changes |
|---|---|---|
| Acquaintance | First introduction and ordinary conversation | Learn the guest's preferences and see their next expected visit |
| Friendship | Trust from meaningful conversations, suitable gifts and shared activities | Letters, personal stories and optional friendship events |
| Close bond | Personal quest and multiple visits or visits to a local character | Reveals a vulnerability or secret, and allows an invitation to spend time together |
| Dating | Both characters agree through explicit dialogue choice | Character-specific dates, affectionate conversations and new visits |
| Committed partnership | Complete the character's relationship story and choose a mutual commitment | Optional longer stays, a shared space or marriage for an appropriate route and future relationship scenes |

Proposed affinity is a 0–100 scale, with initial milestones at 20 (friendship), 50 (close bond), 75 (dating invitation eligibility), and 100 (commitment eligibility). Threshold numbers are placeholders for tuning, and required story flags and mutual relationship choices always apply. Display a friendly relationship stage or five-heart indicator in a separate personal journal. A first release can show simple hearts without exposing precise points. Dates and commitment are chosen, never automatic from gaining affinity.

#### Rules for recurring guests

- Each eligible guest has a stable ID, a predictable return window and personal events that remember past visits. The ledger shows expected arrivals; after a guest leaves, there may be a letter, postcard, small request or reply in the hotel's mailbox.
- Normal hotel service may establish familiarity and unlock an introduction. Meaningful progress comes from freely chosen personal interaction: conversations, thoughtful gifts, shared interests, dates, story decisions and helping with personal quests. Do not tie romance to room prices, tips, reviews, discounted stays or expensive gifts.
- One positive conversation and one gift opportunity per day are the initial anti-grind rules; significant story choices count once. A player can return an item or miss a visit without losing an essential story clue.
- Romance requires mutual interest and explicit dates answered in dialogue. Candidates can decline or have their own boundaries. A guest who checks out retains their relationship progress. There is no affinity decay just because a guest is traveling or the player is busy with the hotel.
- Missed invitations or visit windows can be rescheduled. Relationship events must not block main quests, essential room repairs, guest services or the ability to finish a friendship route. A friendship, rejection or breakup can lead to different dialogue but does not permanently punish the hotel or erase completed story progress.
- Initial proposed commitment model is one active committed partner at a time, with an explicit choice before committing. Longer-term social models remain open for discussion.
- A supernatural route should resolve its central personal mystery independently of romance. A spirit's freedom or ability to move on never depends on dating the player.

#### Example seasonal dates

- Tea with Vivienne in the hotel library during a rainstorm, followed by exchanging favorite books.
- A private piano performance with Adrian in the restored ballroom, after which a hidden memory may appear.
- A lantern festival or nighttime lighthouse walk with Morgan.
- A moonlit encounter with Isolde in a restored courtyard when the hotel briefly reveals its past.

A proposal or wedding in the restored ballroom is an optional long-term milestone. A partner may choose to stay more often, move into a shared suite, develop their own project or help with small tasks as part of their personal story. They retain their own schedule and interests, and remain a character beyond any practical hotel benefits. Spectral and traveling characters may have alternate endings suitable for their stories instead of the same domestic outcome.

#### Scope and acceptance criteria

- Phase 1: hospitality and first ghost story. No romance gameplay is required to validate the hotel loop; the guest actor and dialogue should have stable IDs and condition flags.
- Phase 2: reserve a persistent relationship field and journal access in the save and content design if needed, without committing to a full relationship simulation.
- Phase 4: implement one recurring adult guest's complete acquaintance-to-dating route, including a return visit, a personal quest, an optional invitation, a friendship-only outcome and a reschedulable date.
- Phase 5: add the remaining candidates, a supernatural route, seasonal dates and optional commitment/marriage scenes once the first route works.

Future checks: a returning guest remembers the player after checkout and reload; a gift or old quest does not award affinity twice on reload; missing a visit allows a later meeting; a declined date leaves the story playable; a positive service review alone does not initiate romance; an accepted date changes the state exactly once. A committed relationship and any promised return windows survive a new save/load or migration.

### Seasonal ideas

- Autumn lantern festival with candlelit decorations and ghost stories.
- Winter holiday at the hotel with snowfall, warm rooms and stranded visitors.
- Spring reopening of the courtyard and flea markets. A recurring Market Day on the 5th, 12th, 19th and 26th day of every season is built as the weekly market in the town square (stalls, vendors, a half-price deal, market gossip and the hotel's own stall); the Spring Reopening flea market remains the season's big one.
- Summer tourism and special guests.

## 6. Art and sound direction

Original cozy gothic pixel art, taking visual cues from Victorian interiors, foggy seaside towns, vintage paper, candles and elaborate dark wood furniture. A visitor should immediately read the hotel as home, even when the corridor beyond it becomes unsettling. In daytime, warm light and recognizable room silhouettes dominate; at night, moonlight, reduced saturation, shadows and subtle object changes create unease. Memory encounters may briefly alter the same maps. Keep clues and exit paths readable in all lighting states.

| Palette role | HEX |
|---|---|
| Deep shadows | #171820 |
| Night fog | #394452 |
| Plum fabric | #624052 |
| Burgundy upholstery | #793943 |
| Aged wood | #70513D |
| Candlelight | #F4C77D |
| Aged parchment | #E6D6B6 |
| Spectral glow | #83C0BA |

**Proposed technical art frame [ASSUMPTION]:** 32×32 world tiles; 32×48 character frame canvas, common bottom-center foot anchor; four directions, four idle/walk frames per direction to start. A logical 640×360 world viewport, nearest-neighbor filtering and integer scaling where practical. Render readable UI at screen scale; allow resized windows without clipped dialogue. Use depth sorting so a character can walk behind furniture.

Approve one in-game scale representative room before making a large tileset. Produce a coherent set of walls/floors, doors, desk, beds, lamps and key props, then add character sprites and portraits. Generated art is a draft source: enforce the pixel grid, dimensions, transparency, anchors, palette, seam quality and animation consistency. Keep an asset manifest with source and license. From Phase 6, all player-visible art (characters, portraits, the interiors and exteriors kits and the scenes built from them, props and icons) is drawn in Aseprite through an MCP server, indexed to the palette, and exported by script (D-013).

Audio: original piano, cello, soft rain, fireplaces, wood creaks and a distinctive reception bell. At night, introduce sparse dissonant notes and subtle reversed or slowed textures. Make the same melody feel different depending on the hotel's state. Reaper is a good fit for composing, recording and editing your own soundtrack and effects. Use simple baked sound variants for the web release; avoid depending on complex real-time effects. The full plan is `docs/AUDIO_PLAN.md`.

## 7. Technical approach and decision

### Engine

**Recommended: Godot 4 + typed GDScript, one shared project for all platforms.** Godot offers a game-focused editor, 2D scenes, tilemaps, animation, audio and UI. The confirmed long-term goal of native desktop and mobile apps strengthens this recommendation over a browser-only framework. Working Godot exports still need to be demonstrated before committing to large-scale content production. Phaser with TypeScript remains a fallback only if desktop browser feasibility cannot be achieved; that would require revisiting the native packaging plan too.

| Option | Benefits | Tradeoff |
|---|---|---|
| Godot | Visual editor for a growing world, 2D systems, reusable scenes, future native builds | WebAssembly engine download, browser renderer and compatibility limits |
| Phaser | Native web ecosystem, TypeScript, web-first project and controls | More systems must be assembled in code; desktop packaging is additional |
| Unity | Broad editor and asset tooling | Greater complexity for this small 2D project |
| Unreal | Strong high-end 3D tooling | Poor fit for a small 2D browser-first target |

Godot web builds require WebAssembly/WebGL 2 and the Compatibility renderer. Use GDScript, since the current official web-export documentation excludes Godot 4 C# projects. Use a single-thread web preset initially; a threaded export requires additional hosting configuration. Verify desktop Chrome, Firefox, Edge and Safari where available. Mobile browser compatibility is optional for the initial release; native Android and iOS builds are the mobile goal. Audio should start after the user interacts with the browser game. Browser-local storage can be unavailable or cleared; offer manual JSON backup and restore. See official references below.

Pin a verified stable Godot version and matching export templates at kickoff; commit project configuration and export presets. Keep native and ordinary static/itch.io builds backend-free. For the standalone web pilot, Firebase Spark (Hosting, passwordless email-link Authentication and Firestore) is an approved optional backend for cloud saves; cloud state remains separate from the v6 save payload and is authorized per verified, enrolled account. A static HTTPS host can still serve the local-only build; see `docs/CLOUD_SAVES_RUNBOOK.md`.

### Release strategy and shared code

| Stage | Targets | Deliverable |
|---|---|---|
| Web prototype and public demo | Desktop Chrome/Firefox/Edge; macOS Safari compatibility check | Static hosted browser game with keyboard and mouse |
| Native desktop beta and release | Windows, Linux, macOS | Native exports; controller support proposed; standalone builds and potential Steam distribution |
| Native mobile beta and release | Android phones/tablets, iPhone/iPad | Touch input, landscape layout, responsive UI, lifecycle-safe saving; native store builds after platform checks |

Develop **one** gameplay codebase and asset set. Keep platform services (save storage, file import/export, input adapters, audio/focus and lifecycle) outside gameplay rules. Avoid dependencies on browser DOM, JavaScript or desktop-only filesystem behavior in world systems. Keep optional platform features behind narrow interfaces and use the same game-save schema everywhere. Web and native releases should carry the same core story and hotel features. Cloud sync, accounts, store integrations and monetization remain separate later decisions.

- In the browser, start with local saves and a portable backup file. Native builds store saves in the app's private data area. Export/import the same versioned save data where supported. Automatic cross-device sync is not part of the initial plan.
- Native Android needs an appropriate SDK/toolchain; native iOS exports require macOS and Xcode. Set up early device smoke checks as the demo stabilizes; store signing, publishing and release credentials come later. Tim's Arch Linux workstation and M1 MacBook are useful development targets, and the iPhone can be used for a real touch playtest if available.
- Route keyboard/mouse, future gamepad, and touchscreen input through common named actions. All forms, dialogue and tasks should work through focusable, sufficiently large controls. Use a separate responsive UI layer for small screens, safe areas and larger touch targets. Do not require precision hovering or keyboard-only timing for an essential task.
- Adopt one landscape-oriented world viewport strategy with aspect-ratio-aware camera and UI layout. Keep the dark environment readable on smaller displays. Native mobile play must survive app background/resume and interrupted audio or saves.

### Proposed structure (no code yet)

- Scenes: bootstrap/title, Hotel, Lobby, Room, Player, NPC, HUD, Dialogue and Ledger. Use reusable scenes and TileMapLayer for room layouts.
- Systems: clock, room service, reservations, wallet, quests/memories, dialogue, relationships and save management. Separate relationship affinity and personal quest events from temporary reservation/occupancy state. Keep rules separate from scene UI. Use typed signals for state changes. Implement the relationship system after the hospitality loop is proven.
- Content definitions: rooms, furniture, guests, dialogue and quests use stable IDs and data files or Godot Resources. Romanceable guests additionally have authored availability windows, relationship eligibility, event prerequisites and personal preferences, all using stable IDs. Put balance numbers in one configuration source.
- Save: versioned JSON containing progression, clock/day, balances, repairs, room furniture, occupancy/stay IDs and settlement state, relationships, clues and quest flags. As romance arrives, record affinity and stage per character ID, explicit relationship choices, personal event completion, next visit windows and scheduled dates. Store IDs and scalar data; reconstruct scenes.
- Persist at meaningful transitions and day end with validation and a previous-save fallback. Confirm persistence after browser reload and fresh launches. Include import/export save files.
- Controls: WASD/arrows to move, E/Space to interact, Escape to pause; mouse-friendly menus. Central named actions (move, interact, cancel, menu, journal). Prototype a controller mapping, then native touch joystick or tap-to-move plus a context-sensitive interaction button. Choose the touch scheme after testing both on a real device.

### Platform gates (future work)

**Early desktop browser gate:** before art production, export the graybox and measure first-load size/time, FPS and memory in target desktop browsers. Aim for responsive 60 FPS on a representative desktop; set a download budget after the empty-engine baseline. Verify cold launch, start interaction/audio, walking, room assignment, a day transition, reload and save restoration as those features arrive. Confirm no duplicated payment, stuck movement after tab switching, broken inputs or clipped dialogue. If single-thread Godot remains unacceptable after modest optimization, make the engine decision again before committing content.

**Native feasibility gate:** during demo development, smoke-launch the same project on desktop and at least one real Android and one iOS device when toolchains and hardware are available. Verify representative lighting and audio, readable landscape UI, touch actions and suspend/resume preservation. Aim for 30 FPS or better on selected mobile hardware; investigate load and memory on actual devices before finalizing asset budgets.

**Release gates:** play a fresh start through the same completed quest and save/reload on every supported native target, check upgrade migration and portable saves, and verify store-specific build/signing requirements at release time. No performance or compatibility result has been measured yet.

## 8. Milestones

Each milestone ends with a playable increment. Dates and effort estimates should be set after the first prototype, since scope and target-device performance have not been validated.

| Phase | Deliverable | Completion criterion |
|---|---|---|
| 0 — Browser foundation | Godot project, player, lobby/corridor, one interactive door, exported web build | Opens over HTTP(S); player moves and enters a room, restarts cleanly; desktop browser feasibility recorded |
| 1 — Prove the core loop | One ready room, one guest, simple assignment/preparation and checkout, one repair, night encounter | From a new game, a player can check in a guest, earn money, repair Room 103 and solve its memory |
| 2 — First playable demo | Three playable days, versioned saves, owner room, ledger, simple furniture slots, dialogue and UI | Player can play the complete mini-arc, reload progress without duplication, continue after its ending |
| 3 — Atmosphere and polish | Consistent tiles, sprite animations, portraits, music, night lighting, readable responsive layout | A polished session demonstrates cozy hospitality, a carefully paced uncanny moment and an eerie mystery; record web performance and begin native feasibility checks |
| 4 — Town and relationships | Compact hub, shops, repeat visitors, NPC friendship and schedules, first guest romance route, second set of authored hauntings | Each area connects to useful hotel decisions; the player can recover missed required events; the first eligible guest returns and remembers the player, with a choice between friendship and dating |
| 5 — Expansion | Additional hotel wings, upgrades, staff, deeper mysteries, seasons, full romance candidate roster and optional commitment/marriage scenes | Every added wing has a purpose and progression path; romance routes have their own personal quests and outcomes, including friendship-only paths |
| 6 — Word gets out, then the desktop browser release | Playtest response first: a running clock, distinct characters and ghosts with portraits, the island crossing and shore, varied guest requests and returning-guest stories, three new room mysteries. Then content complete, accessibility, save migration and hosting readiness (`docs/PHASE6_PLAN.md`) | The playtester plays each slice without coaching; complete fresh-play and upgrade paths in supported browsers; fix release blockers |
| 7 — UI/UX (complete 2026-12-24) | Desktop and web UI/UX pass: cohesive pause, ledger, journal and settings flow; dialogue, focus and prompt styling; readable HUD at supported window sizes (`docs/PHASE7_PLAN.md`) | Every menu and HUD screen works with keyboard and mouse on the desktop browser build; layout, focus and legibility checks pass. Controller navigation and native builds follow in Phase 8 |
| 8 — Native desktop release | Windows, Linux and macOS builds; controller inputs, native packaging and portable-save import/export | Same gameplay works on supported native desktop targets; validate packaging and signing |
| 9 — Native mobile release | Android and iOS builds; touch interaction, responsive landscape layout, suspend/resume, performance tuning | Complete the same core gameplay and restore progress on real mobile devices; validate distribution readiness |

### First playable scope

- One hotel floor, two guest rooms, one player, one ordinary guest, one ghost.
- One preparation/booking/checkout cycle, one paid renovation, one day/night switch, one authored ghost memory.
- Minimal UI and placeholders. Include one unsettling cue and one compassionate resolution to prove the tone. Use a single memory loop to test the concept before investing in portraits, town maps or a large simulation. Desktop browser is the initial playable target.

Success is when a new player can discover what to do without coaching, understand why restoring the hotel matters and want to play another day. Observe which activity they choose after the first haunting. If managing the hotel feels like chores, compress room preparation or turn it into a choice with a visible reward.

Defer multiplayer, procedural mysteries, a full relationship roster, combat, farming, full town simulation, real-time hotel operation and large furniture catalogs until the core loop earns them.

## 9. Development workflow and skills

Use the provided [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/main) repository as a reference for agent work. The plan draws on the router, game-docs, prototype-fast, godot-export, dialogue-systems, save-systems, level-design, create-game-assets and web-game-playtest guidance, which were read from that repository. No skills have been installed and no game project has been created.

If you choose to install the collection in your eventual project, the upstream README documents:

```bash
npx skills add gamedev-skills/awesome-gamedev-agent-skills -y
```

Add to the project's AGENTS.md: "For any game-development task, load the router skill first and follow the skill it points to." Pin the game engine/version and review which third-party skills are actually useful before adding dependencies.

| Work | Skills to load when relevant |
|---|---|
| Initial prototype | router, prototype-fast, Godot movement, node/scene and export guidance |
| World and scenery | godot-tilemap, level-design, godot-animation |
| Game logic | godot-gdscript, godot-signals-groups, godot-resources |
| Dialogue, personal quests and romance | dialogue-systems, rpg |
| Persistence | save-systems |
| Asset production | create-game-assets, game-visuals, audio-design |
| UI and controls | godot-ui-control, game-ui-ux, input-systems |
| Browser release | godot-export, web-game-playtest, itch-publish |
| Native desktop and mobile | godot-export, input-systems, game-ui-ux, performance-optimization; steam-publish if selected |

Suggested workflow for your coding agents: keep this design and a feature index in Git once a project exists. Create one issue per playable milestone or well-bounded change. Use your stronger models for architecture, game design and independent reviews; give implementation agents explicit acceptance criteria. Start with the playable loop and browser compatibility, then refine with human play sessions. Keep feature status accurate and tune rules based on observed play.

## 10. Decisions and open questions

| ID | Decision | Status | Reason |
|---|---|---|---|
| D-001 | Cozy gothic with occasional horror | Confirmed by Tim | Preserve warmth and routine, occasionally introduce genuinely frightening moments |
| D-002 | Desktop browser first | Confirmed by Tim | Easy to open and share the first playable game |
| D-003 | Full desktop and mobile releases | Confirmed by Tim | Plan native releases around a single shared project |
| D-004 | Godot 4/GDScript and Compatibility renderer | Recommended, pending feasibility | Engine/editor fit the expanding world and multi-platform goal |
| D-005 | Original 2D top-down pixel art | Proposed | Cozy visibility and manageable production |
| D-006 | Hotel service plus supernatural memories | Proposed | Day/night systems give the game its distinct identity |
| D-007 | Authored mysteries | Proposed | Coherent stories, recoverable clues and fewer unpredictable states |
| D-008 | Local single-player saves with portable backups | Proposed | Simple launch and no required accounts |
| D-009 | Windows/Linux/macOS and native Android/iOS | Proposed target list | Practical interpretation of full desktop and mobile releases; confirm supported OS/device list before release |
| D-010 | Landscape world, keyboard/mouse first and touch later | Proposed | Reuse maps and keep initial scope small |
| D-011 | Romance with certain recurring hotel guests | Confirmed by Tim | Adds character attachment and a reason to anticipate return visits |
| D-012 | Friendship, optional authored dating and commitment | Proposed | Meaningful personal stories and player choice; hotel progression remains open to everyone |
| D-013 | Draw all player-visible art in Aseprite through an MCP server (diivi/aseprite-mcp): characters, portraits, the interiors and exteriors kits and the scenes built from them, props and icons. Export by script; CI validates the PNGs | Confirmed by Tim (2026-12-20); widened to exteriors, props and icons (2026-12-21) | Playtest: every character looked the same because one generator drew them all. Pixelorama has no MCP server or CLI export; Aseprite has both, and Tim can touch up the same files by hand. Widened so that drawn characters don't stand in front of generated exteriors |
| D-014 | Hollowwick is an island; guests arrive on the afternoon ferry; meeting the boat is optional | Confirmed by Tim (2026-12-20) | Gives the seafront a purpose (playtest: nothing to do there) and fits the storm night that isolated the town |
| D-015 | Resolved stories become rumours on the mainland that unlock new kinds of guests | Confirmed by Tim (2026-12-20) | Ties the mysteries to the hospitality loop the playtester enjoyed most |
| D-016 | Replace player-advanced phases with a running clock | Confirmed by Tim (2026-12-20) | Playtest: advancing time with Tab felt like a chore |

**Still to decide when relevant:** final title and story ending, final romance roster, commitment and supernatural relationship endings, optional fear intensity settings, distribution stores and monetization. No commercial model or particular store is assumed. Decide these before their corresponding feature/release milestones; none blocks the first prototype.

**Change log:**

- v0.2 — confirmed tone and platform goals, added horror pacing and safe retreats, refined the first haunting, defined one multi-platform project and release milestones, clarified what is desktop web vs native mobile, and updated the technical feasibility gates.
- v0.3 — added romance with selected recurring guests, example candidates, friendship/dating/commitment stages, return visits and letters, personal quests and an optional supernatural route; updated the feature index, save design and milestones.
- v0.4 — after the first outside playtest: Hollowwick becomes an island reached by ferry (coastal town → island town); the running clock is scheduled for Phase 6; art moves to Aseprite over MCP; Phase 6 now leads with the playtest response before the browser release; decisions D-013 to D-016.

## References

- [Godot: exporting for the web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- [Godot: exporting for Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)
- [Godot: exporting for iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)
- [Phaser: what is Phaser?](https://docs.phaser.io/phaser/getting-started/what-is-phaser)
- [GameDev skills catalog and installation](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/main)
- [Skill: game design documentation](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/workflows/game-docs/SKILL.md)
- [Skill: fast prototypes](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/workflows/prototype-fast/SKILL.md)
- [Skill: Godot export](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/godot/godot-export/SKILL.md)
- [Skill: browser playtesting](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/web-engines/web-game-playtest/SKILL.md)
