# Cosmic Texture Pack Attribution

All planetary, lunar, solar, ring, and Milky Way equirectangular textures in this folder are sourced from **Solar System Scope** (based on NASA imagery and elevation data), mirrored via Wikimedia Commons (`Category:Solar_System_Scope`), and licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)**.

- **Author / Source**: Solar System Scope — https://www.solarsystemscope.com/textures/
- **License**: CC BY 4.0 — https://creativecommons.org/licenses/by/4.0/
- **Files**: `milkyway.jpg` (8K), `earth_day.jpg` (8K), `earth_clouds.jpg` (8K), `earth_night.jpg` (2K), `earth_normal.jpg`, `earth_spec.jpg`, `sun.jpg` (2K), `mercury.jpg` (2K), `venus.jpg` (2K), `mars.jpg` (2K), `jupiter.jpg` (2K), `saturn.jpg` (2K), `saturn_ring.png` (2K), `uranus.jpg` (2K), `neptune.jpg` (2K), `moon.jpg` (2K).
- **Changes**: High-resolution maps are decoded to RGBA8 with gamma-correct box-filtered GPU mipmaps at runtime; Earth normal and specular maps are packed into `RG` (normal XY) + `B` (ocean specular mask); Mercury, Venus, Uranus, and Neptune are packed into a 2048×1024 2×2 `t_outer_planets` atlas. Combined with real-time Rayleigh/Mie atmospheric scattering, city-light terminators, cloud-shadow projection, mutual ring shadows, and polar hexagon / aurora shaders in WGSL.
