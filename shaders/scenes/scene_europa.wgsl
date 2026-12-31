// Scene 04: EUROPA ABYSS — Photorealistic Sub-Glacial Ocean & Bioluminescent Medusae
// Complete overhaul:
//  - Real sculpted translucent jellyfish anatomy (Aurelia / Pelagia inspired):
//    double-layered pulsing bell w/ scalloped 16-lobe margin, travelling wave contraction,
//    glowing radial canals, 4-leaf horseshoe clover gonads inside the clear bell cavity,
//    4 continuous ruffled lacy oral arms, and 10–12 unbroken undulating gossamer marginal tentacles!
//  - Sculpted sub-glacial ice shelf ceiling with jagged hanging keels & blazing backlit crevasses
//  - Diagonal volumetric sunlight shafts piercing deep pelagic blue-indigo water absorption
//  - Sculpted volcanic abyssal floor w/ basalt ridges, organic caustic webs & distant hydrothermal plumes

fn euCaustic(p: vec2<f32>, t: f32) -> f32 {
    let q1 = p * 1.15 + vec2<f32>(t * 0.13, -t * 0.09);
    let q2 = p * 1.55 - vec2<f32>(t * 0.11, t * 0.12);
    let w1 = abs(noise2(q1 + fbm2(q1 * 0.6) * 0.45) * 2.0 - 1.0);
    let w2 = abs(noise2(q2 + 4.3 + fbm2(q2 * 0.5) * 0.42) * 2.0 - 1.0);
    let c = clamp(1.0 - min(w1, w2), 0.0, 1.0);
    let c2 = c * c;
    return c2 * c2 * c; // sharp optical caustic filigree (zero pow NaN!)
}

fn euRotX(v: vec3<f32>, a: f32) -> vec3<f32> {
    let c = cos(a); let s = sin(a);
    return vec3<f32>(v.x, c * v.y - s * v.z, s * v.y + c * v.z);
}

fn euRotZ(v: vec3<f32>, a: f32) -> vec3<f32> {
    let c = cos(a); let s = sin(a);
    return vec3<f32>(c * v.x - s * v.y, s * v.x + c * v.y, v.z);
}

// Minimum distance from ray (ro, rd) to 3D segment (a -> b); returns (dist, u_along_seg, t_along_ray)
fn euRaySeg(ro: vec3<f32>, rd: vec3<f32>, a: vec3<f32>, b: vec3<f32>) -> vec3<f32> {
    let ab = b - a;
    let ab2 = max(dot(ab, ab), 1e-6);
    let invL = 1.0 / sqrt(ab2);
    let dA = ab * invL;
    let w0 = ro - a;
    let bD = dot(rd, dA);
    let den = max(1.0 - bD * bD, 1e-4);
    let tR = max((bD * dot(dA, w0) - dot(rd, w0)) / den, 0.0);
    let sB = clamp((dot(dA, w0) - bD * dot(rd, w0)) / den, 0.0, sqrt(ab2));
    let closest = a + dA * sB;
    let onRay = ro + rd * tR;
    return vec3<f32>(length(onRay - closest), sB * invL, tR);
}

// Evaluate one realistic translucent medusa (returns premultiplied RGB + coverage alpha)
fn euJellyfish(
    roW: vec3<f32>,
    rdW: vec3<f32>,
    center: vec3<f32>,
    scale: f32,
    tiltX: f32,
    tiltZ: f32,
    t: f32,
    phase: f32,
    coreTint: vec3<f32>,
    rimTint: vec3<f32>,
    numTentacles: i32,
    detailHigh: bool,
) -> vec4<f32> {
    // Fast bounding-sphere early-out including full trailing tentacles below center
    let boundC = center + euRotZ(euRotX(vec3<f32>(0.0, -scale * 1.35, 0.0), tiltX), tiltZ);
    let ocB = roW - boundC;
    let bB = dot(ocB, rdW);
    if (bB > scale * 3.1) { return vec4<f32>(0.0); }
    let tClosest = max(-bB, 0.0);
    let dBound = length(ocB + rdW * tClosest);
    if (dBound > scale * 2.85) { return vec4<f32>(0.0); }

    // Transform camera ray into tilted jellyfish local space
    let ro = euRotX(euRotZ(roW - center, -tiltZ), -tiltX);
    let rd = normalize(euRotX(euRotZ(rdW, -tiltZ), -tiltX));

    // Swimming contraction phase (quick power stroke, gentle recovery drift)
    let rawP = t * 1.65 + phase;
    let pulse = sin(rawP) * 0.72 + sin(rawP * 2.0 - 0.8) * 0.22;
    let rBell = scale * (0.94 + 0.12 * pulse);
    let hBell = rBell * (0.76 - 0.14 * pulse);

    var accCol = vec3<f32>(0.0);
    var accA = 0.0;

    // 1. Intersect double-walled gelatinous bell ellipsoid-cap via tight raymarch inside local sphere
    let bbC = vec3<f32>(0.0, rBell * 0.22, 0.0);
    let ocBell = ro - bbC;
    let bBell = dot(ocBell, rd);
    let radBell = rBell * 1.18;
    let discBell = bBell * bBell - (dot(ocBell, ocBell) - radBell * radBell);
    if (discBell > 0.0) {
        let sq = sqrt(discBell);
        let tStart = max(-bBell - sq, 0.05);
        let tEnd = -bBell + sq;
        if (tEnd > tStart) {
            let maxSteps = select(18, 28, detailHigh);
            var st = tStart;
            let stepSz = (tEnd - tStart) / f32(maxSteps);
            var bellAccum = vec3<f32>(0.0);
            var bellAlpha = 0.0;

            for (var i = 0; i < 28; i++) {
                if (i >= maxSteps || bellAlpha > 0.92) { break; }
                let p = ro + rd * st;
                let r = length(p.xz);
                let rn = r / rBell;
                let ang = atan2(p.z, p.x);

                // Smooth organic dome height with gentle 16-lobed scalloped bell edge
                let scallop = cos(ang * 16.0) * 0.036 * smoothstep(0.55, 1.0, rn);
                let wave = sin(rn * 3.8 - rawP * 0.9) * 0.038 * rBell;
                let domeY = hBell * sqrt(max(1.0 - rn * rn * 0.90, 0.0)) + wave + scallop * rBell;
                let inDome = step(rn, 0.98 + scallop * 0.5) * step(-0.08 * rBell, p.y);
                let thickness = rBell * mix(0.11, 0.052, smoothstep(0.0, 0.95, rn));
                let distToWall = abs(p.y - domeY);

                // Translucent mesoglea tissue shell + delicate Fresnel rim brightness
                if (inDome > 0.5 && distToWall < thickness * 1.45) {
                    let shell = smoothstep(thickness * 1.45, 0.0, distToWall);
                    let n = normalize(vec3<f32>(p.x, (p.y + rBell * 0.1) * 1.55, p.z) + vec3<f32>(1e-6));
                    let ndv = abs(dot(n, -rd));
                    let fres = pow(max(1.0 - ndv, 0.0), 2.1);

                    // Branching bioluminescent radial canals + fine circular bell striation
                    let canal1 = 0.5 + 0.5 * cos(ang * 16.0);
                    let canal2 = 0.5 + 0.5 * cos(ang * 32.0 + sin(rn * 7.0) * 0.8);
                    let canals = pow(canal1, 6.0) * 0.65 + pow(canal2, 8.0) * 0.25;
                    let rimBand = smoothstep(0.66, 0.98, rn);
                    let spot = smoothstep(0.62, 0.92, noise3(p * (6.5 / rBell) + vec3<f32>(phase, 0.0, -phase))) * rimBand;

                    // Crisp overhead sunlit subsurface glow on top of translucent bell (no white clipping!)
                    let topSun = max(n.y, 0.0) * 0.34 + 0.08;
                    let tissueCol = mix(coreTint * (0.20 + topSun), rimTint * 1.12, fres * 0.72 + rimBand * 0.44)
                                  + rimTint * (canals * 0.62 + spot * 0.58);

                    let dens = shell * (0.072 + fres * 0.21 + rimBand * 0.15 + canals * 0.09) * (stepSz / (rBell * 0.14));
                    bellAccum += (1.0 - bellAlpha) * tissueCol * clamp(dens, 0.0, 0.55);
                    bellAlpha = min(bellAlpha + clamp(dens * 0.64, 0.0, 0.44), 0.90);
                }

                // Signature Aurelia 4-leaf horseshoe clover gonads glowing INSIDE the clear bell cavity!
                let gx = p.xz / max(rBell * 0.42, 0.05);
                let gY = (p.y - hBell * 0.42) / max(rBell * 0.18, 0.05);
                if (abs(gY) < 1.8 && dot(gx, gx) < 1.9) {
                    let gAng = atan2(gx.y, gx.x);
                    let lobeR = 0.54 + 0.28 * cos(gAng * 4.0);
                    let ringD = abs(length(gx) - lobeR);
                    let gDens = exp(-(ringD * ringD) * 28.0) * exp(-(gY * gY) * 2.6) * smoothstep(0.28, 0.78, abs(sin(gAng * 2.0)));
                    let gCol = mix(vec3<f32>(1.35, 0.68, 0.92), coreTint * 1.45, 0.42);
                    bellAccum += (1.0 - bellAlpha) * gCol * gDens * 0.28 * (stepSz / (rBell * 0.10));
                    bellAlpha = min(bellAlpha + gDens * 0.14, 0.94);
                }
                st += stepSz;
            }
            accCol += bellAccum;
            accA = bellAlpha;
        }
    }

    // 2. Four frilly ribbon-like ORAL ARMS hanging continuously from the central manubrium!
    let armSegs = select(5, 9, detailHigh);
    var armCol = vec3<f32>(0.0);
    var armA = 0.0;
    for (var k = 0; k < 4; k++) {
        let fk = f32(k);
        let a0 = fk * 1.570796 + phase * 0.7;
        let armLen = rBell * (2.05 + 0.22 * sin(fk * 2.3 + phase));
        var prevP = vec3<f32>(cos(a0) * rBell * 0.11, hBell * 0.04, sin(a0) * rBell * 0.11);
        var minD = 1e5;
        var bestU = 0.0;
        for (var s = 1; s <= 9; s++) {
            if (s > armSegs) { break; }
            let u = f32(s) / f32(armSegs);
            let sway = rawP * 0.92 - u * 3.1 + fk * 1.3;
            let flare = rBell * (0.11 + 0.21 * sin(u * 2.2) + 0.06 * pulse);
            let nextP = vec3<f32>(
                cos(a0 + sin(sway) * 0.32) * flare + sin(sway * 1.15) * rBell * 0.25 * u,
                hBell * 0.04 - u * armLen,
                sin(a0 + cos(sway * 0.9) * 0.32) * flare + cos(sway * 0.95) * rBell * 0.25 * u
            );
            let rs = euRaySeg(ro, rd, prevP, nextP);
            if (rs.x < minD) { minD = rs.x; bestU = (f32(s - 1) + rs.y) / f32(armSegs); }
            prevP = nextP;
        }
        // Ruffled lacy curtain ribbon width modulated smoothly along length
        let ruffle = 0.62 + 0.56 * sin(bestU * 36.0 - rawP * 1.6 + fk * 2.1);
        let w = rBell * mix(0.088, 0.016, bestU) * ruffle;
        let g = exp(-(minD * minD) / max(w * w * 0.52, 1e-4)) * (1.0 - bestU * 0.56) * smoothstep(0.0, 0.10, bestU);
        let edgeGlow = exp(-pow(max(abs(minD - w * 0.65) / max(w * 0.35, 1e-3), 0.0), 2.0)) * 0.55 * (1.0 - bestU * 0.65) * smoothstep(0.0, 0.10, bestU);
        armCol += mix(coreTint * 0.92, vec3<f32>(1.22, 0.84, 1.08), 0.38 * bestU) * (g * 0.58 + edgeGlow * 0.28);
        armA = max(armA, g * 0.56 + edgeGlow * 0.18);
    }

    // 3. Continuous undulating GOSSAMER MARGINAL TENTACLES around the scalloped bell rim (ZERO dots!)
    let tentSegs = select(5, 9, detailHigh);
    var tentCol = vec3<f32>(0.0);
    var tentA = 0.0;
    for (var k = 0; k < 12; k++) {
        if (k >= numTentacles) { break; }
        let fk = f32(k);
        let a = (fk / f32(numTentacles)) * TAU + phase * 0.5;
        let rimR = rBell * (0.86 - 0.10 * pulse + cos(a * 16.0) * 0.025);
        let tentLen = rBell * (2.35 + 0.65 * sin(fk * 1.9 + phase));
        var prevP = vec3<f32>(cos(a) * rimR, 0.0, sin(a) * rimR);
        var minD = 1e5;
        var bestU = 0.0;
        for (var s = 1; s <= 9; s++) {
            if (s > tentSegs) { break; }
            let u = f32(s) / f32(tentSegs);
            let lag = rawP * 0.88 - u * 3.8 + fk * 0.72;
            let trailOut = rimR * (1.0 - u * 0.22) + sin(lag) * rBell * 0.18 * u;
            let nextP = vec3<f32>(
                cos(a) * trailOut + sin(lag * 1.15 + fk) * rBell * 0.32 * u * u,
                -u * tentLen,
                sin(a) * trailOut + cos(lag * 0.95 + fk * 1.3) * rBell * 0.32 * u * u
            );
            let rs = euRaySeg(ro, rd, prevP, nextP);
            if (rs.x < minD) { minD = rs.x; bestU = (f32(s - 1) + rs.y) / f32(tentSegs); }
            prevP = nextP;
        }
        let w = rBell * mix(0.020, 0.0055, bestU);
        let g = exp(-(minD * minD) / max(w * w, 1e-5)) * (1.0 - bestU * 0.74);
        let bead = 0.76 + 0.34 * sin(bestU * 42.0 - rawP * 1.8 + fk * 3.0);
        tentCol += rimTint * g * bead * 0.44;
        tentA = max(tentA, g * 0.40);
    }

    // Composite delicate inner oral arms & tentacles gracefully behind the translucent bell front!
    let innerCol = armCol + tentCol;
    let innerA = clamp(armA + tentA * 0.8, 0.0, 0.92);
    let finalCol = accCol + (1.0 - accA * 0.65) * innerCol;
    let finalA = clamp(accA + (1.0 - accA * 0.6) * innerA, 0.0, 0.96);
    return vec4<f32>(finalCol, finalA);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let shaftGain = mix(0.65, 1.55, u_paramA());
    let jellyGain = mix(0.65, 1.55, u_paramB());
    let turb = mix(0.45, 1.35, u_paramC());

    // Rich deep pelagic ocean absorption (velvety abyssal navy -> sunlit glacial cyan zenith)
    let deepWater = vec3<f32>(0.002, 0.012, 0.036);
    let midWater = vec3<f32>(0.008, 0.056, 0.118);
    let topWater = vec3<f32>(0.055, 0.285, 0.405);
    var col = mix(deepWater, midWater, smoothstep(-0.55, 0.20, rd.y));
    col = mix(col, topWater, smoothstep(0.12, 0.95, rd.y));

    // Distant volcanic abyssal ridges & glowing hydrothermal vents on the left horizon
    if (rd.y < 0.08) {
        let mAng = atan2(rd.z, rd.x);
        let ridgeH = -0.18 + (fbm2(vec2<f32>(mAng * 4.5, 1.2)) - 0.5) * 0.16;
        if (rd.y < ridgeH) {
            col = mix(col, vec3<f32>(0.005, 0.020, 0.044), smoothstep(ridgeH, ridgeH - 0.06, rd.y) * 0.72);
        }
    }

    // 1. Sculpted overhead Europa glacial ice shelf with jagged hanging keels & sunlit crevasses!
    if (rd.y > 0.04) {
        let th0 = (7.2 - ro.y) / rd.y;
        if (th0 > 0.0 && th0 < 95.0) {
            // Simple 3-step parallax refinement gives hanging 3D glacial ice keel relief
            var th = th0;
            for (var s = 0; s < 3; s++) {
                let hp = ro + rd * th;
                let keel = (fbm2(hp.xz * 0.12 + vec2<f32>(1.4, -2.1)) - 0.45) * 2.8
                         + (noise2(hp.xz * 0.42) - 0.5) * 0.85;
                th = max((7.2 - keel - ro.y) / rd.y, 0.2);
            }
            let hp = ro + rd * th;
            let iceN = fbm2(hp.xz * 0.15 + vec2<f32>(0.7, 2.3));
            let warp = fbm2(hp.xz * 0.08) * 1.6;
            let rift = 1.0 - abs(noise2(hp.xz * 0.14 + vec2<f32>(warp)) * 2.0 - 1.0);
            let rift2 = rift * rift;
            let crack = rift2 * rift2 * rift;
            let caust = euCaustic(hp.xz * 0.22, t * turb) * 0.42;
            let iceDark = vec3<f32>(0.010, 0.052, 0.105) * (0.65 + 0.7 * iceN);
            let iceGlow = vec3<f32>(0.36, 0.88, 1.08) * (crack * 0.95 + caust * 0.45);
            let fade = exp(-th * 0.052) * smoothstep(0.04, 0.18, rd.y);
            col = mix(col, iceDark + iceGlow, fade * 0.82);
        }
    }

    // 2. Sculpted abyssal seafloor terrain below with rocky ripples & soft organic caustics
    if (rd.y < -0.04) {
        let th0 = (-6.2 - ro.y) / rd.y;
        if (th0 > 0.0 && th0 < 95.0) {
            var th = th0;
            for (var s = 0; s < 3; s++) {
                let hp = ro + rd * th;
                let elev = (fbm2(hp.xz * 0.13 + vec2<f32>(3.1, -1.7)) - 0.5) * 2.2
                         + (noise2(hp.xz * 0.55) - 0.5) * 0.5;
                th = max((-6.2 + elev - ro.y) / rd.y, 0.2);
            }
            let hp = ro + rd * th;
            let h0 = fbm2(hp.xz * 0.14 + vec2<f32>(3.1, -1.7));
            let hx = fbm2(hp.xz * 0.14 + vec2<f32>(3.18, -1.7)) - h0;
            let hz = fbm2(hp.xz * 0.14 + vec2<f32>(3.1, -1.62)) - h0;
            let slope = clamp(1.0 + (hx + hz) * 2.8, 0.35, 1.45);
            let grain = noise2(hp.xz * 1.45) * 0.28;
            let caust = euCaustic(hp.xz * 0.26, t * turb);
            let silt = vec3<f32>(0.010, 0.030, 0.056) * (0.55 + 0.65 * h0 + grain) * slope;
            let cLight = vec3<f32>(0.10, 0.42, 0.58) * caust * 0.38 * shaftGain * exp(-th * 0.036);
            col = mix(col, silt + cLight, exp(-th * 0.058) * smoothstep(-0.04, -0.18, rd.y));
        }
    }

    // 3. Soft diagonal volumetric crevasse god-rays piercing down into the abyss
    let rayAng = ndc.x * 0.85 + ndc.y * 0.32;
    let rayN = fbm2(vec2<f32>(rayAng * 3.8 + t * 0.025, ndc.y * 0.7));
    let sBase = 0.5 + 0.5 * sin(rayAng * 9.5 + rayN * 3.4 + t * 0.08);
    let s2 = sBase * sBase;
    let shafts = s2 * s2 * sBase;
    col += vec3<f32>(0.10, 0.48, 0.68) * shafts * smoothstep(-0.48, 0.90, rd.y) * 0.26 * shaftGain;

    // 4. Five staggered-depth realistic bioluminescent jellyfish (back -> front compositing!)
    let j4 = euJellyfish(ro, rd, vec3<f32>(-5.20,  2.15 + sin(t * 0.31 + 1.0) * 0.35, -13.5), 0.72, 0.14,  0.22, t, 1.3, vec3<f32>(0.18, 0.72, 1.15), vec3<f32>(0.24, 0.95, 1.05), 6, false);
    let j3 = euJellyfish(ro, rd, vec3<f32>( 4.85,  1.45 + sin(t * 0.34 + 3.1) * 0.30, -10.8), 0.66, 0.22, -0.26, t, 3.6, vec3<f32>(0.42, 0.48, 1.25), vec3<f32>(0.68, 0.52, 1.38), 6, false);
    let j2 = euJellyfish(ro, rd, vec3<f32>(-2.85,  0.65 + sin(t * 0.39 + 2.2) * 0.38,  -6.6), 0.92, 0.18,  0.28, t, 2.2, vec3<f32>(0.34, 0.58, 1.28), vec3<f32>(0.76, 0.46, 1.32), 8, true);
    let j1 = euJellyfish(ro, rd, vec3<f32>( 3.10, -0.55 + sin(t * 0.44 + 4.4) * 0.28,  -5.4), 0.68, 0.12, -0.22, t, 4.4, vec3<f32>(0.16, 0.95, 0.78), vec3<f32>(0.28, 1.18, 0.96), 8, false);
    let j0 = euJellyfish(ro, rd, vec3<f32>( 0.85,  0.42 + sin(t * 0.42) * 0.34,        -2.2), 1.22, 0.24, -0.20, t, 0.0, vec3<f32>(0.24, 0.88, 1.08), vec3<f32>(0.52, 0.96, 1.32), 12, true);

    col = mix(col, j4.rgb * jellyGain, j4.a * 0.48);
    col = mix(col, j3.rgb * jellyGain, j3.a * 0.56);
    col = mix(col, j2.rgb * jellyGain, j2.a * 0.78);
    col = mix(col, j1.rgb * jellyGain, j1.a * 0.76);
    col = mix(col, j0.rgb * jellyGain, j0.a * 0.96);

    // 5. Layered deep-sea marine snow bokeh motes catching glacial sunlight
    let sp1 = rd * 18.0 + vec3<f32>(t * 0.03, -t * 0.06, t * 0.02);
    let sr1 = hash33(floor(sp1) + 5.3);
    if (sr1.x > 0.935) {
        let sd = length((fract(sp1) - 0.5) - (sr1 - 0.5) * 0.58);
        col += vec3<f32>(0.36, 0.82, 0.98) * exp(-sd * sd * 48.0) * (0.20 + 0.14 * sin(t * 1.8 + sr1.z * 14.0));
    }
    let sp2 = rd * 34.0 + vec3<f32>(-t * 0.02, -t * 0.09, t * 0.03);
    let sr2 = hash33(floor(sp2) + 17.9);
    if (sr2.x > 0.955) {
        let sd = length((fract(sp2) - 0.5) - (sr2 - 0.5) * 0.55);
        col += vec3<f32>(0.24, 0.68, 0.88) * exp(-sd * sd * 92.0) * 0.18;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
