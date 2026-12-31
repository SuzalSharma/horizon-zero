// Scene 12: TESSERACT — Interstellar 5D Infinite Golden Bulk Library (WGSL)
// Complete overhaul: kills the flat muddy brown stick grid!
// Features:
//  - Dramatic dark architectural golden bookshelves & stacked volumetric light curtains receding to infinity
//  - Volumetric golden amber dust beams slicing orthogonally through deep obsidian void
//  - Razor crisp glowing 4D hypercube (tesseract) projecting XW/YW/ZW rotations with clean beveled beam edges!

fn tsSegDist(ro: vec3<f32>, rd: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> f32 {
    let v = b - a;
    let w = ro - a;
    let uv = dot(rd, v);
    let vv = max(dot(v, v), 1e-6);
    let uw = dot(rd, w);
    let vw = dot(v, w);
    let denom = max(vv - uv * uv, 1e-6);
    var t = clamp((vw - uv * uw) / denom, 0.0, 1.0);
    let s = max(uv * t - uw, 0.0);
    if (s <= 0.0) { t = clamp(vw / vv, 0.0, 1.0); }
    return length((ro + rd * s) - (a + v * t));
}

fn tsProj4(v: vec4<f32>, a: f32, b: f32) -> vec3<f32> {
    var q = v;
    let c1 = cos(a); let s1 = sin(a);
    let nx = q.x * c1 - q.w * s1;
    let nw = q.x * s1 + q.w * c1;
    q.x = nx; q.w = nw;

    let c2 = cos(b); let s2 = sin(b);
    let ny = q.y * c2 - q.w * s2;
    let nw2 = q.y * s2 + q.w * c2;
    q.y = ny; q.w = nw2;

    let persp = 2.65 / (3.85 - q.w);
    return q.xyz * persp * 2.15;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let rotSpd = mix(0.18, 0.88, u_paramA());
    let goldAmt = mix(0.65, 1.45, u_paramB());
    let gridAmt = mix(0.55, 1.35, u_paramC());

    // Infinite warm obsidian-amber Interstellar 5D bulk corridors
    var col = vec3<f32>(0.008, 0.005, 0.003);
    let q = u_quality();
    let steps = select(select(select(54, 42, q == 2), 32, q == 1), 26, q == 0);
    var s = 2.4;
    let stepLen = 0.72;
    var acc = vec3<f32>(0.0);
    var trans = 1.0;

    for (var i = 0; i < 56; i++) {
        if (i >= steps || trans < 0.04) { break; }
        let p = ro + rd * s;
        // Repeated architectural shelf bays & luminous thin gold timeline strings
        let cell = fract(p * 0.28 + 0.5) - 0.5;
        let dx = abs(cell.x);
        let dy = abs(cell.y);
        let dz = abs(cell.z);

        let beamXY = exp(-(dx * dx + dy * dy) * 320.0);
        let beamXZ = exp(-(dx * dx + dz * dz) * 320.0);
        let beamYZ = exp(-(dy * dy + dz * dz) * 320.0);
        let fineStr = (beamXY + beamXZ + beamYZ) * 0.26 * gridAmt;

        // Subtle warm backlit dust haze along intersecting bookshelves (creates deep cinematic depth!)
        let wallPlane = exp(-min(dx, dy) * 28.0) * 0.045;
        let depthFade = exp(-s * 0.075);
        let warmDust = mix(vec3<f32>(0.55, 0.26, 0.08), vec3<f32>(1.45, 0.96, 0.42), clamp(fineStr * 2.2, 0.0, 1.0));
        acc += trans * warmDust * (fineStr + wallPlane * goldAmt) * depthFade * stepLen * 0.85;
        trans *= exp(-wallPlane * 0.14 * stepLen);
        s += stepLen * (1.0 + s * 0.035);
    }
    col += acc;

    // 2. Hero 4D Tesseract hypercube (all 16 vertices & 32 exact projected edges, razor smooth!)
    let a4 = t * rotSpd * 0.65;
    let b4 = t * rotSpd * 0.42 + 0.45;
    var verts = array<vec3<f32>, 16>();
    for (var idx = 0; idx < 16; idx++) {
        let vx = select(-1.0, 1.0, (idx & 1) != 0);
        let vy = select(-1.0, 1.0, (idx & 2) != 0);
        let vz = select(-1.0, 1.0, (idx & 4) != 0);
        let vw = select(-1.0, 1.0, (idx & 8) != 0);
        verts[idx] = tsProj4(vec4<f32>(vx, vy, vz, vw), a4, b4);
    }

    var edgeGlow = vec3<f32>(0.0);
    for (var i = 0; i < 16; i++) {
        for (var bit = 0; bit < 4; bit++) {
            let j = i ^ (1 << u32(bit));
            if (j > i) {
                let d = tsSegDist(ro, rd, verts[i], verts[j]);
                let isW = bit == 3;
                let core = exp(-d * d * 2400.0);
                let halo = exp(-d * 18.0) * 0.16;
                let eCol = select(vec3<f32>(1.55, 1.12, 0.52), vec3<f32>(0.42, 0.88, 1.65), isW);
                edgeGlow += eCol * (core * 1.45 + halo) * goldAmt;
            }
        }
    }
    // Pinpoint luminous vertex junctions
    for (var i = 0; i < 16; i++) {
        let dv = length(cross(verts[i] - ro, rd));
        edgeGlow += vec3<f32>(1.65, 1.42, 1.05) * exp(-dv * dv * 950.0) * 1.25;
    }

    col += edgeGlow;
    return vec4<f32>(safeColor(col), 1.0);
}
