// Scene 15: EXOTERRAIN — Martian Sunset Mesas, Binary-Search Horizon & Apollo Moon (WGSL)

fn terrainH(p: vec2<f32>, rugged: f32) -> f32 {
    let valley = smoothstep(2.2, 13.5, abs(p.x - sin(p.y * 0.085) * 3.6));
    var ridge = 0.0;
    var amp = 2.45 * rugged;
    let freq = 0.135;
    var q = p;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 4; i++) {
        let n = 1.0 - abs(noise2(q * freq) * 2.0 - 1.0);
        ridge += amp * n * n;
        q = m * q * 1.92;
        amp *= 0.36;
    }
    let strata = sin(ridge * 4.2) * 0.045;
    return ((ridge + strata) * (0.28 + 0.86 * valley)) - 2.6;
}

fn terrainShadow(p: vec3<f32>, sunDir: vec3<f32>, rugged: f32) -> f32 {
    var sh = 1.0;
    var t = 0.35;
    for (var i = 0; i < 8; i++) {
        let sp = p + sunDir * t;
        let h = sp.y - terrainH(sp.xz, rugged);
        if (h < 0.0) { return 0.14; }
        sh = min(sh, 3.8 * h / max(t, 0.25));
        t += 0.55 + t * 0.26;
    }
    return clamp(sh, 0.14, 1.0);
}

fn exoSky(rd: vec3<f32>, sunDir: vec3<f32>) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let elev = max(d.y, 0.0);
    let zenith = mix(vec3<f32>(0.028, 0.042, 0.125), vec3<f32>(0.055, 0.025, 0.095), fract(u_seed() * 0.37));
    let mid = vec3<f32>(0.32, 0.15, 0.16);
    let hor = mix(vec3<f32>(0.95, 0.42, 0.18), vec3<f32>(0.88, 0.56, 0.24), fract(u_seed() * 0.61));
    var sky = mix(hor, mid, smoothstep(0.0, 0.22, elev));
    sky = mix(sky, zenith, smoothstep(0.18, 0.68, elev));

    let sd = max(dot(d, sunDir), 0.0);
    sky += vec3<f32>(1.15, 0.62, 0.24) * pow(sd, 14.0) * 0.28;
    sky += vec3<f32>(2.2, 1.55, 0.95) * smoothstep(0.9988, 0.9996, sd) * 1.4;

    let mDir = normalize(vec3<f32>(-0.20, 0.19, -1.0));
    let mPos = mDir * 14.0;
    let mR = 1.92;
    let b = dot(mPos, d);
    let disc = b * b - (dot(mPos, mPos) - mR * mR);
    if (disc > 0.0 && b > 0.0 && d.y > 0.02) {
        let mh = b - sqrt(disc);
        let mn = normalize(d * mh - mPos);
        let moonC = craterMoon(mn, normalize(vec3<f32>(0.92, 0.16, 0.28)), vec3<f32>(1.16, 0.92, 0.70), vec3<f32>(0.032, 0.028, 0.062), 6.2);
        let edgeSoft = smoothstep(0.0, 0.12, disc / (mR * mR));
        sky = mix(sky, moonC, smoothstep(0.02, 0.09, d.y) * 0.96 * edgeSoft);
    }

    if (d.y > 0.04) {
        let cuv = d.xz * (2.2 / d.y) * 0.22 + vec2<f32>(u_worldTime() * 0.015, 0.0);
        let cirrus = smoothstep(0.54, 0.88, fbm2(cuv));
        sky = mix(sky, mix(hor, vec3<f32>(1.0, 0.78, 0.55), 0.35), cirrus * 0.32 * smoothstep(0.04, 0.25, d.y));
    }
    return sky;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let rugged = mix(0.62, 1.38, u_paramA());
    let sunElev = mix(0.08, 0.34, u_paramB());
    let fogAmt = mix(0.014, 0.042, u_paramC());

    let ro = vec3<f32>(sin(t * 0.22) * 2.2 + u_camPos().x * 0.18, max(2.2 + u_camPos().y * 0.25, 0.8), -t * 2.8);
    let baseFwd = normalize(vec3<f32>(u_camFwd().x * 0.65, u_camFwd().y * 0.55 - 0.04, -max(abs(u_camFwd().z), 0.55)));
    let right = normalize(cross(baseFwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, baseFwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let sunDir = normalize(vec3<f32>(0.26, sunElev, -1.0));
    let sky = exoSky(rd, sunDir);
    var col = sky;

    let q = u_quality();
    let steps = select(select(select(112, 92, q == 2), 72, q == 1), 54, q == 0);
    var dist = 0.4;
    let maxD = 62.0;
    var hit = false;
    var p = ro;
    var prevD = 0.4;

    for (var i = 0; i < 120; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        let h = terrainH(p.xz, rugged);
        let diff = p.y - h;
        if (diff < 0.012 * (1.0 + dist * 0.02)) { hit = true; break; }
        prevD = dist;
        dist += max(diff * 0.24, 0.05 + dist * 0.012);
        if (dist > maxD) { break; }
    }

    if (hit) {
        var lo = prevD;
        var hi = dist;
        for (var j = 0; j < 5; j++) {
            let mid = 0.5 * (lo + hi);
            let mp = ro + rd * mid;
            if (mp.y - terrainH(mp.xz, rugged) > 0.0) { lo = mid; } else { hi = mid; }
        }
        dist = 0.5 * (lo + hi);
        p = ro + rd * dist;

        let e = 0.10 + dist * 0.008;
        let h0 = terrainH(p.xz, rugged);
        let hx = terrainH(p.xz + vec2<f32>(e, 0.0), rugged);
        let hz = terrainH(p.xz + vec2<f32>(0.0, e), rugged);
        var n = normalize(vec3<f32>(h0 - hx, e * 1.15, h0 - hz));
        let grain = (noise2(p.xz * 6.5) - 0.5) * 0.08;
        n = normalize(n + vec3<f32>(grain, 0.0, -grain));

        let sunSh = terrainShadow(p + n * 0.12, sunDir, rugged);
        let strata = 0.5 + 0.5 * sin(p.y * 5.6 + fbm2(p.xz * 0.45) * 3.0);
        let rockDark = vec3<f32>(0.11, 0.038, 0.026);
        let rockWarm = vec3<f32>(0.56, 0.21, 0.095);
        let sand = vec3<f32>(0.84, 0.49, 0.22);
        let albedo = mix(rockDark, mix(rockWarm, sand, smoothstep(0.62, 0.92, n.y)), strata * 0.68 + 0.32);

        let direct = pbrDirect(n, -rd, sunDir, vec3<f32>(1.85, 0.94, 0.46) * sunSh, albedo, 0.0, 0.86);
        let skyAmb = albedo * vec3<f32>(0.10, 0.12, 0.28) * (0.45 + 0.55 * max(n.y, 0.0));
        let rim = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6) * pow(max(dot(rd, sunDir), 0.0), 2.8) * sunSh;
        let lit = direct + skyAmb + vec3<f32>(1.35, 0.62, 0.20) * rim * 0.42;

        let fog = clamp(max(1.0 - exp(-dist * fogAmt), smoothstep(maxD * 0.62, maxD, dist)), 0.0, 1.0);
        let mie = pow(max(dot(rd, sunDir), 0.0), 6.0);
        let hazeCol = mix(vec3<f32>(0.58, 0.24, 0.14), vec3<f32>(1.05, 0.58, 0.24), mie) * 0.56;
        col = mix(lit, mix(hazeCol, sky, 0.48), fog);
    }

    return vec4<f32>(safeColor(col), 1.0);
}
