// Scene 04: EUROPA ABYSS — Sub-Glacial Ocean & Bioluminescent Leviathans (WGSL)

fn causticPattern(p: vec2<f32>, t: f32) -> f32 {
    var i = p;
    var c = 0.0;
    let inten = 0.06;
    for (var n = 0; n < 2; n++) {
        let tn = t * (0.6 - 0.22 * f32(n));
        i = p + vec2<f32>(cos(tn - i.x) + sin(tn + i.y), sin(tn - i.y) + cos(tn + i.x));
        c += 1.0 / max(length(vec2<f32>(p.x / (sin(i.x + tn) / inten + 1e-4), p.y / (cos(i.y + tn) / inten + 1e-4))), 0.06);
    }
    return clamp(pow(c * 0.018, 1.45), 0.0, 1.4);
}

fn sdJellyfish(p: vec3<f32>, center: vec3<f32>, scale: f32, t: f32, phase: f32) -> f32 {
    var q = (p - center) / scale;
    let pulse = 1.0 + 0.14 * sin(t * 2.1 + phase);
    q.x *= pulse;
    q.z *= pulse;
    q.y -= 0.07 * sin(t * 2.1 + phase);

    let ang = atan2(q.z, q.x);
    let scallop = 0.055 * sin(ang * 8.0) * smoothstep(0.3, -0.25, q.y);
    var bell = length(vec3<f32>(q.x, max(q.y, 0.0) * 1.25 + min(q.y, 0.0) * 0.6, q.z)) - (0.82 + scallop);
    bell = max(bell, -(q.y + 0.22 + 0.12 * exp(-dot(q.xz, q.xz) * 1.8)));

    let rXZ = length(q.xz);
    var d = bell;
    if (q.y < 0.02 && q.y > -2.65) {
        let wave = sin(q.y * 3.4 + t * 2.8 + ang * 2.0 + phase) * 0.12 * clamp(-q.y * 0.48, 0.0, 1.15);
        let ribbon = abs(sin(ang * 4.0)) * 0.36;
        let tDist = length(vec2<f32>(rXZ - 0.36 - wave, ribbon * 0.45)) - mix(0.058, 0.022, clamp(-q.y * 0.38, 0.0, 1.0));
        d = smin(d, tDist, 0.08);
    }
    return d * scale;
}

fn mapEuropa(p: vec3<f32>, t: f32) -> vec2<f32> {
    let ceilNoise = noise2(p.xz * 0.18 + vec2<f32>(1.3, 2.7)) * 2.8;
    let ceilD = (5.8 - p.y) - ceilNoise * 0.65;
    let floorD = (p.y + 5.4) - noise2(p.xz * 0.22) * 1.6;
    let wall = 11.2 - abs(p.x + sin(p.z * 0.14) * 2.5) - noise2(p.zy * 0.16) * 2.2;
    let dEnv = min(min(ceilD, floorD), wall);

    let j0 = sdJellyfish(p, vec3<f32>(sin(t * 0.32) * 1.8, 0.9 + sin(t * 0.48) * 0.45, -1.4), 1.32, t, 0.0);
    let j1 = sdJellyfish(p, vec3<f32>(-3.6 + cos(t * 0.26) * 0.9, 1.9 + cos(t * 0.4) * 0.35, -5.6), 0.90, t * 1.06, 2.1);
    let j2 = sdJellyfish(p, vec3<f32>(3.6 + sin(t * 0.24) * 0.9, -0.7 + sin(t * 0.44) * 0.35, -6.2), 0.80, t * 0.95, 4.3);
    let dJ = min(min(j0, j1), j2);
    if (dJ < dEnv) { return vec2<f32>(dJ, 1.0); }
    return vec2<f32>(dEnv, 0.0);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = vec3<f32>(u_camPos().x * 0.32, clamp(u_camPos().y * 0.20 + 0.35, -2.2, 3.0), clamp(u_camPos().z * 0.55, 3.2, 11.5));
    let rd = getCameraRay(ndc);

    let t = u_worldTime();
    let shaftAmt = mix(0.25, 1.15, u_paramA());
    let bioAmt = mix(0.45, 1.45, u_paramB());
    let drift = mix(0.2, 1.3, u_paramC());

    let abyssCol = mix(vec3<f32>(0.004, 0.022, 0.062), vec3<f32>(0.008, 0.052, 0.115), smoothstep(-0.35, 0.72, rd.y));
    let bioA = mix(vec3<f32>(0.08, 0.98, 0.92), vec3<f32>(0.18, 0.78, 1.25), fract(u_seed() * 0.39));
    let bioB = mix(vec3<f32>(0.88, 0.22, 1.15), vec3<f32>(0.20, 1.25, 0.72), fract(u_seed() * 0.61));

    let q = u_quality();
    let steps = select(select(select(72, 54, q == 2), 42, q == 1), 32, q == 0);
    var dist = 0.0;
    let maxD = 32.0;
    var hit = false;
    var matId = 0.0;
    var p = ro;
    var glow = vec3<f32>(0.0);

    let j0p = vec3<f32>(sin(t * 0.32 * drift) * 1.8, 0.9 + sin(t * 0.48 * drift) * 0.45, -1.4);
    let j1p = vec3<f32>(-3.6 + cos(t * 0.26 * drift) * 0.9, 1.9 + cos(t * 0.4 * drift) * 0.35, -5.6);
    let j2p = vec3<f32>(3.6 + sin(t * 0.24 * drift) * 0.9, -0.7 + sin(t * 0.44 * drift) * 0.35, -6.2);

    for (var i = 0; i < 74; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        let m = mapEuropa(p, t * drift);
        matId = m.y;

        if ((i & 7) == 0 && p.y > -3.2 && dist < 22.0) {
            let caust = causticPattern(p.xz * 0.24 + vec2<f32>(p.y * 0.14, 0.0), t * 0.5 * drift);
            let topFade = smoothstep(-3.2, 4.6, p.y);
            let distFade = exp(-dist * 0.11);
            glow += vec3<f32>(0.12, 0.56, 0.92) * caust * topFade * distFade * shaftAmt * 0.092;
        }
        let g0 = exp(-length(p - j0p) * 1.65);
        let g1 = exp(-length(p - j1p) * 1.95);
        let g2 = exp(-length(p - j2p) * 2.05);
        glow += (bioA * g0 + bioB * (g1 + g2) * 0.72) * bioAmt * 0.022 * (0.9 + 0.25 * u_audioEnergy());

        if (m.x < 0.022) { hit = true; break; }
        dist += clamp(m.x * 0.72, 0.11, 1.05);
        if (dist > maxD) { break; }
    }

    var col = abyssCol;
    if (hit) {
        let e = 0.025;
        let d0 = mapEuropa(p, t * drift).x;
        let n = normalize(vec3<f32>(
            mapEuropa(p + vec3<f32>(e, 0.0, 0.0), t * drift).x - d0,
            mapEuropa(p + vec3<f32>(0.0, e, 0.0), t * drift).x - d0,
            mapEuropa(p + vec3<f32>(0.0, 0.0, e), t * drift).x - d0
        ) + vec3<f32>(1e-6));

        if (matId > 0.5) {
            let ndv = max(dot(n, -rd), 0.0);
            let fres = pow(1.0 - ndv, 2.4);
            let ribs = pow(max(sin(atan2(p.z, p.x) * 8.0 + p.y * 2.5 - t * 2.4), 0.0), 4.0);
            var tissue = mix(vec3<f32>(0.05, 0.28, 0.48), bioA, 0.35 + 0.45 * fres);
            tissue = mix(tissue, bioB, 0.48 * ribs * smoothstep(2.4, -1.8, p.y));
            col = tissue * (0.42 + 1.15 * fres + 0.55 * ribs) * bioAmt;
        } else {
            let caust = causticPattern(p.xz * 0.4, t * 0.6 * drift);
            let upL = max(n.y * 0.6 + 0.4, 0.0);
            let baseIce = select(vec3<f32>(0.015, 0.065, 0.12), vec3<f32>(0.04, 0.22, 0.38), p.y > 0.0);
            col = baseIce * (0.45 + 0.85 * upL) + vec3<f32>(0.16, 0.72, 1.05) * caust * upL * shaftAmt * 0.52;
        }
        col = mix(col, abyssCol, 1.0 - exp(-dist * 0.082));
    }

    for (var l = 0; l < 2; l++) {
        let sp = rd * select(32.0, 18.0, l == 0) + vec3<f32>(t * 0.10, -t * 0.22, t * 0.07);
        let id = floor(sp);
        let f = fract(sp) - 0.5;
        let rnd = hash33(id + vec3<f32>(f32(l) * 19.7));
        if (rnd.x > 0.93) {
            let dd = length(f - (rnd - 0.5) * 0.5);
            let speck = exp(-dd * dd * 125.0) * (0.45 + 0.55 * sin(t * 2.8 + rnd.y * 20.0));
            col += mix(bioA, bioB, rnd.z) * speck * 0.85;
        }
    }

    return vec4<f32>(safeColor(col + glow), 1.0);
}
