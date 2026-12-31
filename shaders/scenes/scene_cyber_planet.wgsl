// Scene 21: TERRA EXODUS — Alien Super-Earth Exoplanet (Kepler-442b inspired)
// 100% procedural high-octave tectonic continents, sapphire->turquoise shelves,
// deep emerald-teal & terracotta-copper biosphere, crisp satellite-style cyclone clouds,
// bioluminescent coasts, volcanic rifts, sweeping translucent icy ring + ring shadow,
// twin framed alien moons, K-dwarf starlight & delicate curtain auroras (ZERO Earth textures!).

fn exoFbm6(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    var norm = 0.0;
    for (var i = 0; i < 6; i++) {
        v += a * noise3(p);
        norm += a;
        // Rotate/shift each octave so coastlines never show grid alignment
        p = vec3<f32>(
            p.x * 1.66 + p.z * 1.18,
            p.y * 2.04 + 1.37,
            -p.x * 1.18 + p.z * 1.66
        ) + vec3<f32>(11.3, 19.7, 7.1);
        a *= 0.5;
    }
    return v / norm;
}

fn exoRidge5(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.55;
    var norm = 0.0;
    for (var i = 0; i < 5; i++) {
        let r = 1.0 - abs(noise3(p) * 2.0 - 1.0);
        v += a * r * r;
        norm += a;
        p = vec3<f32>(
            p.x * 1.72 - p.z * 1.14,
            p.y * 2.08 - 2.13,
            p.x * 1.14 + p.z * 1.72
        ) + vec3<f32>(5.9, 13.1, 17.3);
        a *= 0.5;
    }
    return v / norm;
}

fn exoCloudFbm5(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    var norm = 0.0;
    for (var i = 0; i < 5; i++) {
        v += a * noise3(p);
        norm += a;
        p = p * 2.14 + vec3<f32>(14.2, 6.7, -9.3);
        a *= 0.49;
    }
    return v / norm;
}

fn exoHeight(p: vec3<f32>) -> f32 {
    // Gentle tectonic warp keeps fractal coastlines crisp instead of tie-dye marbled
    let w = vec3<f32>(
        fbm3Fast(p * 1.55 + vec3<f32>(1.7, 3.2, -2.1)),
        fbm3Fast(p * 1.55 + vec3<f32>(-2.8, 0.9, 4.3)),
        fbm3Fast(p * 1.55 + vec3<f32>(3.4, -1.9, 1.2))
    ) - 0.5;
    let q = p * 2.05 + w * 0.46;
    let cont = exoFbm6(q);
    let mtn = exoRidge5(q * 2.35 + vec3<f32>(4.1, -3.7, 2.3));
    let landMask = smoothstep(0.47, 0.62, cont);
    return cont * 0.78 + mtn * landMask * 0.30;
}

fn exoCloud(p: vec3<f32>, t: f32) -> f32 {
    let lat = p.y;
    let band = sin(lat * 9.5 + (fbm3Fast(p * 2.4) - 0.5) * 3.8) * 0.14;
    let w = vec3<f32>(
        fbm3Fast(p * 2.8 + vec3<f32>(2.1, 0.0, -1.7)),
        0.0,
        fbm3Fast(p * 2.8 + vec3<f32>(-1.3, 4.2, 2.6))
    ) - 0.5;
    let drift = t * 0.015;
    let q = vec3<f32>(p.x + band + w.x * 0.55 - drift, p.y * 1.58, p.z + band * 0.55 + w.z * 0.55 + drift * 0.7);
    let big = exoCloudFbm5(q * 2.35 + vec3<f32>(2.1, -1.4, 3.8));
    let wisp = fbm3Fast(q * 7.8 - vec3<f32>(1.9, 3.3, -2.6));
    return big * 0.72 + wisp * 0.28;
}

fn hitSphereExo(ro: vec3<f32>, rd: vec3<f32>, c: vec3<f32>, r: f32) -> f32 {
    let oc = ro - c;
    let b = dot(oc, rd);
    let disc = b * b - (dot(oc, oc) - r * r);
    if (disc <= 0.0) { return -1.0; }
    let t = -b - sqrt(disc);
    return select(-1.0, t, t > 0.02);
}

fn shadeExoMoon(pHit: vec3<f32>, n: vec3<f32>, sunDir: vec3<f32>, isOuter: bool) -> vec3<f32> {
    let ndl = dot(n, sunDir);
    let lit = smoothstep(-0.06, 0.22, ndl) * max(ndl, 0.0);
    if (!isOuter) {
        // Inner icy-lavender fractured moon (Europa / Enceladus inspired)
        let f1 = exoFbm6(n * 3.8 + vec3<f32>(1.3, 2.7, -0.9));
        let ridge1 = abs(fbm3Fast(n * 7.2 + vec3<f32>(3.1, -1.4, 2.0)) - 0.5);
        let crack = 1.0 - smoothstep(0.0, 0.055, ridge1);
        let craters = 1.0 - smoothstep(0.0, 0.14, abs(noise3(n * 18.0) - 0.2));
        let bump = (f1 - 0.5) * 0.25 + crack * 0.15;
        let shade = clamp(lit * (0.85 + bump) + 0.014, 0.0, 1.35);
        let alb = mix(vec3<f32>(0.58, 0.62, 0.76), vec3<f32>(0.34, 0.44, 0.64), f1 * 0.8)
                + vec3<f32>(0.14, 0.44, 0.62) * crack * 0.55
                - vec3<f32>(0.08, 0.09, 0.10) * craters * 0.25;
        return alb * shade + vec3<f32>(0.36, 0.62, 0.92) * pow(max(1.0 - max(ndl, 0.0), 0.0), 3.0) * smoothstep(-0.18, 0.24, ndl) * 0.08;
    } else {
        // Outer amber-copper hazy moon (Titan inspired)
        let h = exoFbm6(n * 3.4 + vec3<f32>(-2.4, 1.1, 3.3));
        let bands = 0.5 + 0.5 * sin(n.y * 12.0 + h * 3.2);
        let alb = mix(vec3<f32>(0.58, 0.27, 0.13), vec3<f32>(0.88, 0.58, 0.28), h * 0.75 + bands * 0.25);
        let limb = pow(max(1.0 - max(abs(n.z), 0.0), 0.0), 2.8) * smoothstep(-0.22, 0.30, ndl);
        return alb * (0.014 + 1.16 * lit) + vec3<f32>(1.05, 0.58, 0.22) * limb * 0.24 + vec3<f32>(0.0) * pHit.x;
    }
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let rotSpd = mix(0.018, 0.14, u_paramA());
    let cloudAmt = clamp(u_paramB(), 0.08, 0.96);
    let sunAng = mix(-0.78, 1.18, u_paramC()) + t * 0.014;
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.22, sin(sunAng)));

    let pR = 2.85;
    // Deep velvety starfield + faint distant cosmic dust + K-dwarf golden host star
    var col = deepSpaceSky(rd, u_seed() + 0.61) * 0.88;
    let dustN = max(fbm3Fast(rd * 2.8 + vec3<f32>(2.4, -1.1, 0.7)) - 0.38, 0.0);
    col += vec3<f32>(0.018, 0.042, 0.072) * (dustN * dustN) * 1.4;
    let sDot = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.6, 1.76, 0.98) * smoothstep(0.9987, 0.9997, sDot) * 2.6;
    col += vec3<f32>(1.25, 0.70, 0.30) * pow(sDot, 42.0) * 0.52;

    // Sweeping tilted icy planetary ring with generous framing
    let rNorm = normalize(vec3<f32>(-0.18, 0.91, 0.37));
    let rRight = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), rNorm));
    let rFwd = cross(rNorm, rRight);
    let ringIn = pR * 1.44;
    let ringOut = pR * 2.10;

    var tBest = 1e6;
    var hitPlanet = false;

    // Twin framed alien moons on real circular orbits (inclined gently off ring plane)
    let m1A = t * 0.026;
    let m1Base = vec3<f32>(5.65, 2.58, -1.25);
    let m1Len = length(m1Base);
    let m1U = normalize(m1Base);
    let m1V = normalize(cross(rNorm, m1U));
    let m1C = (m1U * cos(m1A) + m1V * sin(m1A)) * m1Len;
    let m1R = 0.44;
    let t1 = hitSphereExo(ro, rd, m1C, m1R);
    if (t1 > 0.0 && t1 < tBest) {
        tBest = t1;
        let mp = ro + rd * t1;
        col = shadeExoMoon(mp, normalize(mp - m1C), sunDir, false);
    }

    let m2A = 0.0 + t * 0.012;
    let m2Base = vec3<f32>(-7.05, -2.18, 0.12);
    let m2Len = length(m2Base);
    let m2U = normalize(m2Base);
    let m2V = normalize(cross(rNorm, m2U));
    let m2C = (m2U * cos(m2A) + m2V * sin(m2A)) * m2Len;
    let m2R = 0.56;
    let t2 = hitSphereExo(ro, rd, m2C, m2R);
    if (t2 > 0.0 && t2 < tBest) {
        tBest = t2;
        let mp = ro + rd * t2;
        col = shadeExoMoon(mp, normalize(mp - m2C), sunDir, true);
    }

    // Super-Earth alien surface ray intersection
    let tp = hitSphereExo(ro, rd, vec3<f32>(0.0), pR);
    if (tp > 0.0 && tp < tBest) {
        tBest = tp;
        hitPlanet = true;
        let p = ro + rd * tp;
        let n = normalize(p);
        let spin = 0.65 + t * rotSpd;
        let rxz = rot2(spin) * n.xz;
        let rn = normalize(vec3<f32>(rxz.x, n.y, rxz.y));
        let slxz = rot2(spin) * sunDir.xz;
        let sunLocal = normalize(vec3<f32>(slxz.x, sunDir.y, slxz.y));

        let seaLvl = 0.525;
        let seedOff = vec3<f32>(u_seed() * 0.7, 0.0, -u_seed() * 0.4);
        let h0 = exoHeight(rn + seedOff);
        let elev = h0 - seaLvl;
        let lat = abs(rn.y);
        let polarNoise = (fbm3Fast(rn * 7.5) - 0.5) * 0.13 + (noise3(rn * 22.0) - 0.5) * 0.04;
        let polar = smoothstep(0.72, 0.90, lat + polarNoise);

        var alb = vec3<f32>(0.0);
        var specMask = 0.0;
        var nSurf = n;

        if (elev < 0.0) {
            // Abyssal indigo trench -> sapphire sea -> crisp turquoise continental shelf
            let shelf = smoothstep(-0.075, 0.0, elev);
            let deepCol = vec3<f32>(0.008, 0.026, 0.095);
            let midCol = vec3<f32>(0.016, 0.092, 0.215);
            let reefCol = vec3<f32>(0.038, 0.44, 0.48);
            let depthVar = fbm3Fast(rn * 12.0 + seedOff) * 0.16;
            alb = mix(deepCol, midCol, smoothstep(-0.22, -0.025, elev + depthVar * 0.08));
            alb = mix(alb, reefCol, shelf * shelf * (0.68 + 0.32 * noise3(rn * 36.0)));
            specMask = 1.0 - polar * 0.92;
        } else {
            // Alien landmass: deep jade-teal canopies, copper-rust savannas, basalt cordilleras
            let humid = exoFbm6(rn * 3.2 + vec3<f32>(7.2, -2.5, 4.1));
            let micro = noise3(rn * 48.0 + seedOff);
            let micro2 = noise3(rn * 112.0 - seedOff);
            let coastCol = vec3<f32>(0.18, 0.29, 0.26);
            let floraTeal = mix(vec3<f32>(0.022, 0.20, 0.165), vec3<f32>(0.055, 0.33, 0.235), micro);
            let floraCopper = mix(vec3<f32>(0.42, 0.18, 0.09), vec3<f32>(0.62, 0.33, 0.15), micro);
            let highlandOchre = mix(vec3<f32>(0.46, 0.28, 0.16), vec3<f32>(0.64, 0.43, 0.24), micro2);
            let mtnBasalt = mix(vec3<f32>(0.11, 0.105, 0.13), vec3<f32>(0.24, 0.21, 0.20), micro2);

            let bio = mix(floraCopper, floraTeal, smoothstep(0.36, 0.64, humid + (micro - 0.5) * 0.14));
            alb = mix(coastCol, bio, smoothstep(0.0, 0.032, elev));
            alb = mix(alb, highlandOchre, smoothstep(0.42, 0.18, humid) * smoothstep(0.48, 0.08, lat) * 0.62);
            alb = mix(alb, mtnBasalt, smoothstep(0.11, 0.24, elev));
            alb = mix(alb, vec3<f32>(0.84, 0.91, 0.97), smoothstep(0.24, 0.34, elev + (micro - 0.5) * 0.04));

            // Fine tangent micro-relief bump rotated cleanly into world space
            let e = 0.008;
            let hx = exoHeight(rn + vec3<f32>(e, 0.0, 0.0) + seedOff) - h0;
            let hz = exoHeight(rn + vec3<f32>(0.0, 0.0, e) + seedOff) - h0;
            let gradXZ = rot2(-spin) * vec2<f32>(-hx, -hz);
            let gWorld = vec3<f32>(gradXZ.x, 0.0, gradXZ.y);
            let gTan = gWorld - n * dot(gWorld, n);
            nSurf = normalize(n + gTan * 0.95);
        }

        // Polar ice caps with subtle cyan glacier crevices
        let iceCol = mix(vec3<f32>(0.76, 0.86, 0.95), vec3<f32>(0.90, 0.95, 0.99), noise3(rn * 38.0));
        alb = mix(alb, iceCol, polar * 0.94);

        // Ring shadow projected cleanly across planet continents & clouds
        var ringShadow = 1.0;
        let denomS = dot(sunDir, rNorm);
        if (abs(denomS) > 1e-4) {
            let stR = -dot(p, rNorm) / denomS;
            if (stR > 0.02) {
                let sp = p + sunDir * stR;
                let sr = length(sp);
                if (sr > ringIn && sr < ringOut) {
                    let su = (sr - ringIn) / (ringOut - ringIn);
                    let sBand = 0.45 + 0.35 * sin(su * 52.0) + 0.20 * sin(su * 130.0);
                    let sFade = smoothstep(0.0, 0.07, su) * smoothstep(1.0, 0.90, su);
                    let sGapT = (su - 0.62) * 28.0;
                    let sGap = 1.0 - exp(-(sGapT * sGapT)) * 0.88;
                    ringShadow = mix(1.0, 0.38, clamp(sFade * sBand * sGap * 0.92, 0.0, 1.0));
                }
            }
        }

        // Crisp wispy swirling clouds + sun-aligned cloud shadows
        let cN = exoCloud(rn, t);
        let cThreshLo = mix(0.70, 0.42, cloudAmt);
        let cThreshHi = mix(0.88, 0.64, cloudAmt);
        let cCov = smoothstep(cThreshLo, cThreshHi, cN);
        let cShN = exoCloud(rn + sunLocal * 0.024, t);
        let cSh = 1.0 - smoothstep(cThreshLo, cThreshHi, cShN) * 0.46;

        let ndl = dot(nSurf, sunDir);
        let ndlC = dot(n, sunDir);
        let diff = smoothstep(-0.07, 0.20, ndl) * max(ndl, 0.0) * ringShadow;
        let diffC = smoothstep(-0.07, 0.20, ndlC) * max(ndlC, 0.0) * ringShadow;

        // K-dwarf golden-amber sunlight vs crisp deep night shadow
        let sunCol = vec3<f32>(1.30, 1.09, 0.88);
        var surf = alb * (vec3<f32>(0.008, 0.014, 0.026) + sunCol * diff * 1.28 * cSh);

        // Tight sparkling ocean glint
        if (specMask > 0.01 && ndlC > 0.0) {
            let hVec = normalize(sunDir - rd);
            let glint = pow(max(dot(n, hVec), 0.0), 72.0) * specMask * diffC * (1.0 - cCov * 0.9);
            surf += vec3<f32>(1.45, 1.12, 0.78) * glint * 0.95;
        }

        // Night-side bioluminescent teal & warm amber pinpoint coastal settlements + caldera veins
        let night = smoothstep(0.05, -0.22, ndlC);
        if (night > 0.004) {
            let cityMask = smoothstep(-0.005, 0.028, elev) * smoothstep(0.11, 0.02, elev) * (1.0 - polar);
            let cityCluster = smoothstep(0.56, 0.84, fbm3Fast(rn * 18.0 + seedOff));
            let cityDots = smoothstep(0.66, 0.93, noise3(rn * 92.0) * 0.65 + noise3(rn * 155.0) * 0.35);
            let cGlow = mix(vec3<f32>(0.16, 1.08, 0.96), vec3<f32>(1.65, 0.88, 0.30), smoothstep(0.38, 0.68, fbm3Fast(rn * 9.5)));
            surf += cGlow * cityMask * cityCluster * cityDots * night * (1.0 - cCov * 0.65) * 1.85;

            let rift = smoothstep(0.20, 0.30, elev) * smoothstep(0.68, 0.92, noise3(rn * 28.0 + seedOff));
            surf += vec3<f32>(1.85, 0.44, 0.09) * rift * night * 0.55;
        }

        // Blend sunlit delicate wispy cloud deck (warmed across golden terminator)
        let tTermC = (ndlC + 0.02) * 5.2;
        let cloudCol = mix(vec3<f32>(0.90, 0.94, 0.99), vec3<f32>(1.04, 0.78, 0.54), exp(-(tTermC * tTermC)) * 0.48);
        surf = mix(surf, cloudCol * (vec3<f32>(0.008, 0.012, 0.024) + sunCol * diffC * 1.20), cCov * 0.78);

        // Teal-cyan Rayleigh limb + subtle warm terminator scatter
        let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6);
        let tTermW = (ndlC + 0.02) * 5.0;
        let termW = exp(-(tTermW * tTermW));
        let limbCol = mix(vec3<f32>(0.12, 0.78, 1.16), vec3<f32>(1.42, 0.56, 0.24), termW * 0.58);
        surf += limbCol * fres * (0.10 + 0.90 * smoothstep(-0.26, 0.30, ndlC)) * 0.84;

        // Delicate curtain-ray emerald/cyan polar aurora hugging the nightside magnetic oval
        let tAur = (lat - 0.82) * 20.0;
        let aurCurtain = smoothstep(0.25, 0.85, fbm3Fast(vec3<f32>(atan2(rn.z, rn.x) * 6.5 + t * 0.25, lat * 4.0, t * 0.12)));
        let aurRibs = 0.5 + 0.5 * sin(atan2(rn.z, rn.x) * 26.0 + t * 0.9 + noise3(rn * 16.0) * 5.0);
        let aurBand = exp(-(tAur * tAur)) * smoothstep(0.04, -0.22, ndlC) * aurCurtain * (0.35 + 0.65 * aurRibs);
        let aurCol = mix(vec3<f32>(0.12, 1.25, 0.72), vec3<f32>(0.42, 0.65, 1.15), aurRibs * 0.45);
        surf += aurCol * aurBand * 0.52;

        col = surf;
    }

    // Outer translucent teal/amber Rayleigh sky halo
    if (!hitPlanet) {
        let closestDist = length(cross(ro, rd));
        let hAtmo = max(closestDist - pR, 0.0);
        let b = dot(ro, rd);
        if (hAtmo < 0.72 && b < 0.0) {
            let closestPt = normalize(ro + rd * (-b) + vec3<f32>(1e-6));
            let ndlLimb = dot(closestPt, sunDir);
            let tLimb = (ndlLimb + 0.02) * 5.0;
            let termW = exp(-(tLimb * tLimb));
            let haloCol = mix(vec3<f32>(0.10, 0.74, 1.20), vec3<f32>(1.45, 0.58, 0.24), termW * 0.56);
            col += haloCol * exp(-hAtmo * 10.6) * (0.04 + 0.96 * smoothstep(-0.30, 0.26, ndlLimb)) * 0.74;
        }
    }

    // Sweeping translucent icy planetary ring (front & back with exact planet shadow & ringlets!)
    let denom = dot(rd, rNorm);
    if (abs(denom) > 1e-4) {
        let rt = -dot(ro, rNorm) / denom;
        if (rt > 0.04 && rt < tBest) {
            let rp = ro + rd * rt;
            let rr = length(rp);
            if (rr > ringIn && rr < ringOut) {
                let u = (rr - ringIn) / (ringOut - ringIn);
                let edgeFade = smoothstep(0.0, 0.09, u) * smoothstep(1.0, 0.89, u);
                let rNoise = fbm3Fast(vec3<f32>(u * 34.0, 1.2, 3.7));
                let microR = 0.5 + 0.5 * sin(u * 230.0 + rNoise * 2.1);
                let bands = 0.52 + 0.24 * sin(u * 48.0 + rNoise * 1.2) + 0.14 * sin(u * 124.0) + 0.10 * microR;
                let tGap1 = (u - 0.61) * 32.0;
                let gap1 = 1.0 - exp(-(tGap1 * tGap1)) * 0.82;
                let tGap2 = (u - 0.83) * 58.0;
                let gap2 = 1.0 - exp(-(tGap2 * tGap2)) * 0.62;
                let density = clamp(edgeFade * bands * gap1 * gap2, 0.0, 1.0);
                let rAlpha = clamp(density * 0.56, 0.0, 0.60);

                // Soft atmospheric penumbra shadow from planet onto icy ring
                let proj = dot(-rp, sunDir);
                var shMul = 1.0;
                if (proj > 0.0) {
                    let closestR = length(rp + sunDir * proj);
                    shMul = mix(0.09, 1.0, smoothstep(pR * 0.94, pR * 1.12, closestR));
                }
                let forward = pow(max(dot(rd, sunDir), 0.0), 4.0) * 0.26;
                let ringTint = mix(vec3<f32>(0.68, 0.84, 0.96), vec3<f32>(0.95, 0.83, 0.67), smoothstep(0.0, 0.88, u));
                let rCol = ringTint * (0.76 + 0.34 * rNoise + forward) * shMul;
                col = mix(col, rCol, rAlpha);
            }
        }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
