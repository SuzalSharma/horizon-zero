// Scene 12: TESSERACT — 4D Rotating Hypercube & Golden Memory Atrium (WGSL)

fn project4D(v_in: vec4<f32>, aXW: f32, aYW: f32, aZW: f32) -> vec3<f32> {
    var v = v_in;
    var c = cos(aXW); var s = sin(aXW);
    let xw = vec2<f32>(c * v.x + s * v.w, -s * v.x + c * v.w); v.x = xw.x; v.w = xw.y;
    c = cos(aYW); s = sin(aYW);
    let yw = vec2<f32>(c * v.y + s * v.w, -s * v.y + c * v.w); v.y = yw.x; v.w = yw.y;
    c = cos(aZW); s = sin(aZW);
    let zw = vec2<f32>(c * v.z + s * v.w, -s * v.z + c * v.w); v.z = zw.x; v.w = zw.y;
    let scale = 2.65 / max(3.1 - v.w, 0.45);
    return v.xyz * scale;
}

fn evalAtrium(p: vec3<f32>, dens: f32) -> f32 {
    let cell = 4.6;
    let g = vec3<f32>(
        modf_pos(p.x + cell * 0.5, cell) - cell * 0.5,
        modf_pos(p.y + cell * 0.5, cell) - cell * 0.5,
        modf_pos(p.z + cell * 0.5, cell) - cell * 0.5
    );
    let coreCut = length(p) - 4.3;
    let px = max(abs(g.y) - 0.045, abs(g.z) - 0.045);
    let py = max(abs(g.x) - 0.045, abs(g.z) - 0.045);
    let pz = max(abs(g.x) - 0.045, abs(g.y) - 0.045);
    return max(min(min(px, py), pz), -coreCut * dens);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let rotSpd = mix(0.18, 1.15, u_paramA());
    let beamAmt = mix(0.35, 1.45, u_paramB());
    let latticeOn = mix(0.55, 1.0, u_paramC());

    let aXW = t * 0.45 * rotSpd;
    let aYW = t * 0.31 * rotSpd + 0.6;
    let aZW = t * 0.23 * rotSpd + 1.2;

    var vtx: array<vec3<f32>, 16>;
    for (var i = 0; i < 16; i++) {
        let v4 = vec4<f32>(
            select(-1.0, 1.0, (i & 1) != 0),
            select(-1.0, 1.0, (i & 2) != 0),
            select(-1.0, 1.0, (i & 4) != 0),
            select(-1.0, 1.0, (i & 8) != 0)
        );
        vtx[i] = project4D(v4, aXW, aYW, aZW);
    }

    let gold = mix(vec3<f32>(1.25, 0.80, 0.28), vec3<f32>(0.45, 0.92, 1.32), fract(u_seed() * 0.37));
    let cyan = mix(vec3<f32>(0.24, 0.88, 1.32), vec3<f32>(1.18, 0.42, 0.86), fract(u_seed() * 0.63));
    var bg = vec3<f32>(0.012, 0.008, 0.006);
    bg += gold * exp(-abs(rd.y) * 4.5) * 0.08 * beamAmt;
    bg += deepSpaceSky(rd, u_seed() + 0.57) * 0.16;

    var col = bg;
    var glow = vec3<f32>(0.0);

    for (var i = 0; i < 16; i++) {
        for (var bit = 0; bit < 4; bit++) {
            let j = i | (1 << u32(bit));
            if (j <= i) { continue; }
            let A = vtx[i];
            let B = vtx[j];
            let AB = B - A;
            let lenAB = length(AB);
            let uAB = AB / max(lenAB, 1e-4);
            let w0 = ro - A;
            let b = dot(rd, uAB);
            let denom = max(1.0 - b * b, 1e-4);
            let d = dot(rd, w0);
            let e = dot(uAB, w0);
            let s = max((b * e - d) / denom, 0.0);
            let u = clamp((e - b * d) / denom, 0.0, lenAB);
            let dEdge = length((ro + rd * s) - (A + uAB * u));
            if (dEdge < 0.42) {
                let core = exp(-dEdge * dEdge * 135.0);
                let halo = exp(-dEdge * 16.0) * 0.20;
                let eCol = select(gold, cyan, bit == 3);
                glow += eCol * (core * 1.15 + halo * beamAmt) * exp(-s * 0.045);
            }
        }
    }

    for (var i = 0; i < 16; i++) {
        let oc = vtx[i] - ro;
        let s = dot(oc, rd);
        if (s > 0.0) {
            let dn = length(oc - rd * s);
            if (dn < 0.5) {
                glow += mix(gold, vec3<f32>(1.4, 1.3, 1.1), 0.45) * (exp(-dn * dn * 72.0) * 1.2 + exp(-dn * 11.0) * 0.16);
            }
        }
    }

    let q = u_quality();
    let steps = select(select(select(96, 74, q == 2), 58, q == 1), 44, q == 0);
    let maxD = 22.0;
    var dist = 0.4;
    var hitLat = false;
    var latP = ro;
    for (var i = 0; i < 96; i++) {
        if (i >= steps) { break; }
        latP = ro + rd * dist;
        let d = evalAtrium(latP, latticeOn);
        if (d < 0.015) { hitLat = true; break; }
        dist += max(d * 0.85, 0.08);
        if (dist > maxD) { break; }
    }
    if (hitLat) {
        let fog = exp(-dist * 0.11);
        let pulse = 0.55 + 0.45 * sin(latP.y * 1.8 - t * 2.4 + latP.x * 0.7);
        col = mix(bg, mix(gold * 0.85, vec3<f32>(1.0, 0.62, 0.22), pulse) * (0.45 + 0.65 * pulse), fog);
    }

    let bc = length(cross(ro, rd));
    glow += mix(gold, cyan, 0.5 + 0.5 * sin(t * 0.9)) * exp(-bc * 1.9) * 0.18 * (0.85 + 0.3 * u_audioBass());
    return vec4<f32>(safeColor(col + glow), 1.0);
}
