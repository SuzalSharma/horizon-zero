// Scene 02: PSR J0737 — NASA Goddard / Universe-Sandbox Binary Millisecond Pulsar (WGSL)
// Complete visual overhaul:
//  - Analytical 3D magnetic dipole field-line cages (r = L·sin²θ) spinning around each neutron star!
//  - Zero-stipple analytical relativistic synchrotron jets with helical Poynting-flux cores!
//  - Crisp 10^6 K magnetized neutron star crusts with glowing X-ray polar caps & L1 tidal arc
//  - Razor-clean quadrupole GW spacetime membrane + ionized pulsar wind nebula spiral!

fn distToSeg(p: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> vec2<f32> {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return vec2<f32>(length(pa - ba * h), h);
}

// Exact shortest distance between ray (ro + s*rd, s>=0) and 3D segment (a, b) — ZERO stipple noise!
fn rayToSegDist(ro: vec3<f32>, rd: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> vec3<f32> {
    let u = rd;
    let v = b - a;
    let w = ro - a;
    let uu = 1.0;
    let uv = dot(u, v);
    let vv = max(dot(v, v), 1e-6);
    let uw = dot(u, w);
    let vw = dot(v, w);
    let denom = max(uu * vv - uv * uv, 1e-6);
    var t = clamp((uu * vw - uv * uw) / denom, 0.0, 1.0);
    let s = max(uv * t - uw, 0.0);
    // Re-clamp t for s=0 case
    if (s <= 0.0) { t = clamp(vw / vv, 0.0, 1.0); }
    let d = length((ro + u * s) - (a + v * t));
    return vec3<f32>(d, s, t); // x=dist, y=ray_s, z=seg_u
}

fn rayToRayDist(ro: vec3<f32>, rd: vec3<f32>, a: vec3<f32>, dir: vec3<f32>) -> vec2<f32> {
    let w = ro - a;
    let b = dot(rd, dir);
    let c = dot(rd, w);
    let f = dot(dir, w);
    let denom = max(1.0 - b * b, 1e-5);
    let s = max((b * f - c) / denom, 0.0);
    let k = (f - b * c) / denom;
    let d = length((ro + rd * s) - (a + dir * k));
    return vec2<f32>(d, k); // x=closest_dist, y=signed_along_jet
}

fn dipolePoint(sc: vec3<f32>, jAxis: vec3<f32>, uAxis: vec3<f32>, vAxis: vec3<f32>, phi: f32, theta: f32, lShell: f32) -> vec3<f32> {
    let st = sin(theta);
    let ct = cos(theta);
    let r = lShell * st * st;
    let rad = uAxis * cos(phi) + vAxis * sin(phi);
    return sc + jAxis * (r * ct) + rad * (r * st);
}

fn memHeight(x: f32, z: f32, phase: f32, strain: f32) -> vec2<f32> {
    let r = sqrt(x * x + z * z);
    let ang = atan2(z, x);
    let gw = cos(2.0 * ang - r * 2.0 + 2.0 * phase) * (1.25 / (1.0 + r * 0.22)) * strain;
    let well = -2.15 / (1.0 + 0.36 * r * r);
    return vec2<f32>(-2.05 + well + gw * 0.36 * smoothstep(1.2, 3.8, r), gw);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let freq = mix(0.60, 2.50, u_paramA());
    let jetGain = mix(0.55, 1.65, u_paramB());
    let strain = mix(0.32, 1.40, u_paramC());

    let phase = t * freq;
    let orbitR = 2.45 - 0.22 * (0.5 + 0.5 * sin(t * 0.24));
    let s1 = vec3<f32>(cos(phase) * orbitR, 0.0, sin(phase) * orbitR);
    let s2 = -s1;
    let spin1 = t * 4.4;
    let spin2 = -t * 3.8 + 1.25;
    let j1 = normalize(vec3<f32>(sin(0.42) * cos(spin1), cos(0.42), sin(0.42) * sin(spin1)));
    let j2 = normalize(vec3<f32>(sin(0.38) * cos(spin2), cos(0.38), sin(0.38) * sin(spin2)));
    let c1 = vec3<f32>(0.22, 0.88, 1.65);
    let c2 = vec3<f32>(1.18, 0.42, 1.65);

    var col = deepSpaceSky(rd, u_seed() + 0.41) * 0.92;
    var accum = vec3<f32>(0.0);

    // 1. Intersect twin 10^6 K magnetized neutron stars with glowing X-ray polar caps & crust fissures
    var tHit = 1e6;
    var starCol = vec3<f32>(0.0);
    let starR = 0.50;
    for (var k = 0; k < 2; k++) {
        let sc = select(s2, s1, k == 0);
        let jc = select(j2, j1, k == 0);
        let cc = select(c2, c1, k == 0);
        let oc = ro - sc;
        let b = dot(oc, rd);
        let disc = b * b - (dot(oc, oc) - starR * starR);
        if (disc > 0.0) {
            let th = -b - sqrt(disc);
            if (th > 0.0 && th < tHit) {
                tHit = th;
                let p = ro + rd * th;
                let n = normalize(p - sc);
                let ndv = max(dot(n, -rd), 0.0);
                // Rotating crust coordinates
                let rAng = select(spin2, spin1, k == 0);
                let uAx = normalize(cross(jc, vec3<f32>(0.0, 0.0, 1.0) + vec3<f32>(0.01, 0.0, 0.0)));
                let vAx = cross(jc, uAx);
                let rn = vec3<f32>(dot(n, uAx) * cos(rAng) - dot(n, vAx) * sin(rAng), dot(n, jc), dot(n, uAx) * sin(rAng) + dot(n, vAx) * cos(rAng));
                let crust = ridgedFbm3(rn * 9.5 + vec3<f32>(f32(k) * 5.2, 0.0, 0.0));
                let spots = fbm3Fast(rn * 5.5);
                let polarCap = smoothstep(0.76, 0.96, abs(dot(n, jc)));
                let rim = pow(max(1.0 - ndv, 0.0), 2.8);
                let hotCore = vec3<f32>(1.65, 1.82, 2.25);
                starCol = mix(cc * 0.42, cc * 1.45, spots)
                        + hotCore * (polarCap * 1.55 + pow(crust, 3.0) * 0.55 + rim * 0.72);
            }
        }
    }

    // 2. Silky analytical atmospheric halo + razor-smooth relativistic synchrotron jets (ZERO stipple!)
    for (var k = 0; k < 2; k++) {
        let sc = select(s2, s1, k == 0);
        let jc = select(j2, j1, k == 0);
        let cc = select(c2, c1, k == 0);
        let sp = select(spin2, spin1, k == 0);

        // Soft glowing corona around each neutron star
        let closestR = length(cross(ro - sc, rd));
        let tStar = -dot(ro - sc, rd);
        if (tStar > 0.0 && (tStar < tHit || closestR > starR * 0.92)) {
            let h = max(closestR - starR, 0.0);
            accum += cc * (exp(-h * 4.2) * 0.65 + exp(-h * 1.35) * 0.20) * (0.9 + 0.14 * u_audioBass());
        }

        // Analytical synchrotron jet beam + helical inner Poynting-flux filament
        let dj = rayToRayDist(ro, rd, sc, jc);
        let along = dj.y;
        let perp = dj.x;
        let absA = abs(along);
        if (absA > starR * 0.85 && absA < 22.0) {
            let coneW = 0.036 + absA * 0.028;
            let coreW = 0.016 + absA * 0.008;
            let sJet = dot(ro + rd * max(dot(sc + jc * along - ro, rd), 0.0) - ro, rd);
            if (sJet > 0.0 && sJet < tHit) {
                let sheath = exp(-perp * perp / (coneW * coneW * 1.8));
                let core = exp(-perp * perp / (coreW * coreW));
                let helical = 0.88 + 0.12 * sin(absA * 4.2 - t * 14.0 + sp * 2.0);
                let shockKnots = 0.90 + 0.10 * pow(0.5 + 0.5 * sin(absA * 1.9 - t * 8.5 + f32(k) * 1.7), 2.0);
                let fade = exp(-absA * 0.105) * smoothstep(starR * 0.85, starR * 1.25, absA);
                let jetCol = cc * sheath * 1.08 + vec3<f32>(1.55, 1.72, 2.35) * core * 1.45;
                accum += jetCol * helical * shockKnots * fade * jetGain;
            }
        }

        // 3. Silky smooth 3D rotating magnetic dipole field-line arches (r = L·sin²θ, 8 arches × 16 segs!)
        let uAx = normalize(cross(jc, vec3<f32>(0.0, 0.0, 1.0) + vec3<f32>(0.01, 0.0, 0.0)));
        let vAx = cross(jc, uAx);
        let lShell = 2.08 + 0.14 * sin(f32(k) * 2.1 + t * 0.4);
        for (var m = 0; m < 8; m++) {
            let phi = f32(m) * (TAU / 8.0) + sp * 0.35;
            var prevPt = dipolePoint(sc, jc, uAx, vAx, phi, 0.16, lShell);
            var minD = 1e6;
            var bestTh = 0.5 * PI;
            for (var seg = 1; seg <= 16; seg++) {
                let th = mix(0.16, PI - 0.16, f32(seg) / 16.0);
                let nextPt = dipolePoint(sc, jc, uAx, vAx, phi, th, lShell);
                let rs = rayToSegDist(ro, rd, prevPt, nextPt);
                if (rs.y < tHit && rs.x < minD) {
                    minD = rs.x;
                    bestTh = mix(mix(0.16, PI - 0.16, f32(seg - 1) / 16.0), th, rs.z);
                }
                prevPt = nextPt;
            }
            if (minD < 0.16) {
                let wire = exp(-minD * minD * 1750.0);
                let glow = exp(-minD * minD * 200.0) * 0.18;
                let pulse = 0.72 + 0.28 * sin(bestTh * 3.0 - t * 6.5 + f32(m) * 0.9);
                let poleFade = smoothstep(0.12, 0.48, bestTh) * smoothstep(PI - 0.12, PI - 0.48, bestTh);
                accum += mix(cc, vec3<f32>(1.45, 1.72, 2.3), wire * 0.55) * (wire * 0.92 + glow) * pulse * (0.4 + 0.6 * poleFade);
            }
        }
    }

    // 4. Razor-clean analytical quadrupole GW spacetime membrane
    let gridVis = mix(0.58, 1.0, u_showGrid());
    var prevP = ro + rd * 1.0;
    var prevD = prevP.y - memHeight(prevP.x, prevP.z, phase, strain).x;
    for (var m = 1; m <= 62; m++) {
        let s = 1.0 + f32(m) * 0.46;
        if (s > tHit) { break; }
        let p = ro + rd * s;
        let mh = memHeight(p.x, p.z, phase, strain);
        let d = p.y - mh.x;
        if (prevD * d <= 0.0) {
            let f = abs(prevD) / max(abs(d - prevD), 1e-5);
            let hp = mix(prevP, p, clamp(f, 0.0, 1.0));
            let r = length(hp.xz);
            if (r > 0.6 && r < 20.0) {
                let gw = memHeight(hp.x, hp.z, phase, strain).y;
                let lx = abs(fract(hp.x * 0.65 + 0.5) - 0.5);
                let lz = abs(fract(hp.z * 0.65 + 0.5) - 0.5);
                let lineAA = smoothstep(0.026, 0.005, min(lx, lz));
                let crest = smoothstep(-0.25, 0.92, gw);
                var gwCol = mix(vec3<f32>(0.05, 0.24, 0.72), vec3<f32>(0.22, 0.92, 1.48), crest);
                gwCol = mix(gwCol, vec3<f32>(0.98, 0.36, 1.42), crest * 0.45 * strain);
                let fade = smoothstep(20.0, 7.5, r) * smoothstep(0.6, 1.8, r);
                let sheen = 0.055 * smoothstep(-0.05, 0.92, gw);
                accum += gwCol * (lineAA * 0.88 + sheen) * fade * gridVis;
            }
            break;
        }
        prevP = p; prevD = d;
    }

    // 5. Crisp ionized spiral pulsar wind nebula & subtle L1 tidal plasma bridge (analytical plane hit!)
    if (abs(rd.y) > 1e-4) {
        let tp = -ro.y / rd.y;
        if (tp > 0.5 && tp < tHit) {
            let pp = ro + rd * tp;
            let pr = length(pp.xz);
            if (pr > 1.2 && pr < 12.5) {
                let ang = atan2(pp.z, pp.x);
                let spPhase = ang - phase - pr * 1.42;
                let arms = pow(max(cos(spPhase * 2.0) * 0.5 + 0.5, 0.0), 4.5);
                let fineRip = 0.6 + 0.4 * noise2(vec2<f32>(cos(spPhase), sin(spPhase)) * (pr * 0.85));
                let fade = smoothstep(1.2, 2.8, pr) * smoothstep(12.5, 3.8, pr);
                let nebCol = mix(c2, c1, 0.5 + 0.5 * sin(spPhase));
                accum += nebCol * arms * fineRip * fade * 0.36;
            }
        }
    }
    // Smooth analytical glowing plasma bridge connecting s1 <-> s2
    let br = rayToSegDist(ro, rd, s1, s2);
    if (br.y < tHit && br.x < 0.65) {
        let coreB = exp(-br.x * br.x * 26.0);
        let softB = exp(-br.x * br.x * 5.2) * 0.25;
        let flow = 0.65 + 0.35 * sin(br.z * 14.0 - t * 5.2);
        accum += mix(c1, c2, br.z) * (coreB + softB) * flow * 0.72;
    }

    let outCol = select(col, starCol, tHit < 1e5) + accum;
    return vec4<f32>(safeColor(outCol), 1.0);
}
