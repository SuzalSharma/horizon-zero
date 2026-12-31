// Scene 09: CARINA PILLARS — JWST NIRCam "Cosmic Cliffs" (NGC 3324) Feature-Film Edition (WGSL)
// Authentic multi-scale photoevaporative dust cliffs, deep ionized [O III] sapphire cavity,
// delicate backlit billowing tendrils, dark molecular pockets & razor 6-spike JWST diffraction stars.

fn carHash(p: vec2<f32>) -> f32 {
    let fl = floor(p);
    let ix = bitcast<u32>(i32(clamp(fl.x, -1e5, 1e5)));
    let iy = bitcast<u32>(i32(clamp(fl.y, -1e5, 1e5)));
    let x = ix * 374761393u + iy * 668265263u + 1442695041u;
    let y = (x ^ (x >> 13u)) * 1274126177u;
    return f32((y ^ (y >> 16u)) & 0x00ffffffu) * (1.0 / 16777216.0);
}

fn carNoise(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = p - i;
    let u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(carHash(i), carHash(i + vec2<f32>(1.0, 0.0)), u.x),
        mix(carHash(i + vec2<f32>(0.0, 1.0)), carHash(i + vec2<f32>(1.0, 1.0)), u.x),
        u.y
    );
}

fn crBillow(p: vec2<f32>) -> f32 {
    let n = 1.0 - abs(carNoise(p) * 2.0 - 1.0);
    return n * n;
}

fn crWarpFbm(p_in: vec2<f32>, octs: i32) -> f32 {
    var p = p_in;
    var amp = 0.50;
    var sum = 0.0;
    var norm = 0.0;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 5; i++) {
        if (i >= octs) { break; }
        let n = carNoise(p);
        sum += amp * n;
        norm += amp;
        p = m * p * 2.13 + vec2<f32>(1.7 + n * 0.42, -3.1 + n * 0.28);
        amp *= 0.52;
    }
    return sum / max(norm, 1e-4);
}

fn crCliffFbm(p_in: vec2<f32>, octs: i32) -> f32 {
    var p = p_in;
    var amp = 0.52;
    var sum = 0.0;
    var norm = 0.0;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 5; i++) {
        if (i >= octs) { break; }
        let n = crBillow(p);
        sum += amp * n;
        norm += amp;
        p = m * p * 2.14 + vec2<f32>(2.3, -1.9);
        amp *= 0.50;
    }
    return sum / max(norm, 1e-4);
}

// Sculpted JWST cliff contour with realistic diagonal slope, crenellated pinnacles & overhangs
fn crEdgeHeight(x: f32, seedOff: f32, scale: f32, amp: f32) -> f32 {
    let w1 = crWarpFbm(vec2<f32>(x * 0.72 + seedOff, seedOff * 0.6), 4) - 0.5;
    let bigW = crWarpFbm(vec2<f32>(x * scale * 0.65 + w1 * 0.85, seedOff * 1.4), 5);
    let med = crCliffFbm(vec2<f32>(x * scale * 1.55 + w1 * 1.15, seedOff * 2.1 + 0.5), 6);
    let fine = crBillow(vec2<f32>(x * scale * 4.2 + w1 * 1.8, seedOff * 3.1));
    // Sweeping Carina amphitheater sweeping gently up toward the left & right edges
    let sweep = -0.09 * sin(x * 1.05 + seedOff * 0.4) + 0.14 * smoothstep(0.15, 1.85, abs(x + 0.15)) - 0.08 * x;
    return -0.22 + sweep + (bigW - 0.48) * amp * 0.72 + (med - 0.50) * amp * 0.44 + (fine - 0.5) * 0.055;
}

fn crStars(uv: vec2<f32>, t: f32, dens: f32, bright: f32, spikes: bool) -> vec3<f32> {
    let p = uv * dens;
    let id = floor(p);
    let f = fract(p) - 0.5;
    let r = hash33(vec3<f32>(id, dens * 0.17));
    if (r.x < 0.945) { return vec3<f32>(0.0); }
    let off = (r.yz - 0.5) * 0.64;
    let d = f - off;
    let dl = length(d);
    let mag = pow(smoothstep(0.945, 1.0, r.x), 1.65);
    let core = exp(-dl * dl * mix(4200.0, 1400.0, mag));
    let halo = exp(-dl * mix(48.0, 22.0, mag)) * 0.065;
    var sp = 0.0;
    if (spikes && r.x > 0.986) {
        let sMag = smoothstep(0.986, 1.0, r.x);
        // Subtle rotated JWST 6-point hexagonal diffraction spikes (crisp, never screen-spanning!)
        let a1 = abs(d.y);
        let a2 = abs(d.x * 0.866 + d.y * 0.5);
        let a3 = abs(-d.x * 0.866 + d.y * 0.5);
        let env = exp(-dl * mix(38.0, 18.0, sMag));
        sp = (exp(-a1 * 420.0) + exp(-a2 * 420.0) + exp(-a3 * 420.0)) * env * 0.62 * sMag;
    }
    let tw = 0.94 + 0.06 * sin(t * 1.4 + r.y * 41.0);
    let tint = blackbody(mix(3100.0, 15500.0, r.z));
    return tint * (core * 2.8 + halo + sp) * bright * tw * (0.28 + 1.45 * mag);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let dustGain = mix(0.75, 1.35, u_paramA());
    let starGain = mix(0.65, 1.55, u_paramB());
    let rimGain = mix(0.70, 1.55, u_paramC());

    let pUv = vec2<f32>(rd.x / max(abs(rd.z) + 0.62, 0.52), rd.y / max(abs(rd.z) + 0.62, 0.52)) * 1.32;
    let drift = t * 0.004;

    // 1. Deep ionized [O III] cavity — authentic JWST midnight sapphire-indigo fading to luminous teal
    var col = vec3<f32>(0.004, 0.012, 0.032) + deepSpaceSky(rd, u_seed() + 0.21) * 0.26;
    let wS = crWarpFbm(pUv * 1.55 + vec2<f32>(drift, 0.8), 4);
    let cWisps = crCliffFbm(pUv * 2.6 + vec2<f32>(wS * 1.1 - drift * 1.2, wS * 0.55), 6);
    let cFine = crWarpFbm(pUv * 6.8 + vec2<f32>(cWisps * 1.4, -wS * 0.9), 5);
    let upMask = smoothstep(-0.30, 0.72, pUv.y);
    let cavityDark = vec3<f32>(0.006, 0.022, 0.056);
    let cavityTeal = vec3<f32>(0.038, 0.165, 0.285);
    let cavityGlow = vec3<f32>(0.11, 0.42, 0.62);
    col += mix(cavityDark, cavityTeal, cWisps * 0.82 + cFine * 0.22) * (0.40 + 0.92 * upMask);
    col += cavityGlow * pow(max(cWisps * cFine, 0.0), 1.9) * upMask * 0.72;
    // Delicate warm scattering veil right above the photoevaporating ridge
    let wS0 = (pUv.y + 0.08) * 3.4;
    col += vec3<f32>(0.42, 0.19, 0.08) * exp(-(wS0 * wS0)) * (0.14 + 0.34 * cFine);

    // Multi-tier crisp starfield gleaming inside the ionized cavity
    col += crStars(pUv, t, 36.0, 1.15 * starGain, true);
    col += crStars(pUv + vec2<f32>(5.3, 2.1), t, 78.0, 0.62 * starGain, false);
    col += crStars(pUv + vec2<f32>(11.7, 9.4), t, 145.0, 0.34 * starGain, false);

    // 2. Three rich photoevaporated dust cliff layers (far hazy ridge -> mid pillars -> hero foreground!)
    let layerSeeds = array<f32, 3>(4.1, 13.7, 27.3);
    let layerScale = array<f32, 3>(1.18, 1.68, 2.38);
    let layerAmp = array<f32, 3>(0.58, 0.66, 0.72);
    let layerYOff = array<f32, 3>(0.24, 0.03, -0.22);
    let layerPar = array<f32, 3>(0.18, 0.42, 0.76);

    for (var li = 0; li < 3; li++) {
        let fl = f32(li);
        let lp = vec2<f32>(
            pUv.x + (ro.x * 0.022 + drift) * layerPar[li],
            pUv.y - ro.y * 0.012 * layerPar[li] - layerYOff[li]
        );
        let hEdge = crEdgeHeight(lp.x, layerSeeds[li], layerScale[li], layerAmp[li]);
        // Domain-warped crisp silhouette distortion (creates real natural overhangs & ragged cloud wisps!)
        let edgeW = (crWarpFbm(lp * vec2<f32>(5.2, 6.4) + vec2<f32>(layerSeeds[li]), 5) - 0.5) * 0.075;
        let dFromEdge = (hEdge + edgeW) - lp.y;

        // Multi-scale turbulent dust strata & dark Bok globule cavities inside the cliff wall
        let dWarp = crWarpFbm(lp * vec2<f32>(3.2, 3.8) + vec2<f32>(layerSeeds[li], 0.4), 5);
        let texBillow = crCliffFbm(lp * vec2<f32>(4.6, 5.4) + vec2<f32>(dWarp * 1.65, layerSeeds[li]), 6);
        let texMicro = crWarpFbm(lp * vec2<f32>(14.5, 13.0) + vec2<f32>(texBillow * 1.8, -dWarp), 5);

        // Lacy backlit gas & dust streamers peeling upward into the cool [O III] sky
        let steamD = max(-dFromEdge, 0.0);
        let plumeCoord = vec2<f32>(lp.x * 11.0 + (dWarp - 0.5) * 1.6, lp.y * 2.8 - t * 0.018 + layerSeeds[li]);
        let plumeN = crCliffFbm(plumeCoord, 5);
        let steam = exp(-steamD * mix(10.5, 6.2, fl * 0.5)) * smoothstep(0.26, 0.84, plumeN) * smoothstep(-0.34, 0.01, -dFromEdge);

        // Authentic NIRCam rust/copper/espresso/amber palette (deep rich dark dust cores!)
        let darkCore = vec3<f32>(0.006, 0.003, 0.002);
        let deepRust = vec3<f32>(0.072, 0.024, 0.009);
        let copper = vec3<f32>(0.34, 0.125, 0.042);
        let amber = vec3<f32>(0.88, 0.42, 0.14);
        let rimHot = vec3<f32>(1.55, 0.96, 0.46);

        let ridgeShade = smoothstep(0.22, 0.88, texBillow * 0.62 + texMicro * 0.38);
        let pockets = smoothstep(0.26, 0.72, dWarp);
        var body = mix(darkCore, deepRust, pockets * (0.35 + 0.65 * ridgeShade));
        body = mix(body, copper, smoothstep(0.38, 0.92, texBillow) * pockets * mix(0.62, 0.92, fl * 0.5));

        let subRim = exp(-max(dFromEdge, 0.0) * mix(11.5, 19.0, fl * 0.5));
        let rDistE = dFromEdge * mix(62.0, 96.0, fl * 0.5);
        let razorRim = exp(-(rDistE * rDistE));
        let creaseGlow = exp(-max(dFromEdge, 0.0) * 6.5) * pow(max(texBillow, 0.0), 2.4) * 0.44;
        body += mix(copper, amber, texMicro) * (subRim * (0.30 + 0.50 * ridgeShade) + creaseGlow * 0.42) * rimGain * mix(0.50, 0.95, fl * 0.5);
        body += rimHot * razorRim * (0.38 + 0.78 * texMicro) * rimGain * mix(0.42, 0.98, fl * 0.5);

        let opacity = smoothstep(-0.022, 0.028, dFromEdge) * clamp(0.78 + 0.22 * dustGain, 0.0, 1.0);
        let blueTint = mix(body, body * 0.68 + cavityTeal * 0.24, (1.0 - fl * 0.5) * 0.42);
        col = mix(col, blueTint, opacity * mix(0.84, 0.99, fl * 0.5));

        let sCol = mix(vec3<f32>(0.24, 0.58, 0.78), vec3<f32>(0.98, 0.58, 0.26), exp(-steamD * 18.0));
        col += sCol * steam * mix(0.24, 0.36, fl * 0.5) * rimGain * (1.0 - opacity * 0.85);
    }

    // 3. Delicate jewel-like golden protostars tucked inside cliff crevices (NO huge bright blobs!)
    let psPos = array<vec2<f32>, 3>(
        vec2<f32>(-0.34, -0.05),
        vec2<f32>( 0.28, -0.18),
        vec2<f32>( 0.62,  0.02)
    );
    for (var pi = 0; pi < 3; pi++) {
        let d = pUv - psPos[pi];
        let dl = length(d);
        let core = exp(-dl * dl * 8500.0) * 2.4;
        let halo = exp(-dl * 62.0) * 0.12;
        let a1 = abs(d.y);
        let a2 = abs(d.x * 0.866 + d.y * 0.5);
        let a3 = abs(-d.x * 0.866 + d.y * 0.5);
        let sp = (exp(-a1 * 620.0) + exp(-a2 * 620.0) + exp(-a3 * 620.0)) * exp(-dl * 42.0) * 0.42;
        col += vec3<f32>(1.45, 0.98, 0.56) * (core + halo + sp) * starGain;
    }

    // Sparse foreground sapphire/white stars in front of the molecular dust
    col += crStars(pUv + vec2<f32>(14.2, 6.7), t, 20.0, 0.88 * starGain, true);

    return vec4<f32>(safeColor(col), 1.0);
}
