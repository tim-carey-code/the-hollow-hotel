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
