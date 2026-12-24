# Web performance record (Phase 3)

Measured with `node tests/e2e/fps.mjs` against `build/web` (single-thread export, Compatibility renderer), headless Chromium, 1280x720.

**Important limits:** this machine has no usable browser GPU path in headless mode, so Chromium used **SwiftShader (software GL)**. Those frame rates are a pessimistic floor, not a measurement of a real desktop GPU. Firefox, Edge and Safari were not tested. Memory was not measured. Real-GPU numbers must be recorded by a human on a target machine (`node tests/e2e/fps.mjs --gpu` in a headed/GPU-enabled Chromium).

| Metric | Result |
|---|---|
| `index.wasm` (engine) | 32.0 MB raw, about 9.6 MB gzipped |
| `index.pck` (game data incl. art and audio) | about 0.5 MB (before audio is counted: audio is about 0.4 MB of that) |
| First load to playable lobby (local server, software GL) | about 4.5 s |
| Walking frame rate, software GL | about 33 FPS (was about 13 FPS with `PointLight2D` lights; replaced by additive glow sprites) |

Budget proposal: keep the game data under 5 MB and total first load under 15 MB gzipped, since the engine is the bulk. Serve with gzip or brotli.

## Phase 6f release record (2026-12-23)

Measured against the staging export `build/web-next` (the same source as the
release build) in headless Chromium 1280×720 with SwiftShader software GL.

| Metric | Result | Budget |
|---|---|---|
| `index.wasm` | 31 MB raw, 9.60 MB gzipped | — |
| `index.js` | 277 KB raw, 70 KB gzipped | — |
| `index.pck` (game data, art and audio) | 4.1 MB raw, 3.22 MB gzipped | under 5 MB |
| Total gzipped first load (wasm + js + pck + html) | 12.89 MB | under 15 MB |
| First load to playable lobby (local uncompressed server) | 4.77 s | — |
| Walking frame rate, software GL | 59.9 FPS average (samples 61, 59, 59, 60, 60, 60, 60, 60) | within 10% of 33 FPS floor |

`node tests/e2e/compressed.mjs` verifies gzip on `index.js`, `index.pck` and
`index.wasm` with COOP/COEP headers through `tools/serve_web.py`. Firefox and
WebKit smoke/playthrough and `tests/e2e/migrations.mjs` (22 v1–v5 saves migrating to v6) also
pass. The renderer reported by `fps.mjs` is `ANGLE (Google, Vulkan 1.3.0, SwiftShader Device (Subzero))`;
**no real-GPU measurement has been recorded.** Tim still needs to run
`node tests/e2e/fps.mjs --gpu` on the target machine and enter the numbers here.
