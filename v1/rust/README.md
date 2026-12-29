# HORIZON // ZERO — Pure Rust Native Desktop Edition (`wgpu` + `winit` + `egui` + `cpal`)

100% pure Rust + native WGSL cosmic observatory rebuilt from scratch in a standalone sibling crate (`horizon-zero-rs`) — zero browser, zero JavaScript, zero ANGLE overhead!

## Build & Run
```powershell
cargo build --release
.\target\release\horizon-zero.exe
```

Headless GPU verification & PNG snapshot render across all 24 worlds:
```powershell
.\target\release\horizon-zero.exe --probe
.\target\release\horizon-zero.exe --headless-test captures/verify
.\target\release\horizon-zero.exe --headless-test captures/verify --only cycles --spp 256
```

## Architecture
- `src/engine.rs` — `wgpu 30` `Rgba16Float` multi-pass engine: raymarch / 6-bounce Monte Carlo path trace → ping-pong Halton `(2,3)` TAA / SPP accumulation → 5-mip Dual-Kawase HDR bloom → FXAA-lite + CAS + AgX highlight roll-off + anamorphic flare + film grain → 8,400 GPU stardust billboards.
- `shaders/` — Pure native WGSL: `common.wgsl`, `post.wgsl`, `particles.wgsl`, and all **24 worlds** (`shaders/scenes/*.wgsl`).
- `src/audio.rs` — Pure-Rust `cpal` lock-free procedural synthesizer with cathedral reverb, per-world chord drones/arps, gravity time-dilation filter warp, warp/ping SFX, and 16×6 step sequencer.
- `src/ui.rs` — `egui` glassmorphic HUD, telemetry sparkline, bottom 24-world dock, `Tab` Genesis Atlas, `V` Pilot Spacecraft Cockpit, `I` right drawer with live **WGSL Studio** hot-reload editor & engine diagnostics.
- `src/labs/` — All **10 interactive labs**: `U` Fluid, `O` Slingshot Game, `N` 3D N-Body, `B` Turing Gray-Scott, `L` Physarum Swarm, `J` Sequencer, `Z` Fractal Zoom, `K` 3D Boids, `X` Life, `Y` Chaos Double Pendulum.

## Keybindings
`Tab` Atlas · `V` Pilot · `I` Panel/WGSL Studio · `G` Flamm's Grid · `F` Launch RK4 Probes · `C` Cinema Director · `M` Audio · `P` Save PNG · `H` Zen Hide · `[` / `]` Prev/Next World · `Space` Pause · `WASD / Arrows / Q / E / Drag / Scroll` Camera
