# UI/UX audit — desktop browser build (Phase 6 / PR7)

Status: COMPLETE (2026-12-24); every finding resolved or explicitly accepted in Phase 7 (see Resolution). Method, findings and decision items below. This audit is the input for the Phase 7 (UI/UX) plan: `docs/PHASE7_PLAN.md`.

## Method

- Target: `origin/pr7-head` (1df67b4) exported to Web in an isolated work copy (`build/ui-audit-pr7/`), served fresh on port 8123 with Chromium under software GL, `?e2e=1`.
- Script: `tests/e2e/ui_audit.mjs` (in the audit copy). Per viewport it captures seven states with real keyboard input: title → intro dialogue → HUD → ledger (J) → requests board (R) → pause menu (Esc) → Sound and settings (5×ArrowDown + Enter), then probes the master volume slider with ArrowLeft. State is read from `window.__hh`; console and page errors are recorded.
- Viewports: 1920×1080, 1280×720, 1024×600, 800×600, 844×390.
- Pixel analysis: `tools/audit_pixels.py` (manual PNG decode + numpy) over every screenshot: content rect, integer scale, margins, near-black fraction, focus-band and panel fractions. Results in `build/shots/pixels.json` and `build/shots/audit_report.json` (audit copy).
- Static read of every UI script (`title.gd`, `dialogue_box.gd`, `hotel.gd` pause loop, `hud.gd`, `request_board.gd`, `sound_page.gd`, `ui_theme.gd`, `captions.gd`, `credits_page.gd`, `platform.gd`) plus WCAG contrast math on the board palette.
- Note: `modlens`/direct image reads were unavailable in this session (model has no image input), so visual judgment is backed by pixel metrics and state assertions rather than eyeballing.

## What passes

- **Zero errors**: no console errors or page errors in any of the 35 captures. No blank frames (near-black fraction ≤ 0.07 everywhere).
- **Consistency across viewports**: every state verified identical in structure at all five sizes (same dialogue, ledger, 10-item pause menu, board open/focus, settings landing on `master`).
- **Keyboard flows work end to end**: title starts with E; ledger, board, menu, settings all open, navigate (arrow wrap), and close; the master slider responds to ArrowLeft (1 → 0.95) and the change persists into prefs.
- **Contrast**: board text colors measure 8.6–12.3:1 on the dark background (`contrast.gd` values); AA passes everywhere, most text AAA.
- **Save/import feedback**: invalid save import produces the "not a valid Hollow Hotel save" toast; export confirms with a toast.
- **Dialogue back convention**: cancel picks the last option; Esc closes ledger/board/menu/settings; single-option + scrollable text scrolls with W/S.

## Findings

### F1 — Menu default focus lands on "Save game" (should be Resume)
`scripts/hotel.gd` (pause loop): the menu renders with focus on index 0, which is "Save game". Pressing Enter to *dismiss* the menu therefore saves first — surprising for an accidental Esc. Resume is the expected default focus for a pause stack. (Also consider a `cancel`-on-menu close path that never mutates state.)

### F2 — Integer letterboxing wastes most of small windows
Stretch is `canvas_items` / `keep` / `integer` at a 640×360 base (`project.godot`). Measured: 1024×600 → scale 1.0 with margins [192,120,192,120]; 800×600 → scale 1.0, margins [80,120,80,120] — the game occupies 62–80% less width than the window. 1280×720 and 1920×1080 fill correctly (scale 2/3). Decision item for Phase 7: keep integer crispness vs allowing fractional scale below 2× (`scale_mode` integer → fractional, or a smaller base viewport).

### F3 — Dialogue scroll hint missing on speakerless text
`scripts/ui/dialogue_box.gd`: the "(W/S or mouse wheel to scroll)" hint is appended only when a speaker is shown. The ledger flow (`hotel.gd` → `box.ask("Guest ledger", …)`) is scrollable and does show it, but any long speakerless narration gets no hint. Move the hint to the scroll-hint line regardless of speaker.

### F4 — HUD "Requests" button lacks a key hint
`scripts/ui/hud.gd`: the ledger and menu buttons read "Ledger (J)" / "Menu (Esc)" but the requests button reads only "Requests (N)". Cosmetic inconsistency; new players won't connect the button to the R key.

### F5 — Web save-import cancel is a silent no-op
`scripts/platform/platform.gd`: the transient `<input type=file>` fires nothing when the player cancels the OS picker, so nothing happens at all — no toast, no focus return. Native uses `file_dialog_show` with an ok flag and can report cancel. Add an explicit cancel message on web (window focus-regain heuristic) or at least document it as accepted.

### F6 — Title screen center = "Import Save File"
The title's button column centers "Import Save File" at the window center (verified by pixel band analysis at all five sizes). This broke `tests/e2e/responsive.mjs`, which clicks the canvas center before pressing E — the click now lands on Import and spawns (then auto-cancels) a file chooser. Fix the test convention (click the (5,5) corner like `playthrough.mjs`/`haunt.mjs`/`fps.mjs` do, or drop the click), and consider whether Import deserves top-center placement at all — it's a rare action sitting where players first click.

### F7 — Watch item: HUD prompt vs carry-text overlap
`scripts/ui/hud.gd` draws `_prompt` at (8,320) auto-width and `_carry` right-aligned from x=456. A long interact prompt (≥ ~448 px at 1× font) can collide with the carry readout. Not reproduced in this audit (prompt zone empty at capture); keep as a static check when prompts are reworded.

## Resolution (Phase 7, 2026-12-24)

All seven findings are fixed; no finding was left accepted.

| Finding | Status | Where |
|---|---|---|
| F1 menu default focus on Save game | fixed | 7a: pause opens on Resume; Quit to title asks Save and quit / Cancel; `tests/run.gd` and `ui_audit.mjs` assert the default, and `ui_audit.mjs` drives both the Cancel and Save-and-quit paths of the confirmation |
| F2 integer letterboxing wastes small windows | fixed | 7b: `scale_mode="fractional"`; `tools/audit_pixels.py` asserts the content rect fills the window per the fractional fit at all five viewports (and fails if any of the 40 viewport/state screenshots is missing) |
| F3 scroll hint missing on speakerless text | fixed | 7a: dedicated hint label in `dialogue_box.gd` shown for every scrollable text; audited with speaker and speakerless captures |
| F4 Requests button lacks key hint | fixed | 7a: label is `Requests N (R)`, preserving the open count; asserted in `ui_audit.mjs` |
| F5 web import cancel is a silent no-op | fixed | 7c: `Platform.request_import` reports cancel on web (`cancel` event plus focus-regain fallback) and native; title shows `Save import cancelled.` and pause shows the toast; `phase6f.mjs` covers cancel and invalid-file feedback |
| F6 Import Save File at title centre | fixed | 7c/7 fix: Import sits below Continue/New Game with Sound and settings, the sound toggle and Credits, styled smaller/muted; the title column splits around the vertical centre so no button lands on it with or without a save (asserted in `ui_audit.mjs` on the fresh title and after Save and quit); responsive test keeps the corner click; title has its own message line |
| F7 prompt vs carry overlap risk | fixed | 7b: prompt is bounded to 440 design px with ellipsis before carry at x=456; captions are 320 px wide and wrap clear of the request board; layout rects asserted at five viewports |

**Decisions resolved by Tim:** fractional scaling everywhere; Import stays on the title but demoted to a secondary action; import cancel gives visible feedback on web and native; Quit to title asks for confirmation.

**Supervised playtest (2026-12-24):** passed on the final Web build at small and large windows; no blocking UI findings. Follow-up polish notes (satchel placement and deeper visual styling of title/menus) are recorded in `docs/PHASE7_PLAN.md` as non-blocking.

## Decision items for Tim (resolved in Phase 7, see Resolution)

1. **Letterbox policy** (F2): keep integer scale everywhere (crisp, big bars on small windows) vs fractional scale under 2× (fills the window, slightly soft pixels). Recommendation: fractional scale below 2× with `canvas_items`; pixel-art damage at 1.33× is minimal at this art density.
2. **Import Save File placement** (F6): keep in the title stack (below New Game) but demote visually, or move into the pause menu only.
3. **Accept or fix import-cancel silence** (F5).

## Environment notes

- A leftover HTTP server holds port 8097 serving an older build (its `index.html` sha256 `ca5d738f…` ≠ the PR7 export `89183ff1…`); its owner process is not visible from the session sandbox, so it could not be killed. Anything served from 8097 is stale — use a fresh port.
- `tests/e2e/responsive.mjs` in the main checkout is currently broken by F6 until its center-click is changed.
