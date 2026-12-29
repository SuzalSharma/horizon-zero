// Scene 02: PSR J0737 — Binary Neutron Star Inspiral & Silky GW Spacetime Grid (WGSL)
// Eliminates grainy stipple grid via exact surface-crossing membrane solver + crisp
// synchrotron relativistic jets + curved magnetic dipole field shells!

fn distToSegment(p: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> vec2<f32> {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return vec2<f32>(length(pa - ba * h), h);
}

fn memHeight(x: f32, z: f32, phase: f32, strain: f32) -> vec2<f32> {
    let r = sqrt(x * x + z * z);
    let ang = atan2(z, x);
    let gw = cos(2.0 * ang - r * 2.1 + 2.0 * phase) * (1.2 / (1.0 + r * 0.22)) * strain;
    let well = -2.05 / (1.0 + 0.34 * r * r);
    return vec2<f32>(-1.75 + well + gw * 0.40 * smoothstep(1.3, 3.6, r), gw);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let freq = mix(0.65, 2.65, u_paramA());
    let jetGain = mix(0.50, 1.55, u_paramB());
    let strain = mix(0.30, 1.35, u_paramC());

    let phase = t * freq;
    let orbitR = 2.35 - 0.30 * (0.5 + 0.5 * sin(t * 0.25));
    let s1 = vec3<f32>(cos(phase) * orbitR, 0.0, sin(phase) * orbitR);
    let s2 = -s1;
    let spin1 = t * 4.8;
    let spin2 = -t * 4.1 + 1.1;
    let j1 = normalize(vec3<f32>(sin(0.46) * cos(spin1), cos(0.46), sin(0.46) * sin(spin1)));
    let j2 = normalize(vec3<f32>(sin(0.42) * cos(spin2), cos(0.42), sin(0.42) * sin(spin2)));
    let c1 = vec3<f32>(0.24, 0.84, 1.48);
    let c2 = vec3<f32>(1.08, 0.38, 1.38);

    var col = deepSpaceSky(rd, u_seed() + 0.41) * 0.78;
    var accum = vec3<f32>(0.0);

    var tHit = 1e6;
    var starCol = vec3<f32>(0.0);
    let starR = 0.52;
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
                let polar = pow(abs(dot(n, jc)), 4.2);
                let tex = fbm3Fast(n * 8.5 + vec3<f32>(t * 0.65));
                starCol = cc * (0.48 + 0.62 * tex + polar * 1.4)
                        + vec3<f32>(1.15, 1.25, 1.55) * (polar * 0.95 + pow(1.0 - ndv, 2.6) * 0.78);
            }
        }
    }

    // Silky anti-aliased surface crossing pass for the quadrupole GW spacetime membrane!
    let gridVis = mix(0.62, 1.0, u_showGrid());
    var prevP = ro + rd * 1.0;
    var prevD = prevP.y - memHeight(prevP.x, prevP.z, phase, strain).x;
    for (var m = 1; m <= 60; m++) {
        let s = 1.0 + f32(m) * 0.44;
        if (s > tHit) { break; }
        let p = ro + rd * s;
        let mh = memHeight(p.x, p.z, phase, strain);
        let d = p.y - mh.x;
        if (prevD * d <= 0.0) {
            let f = abs(prevD) / max(abs(d - prevD), 1e-5);
            let hp = mix(prevP, p, clamp(f, 0.0, 1.0));
            let r = length(hp.xz);
            if (r > 0.5 && r < 18.0) {
                let gw = memHeight(hp.x, hp.z, phase, strain).y;
                let lx = abs(fract(hp.x * 0.62 + 0.5) - 0.5);
                let lz = abs(fract(hp.z * 0.62 + 0.5) - 0.5);
                let lineAA = smoothstep(0.036, 0.008, min(lx, lz));
                let crest = smoothstep(-0.3, 0.95, gw);
                var gwCol = mix(vec3<f32>(0.07, 0.34, 0.92), vec3<f32>(0.26, 0.96, 1.38), crest);
                gwCol = mix(gwCol, vec3<f32>(1.12, 0.42, 1.32), crest * 0.48 * strain);
                let fade = smoothstep(18.0, 7.2, r) * smoothstep(0.5, 1.6, r);
                let sheen = 0.06 * smoothstep(-0.1, 0.9, gw);
                accum += gwCol * (lineAA * 0.95 + sheen) * fade * gridVis;
            }
            break;
        }
        prevP = p; prevD = d;
    }

    // Smooth noise-free analytical relativistic synchrotron jets & magnetosphere glow
    let q = u_quality();
    let steps = select(select(select(64, 48, q == 2), 38, q == 1), 28, q == 0);
    let maxD = 26.0;
    let dt = maxD / f32(steps);
    let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 17.3)) - 0.5) * 0.14;
    var dist = 0.4 + dt * (0.5 + jitter);
    for (var i = 0; i < 66; i++) {
        if (i >= steps || dist >= tHit || dist > maxD) { break; }
        let p = ro + rd * dist;
        let r = length(p);
        for (var k = 0; k < 2; k++) {
            let sc = select(s2, s1, k == 0);
            let jc = select(j2, j1, k == 0);
            let cc = select(c2, c1, k == 0);
            let qp = p - sc;
            let d = length(qp);
            accum += cc * exp(-d * 3.1) * dt * 0.42;

            let along = dot(qp, jc);
            let perp = length(qp - jc * along);
            let coneW = 0.042 + abs(along) * 0.036;
            let jetMask = exp(-perp * perp / (coneW * coneW)) * exp(-abs(along) * 0.15) * smoothstep(0.35, 0.85, abs(along));
            if (jetMask > 0.004) {
                let core = exp(-perp * perp / (coneW * coneW * 0.22));
                let knot = 0.78 + 0.22 * sin(abs(along) * 4.5 - t * 11.0 + f32(k) * 2.1);
                accum += (cc * jetMask + vec3<f32>(1.25, 1.35, 1.65) * core * 0.65) * knot * jetGain * dt * 0.82;
            }
        }
        let br = distToSegment(p, s1, s2);
        if (br.x < 0.72) {
            let bridge = exp(-br.x * br.x * 11.0) * (0.65 + 0.35 * sin(br.y * 10.0 - t * 4.0));
            accum += mix(c1, c2, br.y) * bridge * dt * 0.48;
        }
        if (abs(p.y) < 0.35 && r > 1.8 && r < 11.5) {
            let ang = atan2(p.z, p.x);
            let spiral = ang - phase - r * 1.35;
            let wave = pow(max(cos(spiral * 2.0) * 0.5 + 0.5, 0.0), 5.0);
            let disk = exp(-p.y * p.y * 18.0) * smoothstep(1.8, 3.0, r) * smoothstep(11.5, 4.5, r);
            accum += mix(c2, c1, 0.5 + 0.5 * sin(spiral)) * disk * wave * dt * 0.44;
        }
        dist += dt;
    }

    let outCol = select(col, starCol, tHit < 1e5) + accum;
    return vec4<f32>(safeColor(outCol), 1.0);
}
