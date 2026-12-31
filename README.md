<p align="center">
  <img src="assets/icon/logo_512.png" width="128" height="128" alt="HORIZON // ZERO v3 Logo" />
</p>

<h1 align="center">HORIZON // ZERO v3.0.1</h1>

<p align="center">
  <strong>Pure-Rust <code>wgpu 30</code> (DirectX 12 / Vulkan) cosmic, spacecraft, structural-biology &amp; chemistry observatory</strong><br/>
  33 unified exhibits · Interactive 3D part-level inspection across all realms · 55-body Solar System · Blender 5.3.1 PBR · RCSB PDB · PubChem · arXiv
</p>

<p align="center">
  <a href="https://github.com/SuzalSharma/horizon-zero/releases/tag/v3.0.1"><strong>Download v3.0.1 (Windows ARM64 &amp; x64 Installers + Portable Zips)</strong></a>
</p>

> Previous releases: **v3.0.0** (initial v3 Home Screen, Settings & Solar System overhaul), **v2.0.0** (Blender 3D, PDB/PubChem/arXiv & cinema audio), and **v1.0.0** (original Rust + WebGL2 build under [`v1/`](v1/)).

---

## What's New in v3.0.1

- **3D Part-Level Ray-Picking Across All Realms (`src/picker.rs`):** Built a lightweight 2-level CPU BVH + Möller–Trumbore raycaster directly from every `.hzmesh` (matching `mesh_pbr.wgsl` rotation and bob transforms bit-for-bit, loaded off the UI thread). Hover shows a live tracking reticle + label; **click** opens a rotating-locked Part Fact Card; **double-click** (or **Zoom To Part**) flies in:
  - **C₆₀ Fullerene:** Carbon atom (`sp²`), C–C bond strut (`1.38 Å` 6–6 vs `1.45 Å` 5–6), delocalized π-electron cage
  - **ATP · 5957:** α/β/γ Phosphorus, triphosphate vs ribose Oxygen, Adenine Nitrogen, high-energy `P–O–P` bond, Carbon, Hydrogen
  - **Caffeine · 2519:** Carbonyl `=O`, ring Nitrogen, xanthine π-core, N-methyl vs ring Carbon, bond, Hydrogen
  - **Dopamine · 681:** Catechol `-OH` Oxygen, protonated `-NH₃⁺` Amine, catechol π-ring, ring vs ethylamine Carbon, bond, Hydrogen
  - **B-DNA · 1BNA:** Watson–Crick H-bond rungs (`BP 1–12` of `d(CGCGAATTCGCG)₂`), sugar-phosphate backbone, purine/pyrimidine bases
  - **GFP · 1EMA:** `SYG A 66` chromophore, 11-strand β-barrel cage, central α-helix spine, β-sheet ribbon
  - **Hemoglobin · 4HHB:** α₁ / β₁ / α₂ / β₂ globin subunits, heme b porphyrin & `Fe²⁺` binding site
  - **James Webb (JWST):** 18-hex gold primary mirror, secondary mirror & tripod, 5-layer Kapton sunshield, ISIM instruments, spacecraft bus
  - **Endurance:** Docking hub/airlock, radial spokes, and numbered ring modules `01–12`
  - **Hero Cosmos:** Gargantua event horizon / accretion disk / photon sphere, Dyson star & swarm, wormhole throat, pulsar core, hydrogen nucleus & `|ψ|²` cloud
- **Parallel Fast-Lane Shader Compiler & `2.5×` Faster Compile (`132.9s` → `53.2s`):**
  - Collapsed **52 inlined moon/planet shader copies down to 2** inside `shaders/scenes/scene_solar_system.wgsl` (zero visual loss — Earth verified bit-for-bit).
  - Dedicated background lane for `solar_system` + up to **4 parallel worker threads** prioritized with Home Screen showcase worlds first (`B-DNA`, `JWST`, `Caffeine`, `GFP`, `HHB`, `Endurance`, `Gargantua` all compile in `< 1.5s` each) + shared `bg_shader_idx` pipeline deduplication.
- **Renamed Package, Binary & Config to `horizon-zero-v3`:** Updated `Cargo.toml`, PE `VERSIONINFO` (`OriginalFilename = horizon-zero-v3.exe`, `InternalName = horizon-zero-v3`, `3.0.1.0`), portable zips, Inno Setup installers (with `[InstallDelete]` cleanup for old `horizon-zero-v2.exe` on in-place upgrade), and settings storage (`horizon_zero_v3_settings.json` with automatic fallback read from `horizon_zero_v2_settings.json`).
- **Redesigned `04 · EUROPA ABYSS` Bioluminescent Medusae (`shaders/scenes/scene_europa.wgsl`):** Five staggered-depth translucent jellyfish with scalloped 16-lobe pulsing bells, glowing radial canals, 4-leaf horseshoe clover gonads inside the clear bell cavity, 4 ruffled lacy oral arms, and up to 12 smooth 9-segment undulating gossamer tentacles, set beneath sculpted glacial ice keels, sunlit diagonal crevasse shafts, relief-shaded seafloor, and marine snow bokeh.
- **Redesigned `20 · PRISM MONOLITH` Optics Bench (`shaders/scenes/scene_glass_refract.wgsl`):** True 2-bounce analytic crystal SF11 flint-glass refraction + Total Internal Reflection (showing bent M6 breadboard holes & darkroom optics straight through the glass), exact Snell's-law beam path (finned He-Ne collimator w/ brass focus ring & amber LED → centered iris aperture → Fresnel ghost reflection → internal fan → 16-band Cauchy rainbow fan landing on an angled matte ceramic spectrometer target screen w/ scale ticks & breadboard caustics), plus a vernier rotary goniometer stage w/ degree ticks, socket-head bolts & micrometer.
- **Redesigned `21 · TERRA EXODUS` Alien Super-Earth (`shaders/scenes/scene_cyber_planet.wgsl`):** Replaced the reused Earth textures with a **100% procedural** Kepler-442b-inspired exoplanet — 6-octave rotated tectonic continents, 5-octave mountain ridges, abyssal sapphire→turquoise coastal shelves, emerald-teal & terracotta-copper biosphere, crisp swirling clouds with `sunLocal`-aligned shadows, night-side bioluminescent teal/amber coastal sparks & volcanic rifts, curtain-ray polar aurora, sweeping translucent icy ring with two resonance gaps & soft penumbra shadow, plus two framed alien moons.
- **`24 · CYCLES CORE` Enclosed Studio Camera Bounds (`src/camera.rs`, `src/main.rs`):** Added interior ray-clamping (`≥ 0.28` wall clearance inside the Cornell studio box) for `t_dist`, `dist`, `t_target`, and `pos` so zooming or orbiting can no longer pop outside the room walls.
- **Refreshed `v3.0.1` Showcase Gallery:** **37** 1280×720 DX12 renders in `captures/v3/` (including the redesigned `04_europa.png`, `20_prism.png`, and `21_terra.png`).

### Included from v3.0.0
- Instant 60 FPS animated Splash Screen + async loader (`~3.0s` to live Home Screen, zero `(Not Responding)`)
- Cinematic **Main Home Screen** with 5 realm showcase cards & live 3D rotating background
- Dedicated 6-tab **Settings & Credits** modal (DX12 / Vulkan / Auto, Quality, live FXAA, TAA, live VSync, Auto-Res, Optics, Audio, Controls, System diagnostics, full Credits & source URLs)
- Minimal smoked-glass UI (92%+ unobstructed viewport) + searchable `Tab` Catalog modal
- Unified **55-body Solar System** (active SDO Sun, 8 planets & 46 named NASA moons, fixed East–West `equirectUV()`, JunoCam macro clouds, organic 3D corona)
- Opt-in Geodesic Probes (`OFF` by default; toggle via `≡` or `F`)
- Multi-vendor GPU support & fallback (`NVIDIA`, `AMD Radeon dGPU/iGPU`, `Intel Arc/iGPU`, `Qualcomm Adreno`, `ARM Mali`, `WARP` fallback)
- Official SDF-antialiased app logo `.ico`, embedded `VERSIONINFO` (`3.0.1.0`), and modern dark-branded **Inno Setup 6** Windows installers

---

## Showcase Gallery (`captures/v3/` — 1280×720 DX12 + AgX Punchy)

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

| Saturn & 14 Named Moons | Iapetus |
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

### Fresh `v3.0.1` Cosmos, Spacecraft (Blender 5.3.1), Bio (PDB) & Chem (PubChem)

| Relativistic Black Hole (`GARGANTUA`) | Twin Binary Horizon |
| :---: | :---: |
| ![Gargantua](captures/v3/01_gargantua.png) | ![Binary Horizon](captures/v3/18_binary_bh.png) |

| Pulsar GW Grid (`PSR J0737`) | Morris-Thorne Wormhole (`EINSTEIN-ROSEN`) |
| :---: | :---: |
| ![Pulsar](captures/v3/02_pulsar.png) | ![Wormhole](captures/v3/07_wormhole.png) |

| Carina Pillars (`JWST` Palette) | Dyson Sphere (3D Organic Corona) |
| :---: | :---: |
| ![Carina](captures/v3/09_carina.png) | ![Dyson Sphere](captures/v3/16_dyson.png) |

| Kilonova Shock | Hyperion Neon Megacity |
| :---: | :---: |
| ![Kilonova](captures/v3/13_kilonova.png) | ![Hyperion](captures/v3/03_hyperion.png) |

| Hydrogen `\|ψ\|²` Volumetric Orbital | Cycles Core (6-Bounce Path Tracer) |
| :---: | :---: |
| ![Orbital](captures/v3/22_orbital.png) | ![Cycles Core](captures/v3/24_cycles.png) |

| James Webb Space Telescope (Blender 5.3.1) | Endurance Ring Station (Blender 5.3.1) |
| :---: | :---: |
| ![JWST](captures/v3/26_jwst.png) | ![Endurance](captures/v3/25_endurance.png) |

| B-DNA · PDB `1BNA` (Click H-Bonds & Bases) | GFP · PDB `1EMA` (Click `SYG A 66`) |
| :---: | :---: |
| ![B-DNA](captures/v3/28_dna.png) | ![GFP](captures/v3/27_gfp.png) |

| Hemoglobin · PDB `4HHB` (Click α/β Chains & Heme) | Fullerene C₆₀ · CID `123591` (Click C Atoms & Bonds) |
| :---: | :---: |
| ![Hemoglobin](captures/v3/29_hhb.png) | ![C60](captures/v3/31_c60.png) |

| ATP · CID `5957` | Caffeine · CID `2519` |
| :---: | :---: |
| ![ATP](captures/v3/30_atp.png) | ![Caffeine](captures/v3/32_caffeine.png) |

| Dopamine · CID `681` | Terra Exodus (Procedural Alien Super-Earth) |
| :---: | :---: |
| ![Dopamine](captures/v3/33_dopamine.png) | ![Terra Exodus](captures/v3/21_terra.png) |

| Jupiter Close-Up | Prism Monolith (SF11 Optics & Snell Dispersion) |
| :---: | :---: |
| ![Jupiter](captures/v3/34_solar_jupiter.png) | ![Prism Monolith](captures/v3/20_prism.png) |

| Europa Abyss (Bioluminescent Medusae) | |
| :---: | :---: |
| ![Europa Abyss](captures/v3/04_europa.png) | |

---

## Installation & Quick Start

Download from [**Releases → `v3.0.1`**](https://github.com/SuzalSharma/horizon-zero/releases/tag/v3.0.1):

- **Windows Installer (recommended — per-user, no admin required, Desktop & Start Menu shortcuts, uninstaller):**
  - `HORIZON-ZERO-v3.0.1-windows-x64-setup.exe` (Intel/AMD 64-bit)
  - `HORIZON-ZERO-v3.0.1-windows-arm64-setup.exe` (Windows on ARM)
- **Portable Zip (extract anywhere and run `horizon-zero-v3.exe`):**
  - `horizon-zero-v3.0.1-windows-x64.zip`
  - `horizon-zero-v3.0.1-windows-arm64.zip`
- **Android APK (Android 8.0+ / API 26–35, `arm64-v8a`, Vulkan + OpenGL ES 3 fallback, 16 KB aligned, multi-touch):**
  - `HORIZON-ZERO-v3.0.1-android-arm64.apk` (63.88 MB — sideload or `adb install -r`; signed with a dev keystore, statically verified, awaiting physical-device testing)

### Key Controls
- **`Click` / `Double-click`** — Inspect any Solar System body, `.hzmesh` atom/bond/chain/mirror/module, or hero Cosmos region (double-click to zoom in)
- **`Enter` / `Space`** — Enter observatory from Home Screen (or pause/resume inside)
- **`Tab`** — Searchable 33-exhibit Catalog modal
- **`0`–`8`** — Jump to Sun & planets (inside Solar System)
- **`Home` / `End` / `T` / `R`** — Origin / fit target / top-down map / reset camera
- **`M` / `H` / `I` / `F` / `P`** — Audio / hide HUD / science dossier / opt-in geodesic probes / PNG snapshot
- **`Esc`** — Close active modal/sheet/inspector (or exit from Home Screen)

---

## Build From Source

```powershell
cargo build --release                                   # Native build
cargo build --release --target x86_64-pc-windows-gnullvm # Cross-compile x64 from ARM64
```

Build the Inno Setup 6 installers:

```powershell
ISCC.exe /DArch=arm64 /DAppVersion=3.0.1 /DExePath=..\bin\horizon-zero-v3.exe installer\horizon-zero-v3.iss
ISCC.exe /DArch=x64   /DAppVersion=3.0.1 /DExePath=..\dist\horizon-zero-v3-x64.exe installer\horizon-zero-v3.iss
```

Build the Android (`arm64-v8a`) APK (requires Android SDK/NDK r27+, `aarch64-linux-android` Rust target, JDK `jar`/`keytool`):

```powershell
.\android_pkg\build_apk.ps1 -Version 3.0.1
```

---

## Credits, Sources & License Notices

### Planetary & Cosmic Textures (CC BY 4.0)
- **Solar System Scope** (based on NASA imagery & elevation data, mirrored via Wikimedia Commons `Category:Solar_System_Scope`)
  - Source: https://www.solarsystemscope.com/textures/
  - License: **CC BY 4.0** — https://creativecommons.org/licenses/by/4.0/
  - Details & modifications: [`assets/textures/ATTRIBUTION.md`](assets/textures/ATTRIBUTION.md)

### Scientific Data Sources & Literature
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
