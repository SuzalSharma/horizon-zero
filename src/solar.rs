//! Shared NASA JPL Keplerian ephemeris + 46 named moons catalog (55 clickable bodies total!)
//! Mirrored verbatim in `shaders/scenes/scene_solar_system.wgsl`.
//! Covers 100% of Earth's & Mars's moons, all rounded hydrostatic moons in the Solar System,
//! iconic ring shepherds, and notable irregular/retrograde outer moons.

pub const PRIMARY_COUNT: usize = 9;
pub const BODY_COUNT: usize = 55; // Sun + 8 planets + 46 named moons

#[derive(Clone, Copy, Debug)]
pub struct BodyFact {
    pub name: &'static str,
    pub short: &'static str,
    pub category: &'static str,
    pub parent: Option<usize>,
    pub accent: [u8; 3],
    pub diameter_km: &'static str,
    pub mass: &'static str,
    pub distance: &'static str,
    pub orbit_period: &'static str,
    pub spin_tilt: &'static str,
    pub gravity: &'static str,
    pub temperature: &'static str,
    pub summary: &'static str,
}

#[derive(Clone, Copy, Debug)]
pub struct MoonOrb {
    pub parent: usize,
    /// `0` = parent's primary equatorial plane, `1` = inclined/retrograde outer plane.
    pub plane: u8,
    pub dist_r: f32,
    pub rad_r: f32,
    pub speed: f32,
    pub phase: f32,
    pub min_r: f32,
}

/// Exact orbital specs matching `scene_solar_system.wgsl` (indices `10..55`).
/// (Earth's Moon = index `9` is handled separately for true `5.145°` plane & eclipse scale.)
pub const MOONS_10_TO_54: [MoonOrb; 45] = [
    // Mars (4): Phobos (10), Deimos (11)
    MoonOrb { parent: 4, plane: 0, dist_r: 2.76,  rad_r: 0.082,  speed:  1.45,   phase: 0.80, min_r: 0.0050 },
    MoonOrb { parent: 4, plane: 0, dist_r: 6.92,  rad_r: 0.056,  speed:  0.365,  phase: 3.25, min_r: 0.0036 },
    // Jupiter (5): inner 4 (12..15) + Galilean 4 (16..19) + outer irregular 4 (20..23)
    MoonOrb { parent: 5, plane: 0, dist_r: 1.79,  rad_r: 0.0048, speed:  0.440,  phase: 0.20, min_r: 0.0065 },
    MoonOrb { parent: 5, plane: 0, dist_r: 1.81,  rad_r: 0.0040, speed:  0.432,  phase: 2.75, min_r: 0.0055 },
    MoonOrb { parent: 5, plane: 0, dist_r: 2.54,  rad_r: 0.0085, speed:  0.340,  phase: 4.10, min_r: 0.0110 },
    MoonOrb { parent: 5, plane: 0, dist_r: 3.11,  rad_r: 0.0068, speed:  0.295,  phase: 1.55, min_r: 0.0090 },
    MoonOrb { parent: 5, plane: 0, dist_r: 5.905, rad_r: 0.0261, speed:  0.220,  phase: 0.65, min_r: 0.0200 },
    MoonOrb { parent: 5, plane: 0, dist_r: 9.397, rad_r: 0.0223, speed:  0.1096, phase: 2.45, min_r: 0.0180 },
    MoonOrb { parent: 5, plane: 0, dist_r: 14.99, rad_r: 0.0377, speed:  0.0543, phase: 4.65, min_r: 0.0240 },
    MoonOrb { parent: 5, plane: 0, dist_r: 26.33, rad_r: 0.0345, speed:  0.0233, phase: 1.15, min_r: 0.0220 },
    MoonOrb { parent: 5, plane: 1, dist_r: 31.0,  rad_r: 0.0055, speed:  0.015,  phase: 0.90, min_r: 0.0110 },
    MoonOrb { parent: 5, plane: 1, dist_r: 34.0,  rad_r: 0.0105, speed:  0.013,  phase: 3.60, min_r: 0.0160 },
    MoonOrb { parent: 5, plane: 1, dist_r: 36.8,  rad_r: 0.0075, speed:  0.011,  phase: 5.10, min_r: 0.0130 },
    MoonOrb { parent: 5, plane: 1, dist_r: 41.0,  rad_r: 0.0065, speed: -0.009,  phase: 2.15, min_r: 0.0120 },
    // Saturn (6): shepherds 5 (24..28) + classical/rounded 7 + Hyperion + Iapetus (29..36) + Phoebe (37)
    MoonOrb { parent: 6, plane: 0, dist_r: 2.22,  rad_r: 0.0042, speed:  0.85,   phase: 0.40, min_r: 0.0055 },
    MoonOrb { parent: 6, plane: 0, dist_r: 2.31,  rad_r: 0.0052, speed:  0.81,   phase: 2.05, min_r: 0.0060 },
    MoonOrb { parent: 6, plane: 0, dist_r: 2.35,  rad_r: 0.0048, speed:  0.79,   phase: 4.70, min_r: 0.0058 },
    MoonOrb { parent: 6, plane: 0, dist_r: 2.51,  rad_r: 0.0055, speed:  0.74,   phase: 1.25, min_r: 0.0065 },
    MoonOrb { parent: 6, plane: 0, dist_r: 2.51,  rad_r: 0.0068, speed:  0.74,   phase: 4.39, min_r: 0.0075 },
    MoonOrb { parent: 6, plane: 0, dist_r: 3.08,  rad_r: 0.0078, speed:  0.69,   phase: 5.10, min_r: 0.0090 },
    MoonOrb { parent: 6, plane: 0, dist_r: 3.95,  rad_r: 0.0085, speed:  0.640,  phase: 3.20, min_r: 0.0100 },
    MoonOrb { parent: 6, plane: 0, dist_r: 4.89,  rad_r: 0.0108, speed:  0.465,  phase: 1.05, min_r: 0.0120 },
    MoonOrb { parent: 6, plane: 0, dist_r: 6.26,  rad_r: 0.0112, speed:  0.321,  phase: 4.25, min_r: 0.0125 },
    MoonOrb { parent: 6, plane: 0, dist_r: 8.74,  rad_r: 0.0131, speed:  0.194,  phase: 2.15, min_r: 0.0150 },
    MoonOrb { parent: 6, plane: 0, dist_r: 20.27, rad_r: 0.0442, speed:  0.055,  phase: 0.62, min_r: 0.0280 },
    MoonOrb { parent: 6, plane: 0, dist_r: 24.55, rad_r: 0.0082, speed:  0.041,  phase: 3.90, min_r: 0.0110 },
    MoonOrb { parent: 6, plane: 0, dist_r: 31.2,  rad_r: 0.0135, speed:  0.018,  phase: 5.45, min_r: 0.0160 },
    MoonOrb { parent: 6, plane: 1, dist_r: 36.5,  rad_r: 0.0078, speed: -0.014,  phase: 1.75, min_r: 0.0120 },
    // Uranus (7): inner 3 (38..40) + ALL 5 major spherical (41..45) + Sycorax (46)
    MoonOrb { parent: 7, plane: 0, dist_r: 2.52,  rad_r: 0.0085, speed:  0.42,   phase: 0.55, min_r: 0.0060 },
    MoonOrb { parent: 7, plane: 0, dist_r: 2.58,  rad_r: 0.0098, speed:  0.40,   phase: 3.30, min_r: 0.0068 },
    MoonOrb { parent: 7, plane: 0, dist_r: 3.36,  rad_r: 0.0108, speed:  0.32,   phase: 1.80, min_r: 0.0075 },
    MoonOrb { parent: 7, plane: 0, dist_r: 5.08,  rad_r: 0.0140, speed:  0.24,   phase: 4.45, min_r: 0.0095 },
    MoonOrb { parent: 7, plane: 0, dist_r: 7.47,  rad_r: 0.0228, speed:  0.195,  phase: 2.10, min_r: 0.0125 },
    MoonOrb { parent: 7, plane: 0, dist_r: 10.40, rad_r: 0.0230, speed:  0.165,  phase: 5.20, min_r: 0.0125 },
    MoonOrb { parent: 7, plane: 0, dist_r: 17.0,  rad_r: 0.0310, speed:  0.140,  phase: 1.10, min_r: 0.0155 },
    MoonOrb { parent: 7, plane: 0, dist_r: 22.8,  rad_r: 0.0300, speed:  0.0904, phase: 3.85, min_r: 0.0150 },
    MoonOrb { parent: 7, plane: 1, dist_r: 31.0,  rad_r: 0.0125, speed: -0.045,  phase: 0.25, min_r: 0.0090 },
    // Neptune (8): inner 5 (47..51) + Triton (52) + Nereid (53) + Halimede (54)
    MoonOrb { parent: 8, plane: 0, dist_r: 2.02,  rad_r: 0.0088, speed:  0.48,   phase: 0.30, min_r: 0.0058 },
    MoonOrb { parent: 8, plane: 0, dist_r: 2.12,  rad_r: 0.0098, speed:  0.45,   phase: 2.50, min_r: 0.0065 },
    MoonOrb { parent: 8, plane: 0, dist_r: 2.50,  rad_r: 0.0105, speed:  0.39,   phase: 4.80, min_r: 0.0070 },
    MoonOrb { parent: 8, plane: 0, dist_r: 2.97,  rad_r: 0.0112, speed:  0.33,   phase: 1.40, min_r: 0.0075 },
    MoonOrb { parent: 8, plane: 0, dist_r: 4.75,  rad_r: 0.0165, speed:  0.24,   phase: 3.60, min_r: 0.0100 },
    MoonOrb { parent: 8, plane: 1, dist_r: 14.3,  rad_r: 0.0550, speed: -0.18,   phase: 0.75, min_r: 0.0265 },
    MoonOrb { parent: 8, plane: 1, dist_r: 24.5,  rad_r: 0.0155, speed:  0.055,  phase: 5.10, min_r: 0.0105 },
    MoonOrb { parent: 8, plane: 1, dist_r: 31.0,  rad_r: 0.0110, speed: -0.038,  phase: 1.95, min_r: 0.0085 },
];

pub const BODY_FACTS: [BodyFact; BODY_COUNT] = [
    // 0..=8: Sun + 8 Planets
    BodyFact { name: "SUN", short: "SUN", category: "G2V Star · Active Corona & Loops", parent: None, accent: [255, 198, 96], diameter_km: "1,392,700 km (109 R⊕)", mass: "1.989 × 10³⁰ kg", distance: "0.00 AU (Origin)", orbit_period: "~230 Myr (Galactic)", spin_tilt: "25.05 d · 7.25°", gravity: "274.0 m/s² (27.9 g)", temperature: "5,778 K photo.", summary: "Merged SDO photosphere with active sunspot umbra/penumbra groups, faculae, H-alpha spicules, and braided magnetic prominence loops." },
    BodyFact { name: "MERCURY", short: "MERC", category: "Terrestrial Planet · 0 Moons", parent: None, accent: [194, 188, 178], diameter_km: "4,879 km (0.38 R⊕)", mass: "3.30 × 10²³ kg", distance: "0.39 AU (57.9M km)", orbit_period: "87.97 d · e=0.2056 · i=7.00°", spin_tilt: "58.65 d · 0.03°", gravity: "3.70 m/s² (0.38 g)", temperature: "100–700 K", summary: "Innermost rocky world with an iron core occupying ~85% of its radius and no natural satellites." },
    BodyFact { name: "VENUS", short: "VENUS", category: "Terrestrial Planet · 0 Moons", parent: None, accent: [244, 200, 128], diameter_km: "12,104 km (0.95 R⊕)", mass: "4.87 × 10²⁴ kg", distance: "0.72 AU (108.2M km)", orbit_period: "224.70 d · e=0.0067 · i=3.39°", spin_tilt: "−243.0 d · 177.4° retro.", gravity: "8.87 m/s² (0.90 g)", temperature: "737 K (92 bar CO₂)", summary: "Runaway greenhouse world rotating backward under dense sulfuric-acid cloud decks; has no natural satellites." },
    BodyFact { name: "EARTH", short: "EARTH", category: "Ocean World · 1 Moon", parent: None, accent: [82, 184, 255], diameter_km: "12,742 km (1.00 R⊕)", mass: "5.97 × 10²⁴ kg", distance: "1.00 AU (149.6M km)", orbit_period: "365.25 d · e=0.0167 · i=0.00°", spin_tilt: "23 h 56 m · 23.44°", gravity: "9.81 m/s² (1.00 g)", temperature: "288 K mean", summary: "Liquid-water ocean planet shielded by a dipole magnetosphere, accompanied by its large Moon driving tides and eclipses." },
    BodyFact { name: "MARS", short: "MARS", category: "Terrestrial Planet · 2 Moons", parent: None, accent: [242, 122, 82], diameter_km: "6,779 km (0.53 R⊕)", mass: "6.42 × 10²³ kg", distance: "1.52 AU (227.9M km)", orbit_period: "686.98 d · e=0.0934 · i=1.85°", spin_tilt: "24 h 37 m · 25.19°", gravity: "3.72 m/s² (0.38 g)", temperature: "210 K mean", summary: "Red planet home to Olympus Mons and Valles Marineris, orbited by 100% of its moons here: Phobos and Deimos." },
    BodyFact { name: "JUPITER", short: "JUP", category: "Gas Giant · 12 Named Moons Shown", parent: None, accent: [234, 168, 114], diameter_km: "139,820 km (11.2 R⊕)", mass: "1.90 × 10²⁷ kg (318 M⊕)", distance: "5.20 AU (778.5M km)", orbit_period: "11.86 yr · e=0.0489 · i=1.30°", spin_tilt: "9 h 55 m · 3.13° · f=0.065", gravity: "24.79 m/s² (2.53 g)", temperature: "165 K (1 bar)", summary: "Oblate king of planets (R_p=0.935 R_eq) with the Great Red Spot, faint gossamer ring, and 12 inner, Galilean, and irregular moons modeled (95 confirmed total)." },
    BodyFact { name: "SATURN", short: "SAT", category: "Ringed Giant · 14 Named Moons Shown", parent: None, accent: [242, 208, 138], diameter_km: "116,460 km (9.45 R⊕)", mass: "5.68 × 10²⁶ kg (95 M⊕)", distance: "9.58 AU (1.43B km)", orbit_period: "29.45 yr · e=0.0565 · i=2.49°", spin_tilt: "10 h 33 m · 26.73° · f=0.098", gravity: "10.44 m/s² (1.07 g)", temperature: "134 K (1 bar)", summary: "26.73° oblate giant with 8K C–A rings, polar hexagon vortex, and 14 ring-shepherd, classical rounded, Hyperion, Iapetus, and retrograde Phoebe moons modeled." },
    BodyFact { name: "URANUS", short: "URA", category: "Ice Giant · 9 Named Moons Shown", parent: None, accent: [112, 224, 242], diameter_km: "50,724 km (4.01 R⊕)", mass: "8.68 × 10²⁵ kg (14.5 M⊕)", distance: "19.22 AU (2.87B km)", orbit_period: "84.02 yr · e=0.0457 · i=0.77°", spin_tilt: "−17 h 14 m · 97.77° retro.", gravity: "8.69 m/s² (0.89 g)", temperature: "76 K (1 bar)", summary: "Sideways ice giant with crisp icy ringlets, all 5 major spherical moons (Miranda–Oberon), 3 inner moons, and retrograde outer Sycorax." },
    BodyFact { name: "NEPTUNE", short: "NEP", category: "Ice Giant · 8 Named Moons Shown", parent: None, accent: [84, 148, 255], diameter_km: "49,244 km (3.88 R⊕)", mass: "1.02 × 10²⁶ kg (17.1 M⊕)", distance: "30.05 AU (4.50B km)", orbit_period: "164.8 yr · e=0.0113 · i=1.77°", spin_tilt: "16 h 6 m · 28.32°", gravity: "11.15 m/s² (1.14 g)", temperature: "72 K (1 bar)", summary: "Supersonic-wind ice giant orbited by 5 inner moons, giant retrograde Triton, eccentric Nereid, and distant retrograde Halimede." },
    // 9: Earth Moon
    BodyFact { name: "MOON (LUNA)", short: "MOON", category: "Natural Satellite · Earth", parent: Some(3), accent: [212, 214, 220], diameter_km: "3,474 km (0.273 R⊕)", mass: "7.34 × 10²² kg", distance: "384,400 km from Earth", orbit_period: "27.32 d · i=5.145°", spin_tilt: "Tidally locked · 6.68°", gravity: "1.62 m/s²", temperature: "100–390 K", summary: "Stabilizes Earth's axial tilt and produces total solar & copper-red lunar eclipses." },
    // 10..11: Mars
    BodyFact { name: "PHOBOS", short: "PHOBOS", category: "Natural Satellite · Mars", parent: Some(4), accent: [188, 168, 152], diameter_km: "22.5 km", mass: "1.07 × 10¹⁶ kg", distance: "2.76 Rₘ (9,376 km)", orbit_period: "7 h 39 m", spin_tilt: "Tidally locked", gravity: "0.0057 m/s²", temperature: "233 K", summary: "Orbits Mars faster than Mars rotates, rising in the west twice per Martian day." },
    BodyFact { name: "DEIMOS", short: "DEIMOS", category: "Natural Satellite · Mars", parent: Some(4), accent: [204, 186, 166], diameter_km: "12.4 km", mass: "1.48 × 10¹⁵ kg", distance: "6.92 Rₘ (23,463 km)", orbit_period: "30 h 18 m", spin_tilt: "Tidally locked", gravity: "0.0030 m/s²", temperature: "233 K", summary: "Small regolith-blanketed outer moon of Mars slowly spiraling outward." },
    // 12..23: Jupiter (12 moons)
    BodyFact { name: "METIS", short: "METIS", category: "Inner Ring Moon · Jupiter", parent: Some(5), accent: [176, 158, 138], diameter_km: "43 km", mass: "3.6 × 10¹⁶ kg", distance: "1.79 Rⱼ (128,000 km)", orbit_period: "7 h 04 m", spin_tilt: "Tidally locked", gravity: "0.005 m/s²", temperature: "123 K", summary: "Innermost known moon of Jupiter, orbiting inside the main ring and feeding it dust." },
    BodyFact { name: "ADRASTEA", short: "ADRAST", category: "Inner Ring Moon · Jupiter", parent: Some(5), accent: [168, 152, 136], diameter_km: "16.4 km", mass: "2.0 × 10¹⁵ kg", distance: "1.81 Rⱼ (129,000 km)", orbit_period: "7 h 09 m", spin_tilt: "Tidally locked", gravity: "0.002 m/s²", temperature: "122 K", summary: "Tiny ring moon orbiting at the crisp outer boundary of Jupiter's main dust ring." },
    BodyFact { name: "AMALTHEA", short: "AMALTH", category: "Inner Moon · Jupiter", parent: Some(5), accent: [212, 128, 96], diameter_km: "167 km", mass: "2.08 × 10¹⁸ kg", distance: "2.54 Rⱼ (181,400 km)", orbit_period: "11 h 57 m", spin_tilt: "Tidally locked", gravity: "0.020 m/s²", temperature: "120 K", summary: "Reddish potato-shaped moon radiating more heat than it receives from sunlight." },
    BodyFact { name: "THEBE", short: "THEBE", category: "Inner Moon · Jupiter", parent: Some(5), accent: [192, 146, 118], diameter_km: "98.6 km", mass: "4.3 × 10¹⁷ kg", distance: "3.11 Rⱼ (221,900 km)", orbit_period: "16 h 11 m", spin_tilt: "Tidally locked", gravity: "0.04 m/s²", temperature: "124 K", summary: "Outermost inner Jovian moon whose ejecta feeds the Thebe gossamer ring." },
    BodyFact { name: "IO", short: "IO", category: "Galilean Moon · Jupiter", parent: Some(5), accent: [244, 212, 92], diameter_km: "3,643 km", mass: "8.93 × 10²² kg", distance: "5.91 Rⱼ (421,700 km)", orbit_period: "1.769 d (4:2:1)", spin_tilt: "Locked · 0.05°", gravity: "1.80 m/s²", temperature: "110 K · 1,600 K lava", summary: "Most volcanically active body in the Solar System, driven by Laplace tidal heating." },
    BodyFact { name: "EUROPA", short: "EUROPA", category: "Galilean Moon · Jupiter", parent: Some(5), accent: [176, 212, 245], diameter_km: "3,122 km", mass: "4.80 × 10²² kg", distance: "9.40 Rⱼ (671,100 km)", orbit_period: "3.551 d (2× Io)", spin_tilt: "Locked · 0.47°", gravity: "1.31 m/s²", temperature: "102 K", summary: "Cracked water-ice crust hiding a ~100 km deep global subsurface saltwater ocean." },
    BodyFact { name: "GANYMEDE", short: "GANYM", category: "Galilean Moon · Jupiter", parent: Some(5), accent: [204, 198, 184], diameter_km: "5,268 km", mass: "1.48 × 10²³ kg", distance: "14.99 Rⱼ (1.07M km)", orbit_period: "7.155 d (4× Io)", spin_tilt: "Locked · 0.20°", gravity: "1.43 m/s²", temperature: "110 K", summary: "Largest moon in the Solar System — bigger than Mercury — with its own magnetosphere." },
    BodyFact { name: "CALLISTO", short: "CALLI", category: "Galilean Moon · Jupiter", parent: Some(5), accent: [158, 148, 140], diameter_km: "4,821 km", mass: "1.08 × 10²³ kg", distance: "26.33 Rⱼ (1.88M km)", orbit_period: "16.689 d", spin_tilt: "Locked · 0.19°", gravity: "1.24 m/s²", temperature: "134 K", summary: "Ancient, heavily cratered moon outside Jupiter's fiercest radiation belts." },
    BodyFact { name: "LEDA", short: "LEDA", category: "Irregular Moon · Jupiter", parent: Some(5), accent: [156, 152, 148], diameter_km: "21.5 km", mass: "1.1 × 10¹⁶ kg", distance: "11.16M km (156 Rⱼ*)", orbit_period: "240.9 d · i=27.5°", spin_tilt: "Irregular", gravity: "0.004 m/s²", temperature: "124 K", summary: "Smallest member of the prograde Himalia irregular group (*outer orbit compressed for viewability)." },
    BodyFact { name: "HIMALIA", short: "HIMAL", category: "Irregular Moon · Jupiter", parent: Some(5), accent: [172, 166, 156], diameter_km: "139.6 km", mass: "4.2 × 10¹⁸ kg", distance: "11.46M km (160 Rⱼ*)", orbit_period: "250.6 d · i=27.5°", spin_tilt: "7.8 h", gravity: "0.062 m/s²", temperature: "124 K", summary: "Largest irregular moon of Jupiter, leader of the prograde Himalia family (*compressed)." },
    BodyFact { name: "ELARA", short: "ELARA", category: "Irregular Moon · Jupiter", parent: Some(5), accent: [164, 156, 148], diameter_km: "80 km", mass: "8.7 × 10¹⁷ kg", distance: "11.74M km (164 Rⱼ*)", orbit_period: "259.6 d · i=26.6°", spin_tilt: "12 h", gravity: "0.031 m/s²", temperature: "124 K", summary: "Dark C-type Himalia-group irregular moon orbiting inclined to Jupiter's equator (*compressed)." },
    BodyFact { name: "PASIPHAE", short: "PASIP", category: "Retrograde Moon · Jupiter", parent: Some(5), accent: [148, 140, 138], diameter_km: "58 km", mass: "3.0 × 10¹⁷ kg", distance: "23.62M km (330 Rⱼ*)", orbit_period: "−743.6 d retro.", spin_tilt: "Irregular", gravity: "0.022 m/s²", temperature: "124 K", summary: "Namesake of Jupiter's largest retrograde irregular group (*compressed for viewability)." },
    // 24..37: Saturn (14 moons)
    BodyFact { name: "PAN", short: "PAN", category: "Ring Shepherd · Saturn", parent: Some(6), accent: [224, 212, 192], diameter_km: "28 km", mass: "4.95 × 10¹⁵ kg", distance: "2.22 Rₛ (133,584 km)", orbit_period: "13 h 48 m", spin_tilt: "Locked", gravity: "0.001 m/s²", temperature: "78 K", summary: "Walnut-shaped moon carving and maintaining the Encke Gap inside Saturn's A-ring." },
    BodyFact { name: "PROMETHEUS", short: "PROMET", category: "F-Ring Shepherd · Saturn", parent: Some(6), accent: [216, 206, 194], diameter_km: "86 km", mass: "1.6 × 10¹⁷ kg", distance: "2.31 Rₛ (139,380 km)", orbit_period: "14 h 43 m", spin_tilt: "Locked", gravity: "0.004 m/s²", temperature: "74 K", summary: "Inner F-ring shepherd pulling periodic streamer channels out of Saturn's narrow F-ring." },
    BodyFact { name: "PANDORA", short: "PANDOR", category: "F-Ring Shepherd · Saturn", parent: Some(6), accent: [212, 204, 196], diameter_km: "81 km", mass: "1.37 × 10¹⁷ kg", distance: "2.35 Rₛ (141,720 km)", orbit_period: "15 h 05 m", spin_tilt: "Locked", gravity: "0.003 m/s²", temperature: "78 K", summary: "Outer F-ring shepherd moon coated in fine bright icy ring dust." },
    BodyFact { name: "EPIMETHEUS", short: "EPIMET", category: "Co-Orbital Moon · Saturn", parent: Some(6), accent: [204, 196, 186], diameter_km: "116 km", mass: "5.27 × 10¹⁷ kg", distance: "2.51 Rₛ (151,410 km)", orbit_period: "16 h 39 m", spin_tilt: "Locked", gravity: "0.008 m/s²", temperature: "78 K", summary: "Shares Saturn's orbit with Janus; the pair gravitationally swap lanes every 4 years." },
    BodyFact { name: "JANUS", short: "JANUS", category: "Co-Orbital Moon · Saturn", parent: Some(6), accent: [210, 202, 190], diameter_km: "179 km", mass: "1.90 × 10¹⁸ kg", distance: "2.51 Rₛ (151,460 km)", orbit_period: "16 h 40 m", spin_tilt: "Locked", gravity: "0.014 m/s²", temperature: "76 K", summary: "Larger co-orbital partner of Epimetheus, orbiting just outside Saturn's main rings." },
    BodyFact { name: "MIMAS", short: "MIMAS", category: "Rounded Moon · Saturn", parent: Some(6), accent: [212, 218, 228], diameter_km: "396 km", mass: "3.75 × 10¹⁹ kg", distance: "3.08 Rₛ (185,539 km)", orbit_period: "22 h 37 m", spin_tilt: "Locked", gravity: "0.064 m/s²", temperature: "64 K", summary: "Smallest known gravitationally rounded moon; hosts giant crater Herschel and shapes the Cassini Division." },
    BodyFact { name: "ENCELADUS", short: "ENCEL", category: "Ocean Moon · Saturn", parent: Some(6), accent: [186, 226, 255], diameter_km: "504 km", mass: "1.08 × 10²⁰ kg", distance: "3.95 Rₛ (238,042 km)", orbit_period: "1.370 d (11.6× Titan)", spin_tilt: "Locked", gravity: "0.113 m/s²", temperature: "75 K", summary: "High-albedo icy world erupting hydrothermal cryo-plumes that feed Saturn's E-ring." },
    BodyFact { name: "TETHYS", short: "TETHYS", category: "Rounded Moon · Saturn", parent: Some(6), accent: [218, 226, 236], diameter_km: "1,062 km", mass: "6.17 × 10²⁰ kg", distance: "4.89 Rₛ (294,619 km)", orbit_period: "1.888 d", spin_tilt: "Locked", gravity: "0.146 m/s²", temperature: "86 K", summary: "Pure water-ice moon bisected by the 2,000 km canyon Ithaca Chasma." },
    BodyFact { name: "DIONE", short: "DIONE", category: "Rounded Moon · Saturn", parent: Some(6), accent: [208, 214, 226], diameter_km: "1,123 km", mass: "1.10 × 10²¹ kg", distance: "6.26 Rₛ (377,396 km)", orbit_period: "2.737 d", spin_tilt: "Locked", gravity: "0.232 m/s²", temperature: "87 K", summary: "Marked by bright icy tectonic fracture cliffs and a likely deep subsurface ocean." },
    BodyFact { name: "RHEA", short: "RHEA", category: "Rounded Moon · Saturn", parent: Some(6), accent: [198, 206, 224], diameter_km: "1,528 km", mass: "2.31 × 10²¹ kg", distance: "8.74 Rₛ (527,108 km)", orbit_period: "4.518 d (3.5× Titan)", spin_tilt: "Locked", gravity: "0.264 m/s²", temperature: "76 K", summary: "Saturn's second-largest moon, ~75% water ice with bright wispy tectonic fractures." },
    BodyFact { name: "TITAN", short: "TITAN", category: "Atmosphere Moon · Saturn", parent: Some(6), accent: [248, 178, 92], diameter_km: "5,150 km", mass: "1.35 × 10²³ kg", distance: "20.27 Rₛ (1.22M km)", orbit_period: "15.945 d", spin_tilt: "Locked · 1.45 bar N₂", gravity: "1.35 m/s²", temperature: "94 K", summary: "Dense nitrogen haze hiding liquid methane/ethane rain, rivers, lakes, and seas." },
    BodyFact { name: "HYPERION", short: "HYPER", category: "Chaotic Moon · Saturn", parent: Some(6), accent: [192, 168, 146], diameter_km: "270 km", mass: "5.62 × 10¹⁸ kg", distance: "24.55 Rₛ (1.48M km)", orbit_period: "21.277 d (4:3 Titan)", spin_tilt: "Chaotic tumble", gravity: "0.02 m/s²", temperature: "93 K", summary: "Sponge-textured porous moon tumbling chaotically under Titan's resonant pull." },
    BodyFact { name: "IAPETUS", short: "IAPET", category: "Two-Tone Moon · Saturn", parent: Some(6), accent: [198, 190, 178], diameter_km: "1,469 km", mass: "1.81 × 10²¹ kg", distance: "3.56M km (59 Rₛ*)", orbit_period: "79.32 d · i=15.5°", spin_tilt: "Locked", gravity: "0.223 m/s²", temperature: "110 K", summary: "Iconic yin-yang moon with an equatorial ridge and dark leading hemisphere (*compressed)." },
    BodyFact { name: "PHOEBE", short: "PHOEBE", category: "Retrograde Moon · Saturn", parent: Some(6), accent: [152, 146, 142], diameter_km: "213 km", mass: "8.29 × 10¹⁸ kg", distance: "12.95M km (215 Rₛ*)", orbit_period: "−550.6 d retro.", spin_tilt: "9.3 h", gravity: "0.049 m/s²", temperature: "75 K", summary: "Captured Kuiper Belt world orbiting backward and feeding Saturn's giant Phoebe ring (*compressed)." },
    // 38..46: Uranus (9 moons)
    BodyFact { name: "JULIET", short: "JULIET", category: "Inner Moon · Uranus", parent: Some(7), accent: [162, 188, 206], diameter_km: "94 km", mass: "5.6 × 10¹⁷ kg", distance: "2.52 Rᵤ (64,358 km)", orbit_period: "11 h 50 m", spin_tilt: "Locked", gravity: "0.02 m/s²", temperature: "64 K", summary: "Inner Portia-group Uranian moon orbiting inside the 97.77° equatorial plane." },
    BodyFact { name: "PORTIA", short: "PORTIA", category: "Inner Moon · Uranus", parent: Some(7), accent: [168, 194, 212], diameter_km: "135 km", mass: "1.7 × 10¹⁸ kg", distance: "2.58 Rᵤ (66,097 km)", orbit_period: "12 h 19 m", spin_tilt: "Locked", gravity: "0.03 m/s²", temperature: "64 K", summary: "Largest member of the crowded inner Portia group of Uranian satellites." },
    BodyFact { name: "PUCK", short: "PUCK", category: "Inner Moon · Uranus", parent: Some(7), accent: [174, 198, 214], diameter_km: "162 km", mass: "2.9 × 10¹⁸ kg", distance: "3.36 Rᵤ (86,004 km)", orbit_period: "18 h 17 m", spin_tilt: "Locked", gravity: "0.028 m/s²", temperature: "64 K", summary: "Largest inner moon of Uranus, roughly spherical and darkly cratered." },
    BodyFact { name: "MIRANDA", short: "MIRAN", category: "Major Moon · Uranus", parent: Some(7), accent: [188, 216, 228], diameter_km: "472 km", mass: "6.4 × 10¹⁹ kg", distance: "5.08 Rᵤ (129,390 km)", orbit_period: "1.413 d", spin_tilt: "Locked", gravity: "0.079 m/s²", temperature: "60 K", summary: "Frankenstein moon scarred by Verona Rupes — a 20 km tall cliff, tallest in the Solar System." },
    BodyFact { name: "ARIEL", short: "ARIEL", category: "Major Moon · Uranus", parent: Some(7), accent: [198, 226, 238], diameter_km: "1,158 km", mass: "1.25 × 10²¹ kg", distance: "7.47 Rᵤ (191,020 km)", orbit_period: "2.520 d", spin_tilt: "Locked", gravity: "0.269 m/s²", temperature: "60 K", summary: "Brightest major moon of Uranus, laced with geologically young glacial canyons." },
    BodyFact { name: "UMBRIEL", short: "UMBRI", category: "Major Moon · Uranus", parent: Some(7), accent: [148, 166, 182], diameter_km: "1,169 km", mass: "1.28 × 10²¹ kg", distance: "10.40 Rᵤ (266,000 km)", orbit_period: "4.144 d", spin_tilt: "Locked", gravity: "0.234 m/s²", temperature: "75 K", summary: "Darkest major Uranian moon with ancient craters and the bright Wunda ring." },
    BodyFact { name: "TITANIA", short: "TITAN.", category: "Major Moon · Uranus", parent: Some(7), accent: [176, 220, 238], diameter_km: "1,578 km", mass: "3.40 × 10²¹ kg", distance: "17.0 Rᵤ (435,910 km)", orbit_period: "8.706 d", spin_tilt: "Locked", gravity: "0.379 m/s²", temperature: "70 K", summary: "Largest moon of Uranus, carved by the 1,500 km Messina Chasmata rift system." },
    BodyFact { name: "OBERON", short: "OBERON", category: "Major Moon · Uranus", parent: Some(7), accent: [164, 188, 212], diameter_km: "1,523 km", mass: "3.08 × 10²¹ kg", distance: "22.8 Rᵤ (583,520 km)", orbit_period: "13.463 d", spin_tilt: "Locked", gravity: "0.354 m/s²", temperature: "70 K", summary: "Outermost major Uranian moon with dark crater floors and towering icy peaks." },
    BodyFact { name: "SYCORAX", short: "SYCOR", category: "Retrograde Moon · Uranus", parent: Some(7), accent: [188, 164, 168], diameter_km: "157 km", mass: "2.3 × 10¹⁸ kg", distance: "12.18M km (476 Rᵤ*)", orbit_period: "−1,288 d retro.", spin_tilt: "6.9 h", gravity: "0.04 m/s²", temperature: "65 K", summary: "Largest irregular retrograde moon of Uranus, noticeably reddish (*compressed)." },
    // 47..54: Neptune (8 moons)
    BodyFact { name: "THALASSA", short: "THALA", category: "Inner Moon · Neptune", parent: Some(8), accent: [138, 178, 228], diameter_km: "82 km", mass: "3.5 × 10¹⁷ kg", distance: "2.02 Rₙ (50,075 km)", orbit_period: "7 h 28 m", spin_tilt: "Locked", gravity: "0.015 m/s²", temperature: "51 K", summary: "Disk-shaped inner Neptunian moon orbiting close to Neptune's Adams ring." },
    BodyFact { name: "DESPINA", short: "DESPI", category: "Inner Moon · Neptune", parent: Some(8), accent: [148, 184, 232], diameter_km: "150 km", mass: "2.1 × 10¹⁸ kg", distance: "2.12 Rₙ (52,526 km)", orbit_period: "8 h 02 m", spin_tilt: "Locked", gravity: "0.026 m/s²", temperature: "51 K", summary: "Heavily cratered inner moon shepherding Neptune's Le Verrier ring." },
    BodyFact { name: "GALATEA", short: "GALAT", category: "Inner Moon · Neptune", parent: Some(8), accent: [152, 188, 236], diameter_km: "176 km", mass: "2.1 × 10¹⁸ kg", distance: "2.50 Rₙ (61,953 km)", orbit_period: "10 h 18 m", spin_tilt: "Locked", gravity: "0.03 m/s²", temperature: "51 K", summary: "Resonantly confines the bright arcs inside Neptune's Adams ring." },
    BodyFact { name: "LARISSA", short: "LARIS", category: "Inner Moon · Neptune", parent: Some(8), accent: [162, 192, 228], diameter_km: "194 km", mass: "4.2 × 10¹⁸ kg", distance: "2.97 Rₙ (73,548 km)", orbit_period: "13 h 19 m", spin_tilt: "Locked", gravity: "0.03 m/s²", temperature: "51 K", summary: "Dark, heavily cratered inner moon slowly spiraling toward Neptune's Roche limit." },
    BodyFact { name: "PROTEUS", short: "PROTE", category: "Major Inner · Neptune", parent: Some(8), accent: [168, 184, 208], diameter_km: "420 km", mass: "4.4 × 10¹⁹ kg", distance: "4.75 Rₙ (117,647 km)", orbit_period: "26 h 54 m", spin_tilt: "Locked", gravity: "0.07 m/s²", temperature: "51 K", summary: "Largest prograde Neptunian moon — almost too massive to stay irregularly box-shaped." },
    BodyFact { name: "TRITON", short: "TRITON", category: "Retrograde Moon · Neptune", parent: Some(8), accent: [216, 182, 218], diameter_km: "2,707 km", mass: "2.14 × 10²² kg", distance: "14.3 Rₙ (354,759 km)", orbit_period: "−5.877 d retro.", spin_tilt: "Locked · 156.8°", gravity: "0.779 m/s²", temperature: "38 K", summary: "Captured Kuiper Belt world erupting 8 km nitrogen geysers across cantaloupe terrain." },
    BodyFact { name: "NEREID", short: "NEREID", category: "Eccentric Moon · Neptune", parent: Some(8), accent: [176, 198, 228], diameter_km: "340 km", mass: "3.1 × 10¹⁹ kg", distance: "5.51M km (223 Rₙ*)", orbit_period: "360.1 d · e=0.75", spin_tilt: "11.5 h", gravity: "0.071 m/s²", temperature: "50 K", summary: "One of the most eccentric moons in the Solar System (e=0.75) (*compressed)." },
    BodyFact { name: "HALIMEDE", short: "HALIM", category: "Retrograde Moon · Neptune", parent: Some(8), accent: [158, 166, 192], diameter_km: "62 km", mass: "1.6 × 10¹⁷ kg", distance: "16.61M km (672 Rₙ*)", orbit_period: "−1,879 d retro.", spin_tilt: "Irregular", gravity: "0.02 m/s²", temperature: "48 K", summary: "Distant retrograde moon likely chipped off Nereid in an ancient collision (*compressed)." },
];

const ECC: [f32; 8] = [0.2056, 0.0067, 0.0167, 0.0934, 0.0489, 0.0565, 0.0457, 0.0113];
const INC_DEG: [f32; 8] = [7.00, 3.39, 0.00, 1.85, 1.30, 2.49, 0.77, 1.77];
const NODE: [f32; 8] = [0.84, 1.34, 0.00, 0.86, 1.75, 1.98, 1.29, 2.30];
const P_PHASE: [f32; 8] = [0.42, 2.15, 0.92, 3.84, 1.25, 0.55, 2.35, 3.95];

const A_ORR: [f32; 8] = [2.85, 3.85, 5.15, 6.45, 9.15, 12.15, 14.85, 17.25];
const A_TRUE: [f32; 8] = [2.71, 5.06, 7.00, 10.67, 36.43, 67.08, 134.53, 210.77];

const O_SPEED: [f32; 8] = [1.55, 1.12, 0.82, 0.62, 0.34, 0.24, 0.17, 0.13];
const K_SPEED: [f32; 8] = [4.152, 1.625, 1.000, 0.531, 0.0843, 0.0339, 0.0119, 0.0061];

const ORR_RAD: [f32; 8] = [0.24, 0.36, 0.40, 0.28, 0.96, 0.80, 0.54, 0.52];
const TRUE_RAD: [f32; 8] = [0.048, 0.119, 0.125, 0.067, 1.401, 1.181, 0.501, 0.485];

#[inline] fn lerp(a: f32, b: f32, t: f32) -> f32 { a + (b - a) * t }
#[inline] fn cross3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
#[inline] fn norm3(v: [f32; 3]) -> [f32; 3] { let l = (v[0]*v[0]+v[1]*v[1]+v[2]*v[2]).sqrt().max(1e-6); [v[0]/l, v[1]/l, v[2]/l] }
#[inline] fn add3(a: [f32; 3], b: [f32; 3]) -> [f32; 3] { [a[0]+b[0], a[1]+b[1], a[2]+b[2]] }
#[inline] fn plane_offset(r: [f32; 3], f: [f32; 3], ang: f32, d: f32) -> [f32; 3] {
    let ca = ang.cos() * d; let sa = ang.sin() * d;
    [r[0]*ca + f[0]*sa, r[1]*ca + f[1]*sa, r[2]*ca + f[2]*sa]
}

fn kepler_pos(a_vis: f32, ecc: f32, inc_rad: f32, omega_node: f32, nu: f32) -> [f32; 3] {
    let r = a_vis * (1.0 - ecc * ecc) / (1.0 + ecc * nu.cos());
    let x_o = nu.cos() * r; let z_o = nu.sin() * r;
    let y_i = z_o * inc_rad.sin(); let z_i = z_o * inc_rad.cos();
    let cn = omega_node.cos(); let sn = omega_node.sin();
    [x_o * cn - z_i * sn, y_i, x_o * sn + z_i * cn]
}

/// Returns `(right, norm, fwd)` for planet `parent` (`4..=8`), `plane` (`0` eq, `1` outer/retro).
pub fn planet_frame(parent: usize, plane: u8) -> ([f32; 3], [f32; 3], [f32; 3]) {
    let (up, ref_v) = match (parent, plane) {
        (4, _) => { let tr = 25.19_f32.to_radians(); (norm3([0.0, tr.cos(), tr.sin()]), [0.0, 0.0, 1.0]) }
        (5, 0) => (norm3([0.0546, 0.9985, 0.0]), [0.0, 0.0, 1.0]),
        (5, _) => (norm3([0.46, 0.88, 0.12]), [0.0, 0.0, 1.0]),
        (6, 0) => (norm3([0.20, 0.893, 0.404]), [0.0, 0.0, 1.0]),
        (6, _) => (norm3([-0.26, 0.92, -0.29]), [0.0, 0.0, 1.0]),
        (7, 0) => (norm3([0.988, -0.135, 0.075]), [0.0, 1.0, 0.0]),
        (7, _) => (norm3([0.82, 0.48, -0.31]), [0.0, 1.0, 0.0]),
        (8, 0) => (norm3([0.16, 0.88, 0.44]), [0.0, 0.0, 1.0]),
        _      => (norm3([0.18, 0.918, -0.352]), [0.0, 0.0, 1.0]),
    };
    let right = if parent == 4 { [1.0, 0.0, 0.0] } else { norm3(cross3(ref_v, up)) };
    let fwd = cross3(up, right);
    (right, up, fwd)
}

pub fn body_pos_and_radius(idx: usize, world_time: f32, param_a: f32, param_b: f32) -> ([f32; 3], f32) {
    let true_scale = param_b;
    let orbit_spd = lerp(0.20, 2.20, param_a);
    let t = world_time;

    if idx == 0 || idx >= BODY_COUNT {
        return ([0.0, 0.0, 0.0], lerp(1.65, 1.50, true_scale));
    }
    if idx <= 8 {
        let i = idx - 1;
        let a_use = lerp(A_ORR[i], A_TRUE[i], true_scale);
        let spd = lerp(O_SPEED[i], K_SPEED[i] * 0.52, true_scale);
        let nu = P_PHASE[i] + t * spd * orbit_spd * 0.42;
        return (kepler_pos(a_use, ECC[i], INC_DEG[i].to_radians(), NODE[i], nu), lerp(ORR_RAD[i], TRUE_RAD[i], true_scale));
    }
    if idx == 9 {
        let (ep, er) = body_pos_and_radius(3, t, param_a, param_b);
        let mn = norm3([0.0, 0.0898_f32.cos(), 0.0898_f32.sin()]);
        let mr = [1.0, 0.0, 0.0];
        let mf = cross3(mn, mr);
        let m_orb = lerp(0.76, 0.52, true_scale);
        let m_ang = t * lerp(2.4, 6.9, true_scale) * orbit_spd * 0.42;
        let m_r = lerp(0.11, er * 0.273, true_scale);
        return (add3(ep, plane_offset(mr, mf, m_ang, m_orb)), m_r);
    }

    let m = MOONS_10_TO_54[idx - 10];
    let (pp, pr) = body_pos_and_radius(m.parent, t, param_a, param_b);
    let (right, _up, fwd) = planet_frame(m.parent, m.plane);
    let ang = m.phase + t * m.speed * orbit_spd;
    let rad = m.min_r.max(pr * m.rad_r);
    (add3(pp, plane_offset(right, fwd, ang, pr * m.dist_r)), rad)
}

pub fn ideal_focus_dist(idx: usize, radius: f32) -> f32 {
    match idx {
        0 => 5.4, // Hero close-up on the active Sun & braided coronal loops!
        1 => (radius * 5.2).max(0.18),
        2 => (radius * 4.8).max(0.35),
        3 => (radius * 6.4).max(0.55),
        4 => (radius * 6.2).max(0.30),
        5 => (radius * 6.2).max(4.5),
        6 => (radius * 7.6).max(5.5),
        7 => (radius * 6.8).max(2.6),
        8 => (radius * 5.8).max(2.2),
        9..=BODY_COUNT => (radius * 4.8).max(0.015),
        _ => 92.0,
    }
}

pub fn frame_moons_dist(idx: usize, param_b: f32) -> f32 {
    let parent = BODY_FACTS.get(idx).and_then(|b| b.parent).unwrap_or(idx);
    let r = body_pos_and_radius(parent, 0.0, 0.42, param_b).1;
    match parent {
        3 => 1.55,
        4 => r * 16.0,
        5 => r * 52.0,
        6 => r * 48.0,
        7 => r * 48.0,
        8 => r * 46.0,
        _ => 92.0,
    }
}

pub fn child_moons(idx: usize) -> &'static [usize] {
    match idx {
        3 => &[9],
        4 => &[10, 11],
        5 => &[12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23],
        6 => &[24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37],
        7 => &[38, 39, 40, 41, 42, 43, 44, 45, 46],
        8 => &[47, 48, 49, 50, 51, 52, 53, 54],
        _ => &[],
    }
}

pub fn sunlit_focus_angles(idx: usize, pos: [f32; 3]) -> (f32, f32) {
    if idx == 0 {
        return (-0.42, 0.22);
    }
    let sun_facing_yaw = (-pos[0]).atan2(-pos[2]);
    let yaw = sun_facing_yaw + 0.72;
    let pitch = match idx {
        6 => {
            let sn = norm3([0.20, 0.893, 0.404]);
            let cand_p = [0.46_f32, 0.76_f32, -0.34_f32, -0.52_f32];
            let mut best = 0.76_f32;
            let mut best_dot = -1.0_f32;
            for p in cand_p {
                let d = [p.cos() * yaw.sin(), p.sin(), p.cos() * yaw.cos()];
                let dt = (d[0] * sn[0] + d[1] * sn[1] + d[2] * sn[2]).abs();
                if dt >= 0.42 { best = p; break; }
                if dt > best_dot { best_dot = dt; best = p; }
            }
            best
        }
        7 => 0.24,
        5 => 0.16,
        _ => 0.20,
    };
    (yaw, pitch)
}

pub fn pick_body(ro: [f32; 3], rd: [f32; 3], world_time: f32, param_a: f32, param_b: f32) -> Option<(usize, f32)> {
    let mut best_idx: Option<usize> = None;
    let mut best_score = f32::INFINITY;
    let mut best_dist = f32::INFINITY;

    for i in 0..BODY_COUNT {
        let (c, r) = body_pos_and_radius(i, world_time, param_a, param_b);
        let oc = [c[0] - ro[0], c[1] - ro[1], c[2] - ro[2]];
        let proj = oc[0] * rd[0] + oc[1] * rd[1] + oc[2] * rd[2];
        if proj <= 0.002 { continue; }
        let px = oc[0] - rd[0] * proj;
        let py = oc[1] - rd[1] * proj;
        let pz = oc[2] - rd[2] * proj;
        let perp = (px * px + py * py + pz * pz).sqrt();
        let direct_r = r * 1.18;
        let pick_r = direct_r.max(proj * 0.018);
        if perp <= pick_r {
            let miss_pen = if perp <= direct_r { 0.0 } else { proj * 0.15 + perp };
            let score = proj + miss_pen;
            if score < best_score {
                best_score = score;
                best_idx = Some(i);
                best_dist = proj;
            }
        }
    }
    best_idx.map(|i| (i, best_dist))
}

pub fn format_scene_dist(dist: f32, true_scale: f32) -> String {
    if true_scale > 0.5 {
        let au = dist / 7.0;
        if au >= 0.25 {
            format!("{dist:.2} u  ({au:.2} AU eq.)")
        } else {
            let km = au * 149_597_870.0;
            if km >= 1_000_000.0 {
                format!("{dist:.3} u  ({:.2}M km eq.)", km / 1_000_000.0)
            } else {
                format!("{dist:.3} u  ({:.0}k km eq.)", km / 1_000.0)
            }
        }
    } else {
        format!("{dist:.2} u  (orrery)")
    }
}

pub fn body_subtitle(idx: usize) -> &'static str { BODY_FACTS.get(idx).map(|b| b.category).unwrap_or("") }
pub fn body_name(idx: usize) -> &'static str { BODY_FACTS.get(idx).map(|b| b.name).unwrap_or("SUN") }
pub fn body_short(idx: usize) -> &'static str { BODY_FACTS.get(idx).map(|b| b.short).unwrap_or("SUN") }
pub fn body_accent(idx: usize) -> [u8; 3] { BODY_FACTS.get(idx).map(|b| b.accent).unwrap_or([255, 198, 96]) }
