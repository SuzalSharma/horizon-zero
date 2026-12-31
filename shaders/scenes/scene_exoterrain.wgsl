// Scene 15: EXOTERRAIN — Photoreal Grand-Canyon Sunset & Exo-Moon Flyover (WGSL)
// Complete polish:
//  - Eliminates noisy grazing cliff speckles, harsh diagonal varnish seams & crunchy moon bump
//  - Soft silky sunset river reflections with exact ray-traced canyon wall mirrors
//  - Clean Grand-Canyon terraced sandstone strata, desert rim bounce & smooth C2-continuous erosion!

fn canyonCenter(z: f32) -> f32 {
    return sin(z * 0.036) * 8.5 + sin(z * 0.015 + 1.1) * 4.5;
}

// Precision-safe integer hash + bilinear noise immune to DX12/Adreno float fract quirks
fn exoHash(pi: vec2<i32>) -> f32 {
    let x = bitcast<u32>(pi.x) * 374761393u + bitcast<u32>(pi.y) * 668265263u + 1442695041u;
    let y = (x ^ (x >> 13u)) * 1274126177u;
    return f32((y ^ (y >> 16u)) & 0x00ffffffu) * (1.0 / 16777216.0);
}

fn exoNoise(p: vec2<f32>) -> f32 {
    let fl = floor(p);
    let i = vec2<i32>(i32(fl.x), i32(fl.y));
    let f = p - fl;
    let u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(exoHash(i), exoHash(i + vec2<i32>(1, 0)), u.x),
        mix(exoHash(i + vec2<i32>(0, 1)), exoHash(i + vec2<i32>(1, 1)), u.x),
        u.y
    );
}

fn exoFbm(p_in: vec2<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 5; i++) {
        v += a * exoNoise(p);
        p = m * p * 2.03 + vec2<f32>(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn terrainH(p: vec2<f32>, rugged: f32) -> f32 {
    let cx = canyonCenter(p.y);
    let dBank = sqrt((p.x - cx) * (p.x - cx) + 0.65);

    let riverW = 3.25 + 1.25 * exoNoise(p * 0.062 + vec2<f32>(2.4, 0.7));
    let sideCut = exoFbm(p * 0.055 + vec2<f32>(u_seed() * 0.31, 4.2));
    let effectiveBank = dBank + (sideCut - 0.5) * 6.0;

    // 3 sculpted Grand-Canyon geological tiers
    let t1 = smoothstep(riverW, riverW + 5.2, effectiveBank);
    let t2 = smoothstep(riverW + 8.5, riverW + 15.8, effectiveBank);
    let t3 = smoothstep(riverW + 19.0, riverW + 28.5, effectiveBank);
    let rawTier = t1 * 3.8 + t2 * 4.6 + t3 * 3.4;

    // Smooth flat-topped mesas behind the inner rim (no hard clamp knee!)
    let butteNoise = exoNoise(p * 0.072 + vec2<f32>(11.7, 3.3));
    let butteMask = smoothstep(0.58, 0.84, butteNoise) * smoothstep(riverW + 7.5, riverW + 13.5, dBank);
    let butteH = 4.2 * (1.0 - exp(-butteMask * 1.85));

    // Smooth C2-continuous desert ridges & talus slopes
    let nR1 = exoNoise(p * 0.14 + vec2<f32>(sideCut * 2.1)) * 2.0 - 1.0;
    let nR2 = exoNoise(p * 0.32 + vec2<f32>(4.1, 8.7)) * 2.0 - 1.0;
    let ridge1 = 1.0 - sqrt(nR1 * nR1 + 0.055);
    let ridge2 = 1.0 - sqrt(nR2 * nR2 + 0.065);
    let erosion = (ridge1 * ridge1 * 1.38 + ridge2 * 0.50) * (0.20 + 0.80 * t1);

    let hBase = (rawTier + butteH) * rugged + erosion;
    let ledge = (hBase * 0.78 - sin(hBase * 0.78 * TAU) / TAU * 0.56) * 0.14;
    let microRock = (exoNoise(p * 0.65) - 0.5) * 0.09 * (0.25 + 0.75 * t1);
    return (hBase * 0.90 + ledge * 0.36 + microRock) - 4.0;
}

fn terrainShadow(p: vec3<f32>, sunDir: vec3<f32>, rugged: f32) -> f32 {
    var sh = 1.0;
    var t = 0.65;
    for (var i = 0; i < 16; i++) {
        let sp = p + sunDir * t;
        let h = sp.y - terrainH(sp.xz, rugged);
        if (h < 0.0) { return 0.22; }
        sh = min(sh, 4.6 * h / max(t, 0.35));
        t += 0.72 + t * 0.22;
    }
    return clamp(sh, 0.22, 1.0);
}

fn exoSky(rd: vec3<f32>, sunDir: vec3<f32>, includeBodies: bool) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let elev = max(d.y, 0.0);
    let zenith = vec3<f32>(0.018, 0.036, 0.128);
    let mid = vec3<f32>(0.22, 0.135, 0.22);
    let hor = vec3<f32>(0.96, 0.48, 0.20);
    var sky = mix(hor, mid, smoothstep(0.0, 0.24, elev));
    sky = mix(sky, zenith, smoothstep(0.15, 0.62, elev));

    let sd = max(dot(d, sunDir), 0.0);
    sky += vec3<f32>(1.15, 0.62, 0.22) * pow(sd, 10.0) * 0.34;

    if (d.y > 0.03) {
        let cuv = d.xz * (1.8 / (d.y + 0.06)) * 0.20 + vec2<f32>(u_worldTime() * 0.008, 0.0);
        let cirrus = smoothstep(0.52, 0.88, fbm2(cuv));
        sky = mix(sky, mix(hor, vec3<f32>(1.05, 0.80, 0.56), 0.46), cirrus * 0.28 * smoothstep(0.03, 0.22, d.y));
    }

    if (includeBodies) {
        // Crisp atmospheric solar disc & tight Mie corona
        sky += vec3<f32>(2.6, 1.85, 1.15) * smoothstep(0.9992, 0.99985, sd) * 2.2;
        sky += vec3<f32>(1.25, 0.68, 0.32) * pow(sd, 180.0) * 0.52;

        // Physically lit sunset crescent exo-moon (uses ACTUAL sunDir; unlit limb stays sky-bright, ZERO dark halo!)
        let mDir = normalize(vec3<f32>(-0.34, 0.29, -1.0));
        let mPos = mDir * 24.0;
        let mR = 0.78;
        let b = dot(mPos, d);
        let disc = b * b - (dot(mPos, mPos) - mR * mR);
        if (disc > 0.0 && b > 0.0 && d.y > 0.06) {
            let mh = b - sqrt(disc);
            let mn0 = normalize(d * mh - mPos);
            let mRot = rot2(2.15) * mn0.xz;
            let mn = vec3<f32>(mRot.x, mn0.y, mRot.y);
            let mTex = textureSampleLevel(t_moon, s_tex, equirectUV(mn), 1.6).rgb;
            let ndlM = dot(mn0, sunDir);
            let mLit = smoothstep(-0.04, 0.14, ndlM) * clamp(ndlM * 1.15 + 0.18, 0.0, 1.0);
            // Daytime/twilight moon physics: sunlit regolith adds onto atmospheric Rayleigh sky (never darkens it!)
            let regolith = mTex * vec3<f32>(1.18, 1.06, 0.90) * mLit * 0.92;
            let moonFinal = sky * 0.99 + regolith;
            let edge = smoothstep(0.0, 0.14, disc / (mR * mR));
            sky = mix(sky, moonFinal, edge * smoothstep(0.06, 0.16, d.y));
        }
    }
    return sky;
}

fn shadeRock(p: vec3<f32>, rd: vec3<f32>, sunDir: vec3<f32>, rugged: f32, dist: f32, waterY: f32, doShadow: bool) -> vec3<f32> {
    let e = 0.11 + dist * 0.0055;
    let h0 = terrainH(p.xz, rugged);
    let hx = terrainH(p.xz + vec2<f32>(e, 0.0), rugged);
    let hz = terrainH(p.xz + vec2<f32>(0.0, e), rugged);
    var n = normalize(vec3<f32>(h0 - hx, e * 1.48, h0 - hz));

    // Smooth medium-scale sandstone grain perturbation (integer PCG noise, zero DX12 seams!)
    let gx = (exoFbm(p.xz * 2.2 + vec2<f32>(p.y * 0.35, 0.0)) - 0.5) * 0.65;
    let gz = (exoFbm(p.xz * 2.2 + vec2<f32>(11.7, p.y * 0.35)) - 0.5) * 0.65;
    let gAmt = 0.11 * smoothstep(0.10, 0.45, max(n.y, 0.0));
    n = normalize(vec3<f32>(n.x + gx * gAmt, max(n.y, 0.14), n.z + gz * gAmt));

    var sunSh = 0.78;
    if (doShadow) {
        sunSh = terrainShadow(p + n * 0.18, sunDir, rugged);
    }

    // Authentic Navajo/Grand-Canyon cross-bedded sandstone strata
    let sWarp = exoFbm(p.xz * 0.13) * 1.35 + exoNoise(p.xz * 0.38) * 0.25;
    let sy = p.y * 1.35 + sWarp;
    let band1 = 0.5 + 0.5 * sin(sy * 3.0 + exoNoise(p.xz * 0.22) * 0.55);
    let b2f = fract(sy * 1.55 + 0.20 * exoNoise(p.xz * 0.30));
    let band2 = smoothstep(0.56, 0.76, b2f) * smoothstep(0.96, 0.78, b2f) * (0.40 + 0.60 * exoFbm(p.xz * 0.42));
    let band3 = smoothstep(0.30, 0.74, sin(sy * 4.4 + exoFbm(p.xz * 0.40) * 1.2));
    let mineral = exoFbm(p.xz * 0.85 + vec2<f32>(p.y * 0.8, 0.0));

    let crimson = vec3<f32>(0.40, 0.115, 0.058);
    let terracotta = vec3<f32>(0.68, 0.275, 0.118);
    let ochre = vec3<f32>(0.82, 0.50, 0.26);
    let shale = vec3<f32>(0.16, 0.082, 0.062);
    let varnishCol = vec3<f32>(0.22, 0.105, 0.078);

    var rockCol = mix(crimson, terracotta, band1 * (0.80 + 0.20 * mineral));
    rockCol = mix(rockCol, ochre, band2 * 0.42);
    rockCol = mix(rockCol, shale, band3 * 0.36);

    let topMask = smoothstep(0.58, 0.90, n.y);
    rockCol = mix(rockCol, mix(ochre, vec3<f32>(0.76, 0.44, 0.24), exoNoise(p.xz * 0.42)), topMask * 0.72);

    // Smooth low-frequency world-space desert varnish weathering (zero polar atan2 seams!)
    let varnish = smoothstep(0.52, 0.86, exoFbm(vec2<f32>(p.x * 0.24 + p.z * 0.18, p.y * 0.14)));
    rockCol = mix(rockCol, varnishCol, varnish * (1.0 - topMask) * 0.32);

    // Smooth damp shoreline darkening
    rockCol *= mix(0.46, 1.0, smoothstep(waterY, waterY + 0.82, p.y));

    let hAvg = 0.25 * (terrainH(p.xz + vec2<f32>(1.2, 0.0), rugged) + terrainH(p.xz - vec2<f32>(1.2, 0.0), rugged)
                     + terrainH(p.xz + vec2<f32>(0.0, 1.2), rugged) + terrainH(p.xz - vec2<f32>(0.0, 1.2), rugged));
    let ao = clamp(1.0 - max(hAvg - h0, 0.0) * 0.22, 0.42, 1.0);

    let direct = pbrDirect(n, -rd, sunDir, vec3<f32>(2.32, 1.22, 0.56) * sunSh, rockCol, 0.0, 0.86);
    let skyAmb = rockCol * vec3<f32>(0.14, 0.19, 0.40) * (0.34 + 0.66 * max(n.y, 0.0)) * ao;
    let bounce = rockCol * vec3<f32>(0.42, 0.16, 0.07) * (0.35 + 0.65 * max(-n.y, 0.0)) * ao * 0.45;
    let rim = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6) * pow(max(dot(rd, sunDir), 0.0), 2.2) * sunSh;
    return direct + skyAmb + bounce + vec3<f32>(1.40, 0.70, 0.26) * rim * 0.28;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let rugged = mix(0.72, 1.25, u_paramA());
    let sunElev = mix(0.11, 0.32, u_paramB());
    let fogAmt = mix(0.007, 0.022, u_paramC());

    let zCam = -t * 2.8;
    let ro = vec3<f32>(
        canyonCenter(zCam) + sin(t * 0.18) * 1.8 + u_camPos().x * 0.18,
        max(2.9 + u_camPos().y * 0.28, 0.6),
        zCam
    );
    let baseFwd = normalize(vec3<f32>(u_camFwd().x * 0.60, u_camFwd().y * 0.48 - 0.06, -max(abs(u_camFwd().z), 0.62)));
    let right = normalize(cross(baseFwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, baseFwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let sunDir = normalize(vec3<f32>(0.32, sunElev, -1.0));
    let skyBodies = exoSky(rd, sunDir, true);
    let skyFog = exoSky(rd, sunDir, false);
    var col = skyBodies;

    let q = u_quality();
    let steps = select(select(select(148, 124, q == 2), 96, q == 1), 72, q == 0);
    let maxD = 110.0;
    let waterY = -3.15;

    let tw = select(maxD + 1.0, (waterY - ro.y) / rd.y, rd.y < -1e-4);
    let marchCap = min(maxD, max(tw, 0.0));

    var dist = 0.5;
    var hitRock = false;
    var p = ro;
    var prevD = 0.5;

    for (var i = 0; i < 152; i++) {
        if (i >= steps || dist >= marchCap) { break; }
        p = ro + rd * dist;
        let diff = p.y - terrainH(p.xz, rugged);
        if (diff < 0.015 * (1.0 + dist * 0.012)) { hitRock = true; break; }
        prevD = dist;
        dist += max(diff * 0.44, 0.060 + dist * 0.0085);
    }

    if (hitRock) {
        var lo = prevD;
        var hi = dist;
        for (var j = 0; j < 10; j++) {
            let mid = 0.5 * (lo + hi);
            let mp = ro + rd * mid;
            if (mp.y - terrainH(mp.xz, rugged) > 0.0) { lo = mid; } else { hi = mid; }
        }
        dist = 0.5 * (lo + hi);
        p = ro + rd * dist;
        let lit = shadeRock(p, rd, sunDir, rugged, dist, waterY, true);
        let fog = clamp(1.0 - exp(-max(dist - 10.0, 0.0) * fogAmt), 0.0, 0.90);
        let mie = pow(max(dot(rd, sunDir), 0.0), 4.5);
        let hazeCol = mix(vec3<f32>(0.34, 0.17, 0.19), vec3<f32>(0.98, 0.56, 0.26), mie) * 0.68;
        col = mix(lit, mix(hazeCol, skyFog, 0.52), fog);
    } else if (tw > 0.4 && tw < maxD) {
        p = ro + rd * tw;
        dist = tw;
        // Silky smooth elongated sunset river ripples (eliminates square pixelated sun blob!)
        let nA = fbm2(p.xz * 0.72 + vec2<f32>(t * 0.18, -t * 0.22)) - 0.5;
        let nB = noise2(p.xz * 1.95 - vec2<f32>(t * 0.14, t * 0.18)) - 0.5;
        let wn = normalize(vec3<f32>((nA * 0.022 + nB * 0.008), 1.0, (nA * 0.012 - nB * 0.006)));
        let rdir = reflect(rd, wn);

        var reflCol = exoSky(rdir, sunDir, true);
        var rt = 0.6;
        var reflHit = false;
        var rp = p;
        for (var k = 0; k < 24; k++) {
            rp = p + rdir * rt;
            let rh = rp.y - terrainH(rp.xz, rugged);
            if (rh < 0.06) { reflHit = true; break; }
            rt += max(rh * 0.55, 0.35 + rt * 0.08);
            if (rt > 42.0) { break; }
        }
        if (reflHit) {
            reflCol = shadeRock(rp, rdir, sunDir, rugged, rt, waterY, false) * 0.85;
            let rFog = clamp(1.0 - exp(-rt * fogAmt * 1.15), 0.0, 0.82);
            reflCol = mix(reflCol, exoSky(rdir, sunDir, false) * 0.72, rFog);
        }

        let bankClear = max(waterY - terrainH(p.xz, rugged), 0.0);
        let foamEdge = exp(-bankClear * 7.2) * 0.18;
        let fres = pow(max(1.0 - max(dot(wn, -rd), 0.0), 0.0), 3.4);
        let sunPath = pow(max(dot(rdir, sunDir), 0.0), 48.0) * 1.35 + pow(max(dot(rdir, sunDir), 0.0), 220.0) * 1.8;
        let deepWater = mix(vec3<f32>(0.082, 0.092, 0.076), vec3<f32>(0.024, 0.048, 0.074), smoothstep(0.0, 1.4, bankClear));
        let litW = mix(deepWater, reflCol * 0.94, 0.28 + 0.68 * fres)
                 + vec3<f32>(1.55, 1.02, 0.54) * sunPath * 0.42
                 + vec3<f32>(0.90, 0.72, 0.52) * foamEdge;

        let fog = clamp(1.0 - exp(-max(dist - 8.0, 0.0) * fogAmt), 0.0, 0.92);
        col = mix(litW, skyFog * 0.88, fog);
    }

    return vec4<f32>(safeColor(col), 1.0);
}
