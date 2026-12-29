"""Converts real RCSB PDB mmCIF crystal structures (1EMA GFP, 1BNA B-DNA, 4HHB Hemoglobin),
real PubChem 3D conformers (ATP 5957, Caffeine 2519, Dopamine 681), and exact I_h C60
fullerene geometry into compact binary .hzmesh assets (48 bytes/vertex, HZMS header)
for real-time Depth32Float GGX PBR rendering in HORIZON // ZERO v2 (wgpu 30 DX12).
Also compiles data/science_dossier.json from pdb_meta.json, pubchem_props.json & arxiv_*.json."""
import json, math, os, struct, shlex

BIO_DIR = r"C:\Users\suraj\.gemini\antigravity\brain\9df703b9-072e-4a43-85f7-cadec5035f50\bio"
OUT_ASSETS = r"C:\Users\suraj\.gemini\antigravity\scratch\horizon-zero-v2\assets"
DATA_DIR = r"C:\Users\suraj\.gemini\antigravity\scratch\horizon-zero-v2\data"
os.makedirs(OUT_ASSETS, exist_ok=True)

def norm3(v):
    l = math.sqrt(v[0]*v[0] + v[1]*v[1] + v[2]*v[2])
    return (0.0, 1.0, 0.0) if l < 1e-8 else (v[0]/l, v[1]/l, v[2]/l)

def cross(a, b):
    return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])

def add_sphere(blob, center, radius, seg_u, seg_v, color, metal, rough, emit):
    cx, cy, cz = center
    tris = 0
    for iv in range(seg_v):
        t0 = math.pi * iv / seg_v
        t1 = math.pi * (iv + 1) / seg_v
        st0, ct0 = math.sin(t0), math.cos(t0)
        st1, ct1 = math.sin(t1), math.cos(t1)
        for iu in range(seg_u):
            p0 = 2.0 * math.pi * iu / seg_u
            p1 = 2.0 * math.pi * (iu + 1) / seg_u
            sp0, cp0 = math.sin(p0), math.cos(p0)
            sp1, cp1 = math.sin(p1), math.cos(p1)
            n00 = (st0*cp0, ct0, st0*sp0)
            n10 = (st0*cp1, ct0, st0*sp1)
            n01 = (st1*cp0, ct1, st1*sp0)
            n11 = (st1*cp1, ct1, st1*sp1)
            for tri in ((n00, n01, n11), (n00, n11, n10)):
                for n in tri:
                    blob.extend(struct.pack("<12f",
                        cx+n[0]*radius, cy+n[1]*radius, cz+n[2]*radius,
                        n[0], n[1], n[2],
                        color[0], color[1], color[2], metal, rough, emit))
                tris += 1
    return tris

def add_cyl(blob, p1, p2, r, segs, color, metal, rough, emit):
    dx, dy, dz = p2[0]-p1[0], p2[1]-p1[1], p2[2]-p1[2]
    ln = math.sqrt(dx*dx + dy*dy + dz*dz)
    if ln < 1e-5:
        return 0
    axis = (dx/ln, dy/ln, dz/ln)
    ref = (0.0, 1.0, 0.0) if abs(axis[1]) < 0.92 else (1.0, 0.0, 0.0)
    u = norm3(cross(ref, axis))
    v = cross(axis, u)
    tris = 0
    for i in range(segs):
        a0 = 2.0 * math.pi * i / segs
        a1 = 2.0 * math.pi * (i + 1) / segs
        c0, s0 = math.cos(a0), math.sin(a0)
        c1, s1 = math.cos(a1), math.sin(a1)
        n0 = (u[0]*c0 + v[0]*s0, u[1]*c0 + v[1]*s0, u[2]*c0 + v[2]*s0)
        n1 = (u[0]*c1 + v[0]*s1, u[1]*c1 + v[1]*s1, u[2]*c1 + v[2]*s1)
        q00 = (p1[0]+n0[0]*r, p1[1]+n0[1]*r, p1[2]+n0[2]*r)
        q10 = (p1[0]+n1[0]*r, p1[1]+n1[1]*r, p1[2]+n1[2]*r)
        q01 = (p2[0]+n0[0]*r, p2[1]+n0[1]*r, p2[2]+n0[2]*r)
        q11 = (p2[0]+n1[0]*r, p2[1]+n1[1]*r, p2[2]+n1[2]*r)
        for tri in (((q00, n0), (q01, n0), (q11, n1)), ((q00, n0), (q11, n1), (q10, n1))):
            for pos, n in tri:
                blob.extend(struct.pack("<12f", pos[0], pos[1], pos[2], n[0], n[1], n[2],
                                        color[0], color[1], color[2], metal, rough, emit))
            tris += 1
    return tris

def save_hzmesh(path, blob, tris):
    with open(path, "wb") as f:
        f.write(struct.pack("<4sI", b"HZMS", tris * 3))
        f.write(blob)
    print(f"WROTE {os.path.basename(path)}: {tris} tris ({len(blob)+8} bytes)")

def center_scale(atoms, target_radius=5.2):
    cx = sum(a["x"] for a in atoms) / len(atoms)
    cy = sum(a["y"] for a in atoms) / len(atoms)
    cz = sum(a["z"] for a in atoms) / len(atoms)
    max_r = max(math.sqrt((a["x"]-cx)**2 + (a["y"]-cy)**2 + (a["z"]-cz)**2) for a in atoms)
    s = target_radius / max(max_r, 0.1)
    out = []
    for a in atoms:
        d = dict(a)
        d["p"] = ((a["x"]-cx)*s, (a["y"]-cy)*s, (a["z"]-cz)*s)
        out.append(d)
    return out, s

def parse_mmcif_atoms(path):
    cols = []
    rows = []
    in_atom = False
    reading_headers = False
    for line in open(path, encoding="utf-8", errors="ignore"):
        st = line.strip()
        if st == "loop_":
            cols = []
            in_atom = False
            reading_headers = True
            continue
        if reading_headers and st.startswith("_atom_site."):
            cols.append(st.split(".", 1)[1])
            in_atom = True
            continue
        if reading_headers and not st.startswith("_"):
            reading_headers = False
        if in_atom:
            if not st or st.startswith("#") or st.startswith("loop_") or st.startswith("_"):
                if st and (st.startswith("#") or st.startswith("loop_") or st.startswith("_")):
                    in_atom = False
                continue
            parts = st.split()
            if len(parts) >= len(cols):
                row = dict(zip(cols, parts))
                if row.get("group_PDB") in ("ATOM", "HETATM") and row.get("pdbx_PDB_model_num", "1") == "1":
                    if row.get("label_alt_id", ".") in (".", "A"):
                        rows.append({
                            "group": row["group_PDB"],
                            "atom": row["label_atom_id"].strip('"'),
                            "comp": row["auth_comp_id"].strip('"'),
                            "chain": row["auth_asym_id"].strip('"'),
                            "seq": int(row["auth_seq_id"]) if row["auth_seq_id"].lstrip("-").isdigit() else 0,
                            "elem": row["type_symbol"].upper(),
                            "x": float(row["Cartn_x"]),
                            "y": float(row["Cartn_y"]),
                            "z": float(row["Cartn_z"]),
                        })
    return rows

def chain_color(ch, t):
    # Vivid scientific palette (teal/emerald/gold/violet/coral)
    pal = {
        "A": (0.14, 0.88, 0.62),
        "B": (0.18, 0.66, 1.00),
        "C": (1.00, 0.56, 0.18),
        "D": (0.86, 0.34, 1.00),
    }
    base = pal.get(ch, (0.35, 0.85, 0.95))
    return (min(1.0, base[0]*(0.80+0.35*t)), min(1.0, base[1]*(0.80+0.35*t)), min(1.0, base[2]*(0.80+0.35*t)))

def catmull_rom(p0, p1, p2, p3, t):
    t2, t3 = t*t, t*t*t
    return tuple(
        0.5 * ((2*p1[k]) + (-p0[k] + p2[k])*t +
               (2*p0[k] - 5*p1[k] + 4*p2[k] - p3[k])*t2 +
               (-p0[k] + 3*p1[k] - 3*p2[k] + p3[k])*t3)
        for k in range(3)
    )

# 1. GFP (1EMA) — Smooth Catmull-Rom tubular beta-barrel + radiant emerald Ser65-Tyr66-Gly67 chromophore!
gfp_raw = parse_mmcif_atoms(os.path.join(BIO_DIR, "pdb_00001ema.cif"))
gfp_ca = [a for a in gfp_raw if a["atom"] == "CA" or (a["comp"] in ("CRO", "TYG") and a["elem"] in ("C","N","O"))]
gfp_scaled, gfp_s = center_scale(gfp_ca, 4.9)
ca_pts = [a for a in gfp_scaled if a["atom"] == "CA"]
cro_pts = [a for a in gfp_scaled if a["comp"] in ("CRO", "TYG")]
blob, tris = bytearray(), 0
# Split into contiguous backbone segments (break if CA-CA jump > ~4.5 Å)
segs_gfp = []
cur_seg = []
for a in ca_pts:
    if cur_seg and math.dist(cur_seg[-1]["p"], a["p"]) > 4.6 * gfp_s * 1.15:
        segs_gfp.append(cur_seg)
        cur_seg = []
    cur_seg.append(a)
if cur_seg:
    segs_gfp.append(cur_seg)

for seg in segs_gfp:
    pts = [a["p"] for a in seg]
    for i in range(len(pts) - 1):
        t = i / max(len(pts) - 1, 1)
        col = (0.10 + 0.14*t, 0.78 + 0.20*(1-t), 0.44 + 0.50*t)
        p0, p1, p2, p3 = pts[max(0, i-1)], pts[i], pts[i+1], pts[min(len(pts)-1, i+2)]
        sub = 4
        prev = p1
        for k in range(1, sub + 1):
            cur = catmull_rom(p0, p1, p2, p3, k / sub)
            tris += add_cyl(blob, prev, cur, 0.155, 8, col, 0.34, 0.22, 0.12)
            prev = cur
        tris += add_sphere(blob, p1, 0.155, 8, 6, col, 0.34, 0.22, 0.14)
    if pts:
        tris += add_sphere(blob, pts[-1], 0.165, 8, 6, (0.24, 0.92, 0.88), 0.34, 0.22, 0.20)
# Radiant green chromophore cage!
for a in cro_pts:
    tris += add_sphere(blob, a["p"], 0.24, 14, 10, (0.30, 1.0, 0.40), 0.05, 0.08, 8.0)
for i in range(len(cro_pts)):
    for j in range(i+1, len(cro_pts)):
        if math.dist(cro_pts[i]["p"], cro_pts[j]["p"]) < 1.85 * gfp_s:
            tris += add_cyl(blob, cro_pts[i]["p"], cro_pts[j]["p"], 0.095, 10, (0.52, 1.0, 0.62), 0.0, 0.08, 5.2)
save_hzmesh(os.path.join(OUT_ASSETS, "bio_gfp.hzmesh"), blob, tris)

# 2. B-DNA Double Helix (1BNA) — Real dodecamer, PCA-aligned upright along +Y, smooth Catmull-Rom strands!
dna_raw = parse_mmcif_atoms(os.path.join(BIO_DIR, "pdb_00001bna.cif"))
def align_pca_upright(atoms):
    pts = [[a["x"], a["y"], a["z"]] for a in atoms]
    n = len(pts)
    mean = [sum(p[k] for p in pts)/n for k in range(3)]
    cpts = [[p[k]-mean[k] for k in range(3)] for p in pts]
    # 3x3 covariance + power iteration for dominant helix axis
    cov = [[sum(p[i]*p[j] for p in cpts)/n for j in range(3)] for i in range(3)]
    v = [0.1, 0.2, 1.0]
    for _ in range(40):
        nv = [sum(cov[i][j]*v[j] for j in range(3)) for i in range(3)]
        l = math.sqrt(sum(x*x for x in nv)) or 1.0
        v = [x/l for x in nv]
    # Build orthonormal basis (u, axis_y=v, w) mapping principal axis v -> +Y
    ref = (1.0, 0.0, 0.0) if abs(v[0]) < 0.85 else (0.0, 0.0, 1.0)
    u = norm3(cross(ref, tuple(v)))
    w = norm3(cross(tuple(v), u))
    out = []
    # Scale comfortably to fill height (~9.6 units tall)
    ys = [sum(p[k]*v[k] for k in range(3)) for p in cpts]
    half_h = max(abs(min(ys)), abs(max(ys)), 1.0)
    s = 4.9 / half_h
    for a, p in zip(atoms, cpts):
        d = dict(a)
        px = (p[0]*u[0] + p[1]*u[1] + p[2]*u[2]) * s
        py = (p[0]*v[0] + p[1]*v[1] + p[2]*v[2]) * s
        pz = (p[0]*w[0] + p[1]*w[1] + p[2]*w[2]) * s
        d["p"] = (px, py, pz)
        out.append(d)
    return out, s

dna_keep = [a for a in dna_raw if a["group"] == "ATOM"]
dna_scaled, dna_s = align_pca_upright(dna_keep)
blob, tris = bytearray(), 0
chains = {}
for a in dna_scaled:
    chains.setdefault(a["chain"], {}).setdefault(a["seq"], []).append(a)
base_colors = {"DG": (0.14, 0.96, 0.72), "DC": (0.24, 0.62, 1.0), "DA": (1.0, 0.62, 0.16), "DT": (0.98, 0.28, 0.66)}
bp_anchors = {}
for ch, resmap in chains.items():
    seqs = sorted(resmap.keys())
    col_bb = (0.18, 0.84, 1.0) if ch == "A" else (1.0, 0.40, 0.78)
    strand_pts = []
    for s in seqs:
        ratoms = resmap[s]
        p_only = [a for a in ratoms if a["atom"] == "P"]
        if p_only:
            anchor = p_only[0]
        else:
            c4 = [a for a in ratoms if a["atom"] == "C4'"]
            anchor = c4[0] if c4 else ratoms[0]
        strand_pts.append(anchor["p"])
        tris += add_sphere(blob, anchor["p"], 0.25 if anchor["atom"] == "P" else 0.21, 14, 9,
                           col_bb, 0.68, 0.20, 1.15 if anchor["atom"] == "P" else 0.35)
        # Base centroid + C1' glycosidic anchor
        c1p = [a for a in ratoms if a["atom"] == "C1'"]
        base_atoms = [a for a in ratoms if "'" not in a["atom"] and a["atom"] not in ("P","OP1","OP2","O5'","O3'")]
        if base_atoms:
            bc = tuple(sum(a["p"][k] for a in base_atoms)/len(base_atoms) for k in range(3))
            bcol = base_colors.get(ratoms[0]["comp"], (0.8, 0.9, 1.0))
            if c1p:
                tris += add_cyl(blob, anchor["p"], c1p[0]["p"], 0.085, 8, col_bb, 0.55, 0.24, 0.28)
                tris += add_cyl(blob, c1p[0]["p"], bc, 0.095, 8, bcol, 0.32, 0.22, 0.65)
            else:
                tris += add_cyl(blob, anchor["p"], bc, 0.095, 8, bcol, 0.32, 0.22, 0.65)
            tris += add_sphere(blob, bc, 0.21, 12, 8, bcol, 0.16, 0.18, 1.65)
            bp_anchors[(ch, s)] = (bc, bcol)
    # Smooth Catmull-Rom tubular backbone ribbon through consecutive phosphates!
    for i in range(len(strand_pts) - 1):
        p0 = strand_pts[max(0, i-1)]
        p1 = strand_pts[i]
        p2 = strand_pts[i+1]
        p3 = strand_pts[min(len(strand_pts)-1, i+2)]
        sub = 6
        prev = p1
        for k in range(1, sub + 1):
            cur = catmull_rom(p0, p1, p2, p3, k / sub)
            tris += add_cyl(blob, prev, cur, 0.155, 10, col_bb, 0.68, 0.20, 0.55)
            prev = cur
# Watson-Crick hydrogen-bond base-pair rungs across antiparallel chains A (1..12) <-> B (24..13)
if "A" in chains and "B" in chains:
    sA, sB = sorted(chains["A"].keys()), sorted(chains["B"].keys(), reverse=True)
    for sa, sb in zip(sA, sB):
        if ( "A", sa ) in bp_anchors and ( "B", sb ) in bp_anchors:
            pa, ca = bp_anchors[("A", sa)]
            pb, cb = bp_anchors[("B", sb)]
            mid = tuple((pa[k] + pb[k]) * 0.5 for k in range(3))
            tris += add_cyl(blob, pa, mid, 0.088, 8, ca, 0.22, 0.20, 1.15)
            tris += add_cyl(blob, mid, pb, 0.088, 8, cb, 0.22, 0.20, 1.15)
            tris += add_sphere(blob, mid, 0.125, 10, 7, (0.96, 0.98, 1.0), 0.15, 0.12, 2.4)
save_hzmesh(os.path.join(OUT_ASSETS, "bio_dna.hzmesh"), blob, tris)

# 3. Human Deoxyhemoglobin (4HHB) — Smooth Catmull-Rom 4-chain tetramer + bonded porphyrin heme webs!
hhb_raw = parse_mmcif_atoms(os.path.join(BIO_DIR, "pdb_00004hhb.cif"))
hhb_keep = [a for a in hhb_raw if a["atom"] == "CA" or a["comp"] == "HEM"]
hhb_scaled, hhb_s = center_scale(hhb_keep, 5.1)
blob, tris = bytearray(), 0
by_ch = {}
for a in hhb_scaled:
    if a["atom"] == "CA":
        by_ch.setdefault(a["chain"], []).append(a)
for ch, pts in by_ch.items():
    p_list = [a["p"] for a in pts]
    for i in range(len(p_list) - 1):
        if math.dist(p_list[i], p_list[i+1]) > 4.6 * hhb_s * 1.15:
            continue
        col = chain_color(ch, i / max(len(p_list) - 1, 1))
        p0, p1, p2, p3 = p_list[max(0, i-1)], p_list[i], p_list[i+1], p_list[min(len(p_list)-1, i+2)]
        sub = 2
        prev = p1
        for k in range(1, sub + 1):
            cur = catmull_rom(p0, p1, p2, p3, k / sub)
            tris += add_cyl(blob, prev, cur, 0.135, 7, col, 0.36, 0.24, 0.04)
            prev = cur
        tris += add_sphere(blob, p1, 0.135, 6, 4, col, 0.36, 0.24, 0.04)
# Real bonded heme porphyrin rings around glowing ruby-red Fe2+ centers!
hem_by_ch = {}
for a in hhb_scaled:
    if a["comp"] == "HEM":
        hem_by_ch.setdefault(a["chain"], []).append(a)
for ch, hatoms in hem_by_ch.items():
    for a in hatoms:
        if a["elem"] == "FE":
            tris += add_sphere(blob, a["p"], 0.34, 14, 10, (1.0, 0.16, 0.12), 0.90, 0.12, 7.2)
        else:
            c_hem = (0.98, 0.32, 0.20) if a["elem"] != "N" else (0.28, 0.56, 1.0)
            tris += add_sphere(blob, a["p"], 0.115, 7, 5, c_hem, 0.45, 0.22, 1.45)
    for i in range(len(hatoms)):
        for j in range(i + 1, len(hatoms)):
            d = math.dist(hatoms[i]["p"], hatoms[j]["p"])
            fe_pair = hatoms[i]["elem"] == "FE" or hatoms[j]["elem"] == "FE"
            if d < (2.35 if fe_pair else 1.72) * hhb_s:
                bcol = (1.0, 0.42, 0.26) if not fe_pair else (1.0, 0.72, 0.32)
                tris += add_cyl(blob, hatoms[i]["p"], hatoms[j]["p"], 0.068, 6, bcol, 0.55, 0.20, 2.1 if fe_pair else 1.2)
save_hzmesh(os.path.join(OUT_ASSETS, "bio_hhb.hzmesh"), blob, tris)

# 4. PubChem Real 3D Conformers (CPK Elements + Covalent Single/Double/Triple Bonds!)
CPK = {
    1: ((0.90, 0.92, 0.96), 0.28, 0.08, 0.22, 0.0),   # H
    6: ((0.20, 0.23, 0.28), 0.46, 0.55, 0.26, 0.0),   # C
    7: ((0.22, 0.46, 1.00), 0.44, 0.25, 0.20, 0.45),  # N
    8: ((0.98, 0.20, 0.18), 0.42, 0.18, 0.18, 0.85),  # O
    15: ((1.00, 0.62, 0.10), 0.54, 0.30, 0.16, 2.2),  # P (ATP glowing triphosphate!)
}

def build_pubchem_mesh(json_path, out_name, target_r=4.6):
    d = json.load(open(json_path, encoding="utf-8"))
    rec = d["PC_Compounds"][0]
    els = rec["atoms"]["element"]
    coords = rec["coords"][0]["conformers"][0]
    xs, ys, zs = coords["x"], coords["y"], coords["z"]
    atoms = [{"el": els[i], "x": xs[i], "y": ys[i], "z": zs[i]} for i in range(len(els))]
    scaled, _ = center_scale(atoms, target_r)
    blob, tris = bytearray(), 0
    for a in scaled:
        col, rad, met, rgh, em = CPK.get(a["el"], ((0.6, 0.8, 0.9), 0.42, 0.3, 0.25, 0.0))
        tris += add_sphere(blob, a["p"], rad, 24, 16, col, met, rgh, em)
    aid1 = rec["bonds"]["aid1"]
    aid2 = rec["bonds"]["aid2"]
    ords = rec["bonds"]["order"]
    for i in range(len(aid1)):
        p1 = scaled[aid1[i]-1]["p"]
        p2 = scaled[aid2[i]-1]["p"]
        o = ords[i]
        dvec = (p2[0]-p1[0], p2[1]-p1[1], p2[2]-p1[2])
        perp = norm3(cross(dvec, (0.0, 1.0, 0.0) if abs(dvec[1]) < 0.8 else (1.0, 0.0, 0.0)))
        if o == 1:
            tris += add_cyl(blob, p1, p2, 0.132, 14, (0.78, 0.83, 0.92), 0.82, 0.18, 0.04)
            # Subtle brushed-titanium collar rings midway for crisp macro studio read
            m1 = tuple(p1[k] + dvec[k]*0.38 for k in range(3))
            m2 = tuple(p1[k] + dvec[k]*0.62 for k in range(3))
            tris += add_cyl(blob, m1, m2, 0.152, 14, (0.92, 0.94, 0.98), 0.92, 0.14, 0.08)
        elif o == 2:
            for s in (-0.115, 0.115):
                q1 = (p1[0]+perp[0]*s, p1[1]+perp[1]*s, p1[2]+perp[2]*s)
                q2 = (p2[0]+perp[0]*s, p2[1]+perp[1]*s, p2[2]+perp[2]*s)
                tris += add_cyl(blob, q1, q2, 0.095, 12, (0.82, 0.90, 1.0), 0.86, 0.16, 0.32)
        else:
            for s in (-0.155, 0.0, 0.155):
                q1 = (p1[0]+perp[0]*s, p1[1]+perp[1]*s, p1[2]+perp[2]*s)
                q2 = (p2[0]+perp[0]*s, p2[1]+perp[1]*s, p2[2]+perp[2]*s)
                tris += add_cyl(blob, q1, q2, 0.075, 12, (0.92, 0.96, 1.0), 0.88, 0.14, 0.45)
    save_hzmesh(os.path.join(OUT_ASSETS, out_name), blob, tris)

build_pubchem_mesh(os.path.join(DATA_DIR, "atp_3d.json"), "mol_atp.hzmesh", 4.9)
build_pubchem_mesh(os.path.join(DATA_DIR, "caffeine_3d.json"), "mol_caffeine.hzmesh", 4.4)
build_pubchem_mesh(os.path.join(DATA_DIR, "dopamine_3d.json"), "mol_dopamine.hzmesh", 4.5)

# 5. Buckminsterfullerene C60 (exact mathematical I_h truncated icosahedron — 60 C atoms, 90 bonds!)
phi = (1.0 + math.sqrt(5.0)) * 0.5
pts_c60 = []
def add_even_perms(triple):
    a, b, c = triple
    for p in ((a,b,c), (b,c,a), (c,a,b)):
        for sx in (1, -1) if p[0] != 0 else (1,):
            for sy in (1, -1) if p[1] != 0 else (1,):
                for sz in (1, -1) if p[2] != 0 else (1,):
                    pts_c60.append((p[0]*sx, p[1]*sy, p[2]*sz))
add_even_perms((0.0, 1.0, 3.0*phi))
add_even_perms((1.0, 2.0 + phi, 2.0*phi))
add_even_perms((phi, 2.0, 2.0*phi + 1.0))
# Deduplicate & scale to R = 4.6
uniq = []
for p in pts_c60:
    if not any(math.dist(p, q) < 1e-4 for q in uniq):
        uniq.append(p)
r0 = math.sqrt(uniq[0][0]**2 + uniq[0][1]**2 + uniq[0][2]**2)
sc = 4.6 / r0
uniq = [(p[0]*sc, p[1]*sc, p[2]*sc) for p in uniq]
dists = sorted(math.dist(uniq[i], uniq[j]) for i in range(len(uniq)) for j in range(i+1, len(uniq)))
bond_cut = dists[0] * 1.15
blob, tris = bytearray(), 0
for p in uniq:
    tris += add_sphere(blob, p, 0.34, 16, 10, (0.14, 0.17, 0.24), 0.90, 0.18, 0.0)
for i in range(len(uniq)):
    for j in range(i+1, len(uniq)):
        if math.dist(uniq[i], uniq[j]) < bond_cut:
            tris += add_cyl(blob, uniq[i], uniq[j], 0.125, 10, (0.30, 0.78, 1.0), 0.72, 0.20, 1.65)
# Inner golden glowing hollow quantum core hint
tris += add_sphere(blob, (0.0, 0.0, 0.0), 1.45, 24, 16, (1.0, 0.74, 0.22), 0.92, 0.12, 1.15)
save_hzmesh(os.path.join(OUT_ASSETS, "mol_c60.hzmesh"), blob, tris)

# 6. Compile verified science_dossier.json from PDB + PubChem + arXiv
def read_utf8_json(p):
    try:
        raw = open(p, "rb").read()
        if raw.startswith(b"\xef\xbb\xbf"): raw = raw[3:]
        return json.loads(raw.decode("utf-8"))
    except Exception as e:
        print("WARN json", p, e)
        return {}

dossier = {
    "pdb": read_utf8_json(os.path.join(DATA_DIR, "pdb_meta.json")).get("data", {}).get("entries", []),
    "pubchem": read_utf8_json(os.path.join(DATA_DIR, "pubchem_props.json")).get("PropertyTable", {}).get("Properties", []),
    "arxiv": {
        "bh": read_utf8_json(os.path.join(DATA_DIR, "arxiv_bh.json")).get("papers", []),
        "jwst": read_utf8_json(os.path.join(DATA_DIR, "arxiv_jwst.json")).get("papers", []),
        "gfp": read_utf8_json(os.path.join(DATA_DIR, "arxiv_gfp.json")).get("papers", []),
        "c60": read_utf8_json(os.path.join(DATA_DIR, "arxiv_c60.json")).get("papers", []),
    }
}
with open(os.path.join(DATA_DIR, "science_dossier.json"), "w", encoding="utf-8") as f:
    json.dump(dossier, f, indent=2)
print(f"DOSSIER OK: {len(dossier['pdb'])} PDB, {len(dossier['pubchem'])} PubChem, {sum(len(v) for v in dossier['arxiv'].values())} arXiv papers")
