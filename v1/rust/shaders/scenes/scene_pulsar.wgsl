// Scene 02: PSR J0737 — Binary Neutron Star Inspiral & Gravitational-Wave Fabric (WGSL)

fn distToSegment(p: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> vec2<f32> {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
    return vec2<f32>(length(pa - ba * h), h);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let fc = in.uv * u_res();
    let ro = u_camPos();
    let rd = getCameraRay(ndc);

    let t = u_worldTime();
    let freq = mix(0.65, 2.85, u_paramA());
    let jetGain = mix(0.45, 1.55, u_paramB());
    let strain = mix(0.25, 1.35, u_paramC());

    let phase = t * freq;
    let orbitR = 2.35 - 0.35 * (0.5 + 0.5 * sin(t * 0.25));
    let s1 = vec3<f32>(cos(phase) * orbitR, 0.0, sin(phase) * orbitR);
    let s2 = -s1;

    let spin1 = t * 4.8;
    let spin2 = -t * 4.1 + 1.1;
    let j1 = normalize(vec3<f32>(sin(0.48) * cos(spin1), cos(0.48), sin(0.48) * sin(spin1)));
    let j2 = normalize(vec3<f32>(sin(0.44) * cos(spin2), cos(0.44), sin(0.44) * sin(spin2)));

    let c1 = mix(vec3<f32>(0.24, 0.78, 1.35), vec3<f32>(0.38, 0.92, 1.45), fract(u_seed() * 0.31));
    let c2 = mix(vec3<f32>(0.95, 0.34, 1.25), vec3<f32>(1.22, 0.45, 0.82), fract(u_seed() * 0.57));

    let col = deepSpaceSky(rd, u_seed() + 0.41) * 0.85;
    var accum = vec3<f32>(0.0);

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
                let polar = pow(abs(dot(n, jc)), 4.5);
                let tex = fbm3Fast(n * 8.0 + vec3<f32>(t * 0.6));
                starCol = cc * (0.45 + 0.65 * tex + polar * 1.15)
                        + vec3<f32>(0.95, 1.05, 1.25) * (polar * 0.85 + pow(1.0 - ndv, 2.8) * 0.72);
            }
        }
    }

    let q = u_quality();
    let steps = select(select(select(72, 54, q == 2), 42, q == 1), 32, q == 0);
    let maxD = 28.0;
    let dt = maxD / f32(steps);
    let jitter = hash12(fc + vec2<f32>(fract(u_time()) * 31.7));
    var dist = dt * jitter;

    for (var i = 0; i < 74; i++) {
        if (i >= steps || dist >= tHit || dist > maxD) { break; }
        let p = ro + rd * dist;
        let r = length(p);

        for (var k = 0; k < 2; k++) {
            let sc = select(s2, s1, k == 0);
            let jc = select(j2, j1, k == 0);
            let cc = select(c2, c1, k == 0);
            let qp = p - sc;
            let d = length(qp);
            accum += cc * exp(-d * 3.4) * dt * 0.48;

            let along = dot(qp, jc);
            let perp = length(qp - jc * along);
            let coneW = 0.045 + abs(along) * 0.042;
            let jetMask = exp(-perp * perp / (coneW * coneW)) * exp(-abs(along) * 0.16) * smoothstep(0.38, 0.85, abs(along));
            if (jetMask > 0.004) {
                let pulse = 0.74 + 0.26 * sin(abs(along) * 4.2 - t * 12.0 + f32(k) * 2.1);
                accum += mix(cc, vec3<f32>(1.15, 1.25, 1.45), 0.28) * jetMask * pulse * jetGain * dt * 0.72;
            }

            let axY = dot(qp, jc);
            let axR = length(qp - jc * axY);
            let shell = abs(length(vec2<f32>(axR - 1.12, axY * 0.74)) - 0.032);
            if (shell < 0.18) {
                let az = atan2(qp.z, qp.x);
                let ribs = pow(max(sin(az * 6.0 + t * 2.2 * select(-1.0, 1.0, k == 0)), 0.0), 8.0);
                accum += cc * exp(-shell * 28.0) * (0.12 + 0.55 * ribs) * dt * 0.42;
            }
        }

        let br = distToSegment(p, s1, s2);
        if (br.x < 0.72) {
            let bn = noise2(p.xz * 2.0 - vec2<f32>(t * 1.4, t * 0.9));
            let bridge = exp(-br.x * br.x * 9.5) * (0.35 + 0.85 * bn);
            accum += mix(c1, c2, br.y) * bridge * dt * 0.55;
        }

        if (abs(p.y) < 0.44 && r > 1.8 && r < 11.0) {
            let ang = atan2(p.z, p.x);
            let spiral = ang - phase - r * 1.38;
            let cw = cos(spiral * 2.0) * 0.5 + 0.5;
            let cw2 = cw * cw;
            let wave = cw2 * cw2 * cw2;
            let turb = noise2(vec2<f32>(p.x * 0.7, p.z * 0.7 - t * 0.18));
            let disk = exp(-p.y * p.y * 14.0) * smoothstep(1.8, 3.0, r) * smoothstep(11.0, 4.5, r);
            let dCol = mix(c2, c1, 0.5 + 0.5 * sin(spiral));
            accum += dCol * disk * wave * (0.35 + 0.75 * turb) * dt * 0.36;
        }

        let gridVis = mix(0.55, 1.0, u_showGrid());
        if (r < 17.0 && p.y < 0.1 && p.y > -4.6) {
            let ang = atan2(p.z, p.x);
            let gwWave = cos(2.0 * ang - r * 2.05 + 2.0 * phase) * (1.25 / (1.0 + r * 0.25)) * strain;
            let well = -2.1 / (1.0 + 0.32 * r * r);
            let memY = -1.65 + well + gwWave * 0.42 * smoothstep(1.4, 3.5, r);
            let dMem = abs(p.y - memY);
            if (dMem < 0.12) {
                let gx = abs(fract(p.x * 0.65 + 0.5) - 0.5);
                let gz = abs(fract(p.z * 0.65 + 0.5) - 0.5);
                let gridLine = smoothstep(0.042, 0.012, min(gx, gz));
                let crest = smoothstep(-0.35, 0.9, gwWave);
                var gwCol = mix(vec3<f32>(0.08, 0.38, 0.88), vec3<f32>(0.28, 0.92, 1.25), crest);
                gwCol = mix(gwCol, vec3<f32>(1.05, 0.36, 1.18), crest * 0.42 * strain);
                let fade = smoothstep(17.0, 6.5, r) * smoothstep(0.4, 1.4, r);
                accum += gwCol * gridLine * smoothstep(0.12, 0.02, dMem) * fade * gridVis * dt * 0.72;
            }
        }
        dist += dt * (0.9 + r * 0.02);
    }

    let outCol = select(col, starCol, tHit < 1e5) + accum;
    return vec4<f32>(safeColor(outCol), 1.0);
}
