# HORIZON // ZERO v18 — CRASH-HARDENED TAA & MONTE CARLO PATH-TRACED EDITION

A single-file, zero-dependency **WebGL2 HDR creative-coding, astrophysics & progressive path-tracing suite** packed into `HORIZON_ZERO.html` (`418.9 KB`, **26 GLSL shaders / 24 worlds**, **23 JS modules**).

## Quick Start
- **Double-click** `HORIZON_ZERO.html` in any modern browser — zero install, zero internet required (or hard-refresh `http://localhost:8765/HORIZON_ZERO.html?v=18` if served locally).
- Rebuild after editing `src/`: `node build.mjs`

## Graphics & Stability Highlights (v18)
- **Progressive Halton `(2,3)` TAA / SPP Accumulation Engine** (`RGBA16F` ping-pong buffers, `TAA / SPP` toggle in `CTRL`, live `SPP` readout on `24 · CYCLES CORE`, monotonic convergence unaffected by `AUTO-RES`).
- **World `24 · CYCLES CORE`**: Real-time **6-bounce Monte Carlo global-illumination path tracer** with cosine hemisphere GI color bleeding, soft area-light penumbrae, brushed gold/chrome orbs, dielectric optical glass (`IOR 1.52`, Snell refraction + focused caustic pool), up to `1024 SPP`.
- **True 1-bounce raymarched mirror reflections** on `14 · CRYSTALLINE`, `20 · PRISM MONOLITH`, and `23 · SPORE GROVE` puddles; `RGBA16F` Dual-Kawase 5-mip bloom, FXAA-lite + CAS sharpening, AgX-inspired highlight roll-off, Cook-Torrance GGX PBR, 4-tap AO, and 8-tap directional soft shadows.
- **v18 Crash-Hardening & TDR Safety**:
  - Full `webglcontextrestored` resource rebuild (`initResources()` rebuilds VAO, post passes, world shaders, and GPU particles, dropping `resScale <= 0.72` on recovery) + recovery toasts & `try/catch` render/capture guards.
  - One-shot `RGBA16F` → `RGBA8` FBO completeness fallback + `fboRetryAfter` cooldown; `turing_lab.js` float-extension & `RGBA8` fallback; `webglcontextlost` / `gl.isContextLost()` guards across all 5 WebGL2 labs (`fluid_sim.js`, `turing_lab.js`, `physarum_lab.js`, `mandelbrot_explorer.js`, `conway_gol.js`).
  - Throttled hysteresis `adaptRes()` (max 1 resize / `1400 ms`, disabled on `cycles` so `SPP` never resets).
  - Integrated/mobile GPU TDR caps (`isMobileGPU`: `dpr <= 1.0`, `safeQuality <= 2`, `maxPixels <= 1056×640`; desktop `1920×1080`) + trimmed `ULTRA` raymarch step caps (`gargantua` `156`, `binary_bh` `118`, `hyperion` `114`, `pulsar` `112`, `exoterrain` `104`, `europa` `96`).
- Verified on Qualcomm Adreno X1-45 D3D11 WebGL2 (`?v=18`, `ULTRA` enabled, `1280×720`): **`24 / 24 COMPILED`**, **`0` console/WebGL errors**, **`0` context losses** across rapid 10-world switching (`17–20 FPS`), all 5 WebGL2 labs, and uninterrupted **`24 · CYCLES CORE`** accumulation (`1 → 81 SPP` at `48 FPS` in screenshot, `93 SPP` / `60 FPS` post-step).

## 10 Interactive GPU, Physics & Audio Labs
| Key | Lab | Tech |
|---|---|---|
| **`U`** | **FLUID LAB** | Multi-pass `RGBA16F` Stable-Fluids Navier-Stokes plasma solver (vorticity confinement, 16-iter Jacobi Poisson) |
| **`O`** | **SLINGSHOT GAME** | 5-level RK4 gravity slingshot arcade game with live curved trajectory preview & repulsors |
| **`N`** | **3D N-BODY SANDBOX** | Symplectic Velocity-Verlet 3D gravity (`FIGURE-8`, `SOLAR`, `GALAXY`, `BINARY`) |
| **`B`** | **TURING LAB** | `RGBA16F` Gray-Scott PDE solver (10 sub-steps/frame, bump-lit coral/mitosis/maze regimes) |
| **`L`** | **PHYSARUM SWARM** | 14,000-agent emergent slime-mold / cosmic-web network with interactive attractant brush |
| **`J`** | **SEQUENCER** | 16-step × 6-track procedural Web Audio drum & synth step sequencer |
| **`Z`** | **FRACTAL ZOOM** | Real-time deep-zoom Mandelbrot / Burning Ship / Julia Morph explorer (sapphire & gold default palette) |
| **`K`** | **3D BOIDS** | 260-agent 3D Reynolds flocking simulation |
| **`X`** | **GPU LIFE** | `512²` (262,144-cell) GPU Conway / HighLife / Seeds cellular automaton with age heatmap |
| **`Y`** | **CHAOS LAB** | 28× RK4 Lagrangian double pendulums (`Δθ₀ = 0.0005 rad`) visualizing the butterfly effect |

## Additional Systems
- **`Tab`** — 23-World Genesis Engine Atlas + 10 Lab Launchers
- **`V`** — Pilot Spacecraft Cockpit (`Shift` boost, lock-on diamond, `SHIP τ | EARTH t` drift clock)
- **`I → GLSL`** — Live Editable GLSL Hot-Editor Studio (`Ctrl+Enter` compiles live)
- **`M`** — Procedural Web Audio Symphony (cathedral reverb, 4 harmonic keys, gravity time-dilation filter warping)
- **`F` / `G` / `C` / `P` / `R` / `H`** — RK4 Probe Ring, Flamm's Grid, Director's Cut, PNG Photo, WebM Video, Zen Mode

## All 24 Worlds
`01 GARGANTUA` · `02 PSR J0737` · `03 HYPERION` · `04 EUROPA ABYSS` · `05 MANDELBOX IV` · `06 SOLARIS PRIME` · `07 EINSTEIN-ROSEN` · `08 OCEANUS` · `09 CARINA PILLARS` · `10 CHRONOS ORRERY` · `11 EVENT RING` · `12 TESSERACT` · `13 KILONOVA` · `14 CRYSTALLINE` · `15 EXOTERRAIN` · `16 DYSON SPHERE` · `17 AURORA FJORD` · `18 BINARY HORIZON` · `19 HYPER TUNNEL` · `20 PRISM MONOLITH` · `21 TERRA EXODUS` · `22 HYDROGEN |ψ|²` · `23 SPORE GROVE` · `24 CYCLES CORE`
