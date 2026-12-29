# HORIZON // ZERO v2

Pure-Rust **`wgpu 30`** (`DX12` default on Windows, `Vulkan` fallback) multi-domain real-time cosmic, spacecraft, structural-biology, and chemistry observatory featuring **33 interactive worlds** across **4 realms**, live **Blender 5.3.1** 3D spacecraft, real **RCSB PDB** X-ray crystal structures, real **PubChem** 3D conformers, **7 arXiv papers** surfaced inside the HUD `SCI` tab, and a warm **cinema analog procedural synthesizer** with Freeverb stereo cathedral reverb.

> Previous **v1** (`horizon-zero-rs` pure-Rust edition + `HORIZON_ZERO.html` WebGL2 single-file edition) is preserved under [`v1/`](v1/) and available as **Release `v1.0.0`**.

---

## Showcase Gallery (1280×720 DX12 + AgX Punchy)

| Relativistic Black Holes (Velocity Verlet GR) | Twin Inspiraling Binary Horizon |
| :---: | :---: |
| ![Gargantua](captures/v2/01_gargantua.png) | ![Binary Horizon](captures/v2/18_binary_bh.png) |

| James Webb (Blender 5.3.1 · 18-Hex Gold Mirrors) | Endurance Ring Station (Blender 5.3.1 · 16,836 tris) |
| :---: | :---: |
| ![JWST](captures/v2/26_jwst.png) | ![Endurance](captures/v2/25_endurance.png) |

| B-DNA · PDB `1BNA` (Upright PCA Double Helix) | GFP · PDB `1EMA` (Glowing `A 66` Chromophore) |
| :---: | :---: |
| ![B-DNA](captures/v2/28_dna.png) | ![GFP](captures/v2/27_gfp.png) |

| Hemoglobin · PDB `4HHB` (4 Bonded Heme Webs) | Fullerene C₆₀ (`I_h` Geodesic Cage · CID `123591`) |
| :---: | :---: |
| ![Hemoglobin](captures/v2/29_hhb.png) | ![C60](captures/v2/31_c60.png) |

| Pulsar GW Grid (`PSR J0737`) | Solar Corona (`SOLARIS PRIME`) |
| :---: | :---: |
| ![Pulsar](captures/v2/02_pulsar.png) | ![Corona](captures/v2/06_corona.png) |

| Carina Pillars (JWST Amber/Cyan Palette) | Hydrogen `\|ψ\|²` Volumetric Orbital |
| :---: | :---: |
| ![Carina](captures/v2/09_carina.png) | ![Orbital](captures/v2/22_orbital.png) |

| Morris-Thorne Wormhole (`EINSTEIN-ROSEN`) | Dyson Sphere (`Kardashev Type-II`) |
| :---: | :---: |
| ![Wormhole](captures/v2/07_wormhole.png) | ![Dyson](captures/v2/16_dyson.png) |

More renders in [`captures/v2/`](captures/v2/): `03_hyperion.png`, `13_kilonova.png`, `24_cycles.png`, `30_atp.png`, `32_caffeine.png`, and `33_dopamine.png`.

---

## Realms (33 Worlds)

- **COSMOS (24 worlds):** Relativistic Kerr black hole (`01 · GARGANTUA` — energy-conserving Velocity Verlet matching Schwarzschild `b_crit = 2.60 rₛ`), `18 · BINARY HORIZON`, `02 · PSR J0737` quadrupole GW grid, `03 · HYPERION` neon megacity, `06 · SOLARIS PRIME` braided coronal loops, `07 · EINSTEIN-ROSEN` wormhole, `09 · CARINA PILLARS`, `13 · KILONOVA`, `16 · DYSON SPHERE`, `22 · HYDROGEN |ψ|²`, `24 · CYCLES CORE` 6-bounce Monte Carlo path tracer, and more.
- **ASTRO (2 worlds, Blender 5.3.1):** `25 · ENDURANCE` (`16,836` tris) and `26 · JAMES WEBB` (`3,512` tris) with hardware `Depth32Float` Cook-Torrance GGX PBR, orbital exoplanet backdrop, Halton TAA, Dual-Kawase bloom, and AgX Punchy tone mapping.
- **BIO (3 worlds, real RCSB PDB X-ray structures):** `27 · GFP · 1EMA` (`42,492` tris, `1.9 Å`), `28 · B-DNA · 1BNA` (`16,128` tris, `1.9 Å`), and `29 · HEMO · 4HHB` (`58,504` tris, `1.74 Å`).
- **CHEM (4 worlds, PubChem descriptors & 3D conformers):** `30 · ATP · 5957` (`38,784` tris), `31 · FULLERENE C60 · 123591` (`21,768` tris — exact mathematical *I_h* cage because PubChem lacks a precomputed 3D conformer), `32 · CAFFEINE · 2519` (`19,800` tris), and `33 · DOPAMINE · 681` (`18,104` tris).

## Highlights

- **Exact GR Black Hole Raytracing:** Replaced velocity renormalization with symplectic Velocity Verlet and expanded step budgets (`140`/`144` at default quality) so lensed arches wrap smoothly with zero step-exhaustion cutoffs.
- **Cinema Analog Audio Engine (`src/audio.rs`):** Evolving 4-chord progressions per mood, pure-sine sub + detuned warm triangle/sine chorus pads, 2-pole resonant Chamberlin SVF (`12 dB/oct`), Freeverb-style stereo cathedral reverb (`4` damped combs + `2` allpasses per ear), click-free glass-celesta arpeggios, pink nebula bed, bandpass warp whoosh, probe ping, 6-track step sequencer, DC blocker, soft `tanh` limiter, and automatic Windows stream-config reconnect.
- **Verified Science Dossier (`data/science_dossier.json`):** Surfaced live in the HUD **`SCI`** tab with PDB resolution/citations, PubChem molecular formulas/MW/TPSA/XLogP, and 7 arXiv preprints.

---

## Quick Start (Prebuilt Release)

1. Download **`horizon-zero-v2-windows-x64.zip`** (Intel/AMD 64-bit) or **`horizon-zero-v2-windows-arm64.zip`** (Windows on ARM) from [**Releases → `v2.0.0`**](https://github.com/SuzalSharma/horizon-zero/releases/tag/v2.0.0) (or `v1.0.0` for the original Rust + HTML/WebGL2 build).
2. Extract anywhere and double-click **`run.bat`**.

## Build From Source

Requires Rust (stable) and a GPU supporting DX12 or Vulkan (`wgpu 30`):

```powershell
cargo build --release
.\target\release\horizon-zero-v2.exe
```

Headless GPU verification across any subset of worlds:

```powershell
.\target\release\horizon-zero-v2.exe --headless-test captures\v2 --res 1280x720 --only gargantua,binary_bh,jwst,endurance,dna,gfp --frames 8
```

Regenerate science `.hzmesh` assets and `data/science_dossier.json`:

```powershell
uv run --with numpy python .\scripts\build_science_meshes.py
```

---

## Repository Layout

- `src/` — Rust engine (`wgpu 30`, `winit`, `egui`, `cpal`), physics RK4 probe sim, audio synth, dossier loader, HUD
- `shaders/` — WGSL scene shaders, `mesh_pbr.wgsl`, `common.wgsl`, `post.wgsl` (AgX Punchy + bloom + TAA + anamorphic flare)
- `assets/` — Blender 5.3.1 scenes (`.blend`), exports (`.glb`), Cycles reference renders, and all 9 `.hzmesh` PBR meshes (`235,928` tris total)
- `data/` — Verified RCSB PDB metadata, PubChem descriptors & 3D conformers, arXiv search JSONs, merged `science_dossier.json`
- `scripts/` — `build_science_meshes.py` and world-patching helper
- `captures/v2/` — 1280×720 DX12 showcase renders
- `v1/` — Complete preserved v1 (`v1/rust/` and `v1/web/` HTML/WebGL2)

---

## Scientific Data Sources & License Notices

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
