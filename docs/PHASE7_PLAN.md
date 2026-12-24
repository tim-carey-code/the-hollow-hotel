# Phase 7 plan: "Everything Reads" (UI/UX pass)

Status: COMPLETE (2026-12-24), decisions resolved below. Built on `docs/UI_AUDIT.md` (same date), reviewed against merged PR7 (`ae39714` / merge `09cd9b7`). Slices 7a–7d are committed and the supervised playtest passed.

**Already decided by Tim:**
- (a) UI/UX is Phase 7 (renumbered 2026-12-24: native desktop moved to Phase 8, mobile stays Phase 9), so it lands before native controller work and the mobile phase builds on it.
- (b) Scope is the **desktop browser build** (the release platform); native executables inherit the result in Phase 8.
- (c) Letterbox policy (F2): **fractional scaling everywhere** (`scale_mode="fractional"`). Exact 2×/3× at 1280×720 and 1920×1080 stay pixel-exact; non-integer scales soften. No scripted threshold.
- (d) Import Save File placement (F6): **stays on the title screen**, below Continue/New Game, styled as a secondary action and kept away from the visual centre. The title gets its own message line for import feedback.
- (e) Import cancel (F5): **visible feedback on web and native** ("Save import cancelled"); an invalid file on the title also shows a message. Native cancel is currently silent too, so both paths are fixed.
- (f) Quit to title: choosing it from the pause menu opens a **Save and quit / Cancel** confirmation; Esc and the default focus still return to Resume.

**Start state (verified 2026-12-24):** PR7 merged to `main` as `09cd9b7`. The local checkout was on `phase6c` with a dirty tree; Phase 7 starts from updated `main` on a fresh branch, carrying only `docs/PHASE7_PLAN.md`, `docs/UI_AUDIT.md`, `tests/e2e/ui_audit.mjs` and `tools/audit_pixels.py` from the audit copy (`build/ui-audit-pr7/`, ignored). The audit was run on `1df67b4`; re-check findings on the merged head before editing. Unrelated dirty files (audio/performance/Phase 8 docs, `t6d.log`, `_b.mjs`, `third_party/`) are not part of this phase.

## Why this phase

Phase 6 shipped content-complete and playable, but the audit shows the UI is functional rather than finished: default focus surprises players into saving, small windows spend most of their area on letterbox bars, one hint is missing, one button is unlabeled, and a cancelled save import does nothing. Each is small; together they are the difference between "works" and "feels finished". Nothing in gameplay, story or content changes — this is a polish phase.

**What exists today (verified 2026-12-24, see `docs/UI_AUDIT.md`):** all menus keyboard-operable with wrap focus and a consistent `ui_theme.gd` focus ring; contrast passes AA everywhere (most AAA); zero console errors across 35 captures at five viewports; save/export/import flows work with toasts.

## Slices

### 7a: Menu stack and focus defaults
**Scope (from findings F1, F3, F4):**
- Pause menu default focus → **Resume**; Enter on the menu never mutates state unless the player moves focus. Order stays as it is (Save game keeps its slot, Resume stays last). `DialogueBox.ask` gains an optional default-focus index (default 0) and publishes that index from the start, not 0 before the deferred `grab_focus`.
- Quit to title asks **Save and quit / Cancel** before saving and changing scene; Esc still picks Resume.
- Dialogue scroll hint shown whenever text scrolls, speaker or not (`dialogue_box.gd`). There is no hint line today (it is appended to `_speaker`, hidden for speakerless text): add a dedicated hint label and expose its visibility in debug state.
- HUD requests button gets its key hint while keeping the open count: "Requests 2 (R)".
- Audit `hotel.gd`'s 10-item loop for consistent back paths: Esc from every submenu returns one level, never quits to title without confirmation.

**Tests:** keep menu options/default index in a small pure helper so `tests/run.gd` can assert order, Resume last and the default index; extend `ui_audit.mjs` (copied into the main checkout's `tests/e2e/`) to assert the new focus default, the confirmation dialog and the hint on both speaker and speakerless scrollable text. **Done when:** Esc-Enter-Enter round trip never saves or quits, and the audit script's menu state asserts `options[focus] == "Resume"`.

### 7b: Responsive and letterbox resolution
**Scope (from finding F2):**
- Set `window/stretch/scale_mode="fractional"` in `project.godot` (decision c). Exact 2×/3× at 1280×720 and 1920×1080 stay crisp.
- Verify every UI screen at 800×600, 1024×600, 1280×720, 1920×1080, 844×390 (the audit viewport set) after the change: no clipped panels, no overlap.
- F7 prompt vs carry text: make overlap structurally impossible by bounding `_prompt` (width ending before x=456) with ellipsis/trim, rather than a text-length rule.
- Re-check `captions.gd` and `request_board.gd` margins at the smallest supported window, including captions and board open together (at 640 base the caption box spans x=8..408 and the board starts at x=372 with large text).

**Tests:** `tests/e2e/responsive.mjs` (already clicks the (5,5) corner since `802eddb` — do not redo that) extended to the five audit viewports with real assertions, not screenshots only; `tests/e2e/ui_audit.mjs` and `tools/audit_pixels.py` added to the repo, using an ephemeral port and `HH_WEB_ROOT`, and `audit_pixels.py` returns a pass/fail exit status for margins and overlaps. **Done when:** every state screenshot at every viewport shows the game filling the window per the fractional policy, with no overlaps.

### 7c: Title and save-flow polish
**Scope (from findings F5, F6):**
- Keep Import Save File on the title below Continue/New Game, but style it as a secondary action and keep it clear of the visual centre (decision d). Add a title message line for import feedback (the HUD toast does not exist on the title scene).
- Import-cancel feedback on web **and native**: "Save import cancelled" toast/message when the picker closes without a file; an invalid file on the title also shows a message. `Platform.request_import` needs a cancel callback (`ok == false` is currently ignored natively); on web listen for the file input's `cancel` event with a focus-regain fallback. (Note: the plan previously assumed native reported cancel — it does not.)
- Title copy pass: warning line, reduce-loud toggle label, and button order reviewed once with fresh eyes; first focus stays on Continue/New Game.

**Tests:** expose title button labels/focus/rects in the debug feed so `ui_audit.mjs` asserts title focus and that the centre is not Import (no `window.__hh.world` exists on the title; colour-band pixels are only a cross-check); an import-cancel case in the e2e driver (cancel the filechooser and assert the message; if Playwright's cancel does not fire the browser `cancel` event, cover the focus fallback and add a test hook). **Done when:** a cancelled or invalid import always produces visible feedback, and the audit's state and pixel checks agree with the decided placement.

### 7d: Final UI validation and docs
**Scope:**
- `tests/run_all.sh` green, and the full browser e2e set green on the polished build: `playthrough.mjs`, `haunt.mjs`, `responsive.mjs`, `fps.mjs`, `phase4.mjs`, `phase5.mjs`, `phase5b.mjs`, `phase6a.mjs`, `phase6c.mjs`, `fullgame.mjs` (dialogue box/HUD changes touch every scene, so the four-script subset is not enough).
- One supervised playtest session (Tim + playtester) exercising menus on a small window and a large one; notes triaged into this phase's fix list or recorded as accepted. This is a manual gate.
- Update `FEATURES.md` (Phase 7 section), `docs/UI_AUDIT.md` statuses (each finding fixed / accepted), `GAME_PLAN.md` milestone row status and its Phase 7 controller wording (controller moves to Phase 8), and this plan's status.

**Done when:** every audit finding is marked fixed or explicitly accepted, the fast checks and all e2e scripts pass, and the playtester completes a session with no UI coaching.

### Validation (2026-12-24)
- Fast checks (`tests/run_all.sh`): 3666 rules assertions pass; texture, interior reachability, audio catalogue, art/audio/MIDI validation all pass.
- Native non-headless check (`tests/run_native.sh`, also run by `run_all.sh` when a display and PulseAudio/PipeWire exist; skips itself headless, `HH_HEADLESS=1` forces headless-only): 26/26 — real GL Compatibility renderer (NVIDIA RTX 2070, Wayland and X11), new game started through keyboard input, all 27 maps rendered to `build/native/`, real-GPU frame rate measured while walking (~179 fps), 118 audio files decoded and device-level output measured through a private null sink (levels, reduced scares, worst-case stack, mute).
- `tests/e2e/ui_audit.mjs`: five viewports, 0 failed. `python3 tools/audit_pixels.py`: 40 screenshots, fractional fill and title-centre checks OK.
- Browser e2e passed on the final export: `audio`, `compressed`, `fps` (60 FPS software GL), `haunt`, `ledger`, `looks`, `migrations` (22 fixtures), `phase4`, `phase5`, `phase5b`, `phase6a`, `phase6c`, `phase6d`, `phase6e`, `phase6f`, `playthrough`, `responsive`, `smoke`, `ui_audit`.
- `fullgame.mjs`: passed (exit 0; every stage to 7e, all routes complete and persisted).
- Supervised playtest (Tim + playtester, small and large windows): **passed**, no blocking findings.
- Accepted follow-up polish notes (non-blocking, recorded for a later pass): whether "Look in your satchel" belongs in the pause menu, and a deeper visual polish pass for the title and menus.

## Out of scope (recorded so it isn't lost)
- Controller navigation — Phase 8a delivers it; this phase keeps keyboard/mouse correct so Phase 8 only adds the pad.
- Mobile/touch layouts — Phase 9.
- Rebinding UI, theming system, localization, new art for UI frames.
- Story or dialogue content changes.

## Suggested `/goal` text for Phase 7
> Build Phase 7 per `docs/PHASE7_PLAN.md` (decisions resolved 2026-12-24: fractional scaling, Import demoted on the title, cancel feedback on web + native, Quit to title confirmation). Done when: (1) pause-menu default focus is Resume, Quit to title confirms, and Esc-Enter-Enter never saves or quits; (2) the dialogue scroll hint shows on all scrollable text and the requests button shows its key with the count; (3) fractional scaling is implemented and verified at 800×600, 1024×600, 1280×720, 1920×1080 and 844×390 with no overlaps or clipped panels; (4) title Import placement is demoted with title feedback, and a cancelled or invalid import gives visible feedback on web and native; (5) run_all.sh and the full e2e set (playthrough, haunt, responsive, fps, phase4, phase5, phase5b, phase6a, phase6c, fullgame) pass; (6) FEATURES.md and UI_AUDIT.md reflect every finding as fixed or accepted. Update docs and commit per slice.
