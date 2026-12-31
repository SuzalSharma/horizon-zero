<p align="center">
  <img src="assets/icon/logo_512.png" width="128" height="128" alt="HORIZON // ZERO v3 Logo" />
</p>

<h1 align="center">HORIZON // ZERO v3</h1>

<p align="center">
  <strong>Pure-Rust <code>wgpu 30</code> (DirectX 12 / Vulkan) cosmic, spacecraft, structural-biology &amp; chemistry observatory</strong><br/>
  33 unified exhibits · 55-body Solar System (Sun, 8 planets &amp; 46 named NASA moons) · Blender 5.3.1 PBR · RCSB PDB · PubChem · arXiv · Cinema Audio
</p>

<p align="center">
  <a href="https://github.com/SuzalSharma/horizon-zero/releases/tag/v3.0.0"><strong>Download v3.0.0 (Windows ARM64 &amp; x64 Installers + Portable Zips)</strong></a>
</p>

> Previous releases: **v2.0.0** (Blender 3D, PDB/PubChem/arXiv & cinema audio) and **v1.0.0** (original Rust + WebGL2 single-file build, preserved under [`v1/`](v1/)).

---

## What's New in v3.0.0

- **Instant Animated Splash Screen & Async Shader Compiler (`~3s` to live Home Screen):** Replaced the blocking ~2m15s `(Not Responding)` startup with a 60 FPS obsidian Splash Screen featuring the SDF-antialiased logo and dual amber/cyan orbital spinner. Only the active exhibit compiles first; the remaining 32 warm silently on a priority background thread (with instant front-of-queue promotion if you jump to one early).
- **Cinematic Main Home Screen:** Full-viewport live 3D rotating background, glowing logo emblem, quick-launch CTA, **5 realm showcase cards** (*Cosmos*, *Solar System · 55 bodies*, *Astro · 3D*, *Bio · PDB*, *Chem · 3D*), and one-click access to **Catalog**, **Settings**, **Credits**, and **Audio**.
- **Dedicated Settings & Credits Screen (6 Tabs):** Available from both the Home Screen footer and **`≡` → Settings**:
  - **Graphics:** **DirectX 12 / Vulkan / Auto** selector (with automatic fallback), Quality (`Fast` / `Medium` / `High` / `Ultra 4K`), real live **FXAA Edge Smoothing** toggle in `post.wgsl`, **TAA / Accumulation**, live **VSync** switch, **Auto-Resolution Scaling**, **Stardust Motes**, and **2.39:1 Scope Bars**.
  - **Optics (AgX):** Exposure, Dual-Kawase Bloom, Chromatic Aberration, Anamorphic Flare, CAS Sharpness, Film Grain, and **Reset Optics**.
  - **Audio:** Ambient Synth, UI Glass Haptics, Master Volume, and Harmonic Scale (`D Minor`, `C Lydian`, `A Aeolian`, `F# Minor`).
  - **Controls:** Wheel zoom speed, zoom-toward-cursor, Pilot HUD, opt-in Geodesic Probes (`OFF` by default), and shortcut legend.
  - **System:** Live GPU profile, backend, VRAM, exhibit count, resolution, and **Restore Default Settings**.
  - **Credits:** Full attributions & source URLs (Solar System Scope CC BY 4.0, NASA, RCSB PDB, PubChem, all 7 arXiv preprints, open-source libraries).
- **Redesigned Minimal Smoked-Glass UI (92%+ Unobstructed Viewport):** Compact top-left exhibit pill, 4 calm top-right pills (`CATALOG`, `ZOOM`, `INFO`, `≡`), clickable `FPS` pill expanding live telemetry + sparkline, single bottom-center Solar System planet capsule, and searchable `Tab` Catalog modal.
- **Unified Solar System + 46 Named NASA Moons (55 Clickable Bodies):** Merged the standalone Sun, Jupiter, and Saturn exhibits into one continuous navigable Solar System with an active SDO Sun (supergranulation, sunspots, spicules, 3D braided prominence loops), organic 3D corona (no pinwheel strobe), **altitude-adaptive billowing JunoCam macro clouds** on gas giants, fixed East-West `equirectUV()` projection & prograde Blue Marble Earth, click-to-inspect NASA fact cards, double-click fly-to, and a full **Zoom & Recenter** menu.
- **Opt-In Geodesic Probes:** Removed auto-launched glowing probe dots on startup/world switch; press **`F`** or toggle **Geodesic Probes** in **`≡`** whenever you want them.
- **Multi-Vendor GPU Support & Fallback:** PCI vendor + `DeviceType` classifier (`classify_gpu`) tuning **NVIDIA GeForce/RTX dGPU**, **AMD Radeon dGPU & iGPU**, **Intel Arc dGPU & iGPU**, **Qualcomm Adreno**, **ARM Mali**, **Apple Silicon**, and **Software Rasterizer (WARP/SwiftShader/llvmpipe)** with 6-step adapter fallback and `downlevel_defaults()` compatibility limits.
- **Official App Icon & Windows Installer:** SDF-antialiased multi-resolution `.ico` (`16`–`256px`), embedded PE `VERSIONINFO` (`3.0.0.0`), window/taskbar icon, and **Inno Setup 6** modern dark-branded installers for both **Windows ARM64** and **Windows x64**.

---

## Showcase Gallery (v3 — 1280×720 DX12 + AgX Punchy)

### Unified Solar System, Active Sun & 46 Named Moons

| Solar System Overview (55 Clickable Bodies) | Active SDO Sun & Braided Prominences |
| :---: | :---: |
| ![Solar System](captures/v3/34_solar_system.png) | ![Active Sun](captures/v3/34_solar_sun_active.png) |

| Earth Close-Up (Corrected Blue Marble & Prograde Spin) | Earth–Moon System |
| :---: | :---: |
| ![Earth Close-Up](captures/v3/34_solar_earth_closeup.png) | ![Earth Moon](captures/v3/34_solar_earth_moon.png) |

| Jupiter & 12 Named Moons | JunoCam Macro Cloud Bands |
| :---: | :---: |
| ![Jupiter 12 Moons](captures/v3/34_solar_jupiter_12moons.png) | ![Jupiter Macro Clouds](captures/v3/34_solar_jup_macro_clouds.png) |

| Saturn & 14 Named Moons | Europa, Titan, Io & Iapetus |
| :---: | :---: |
| ![Saturn 14 Moons](captures/v3/34_solar_saturn_14moons.png) | ![Iapetus](captures/v3/34_solar_moon_iapetus.png) |

| Europa | Titan |
| :---: | :---: |
| ![Europa](captures/v3/34_solar_moon_europa.png) | ![Titan](captures/v3/34_solar_moon_titan.png) |

| Io | Mars |
| :---: | :---: |
| ![Io](captures/v3/34_solar_moon_io.png) | ![Mars](captures/v3/34_solar_mars.png) |

| Uranus (9 Moons) | Neptune (8 Moons) |
| :---: | :---: |
| ![Uranus](captures/v3/34_solar_uranus.png) | ![Neptune](captures/v3/34_solar_neptune.png) |

| Dyson Sphere (3D Organic Corona) | Jupiter Close-Up |
| :---: | :---: |
| ![Dyson Sphere](captures/v3/16_dyson.png) | ![Jupiter](captures/v3/34_solar_jupiter.png) |

### Cosmos, Spacecraft (Blender 5.3.1), Bio (RCSB PDB) & Chem (PubChem)

| Relativistic Black Hole (`GARGANTUA`) | Twin Binary Horizon |
| :---: | :---: |
| ![Gargantua](captures/v2/01_gargantua.png) | ![Binary Horizon](captures/v2/18_binary_bh.png) |

| James Webb Space Telescope (Blender 5.3.1) | Endurance Ring Station (Blender 5.3.1) |
| :---: | :---: |
| ![JWST](captures/v2/26_jwst.png) | ![Endurance](captures/v2/25_endurance.png) |

| B-DNA · PDB `1BNA` | GFP · PDB `1EMA` |
| :---: | :---: |
| ![B-DNA](captures/v2/28_dna.png) | ![GFP](captures/v2/27_gfp.png) |

| Hemoglobin · PDB `4HHB` | Fullerene C₆₀ · CID `123591` |
| :---: | :---: |
| ![Hemoglobin](captures/v2/29_hhb.png) | ![C60](captures/v2/31_c60.png) |

---

## Realms (33 Unified Exhibits)

- **COSMOS (24 exhibits):** `34 · SOLAR SYSTEM` (unified Sun + 8 planets + 46 named moons), `01 · GARGANTUA` (Velocity Verlet Kerr BH), `18 · BINARY HORIZON`, `02 · PSR J0737` GW pulsar grid, `03 · HYPERION` neon megacity, `07 · EINSTEIN-ROSEN` wormhole, `09 · CARINA PILLARS`, `13 · KILONOVA`, `16 · DYSON SPHERE`, `22 · HYDROGEN |ψ|²`, `24 · CYCLES CORE` 6-bounce Monte Carlo path tracer, and more.
- **ASTRO (2 Blender 5.3.1 PBR exhibits):** `25 · ENDURANCE` (`111,720` tris) and `26 · JAMES WEBB` (`34,496` tris).
- **BIO (3 RCSB PDB X-ray structures):** `27 · GFP · 1EMA` (`57,580` tris), `28 · B-DNA · 1BNA` (`37,240` tris), and `29 · HEMO · 4HHB` (`94,128` tris).
- **CHEM (4 PubChem conformers / cages):** `30 · ATP · 5957` (`83,716` tris), `31 · FULLERENE C60 · 123591` (`94,008` tris), `32 · CAFFEINE · 2519` (`42,522` tris), and `33 · DOPAMINE · 681` (`38,456` tris).

---

## Installation & Quick Start

Download from [**Releases → `v3.0.0`**](https://github.com/SuzalSharma/horizon-zero/releases/tag/v3.0.0):

- **Windows Installer (recommended — per-user, no admin required, Desktop & Start Menu shortcuts, uninstaller):**
  - `HORIZON-ZERO-v3.0.0-windows-x64-setup.exe` (Intel/AMD 64-bit)
  - `HORIZON-ZERO-v3.0.0-windows-arm64-setup.exe` (Windows on ARM)
- **Portable Zip (extract anywhere and run `horizon-zero-v2.exe`):**
  - `horizon-zero-v3.0.0-windows-x64.zip`
  - `horizon-zero-v3.0.0-windows-arm64.zip`

### Key Controls
- **`Enter` / `Space`** — Enter observatory from Home Screen (or pause/resume inside)
- **`Tab`** — Searchable 33-exhibit Catalog modal
- **`0`–`8`** — Jump to Sun & planets (inside Solar System); **click** body for NASA fact card, **double-click** to fly in
- **`Home` / `End` / `T` / `R`** — Origin / fit target / top-down map / reset camera
- **`M` / `H` / `I` / `F` / `P`** — Audio / hide HUD / science dossier / opt-in geodesic probes / PNG snapshot
- **`Esc`** — Close active modal/sheet (or exit from Home Screen)

---

## Build From Source

Requires Rust (stable), `llvm-windres` (or `windres` for Windows icon/version embedding), and a DX12 or Vulkan GPU:

```powershell
# Native release build
cargo build --release

# Cross-compile x64 from ARM64 (with x86_64-pc-windows-gnullvm target)
cargo build --release --target x86_64-pc-windows-gnullvm
```

Build the Inno Setup 6 installers:

```powershell
ISCC.exe /DArch=arm64 /DAppVersion=3.0.0 /DExePath=..\bin\horizon-zero-v2.exe installer\horizon-zero-v3.iss
ISCC.exe /DArch=x64   /DAppVersion=3.0.0 /DExePath=..\dist\horizon-zero-v2-x64.exe installer\horizon-zero-v3.iss
```

Headless GPU verification (renders scene PNGs directly on GPU without opening a window):

```powershell
.\bin\horizon-zero-v2.exe --headless-test captures\v3 --res 1280x720 --only solar_system --focus 3 --dist 0.72 --frames 4
```

---

## Repository Layout

- `src/` — Pure-Rust engine (`wgpu 30`, `winit 0.30`, `egui 0.38`, `cpal`, `image`, `serde`), ephemeris (`solar.rs`), GPU classifier, async loader, RK4 probe sim, audio synth, UI
- `shaders/` — Embedded WGSL scene shaders, `mesh_pbr.wgsl`, `common.wgsl`, `post.wgsl` (AgX Punchy, FXAA + CAS, Dual-Kawase bloom, TAA)
- `assets/` — `.hzmesh` high-poly Blender 5.3.1 PBR meshes, `textures/` (Solar System Scope CC BY 4.0 maps + `ATTRIBUTION.md`), `icon/` (SDF logo `.ico`, `.png`, `.rc`, Inno wizard BMPs)
- `installer/` — `horizon-zero-v3.iss` Inno Setup 6 script
- `data/` — Embedded scientific dossier (`science_dossier.json`)
- `captures/v3/` & `captures/v2/` — 1280×720 DX12 showcase renders
- `.licenses/` — Provider license & citation notices
- `v1/` — Preserved original v1 (`v1/rust/` and `v1/web/` HTML/WebGL2)

---

## Credits, Sources & License Notices

### Planetary & Cosmic Textures (CC BY 4.0)
- **Solar System Scope** (based on NASA imagery & elevation data, mirrored via Wikimedia Commons `Category:Solar_System_Scope`)
  - Source: https://www.solarsystemscope.com/textures/
  - License: **CC BY 4.0** — https://creativecommons.org/licenses/by/4.0/
  - Details & modifications: [`assets/textures/ATTRIBUTION.md`](assets/textures/ATTRIBUTION.md)

### Scientific Data Sources & Literature
Review provider terms before redistributing derived datasets or preprints:

- **RCSB Protein Data Bank (PDB)** (`1EMA`, `1BNA`, `4HHB`): https://www.rcsb.org/pages/usage-policy
- **PubChem (NCBI)** (`CID 5957`, `2519`, `681`, `445154`, `123591`): https://pubchem.ncbi.nlm.nih.gov/docs/citation-guidelines and https://pubchem.ncbi.nlm.nih.gov/docs/pug-rest
- **arXiv** (`7` records — check individual paper licenses): https://info.arxiv.org/help/api/index.html
  - https://arxiv.org/pdf/2102.02592v2
  - https://arxiv.org/pdf/2405.04749v1
  - https://arxiv.org/pdf/2612.36652v1
  - https://arxiv.org/pdf/2612.27221v2
  - https://arxiv.org/pdf/2512.09637v1
  - https://arxiv.org/pdf/2612.31951v1
  - https://arxiv.org/pdf/2605.30020v1

### Open-Source Tools & Libraries
- [wgpu](https://wgpu.rs) · [egui](https://github.com/emilk/egui) · [winit](https://github.com/rust-windowing/winit) · [cpal](https://github.com/RustAudio/cpal) · [Blender 5.3.1](https://www.blender.org) · [Inno Setup 6](https://jrsoftware.org/isinfo.php)

© 2026 **SuzalSharma**
