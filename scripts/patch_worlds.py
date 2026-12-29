import re
p = r"C:\Users\suraj\.gemini\antigravity\scratch\horizon-zero-v2\src\worlds.rs"
s = open(p, encoding="utf-8").read()

old_struct = "    pub audio_mood: &'static str,\n    pub director_path: [CamKey; 3],\n}"
new_struct = """    pub audio_mood: &'static str,
    pub bg_shader_idx: usize,
    pub realm: &'static str,
    pub mesh_key: Option<&'static str>,
    pub spin_axis: u32,
    pub sci_badge: &'static str,
    pub dossier_id: &'static str,
    pub arxiv_topic: &'static str,
    pub featured: bool,
    pub director_path: [CamKey; 3],
}"""
assert old_struct in s, "struct not found"
s = s.replace(old_struct, new_struct, 1)

feat_ids = {"gargantua", "corona", "carina", "dyson", "binary_bh", "cycles", "endurance", "oceanus", "hyperion"}
idx_counter = [0]
def repl(m):
    i = idx_counter[0]
    idx_counter[0] += 1
    chunk = s[max(0, m.start()-600):m.start()]
    idm = re.findall(r'id: "([^"]+)"', chunk)
    wid = idm[-1] if idm else "gargantua"
    if wid == "endurance":
        bg, realm, mk, spin, badge, did, ax = 24, "ASTRO", 'Some("endurance")', 1, "BLENDER 5.3 · 16.8K TRIS", "ENDURANCE", "jwst"
    else:
        bg, realm, mk, spin = i, "COSMOS", "None", 0
        if wid == "gargantua":
            badge, did, ax = "KERR GEODESIC · EHT", "GARGANTUA", "bh"
        elif wid == "binary_bh":
            badge, did, ax = "BINARY KERR · LIGO", "DUAL_BH", "bh"
        elif wid == "cycles":
            badge, did, ax = "8-BOUNCE NEE GI", "CYCLES", "bh"
        else:
            badge, did, ax = "WGSL RAYMARCH · AgX", wid.upper(), "bh"
    feat = "true" if wid in feat_ids else "false"
    return f'        bg_shader_idx: {bg}, realm: "{realm}", mesh_key: {mk}, spin_axis: {spin}, sci_badge: "{badge}", dossier_id: "{did}", arxiv_topic: "{ax}", featured: {feat},\n        director_path:'

s = re.sub(r'        director_path:', repl, s)
assert idx_counter[0] == 25, f"expected 25 worlds, got {idx_counter[0]}"

new_worlds = """    WorldDef {
        id: "jwst", index: "26", name: "JAMES WEBB", short_name: "JWST",
        tagline: "18-Hex Gold Beryllium Mirror · 5-Layer Kapton Sunshield",
        accent: [255, 204, 72], accent2: [164, 128, 255],
        cam_dist: 17.5, cam_yaw: 0.72, cam_pitch: 0.28, cam_fov: 42.0, cam_target: [0.0, 1.0, 0.2],
        params: [0.18, 0.65, 0.56],
        param_labels: ["Turntable Spin", "Sensor Glow", "Sun Angle"],
        science_note: "Sculpted live inside Blender 5.3.1: 18 concave hexagonal gold-coated beryllium mirrors, AOS baffle, tripod boom, and 5-layer diamond Kapton sunshield at Sun-Earth L2.",
        supports_probes: false, supports_grid: false, audio_mood: "oceanus",
        bg_shader_idx: 24, realm: "ASTRO", mesh_key: Some("jwst"), spin_axis: 2,
        sci_badge: "BLENDER 5.3 · 18-HEX MIRROR", dossier_id: "JWST", arxiv_topic: "jwst", featured: true,
        director_path: [
            ck(18.5, -0.45, 0.30, 42.0, 0.0, 1.0, 0.0),
            ck(13.5, 0.85, 0.14, 48.0, 0.0, 1.2, 0.0),
            ck(17.5, 2.25, 0.28, 44.0, 0.0, 1.0, 0.0),
        ],
    },
    WorldDef {
        id: "gfp", index: "27", name: "GFP · 1EMA", short_name: "GFP",
        tagline: "Aequorea victoria Green Fluorescent Protein · Real X-Ray Crystal",
        accent: [56, 255, 138], accent2: [64, 216, 255],
        cam_dist: 15.8, cam_yaw: 0.48, cam_pitch: 0.18, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.28, 0.92, 0.48],
        param_labels: ["Rotation Speed", "Chromophore Glow", "Key Light Angle"],
        science_note: "Experimental X-ray crystal structure (RCSB PDB 1EMA, 1.9 Å, 1,866 atoms, 27.23 kDa) highlighting the glowing Ser65-Tyr66-Gly67 chromophore deep inside the 11-strand beta-barrel.",
        supports_probes: false, supports_grid: false, audio_mood: "europa",
        bg_shader_idx: 25, realm: "BIO", mesh_key: Some("gfp"), spin_axis: 2,
        sci_badge: "RCSB PDB 1EMA · 1.9 Å", dossier_id: "1EMA", arxiv_topic: "gfp", featured: true,
        director_path: [
            ck(16.5, -0.4, 0.22, 42.0, 0.0, 0.0, 0.0),
            ck(12.2, 0.85, 0.08, 46.0, 0.0, 0.0, 0.0),
            ck(15.8, 2.1, 0.26, 42.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "dna", index: "28", name: "B-DNA · 1BNA", short_name: "B-DNA",
        tagline: "Classic Double-Helix Dodecamer · Real X-Ray Coordinates",
        accent: [72, 208, 255], accent2: [255, 108, 192],
        cam_dist: 16.5, cam_yaw: 0.35, cam_pitch: 0.12, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.34, 0.82, 0.52],
        param_labels: ["Helix Spin", "Base-Pair Glow", "Key Light Angle"],
        science_note: "Historic Dickerson-Drew B-DNA dodecamer crystal (RCSB PDB 1BNA, 1.9 Å, 566 atoms, 7.33 kDa, PNAS 1981) showing antiparallel phosphate backbones and Watson-Crick base rungs.",
        supports_probes: false, supports_grid: false, audio_mood: "quantum",
        bg_shader_idx: 25, realm: "BIO", mesh_key: Some("dna"), spin_axis: 2,
        sci_badge: "RCSB PDB 1BNA · 1.9 Å", dossier_id: "1BNA", arxiv_topic: "gfp", featured: true,
        director_path: [
            ck(17.0, -0.4, 0.18, 42.0, 0.0, 0.0, 0.0),
            ck(13.0, 0.9, 0.06, 46.0, 0.0, 0.0, 0.0),
            ck(16.5, 2.2, 0.22, 42.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "hhb", index: "29", name: "HEMO · 4HHB", short_name: "HEMO",
        tagline: "Human Deoxyhemoglobin Tetramer · 4 Heme Fe²⁺ Cores",
        accent: [255, 88, 72], accent2: [84, 184, 255],
        cam_dist: 16.4, cam_yaw: 0.55, cam_pitch: 0.20, cam_fov: 44.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.24, 0.90, 0.50],
        param_labels: ["Rotation Speed", "Heme Fe Glow", "Key Light Angle"],
        science_note: "High-resolution X-ray crystal of human deoxyhemoglobin (RCSB PDB 4HHB, 1.74 Å, 4,779 atoms, 64.74 kDa, J Mol Biol 1984) with four glowing crimson heme iron oxygen-binding pockets.",
        supports_probes: false, supports_grid: false, audio_mood: "corona",
        bg_shader_idx: 25, realm: "BIO", mesh_key: Some("hhb"), spin_axis: 2,
        sci_badge: "RCSB PDB 4HHB · 1.74 Å", dossier_id: "4HHB", arxiv_topic: "gfp", featured: true,
        director_path: [
            ck(17.2, -0.5, 0.22, 44.0, 0.0, 0.0, 0.0),
            ck(12.8, 0.95, 0.12, 48.0, 0.0, 0.0, 0.0),
            ck(16.4, 2.3, 0.26, 44.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "atp", index: "30", name: "ATP · 5957", short_name: "ATP",
        tagline: "Adenosine Triphosphate · Cellular Energy Currency (PubChem 3D)",
        accent: [255, 168, 56], accent2: [84, 152, 255],
        cam_dist: 15.0, cam_yaw: 0.45, cam_pitch: 0.22, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.36, 0.88, 0.54],
        param_labels: ["Molecule Spin", "Phosphate Glow", "Key Light Angle"],
        science_note: "Real 3D conformer from PubChem (CID 5957, C10H16N5O13P3, MW 507.18 g/mol, TPSA 279 Å²) highlighting its glowing high-energy triphosphate tail.",
        supports_probes: false, supports_grid: false, audio_mood: "quantum",
        bg_shader_idx: 25, realm: "CHEM", mesh_key: Some("atp"), spin_axis: 2,
        sci_badge: "PUBCHEM CID 5957 · ATP", dossier_id: "5957", arxiv_topic: "c60", featured: true,
        director_path: [
            ck(15.6, -0.4, 0.24, 42.0, 0.0, 0.0, 0.0),
            ck(11.8, 0.95, 0.12, 46.0, 0.0, 0.0, 0.0),
            ck(15.0, 2.2, 0.28, 42.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "c60", index: "31", name: "FULLERENE C60", short_name: "C60",
        tagline: "Buckminsterfullerene I_h Geodesic Carbon Cage · 90 Covalent Bonds",
        accent: [76, 212, 255], accent2: [255, 198, 72],
        cam_dist: 14.8, cam_yaw: 0.52, cam_pitch: 0.24, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.32, 0.85, 0.52],
        param_labels: ["Cage Spin", "Bond Glow", "Key Light Angle"],
        science_note: "PubChem CID 123591 (C60, MW 720.6 g/mol, XLogP 18.3, TPSA 0) rendered with exact mathematical truncated-icosahedron I_h symmetry (60 carbons, 20 hexagons, 12 pentagons).",
        supports_probes: false, supports_grid: false, audio_mood: "hyperion",
        bg_shader_idx: 25, realm: "CHEM", mesh_key: Some("c60"), spin_axis: 2,
        sci_badge: "PUBCHEM CID 123591 · I_h", dossier_id: "123591", arxiv_topic: "c60", featured: true,
        director_path: [
            ck(15.5, -0.4, 0.26, 42.0, 0.0, 0.0, 0.0),
            ck(11.6, 0.92, 0.14, 46.0, 0.0, 0.0, 0.0),
            ck(14.8, 2.25, 0.28, 42.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "caffeine", index: "32", name: "CAFFEINE · 2519", short_name: "CAFFEINE",
        tagline: "C8H10N4O2 Purine Alkaloid · Real PubChem 3D Conformer",
        accent: [120, 178, 255], accent2: [255, 112, 92],
        cam_dist: 14.0, cam_yaw: 0.42, cam_pitch: 0.22, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.40, 0.72, 0.56],
        param_labels: ["Molecule Spin", "Heteroatom Glow", "Key Light Angle"],
        science_note: "Real 3D conformer from PubChem (CID 2519, C8H10N4O2, MW 194.19 g/mol, XLogP -0.1, TPSA 58.4 Å²) showing planar purine ring with single & double covalent bonds.",
        supports_probes: false, supports_grid: false, audio_mood: "quantum",
        bg_shader_idx: 25, realm: "CHEM", mesh_key: Some("caffeine"), spin_axis: 2,
        sci_badge: "PUBCHEM CID 2519 · C8H10N4O2", dossier_id: "2519", arxiv_topic: "c60", featured: false,
        director_path: [
            ck(14.8, -0.4, 0.24, 42.0, 0.0, 0.0, 0.0),
            ck(11.0, 0.9, 0.14, 46.0, 0.0, 0.0, 0.0),
            ck(14.0, 2.2, 0.26, 42.0, 0.0, 0.0, 0.0),
        ],
    },
    WorldDef {
        id: "dopamine", index: "33", name: "DOPAMINE · 681", short_name: "DOPAMINE",
        tagline: "C8H11NO2 Neurotransmitter · Real PubChem 3D Conformer",
        accent: [255, 118, 178], accent2: [84, 176, 255],
        cam_dist: 14.2, cam_yaw: 0.40, cam_pitch: 0.20, cam_fov: 42.0, cam_target: [0.0, 0.0, 0.0],
        params: [0.38, 0.78, 0.50],
        param_labels: ["Molecule Spin", "Polar Glow", "Key Light Angle"],
        science_note: "Real 3D conformer from PubChem (CID 681, C8H11NO2, MW 153.18 g/mol, XLogP -1.0, TPSA 66.5 Å²) showing catechol ring oxygens and flexible ethylamine tail.",
        supports_probes: false, supports_grid: false, audio_mood: "europa",
        bg_shader_idx: 25, realm: "CHEM", mesh_key: Some("dopamine"), spin_axis: 2,
        sci_badge: "PUBCHEM CID 681 · C8H11NO2", dossier_id: "681", arxiv_topic: "c60", featured: false,
        director_path: [
            ck(15.0, -0.4, 0.24, 42.0, 0.0, 0.0, 0.0),
            ck(11.2, 0.9, 0.12, 46.0, 0.0, 0.0, 0.0),
            ck(14.2, 2.2, 0.26, 42.0, 0.0, 0.0, 0.0),
        ],
    },
];"""

s = s.replace("\n];\n\npub const PRESETS:", "\n" + new_worlds + "\n\npub const PRESETS:", 1)
s = s.replace("All 24 Worlds + 7 Cinematic Presets", "All 33 Multi-Domain Worlds (Cosmos, Blender ASTRO, RCSB PDB BIO, PubChem CHEM) + 7 Presets")
open(p, "w", encoding="utf-8").write(s)
print("WORLDS.RS OK (33 worlds)")
