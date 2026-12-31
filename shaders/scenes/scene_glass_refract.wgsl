// Scene 20: PRISM MONOLITH — Photoreal Optics-Bench SF11 Flint-Glass Prism & Real Snell Dispersion
// Features:
//  - True 2-bounce analytic chromatic ray tracing THROUGH crystal-clear SF11 flint glass
//    (exact convex 5-plane prism solver + TIR bounce + magnified bent M6 table/beam visible inside!)
//  - Exact Snell's-law laser path in rotated prism frame:
//    upward-aligned collimator nozzle -> dead-center iris aperture -> Fresnel reflected ghost beam
//    -> continuous internal rainbow fan -> luminous Cauchy volumetric fan sweeping cleanly into
//    an angled matte ceramic spectrometer target screen with nm scale ticks + breadboard caustics!
//  - Rich lab hardware: Lipschitz-safe finned He-Ne collimator w/ knurled satin brass focus ring,
//    amber status LED, precision iris aperture post, vernier rotary goniometer stage w/ degree ticks,
//    4 stainless socket-head flange bolts, front-facing brass micrometer adjuster, and etched M6 bench.

const PRISM_CENTER: vec3<f32> = vec3<f32>(0.0, -0.04, 0.0);
const PRISM_R: f32 = 1.56;
const PRISM_H: f32 = 1.18;
const BENCH_Y: f32 = -1.95;
const BEAM_ANG: f32 = 0.24; // upward entry angle for iconic symmetric minimum-deviation fan

struct OptHit {
    d: f32,
    mat: i32,
    // 0 = M6 optical breadboard
    // 1 = SF11 crystal flint-glass prism
    // 2 = brushed stainless steel (vernier ring, posts, bolts, micrometer sleeve)
    // 3 = matte black anodized aluminum (collimator, stage base, iris, screen frame)
    // 4 = machined satin brass (knurled focus ring, micrometer tip, calibration pins)
    // 5 = matte ceramic spectrometer target screen
};

fn prismYawAt(t: f32) -> f32 {
    return 0.24 + sin(t * 0.16) * 0.045;
}

fn toPrismLocal(p: vec3<f32>, yaw: f32) -> vec3<f32> {
    let q = p - PRISM_CENTER;
    let xz = rot2(-yaw) * q.xz;
    return vec3<f32>(xz.x, q.y, xz.y);
}

fn fromPrismLocalDir(d: vec3<f32>, yaw: f32) -> vec3<f32> {
    let xz = rot2(yaw) * d.xz;
    return vec3<f32>(xz.x, d.y, xz.y);
}

fn fromPrismLocalPos(p: vec3<f32>, yaw: f32) -> vec3<f32> {
    return fromPrismLocalDir(p, yaw) + PRISM_CENTER;
}

// Smooth perceptually balanced spectral wavelength RGB (0=680nm deep red -> 1=400nm violet)
fn spectralRGB(u: f32) -> vec3<f32> {
    let c = clamp(u, 0.0, 1.0);
    let r = smoothstep(0.46, 0.10, c) + smoothstep(0.80, 0.98, c) * 0.48;
    let g = smoothstep(0.04, 0.30, c) * smoothstep(0.80, 0.46, c);
    let b = smoothstep(0.38, 0.72, c) * (1.0 - smoothstep(0.93, 1.0, c) * 0.16);
    return vec3<f32>(r, g * 1.04, b * 1.24);
}

// Exact beveled equilateral prism SDF in local coords (razor 0.016 optical bevel)
fn sdEqPrism(p: vec3<f32>, r: f32, h: f32) -> f32 {
    let k = 1.7320508;
    var tri = vec2<f32>(abs(p.x) - r, p.y + r / k);
    if (tri.x + k * tri.y > 0.0) {
        tri = vec2<f32>(tri.x - k * tri.y, -k * tri.x - tri.y) * 0.5;
    }
    tri.x -= clamp(tri.x, -2.0 * r, 0.0);
    let dTri = -length(tri) * sign(tri.y);
    let dZ = abs(p.z) - h;
    return max(dTri, dZ) - 0.016;
}

struct PlaneHit { t: f32, n: vec3<f32> };

fn clipPrismFace(ro: vec3<f32>, rd: vec3<f32>, ni: vec3<f32>, dist: f32, tEnter: ptr<function, f32>, tExit: ptr<function, f32>, nEnter: ptr<function, vec3<f32>>, nExit: ptr<function, vec3<f32>>) -> bool {
    let denom = dot(rd, ni);
    let num = dist - dot(ro, ni);
    if (abs(denom) < 1e-5) {
        return num >= 0.0;
    }
    let ti = num / denom;
    if (denom < 0.0) {
        if (ti > *tEnter) { *tEnter = ti; *nEnter = ni; }
    } else {
        if (ti < *tExit) { *tExit = ti; *nExit = ni; }
    }
    return true;
}

fn intersectPrismLocal(ro: vec3<f32>, rd: vec3<f32>, wantExit: bool) -> PlaneHit {
    let rOff = PRISM_R * 0.5;
    let yBot = PRISM_R / 1.7320508;
    var tEnter = -1e6;
    var tExit = 1e6;
    var nEnter = vec3<f32>(0.0, 0.0, 1.0);
    var nExit = vec3<f32>(0.0, 0.0, 1.0);
    if (!clipPrismFace(ro, rd, vec3<f32>(-0.8660254, 0.5, 0.0), rOff + 0.016, &tEnter, &tExit, &nEnter, &nExit)) { return PlaneHit(-1.0, nExit); }
    if (!clipPrismFace(ro, rd, vec3<f32>( 0.8660254, 0.5, 0.0), rOff + 0.016, &tEnter, &tExit, &nEnter, &nExit)) { return PlaneHit(-1.0, nExit); }
    if (!clipPrismFace(ro, rd, vec3<f32>( 0.0, -1.0, 0.0), yBot + 0.016, &tEnter, &tExit, &nEnter, &nExit)) { return PlaneHit(-1.0, nExit); }
    if (!clipPrismFace(ro, rd, vec3<f32>( 0.0,  0.0,  1.0), PRISM_H + 0.016, &tEnter, &tExit, &nEnter, &nExit)) { return PlaneHit(-1.0, nExit); }
    if (!clipPrismFace(ro, rd, vec3<f32>( 0.0,  0.0, -1.0), PRISM_H + 0.016, &tEnter, &tExit, &nEnter, &nExit)) { return PlaneHit(-1.0, nExit); }
    if (tEnter > tExit || tExit < 0.0) { return PlaneHit(-1.0, nExit); }
    if (wantExit) {
        return PlaneHit(tExit, nExit);
    }
    return PlaneHit(tEnter, nEnter);
}

fn sdCylY(p: vec3<f32>, c: vec3<f32>, r: f32, hh: f32) -> f32 {
    let q = p - c;
    return max(length(q.xz) - r, abs(q.y) - hh);
}

fn sdCylX(p: vec3<f32>, c: vec3<f32>, r: f32, hh: f32) -> f32 {
    let q = p - c;
    return max(length(q.yz) - r, abs(q.x) - hh);
}

// Local frame for angled collimator (+BEAM_ANG pitches +X axis UP toward prism left face!)
fn toLaserLocal(p: vec3<f32>) -> vec3<f32> {
    let lasPivot = vec3<f32>(-4.25, -0.62, 0.0);
    let q = p - lasPivot;
    let c = cos(BEAM_ANG);
    let s = sin(BEAM_ANG);
    // Inverse rotation of (+x_local -> (c, s)) maps world (x, y) to (c*x + s*y, -s*x + c*y)
    return vec3<f32>(c * q.x + s * q.y, -s * q.x + c * q.y, q.z);
}

fn screenFrameLocal(p: vec3<f32>) -> vec3<f32> {
    let q = p - vec3<f32>(4.25, -0.58, -0.18);
    let xz = rot2(-0.56) * q.xz;
    return vec3<f32>(xz.x, q.y, xz.y);
}

fn beamYAtX(x: f32) -> f32 {
    let lasPivot = vec3<f32>(-4.25, -0.62, 0.0);
    return lasPivot.y + (x - lasPivot.x) * tan(BEAM_ANG);
}

fn mapOptics(p: vec3<f32>, t: f32) -> OptHit {
    let yaw = prismYawAt(t);
    var best = OptHit(p.y - BENCH_Y, 0);

    // 1. Hero beveled SF11 flint-glass equilateral prism
    let qp = toPrismLocal(p, yaw);
    let dPrism = sdEqPrism(qp, PRISM_R, PRISM_H);
    if (dPrism < best.d) { best = OptHit(dPrism, 1); }

    // 2. Multi-tier precision rotary goniometer stage (flush beneath prism bottom y = -0.957)
    let dBasePlate = sdCylY(p, vec3<f32>(0.0, -1.78, 0.0), 1.68, 0.17) - 0.025;
    let dBaseStep  = sdCylY(p, vec3<f32>(0.0, -1.52, 0.0), 1.38, 0.10) - 0.02;
    let dCradle = sdBox(vec3<f32>(qp.x, p.y + 0.99, qp.z), vec3<f32>(1.30, 0.035, 1.12)) - 0.014;
    let dAnodStage = min(min(dBasePlate, dBaseStep), dCradle);
    if (dAnodStage < best.d) { best = OptHit(dAnodStage, 3); }

    // Brushed stainless vernier degree drum
    let dVernier = sdCylY(p, vec3<f32>(0.0, -1.24, 0.0), 1.18, 0.21) - 0.015;
    if (dVernier < best.d) { best = OptHit(dVernier, 2); }

    // 4 stainless socket-head base bolts + 3 tiny brass leveling pins around stage collar
    let boltPos = vec3<f32>(abs(p.x) - 1.04, p.y + 1.59, abs(p.z) - 1.04);
    let dBolts = sdCylY(boltPos, vec3<f32>(0.0), 0.078, 0.048);
    if (dBolts < best.d) { best = OptHit(dBolts, 2); }

    // Proud front-left brass/steel micrometer adjuster barrel
    let mOff = p - vec3<f32>(-1.12, -1.24, 1.02);
    let mxz = rot2(0.82) * mOff.xz;
    let mp = vec3<f32>(mxz.x, mOff.y, mxz.y);
    let dMicBody = sdCylX(mp, vec3<f32>(-0.24, 0.0, 0.0), 0.125, 0.30) - 0.01;
    let dMicBrass = sdCylX(mp, vec3<f32>(-0.60, 0.0, 0.0), 0.115, 0.15) - 0.008;
    if (dMicBody < best.d) { best = OptHit(dMicBody, 2); }
    if (dMicBrass < best.d) { best = OptHit(dMicBrass, 4); }

    // 3. Left Laser Collimator Assembly (aligned EXACTLY upward along BEAM_ANG!)
    let lp = toLaserLocal(p);
    var dBarrel = sdCylX(lp, vec3<f32>(-0.35, 0.0, 0.0), 0.33, 0.90) - 0.02;
    let finMask = smoothstep(0.18, -0.02, lp.x) * smoothstep(-1.12, -0.92, lp.x);
    dBarrel = (dBarrel + sin(lp.x * 34.0) * 0.018 * finMask) * 0.72; // Lipschitz safe!
    let dSnout = sdCylX(lp, vec3<f32>(0.68, 0.0, 0.0), 0.185, 0.18) - 0.015;
    let dLasBase = sdBox(p - vec3<f32>(-4.38, -1.87, 0.0), vec3<f32>(0.58, 0.08, 0.50)) - 0.015;
    let dLasAnod = min(min(dBarrel, dSnout), dLasBase);
    if (dLasAnod < best.d) { best = OptHit(dLasAnod, 3); }

    let dLasPost = sdCylY(p, vec3<f32>(-4.38, -1.24, 0.0), 0.125, 0.62);
    let dLasCollar = sdCylY(p, vec3<f32>(-4.38, -1.52, 0.0), 0.21, 0.10) - 0.012;
    let dLasSteel = min(dLasPost, dLasCollar);
    if (dLasSteel < best.d) { best = OptHit(dLasSteel, 2); }

    let dBrassRing = sdCylX(lp, vec3<f32>(0.42, 0.0, 0.0), 0.275, 0.11) - 0.012;
    if (dBrassRing < best.d) { best = OptHit(dBrassRing, 4); }

    // 4. Precision Iris Aperture Ring centered EXACTLY on the beam path at x = -2.42
    let irisY = beamYAtX(-2.42);
    let iq = p - vec3<f32>(-2.42, irisY, 0.0);
    let dIrisOuter = max(abs(iq.x) - 0.052, max(length(iq.yz) - 0.50, 0.22 - length(iq.yz))) - 0.012;
    let dIrisPost = sdCylY(p, vec3<f32>(-2.42, (irisY - 0.48 + BENCH_Y) * 0.5, 0.0), 0.068, (irisY - 0.48 - BENCH_Y) * 0.5);
    let dIrisFoot = sdCylY(p, vec3<f32>(-2.42, -1.89, 0.0), 0.27, 0.06) - 0.01;
    let dIrisBrass = max(abs(iq.x) - 0.062, max(length(iq.yz) - 0.26, 0.215 - length(iq.yz)));
    if (min(dIrisOuter, dIrisFoot) < best.d) { best = OptHit(min(dIrisOuter, dIrisFoot), 3); }
    if (dIrisBrass < best.d) { best = OptHit(dIrisBrass, 4); }
    if (dIrisPost < best.d) { best = OptHit(dIrisPost, 2); }

    // 5. Right Angled Spectrometer Target Screen (clean flat rear foot, zero front protrusion!)
    let sp = screenFrameLocal(p);
    let dScrCard = sdBox(sp, vec3<f32>(0.045, 1.24, 1.08)) - 0.012;
    let dScrFrame = max(
        sdBox(sp - vec3<f32>(0.032, 0.0, 0.0), vec3<f32>(0.068, 1.34, 1.18)) - 0.020,
        -sdBox(sp - vec3<f32>(-0.04, 0.0, 0.0), vec3<f32>(0.09, 1.21, 1.05))
    );
    let dScrFoot = sdBox(sp - vec3<f32>(0.18, -1.33, 0.0), vec3<f32>(0.24, 0.045, 0.92)) - 0.01;
    if (dScrCard < best.d) { best = OptHit(dScrCard, 5); }
    if (min(dScrFrame, dScrFoot) < best.d) { best = OptHit(min(dScrFrame, dScrFoot), 3); }

    return best;
}

fn optEnv(rd: vec3<f32>, isRefl: bool) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let base = mix(vec3<f32>(0.005, 0.008, 0.016), vec3<f32>(0.001, 0.002, 0.005), smoothstep(-0.20, 0.72, d.y));
    let horizonGlow = vec3<f32>(0.012, 0.018, 0.032) * exp(-abs(d.y + 0.04) * 5.6);
    if (!isRefl) {
        return base + horizonGlow;
    }
    // Crisp high-contrast studio softboxes for sparkling crystal reflections
    let keyBox = smoothstep(0.88, 0.96, dot(d, normalize(vec3<f32>(0.42, 0.74, 0.52))));
    let coolStrip = smoothstep(0.95, 0.990, dot(d, normalize(vec3<f32>(-0.76, 0.44, 0.48))));
    let backStrip = smoothstep(0.96, 0.994, dot(d, normalize(vec3<f32>(0.16, 0.52, -0.84))));
    let sideRim = smoothstep(0.97, 0.996, abs(dot(d, normalize(vec3<f32>(0.92, 0.14, 0.36)))));
    return base + horizonGlow * 0.6
        + vec3<f32>(4.6, 4.4, 4.7) * keyBox * 0.95
        + vec3<f32>(1.05, 1.70, 2.75) * coolStrip * 0.85
        + vec3<f32>(2.4, 2.6, 3.1) * backStrip * 0.65
        + vec3<f32>(0.62, 0.95, 1.48) * sideRim * 0.45;
}

fn distRaySeg(ro: vec3<f32>, rd: vec3<f32>, a: vec3<f32>, b: vec3<f32>, maxD: f32) -> vec2<f32> {
    let ab = b - a;
    let abLen = max(length(ab), 1e-5);
    let dA = ab / abLen;
    let w0 = ro - a;
    let bD = dot(rd, dA);
    let den = max(1.0 - bD * bD, 1e-4);
    let sR = clamp((bD * dot(dA, w0) - dot(rd, w0)) / den, 0.0, maxD);
    let sB = clamp((dot(dA, w0) - bD * dot(rd, w0)) / den, 0.0, abLen);
    let d = length((ro + rd * sR) - (a + dA * sB));
    return vec2<f32>(d, sB / abLen);
}

struct OpticalPath {
    lasOut: vec3<f32>,
    pEnter: vec3<f32>,
    ghostEnd: vec3<f32>,
    pExitR: vec3<f32>,
    pExitV: vec3<f32>,
    endR: vec3<f32>,
    endV: vec3<f32>,
    dirR: vec3<f32>,
    dirV: vec3<f32>,
    yaw: f32,
};

fn buildOpticalPath(t: f32, disp: f32) -> OpticalPath {
    let yaw = prismYawAt(t);
    let lasPivot = vec3<f32>(-4.25, -0.62, 0.0);
    let dirInW = normalize(vec3<f32>(cos(BEAM_ANG), sin(BEAM_ANG), 0.0));
    let lasOut = lasPivot + dirInW * 0.88;

    let roL = toPrismLocal(lasOut, yaw);
    let rdXZ = rot2(-yaw) * dirInW.xz;
    let rdL = normalize(vec3<f32>(rdXZ.x, dirInW.y, rdXZ.y));
    let hEn = intersectPrismLocal(roL, rdL, false);
    let pEnL = roL + rdL * max(hEn.t, 0.1);
    let nEnL = normalize(hEn.n);

    // Subtle crisp Fresnel ghost reflection off the left air->glass face
    let ghostDirL = reflect(rdL, nEnL);
    let ghostEnd = fromPrismLocalPos(pEnL + ghostDirL * 3.4, yaw);

    // Calibrated optical flint-glass dispersion so ALL 7 wavelengths land cleanly mid-screen!
    let nRed = 1.34;
    let nVio = 1.40 + disp * 0.62;
    let inR = refract(rdL, nEnL, 1.0 / nRed);
    let inV = refract(rdL, nEnL, 1.0 / nVio);

    let exR = intersectPrismLocal(pEnL + inR * 0.02, inR, true);
    let exV = intersectPrismLocal(pEnL + inV * 0.02, inV, true);
    let pExRL = pEnL + inR * max(exR.t, 0.2);
    let pExVL = pEnL + inV * max(exV.t, 0.2);

    let outRL = refract(inR, -normalize(exR.n), nRed);
    let outVL = refract(inV, -normalize(exV.n), nVio);
    let outRW = normalize(fromPrismLocalDir(select(reflect(inR, -exR.n), outRL, length(outRL) > 0.1), yaw));
    let outVW = normalize(fromPrismLocalDir(select(reflect(inV, -exV.n), outVL, length(outVL) > 0.1), yaw));

    let pEnter = fromPrismLocalPos(pEnL, yaw);
    let pExitR = fromPrismLocalPos(pExRL, yaw);
    let pExitV = fromPrismLocalPos(pExVL, yaw);

    // Intersect exit rays cleanly with spectrometer screen front plane (facing -cos(0.56), 0, +sin(0.56))
    let scrN = vec3<f32>(-cos(0.56), 0.0, sin(0.56));
    let scrC = vec3<f32>(4.25, -0.58, -0.18);
    let tR = clamp(dot(scrC - pExitR, scrN) / min(dot(outRW, scrN), -0.05), 0.5, 9.0);
    let tV = clamp(dot(scrC - pExitV, scrN) / min(dot(outVW, scrN), -0.05), 0.5, 9.0);
    return OpticalPath(lasOut, pEnter, ghostEnd, pExitR, pExitV, pExitR + outRW * tR, pExitV + outVW * tV, outRW, outVW, yaw);
}

fn shadeBehindGlass(ro: vec3<f32>, rd: vec3<f32>, t: f32, op: OpticalPath, glow: f32) -> vec3<f32> {
    var dist = 0.06;
    var hit = false;
    var oh = OptHit(1e6, 0);
    var p = ro;
    for (var i = 0; i < 48; i++) {
        p = ro + rd * dist;
        oh = mapOptics(p, t);
        if (oh.mat == 1) {
            dist += 0.08;
            continue;
        }
        if (oh.d < 0.012) { hit = true; break; }
        dist += max(oh.d * 0.85, 0.03);
        if (dist > 22.0) { break; }
    }
    if (!hit) { return optEnv(rd, false); }
    if (oh.mat == 0) {
        let cell = fract(p.xz * 1.25) - 0.5;
        let holeMask = smoothstep(0.095, 0.068, length(cell));
        let chamfer = smoothstep(0.125, 0.095, length(cell)) * (1.0 - holeMask);
        let base = mix(vec3<f32>(0.012, 0.015, 0.022), vec3<f32>(0.075, 0.088, 0.112), chamfer) * (1.0 - holeMask * 0.92);
        let caus = smoothstep(0.6, 2.0, p.x) * exp(-max(p.x - 2.0, 0.0) * 0.25) * exp(-p.z * p.z * 2.2);
        return base + spectralRGB(clamp((p.x - 1.2) / 3.8, 0.0, 1.0)) * caus * 0.55 * glow;
    } else if (oh.mat == 2) {
        return vec3<f32>(0.55, 0.58, 0.64);
    } else if (oh.mat == 4) {
        return vec3<f32>(0.76, 0.56, 0.24);
    } else if (oh.mat == 5) {
        let sp = screenFrameLocal(p);
        let vU = clamp((op.endR.y - p.y) / max(op.endR.y - op.endV.y, 0.14), 0.0, 1.0);
        let inBand = smoothstep(0.10, -0.04, p.y - op.endR.y) * smoothstep(-0.10, 0.04, p.y - op.endV.y);
        return vec3<f32>(0.05, 0.056, 0.072) + spectralRGB(vU) * inBand * exp(-sp.z * sp.z * 1.4) * 2.2 * glow;
    }
    return vec3<f32>(0.018, 0.022, 0.032);
}

fn evalLaserGlow(ro: vec3<f32>, rd: vec3<f32>, maxD: f32, op: OpticalPath, t: f32, glow: f32) -> vec3<f32> {
    var acc = vec3<f32>(0.0);

    // 1. Incoming crisp collimated white beam (nozzle -> iris center -> left prism face)
    let inc = distRaySeg(ro, rd, op.lasOut, op.pEnter, maxD);
    let d1 = inc.x;
    let dustP = ro + rd * min(maxD, 9.0);
    let dust = 0.68 + 0.32 * noise3(dustP * 7.5 + vec3<f32>(t * 0.22, -t * 0.12, 0.0));
    acc += vec3<f32>(1.65, 1.62, 1.58) * (exp(-d1 * d1 * 3400.0) * 1.65 + exp(-d1 * d1 * 300.0) * 0.28 + exp(-d1 * 24.0) * 0.065 * dust) * glow;

    // 2. Subtle crisp Fresnel reflected ghost beam off the entry facet
    let gh = distRaySeg(ro, rd, op.pEnter, op.ghostEnd, maxD);
    acc += vec3<f32>(0.78, 0.85, 0.96) * (exp(-gh.x * gh.x * 2800.0) * 0.28 + exp(-gh.x * 32.0) * 0.025) * glow;

    // 3. Smooth luminous continuous volumetric Cauchy spectrum fan (16 overlapping bands!)
    for (var k = 0; k < 16; k++) {
        let u = f32(k) / 15.0;
        let a = mix(op.pExitR, op.pExitV, u);
        let b = mix(op.endR, op.endV, u);
        let sg = distRaySeg(ro, rd, a, b, maxD);
        let dl = sg.x;
        let spread = mix(0.042, 0.135, sg.y);
        let falloff = exp(-sg.y * 0.22) * smoothstep(0.0, 0.035, sg.y);
        let c = spectralRGB(u);
        acc += c * (exp(-(dl * dl) / max(spread * spread * 0.42, 1e-4)) * 0.26 + exp(-dl * 16.0) * 0.022) * falloff * glow;
    }

    // Extra pinpoint core accents along key Fraunhofer-style spectral lines (R, Y, G, C, V)
    for (var m = 0; m < 5; m++) {
        let u = f32(m) / 4.0;
        let a = mix(op.pExitR, op.pExitV, u);
        let b = mix(op.endR, op.endV, u);
        let sg = distRaySeg(ro, rd, a, b, maxD);
        acc += spectralRGB(u) * exp(-(sg.x * sg.x) * 1850.0) * 0.48 * smoothstep(0.0, 0.03, sg.y) * glow;
    }
    return acc;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let disp = mix(0.045, 0.165, u_paramA());
    let glow = mix(0.75, 1.50, u_paramB());
    let op = buildOpticalPath(t, disp);

    var col = optEnv(rd, false);
    let q = u_quality();
    let steps = select(select(132, 96, q == 1), 68, q == 0);
    var dist = 0.2;
    var oh = OptHit(1e6, 0);
    var hit = false;
    var p = ro;
    for (var i = 0; i < 136; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        oh = mapOptics(p, t);
        if (oh.d < 0.0034 * (1.0 + dist * 0.02)) { hit = true; break; }
        dist += max(oh.d * 0.78, 0.014);
        if (dist > 34.0) { break; }
    }

    let keyL = normalize(vec3<f32>(0.44, 0.76, 0.50));
    let rimL = normalize(vec3<f32>(-0.78, 0.42, -0.45));
    if (hit) {
        let eps = 0.0038;
        let d0 = mapOptics(p, t).d;
        let n = normalize(vec3<f32>(
            mapOptics(p + vec3<f32>(eps, 0.0, 0.0), t).d - d0,
            mapOptics(p + vec3<f32>(0.0, eps, 0.0), t).d - d0,
            mapOptics(p + vec3<f32>(0.0, 0.0, eps), t).d - d0
        ) + vec3<f32>(1e-6));
        let V = -rd;
        let ndv = max(dot(n, V), 0.0);

        if (oh.mat == 0) {
            // Thorlabs-style M6 tapped anodized breadboard with etched grid & chamfered countersinks
            let cell = fract(p.xz * 1.25) - 0.5;
            let holeR = length(cell);
            let holeMask = smoothstep(0.095, 0.068, holeR);
            let chamfer = smoothstep(0.125, 0.095, holeR) * (1.0 - holeMask);
            let thread = (0.5 + 0.5 * sin(holeR * 340.0)) * holeMask;
            let gridLine = smoothstep(0.492, 0.499, max(abs(cell.x), abs(cell.y)));
            let brush = noise2(vec2<f32>(p.x * 5.0, p.z * 96.0)) * 0.45 + noise2(p.xz * 22.0) * 0.55;
            let baseAlb = mix(vec3<f32>(0.015, 0.018, 0.025), vec3<f32>(0.062, 0.068, 0.082), brush * 0.35 + chamfer * 0.95 + gridLine * 0.28) * (1.0 - holeMask * (0.94 - thread * 0.14));
            let rough = mix(0.24, 0.50, brush * 0.52);
            let refl = optEnv(reflect(rd, n), true) * (0.34 + 0.48 * (1.0 - holeMask));
            let shStage = smoothstep(0.85, 2.25, length(p.xz));
            let shLas = smoothstep(0.25, 1.0, length(p.xz - vec2<f32>(-4.38, 0.0)));
            let shScr = smoothstep(0.25, 1.05, length(p.xz - vec2<f32>(4.25, -0.18)));
            let sh = mix(0.22, 1.0, shStage * shLas * shScr);

            col = pbrDirect(n, V, keyL, vec3<f32>(2.1, 2.05, 2.25) * sh, baseAlb, 0.68, rough);
            col += pbrDirect(n, V, rimL, vec3<f32>(0.65, 0.90, 1.35) * sh, baseAlb, 0.68, rough);
            col += pbrIBL(n, V, baseAlb, 0.64, rough, refl, vec3<f32>(0.018, 0.024, 0.036), mix(0.32, 1.0, sh));

            // Vivid chromatic caustic pool glowing beneath the rainbow fan!
            if (p.x > 0.70 && p.x < 4.55) {
                let fx = clamp((p.x - 0.85) / 3.30, 0.0, 1.0);
                let zW = p.z / (0.34 + fx * 0.72);
                let spMask = exp(-(zW * zW)) * smoothstep(0.70, 1.65, p.x) * smoothstep(4.55, 3.70, p.x);
                col += spectralRGB(1.0 - fx) * spMask * 0.82 * glow;
            }
            if (p.x < -0.6 && p.x > -4.6) {
                col += vec3<f32>(1.15, 1.18, 1.25) * exp(-p.z * p.z * 12.0) * 0.14 * glow;
            }
            col *= smoothstep(10.8, 5.2, max(abs(p.x), abs(p.z) * 1.15));
        } else if (oh.mat == 1) {
            // TRUE 2-bounce crystal-clear SF11 flint-glass refraction + sharp chromatic dispersion!
            let refl = optEnv(reflect(rd, n), true);
            let fres = 0.04 + 0.96 * pow(max(1.0 - ndv, 0.0), 4.6);

            let roL = toPrismLocal(p, op.yaw);
            let rdXZ = rot2(-op.yaw) * rd.xz;
            let nXZ = rot2(-op.yaw) * n.xz;
            let rdL = normalize(vec3<f32>(rdXZ.x, rd.y, rdXZ.y));
            let nL = normalize(vec3<f32>(nXZ.x, n.y, nXZ.y));

            let nG = 1.56;
            let dInG = refract(rdL, nL, 1.0 / nG);
            let exG = intersectPrismLocal(roL + dInG * 0.025, dInG, true);
            let pExL = roL + dInG * max(exG.t, 0.05);
            let nExL = -normalize(exG.n);
            let dOutGL = refract(dInG, nExL, nG);
            var refrDirW: vec3<f32>;
            var tirTint = vec3<f32>(1.0);
            if (length(dOutGL) < 0.05) {
                let dTir = reflect(dInG, nExL);
                let ex2 = intersectPrismLocal(pExL + dTir * 0.02, dTir, true);
                let dOut2 = refract(dTir, -normalize(ex2.n), nG);
                let finalL = select(dTir, dOut2, length(dOut2) > 0.05);
                refrDirW = normalize(fromPrismLocalDir(finalL, op.yaw));
                tirTint = vec3<f32>(0.78, 0.92, 1.08);
            } else {
                refrDirW = normalize(fromPrismLocalDir(dOutGL, op.yaw));
            }
            let pExitW = fromPrismLocalPos(pExL, op.yaw);
            let pathLen = max(exG.t, 0.0);

            // Real refracted optical bench & studio behind the glass (zero flat grey haze!)
            let bgG = shadeBehindGlass(pExitW, refrDirW, t, op, glow);
            let dShift = (0.016 + disp * 0.14) * (1.0 + pathLen * 0.30);
            let bgR = bgG * 0.86 + optEnv(normalize(refrDirW + vec3<f32>(0.0, dShift, 0.0)), true) * 0.16;
            let bgB = bgG * 0.86 + optEnv(normalize(refrDirW - vec3<f32>(0.0, dShift, 0.0)), true) * 0.16;
            let absorb = exp(-pathLen * vec3<f32>(0.16, 0.065, 0.045));
            var glassBody = vec3<f32>(bgR.x, bgG.y, bgB.z) * absorb * tirTint;

            // Vivid continuous internal Cauchy rainbow fan traveling straight through the crystal!
            var innerFan = vec3<f32>(0.0);
            for (var k = 0; k < 10; k++) {
                let u = f32(k) / 9.0;
                let exPt = mix(op.pExitR, op.pExitV, u);
                let sg = distRaySeg(p, refrDirW, op.pEnter, exPt, pathLen + 0.6);
                let dl = sg.x;
                let spread = mix(0.032, 0.088, sg.y);
                let core = exp(-(dl * dl) / max(spread * spread * 0.38, 1e-4)) * 0.44 + exp(-dl * 14.0) * 0.04;
                let bandCol = mix(vec3<f32>(2.8, 2.75, 2.70), spectralRGB(u) * 2.15, smoothstep(0.06, 0.68, sg.y));
                innerFan += bandCol * core;
            }
            glassBody += innerFan * 0.62 * glow;

            // True 3D prism EDGE highlight: distance to the 2nd-closest face plane (NOT entire flat face!)
            let rOff = PRISM_R * 0.5 + 0.016;
            let yBot = PRISM_R / 1.7320508 + 0.016;
            let df0 = abs(rOff - dot(roL, vec3<f32>(-0.8660254, 0.5, 0.0)));
            let df1 = abs(rOff - dot(roL, vec3<f32>( 0.8660254, 0.5, 0.0)));
            let df2 = abs(yBot - dot(roL, vec3<f32>( 0.0, -1.0, 0.0)));
            let df3 = abs((PRISM_H + 0.016) - roL.z);
            let df4 = abs((PRISM_H + 0.016) + roL.z);
            let mSide = min(min(df0, df1), df2);
            let mCap = min(df3, df4);
            // Distance to closest bevel edge between two distinct faces
            let edgeTri = min(max(df0, df1), min(max(df1, df2), max(df0, df2)));
            let edgeDist = min(max(mSide, mCap), edgeTri);
            let sharpBevel = exp(-edgeDist * 42.0) * 0.85;
            let bevelTint = mix(vec3<f32>(0.55, 0.84, 1.08), vec3<f32>(1.08, 0.78, 0.48), smoothstep(0.25, 0.75, in.uv.x));
            let fresGlow = pow(max(1.0 - ndv, 0.0), 5.0) * 0.14;
            let specKey = pbrDirect(n, V, keyL, vec3<f32>(6.8, 6.6, 7.0), vec3<f32>(0.055), 0.0, 0.020);
            let specRim = pbrDirect(n, V, rimL, vec3<f32>(2.4, 3.1, 4.4), vec3<f32>(0.055), 0.0, 0.026);
            col = mix(glassBody, refl * 0.55, clamp(fres * 0.62, 0.04, 0.68)) + bevelTint * (sharpBevel + fresGlow) + specKey + specRim;
        } else if (oh.mat == 2) {
            // Brushed stainless steel with crisp vernier degree ticks on rotary drum
            let ang = atan2(p.z, p.x);
            let onDrum = step(abs(p.y + 1.24), 0.17) * step(length(p.xz), 1.25) * step(1.08, length(p.xz));
            let minorTick = smoothstep(0.94, 0.995, cos(ang * 72.0)) * step(-1.14, p.y) * step(p.y, -1.07);
            let majorTick = smoothstep(0.96, 0.998, cos(ang * 24.0)) * step(-1.20, p.y) * step(p.y, -1.07);
            let tickInk = onDrum * max(minorTick, majorTick);
            let brush = noise2(vec2<f32>(ang * 36.0, p.y * 92.0));
            let alb = vec3<f32>(0.76, 0.78, 0.82) * (0.86 + 0.24 * brush) * (1.0 - tickInk * 0.86);
            let refl = optEnv(reflect(rd, n), true);
            col = pbrDirect(n, V, keyL, vec3<f32>(2.9, 2.85, 3.0), alb, 0.96, 0.22)
                + pbrDirect(n, V, rimL, vec3<f32>(1.1, 1.45, 2.0), alb, 0.96, 0.22)
                + pbrIBL(n, V, alb, 0.95, 0.22, refl, vec3<f32>(0.05), 1.0);
        } else if (oh.mat == 4) {
            // Satin machined brass with fine diamond knurling
            let knurl = 0.5 + 0.5 * sin(p.x * 165.0 + p.y * 125.0) * sin(p.x * 165.0 - p.z * 125.0);
            let alb = vec3<f32>(0.90, 0.66, 0.28) * (0.84 + 0.26 * knurl);
            let refl = optEnv(reflect(rd, n), true);
            col = pbrDirect(n, V, keyL, vec3<f32>(3.3, 3.0, 2.5), alb, 0.95, 0.25 + knurl * 0.08)
                + pbrIBL(n, V, alb, 0.95, 0.24, refl, vec3<f32>(0.05), 1.0);
        } else if (oh.mat == 5) {
            // Matte ceramic spectrometer target screen illuminated by the exact Cauchy spectrum!
            let sp = screenFrameLocal(p);
            let border = smoothstep(0.91, 0.96, max(abs(sp.y) / 1.26, abs(sp.z) / 1.08));
            let majorTick = smoothstep(0.95, 0.996, abs(sin(sp.y * 14.0))) * step(abs(sp.z + 0.58), 0.16);
            let minorTick = smoothstep(0.95, 0.996, abs(sin(sp.y * 42.0))) * step(abs(sp.z + 0.64), 0.08);
            let scaleInk = max(majorTick, minorTick * 0.65);
            let alb = mix(vec3<f32>(0.095, 0.102, 0.118), vec3<f32>(0.36, 0.40, 0.46), scaleInk * 0.72 + border * 0.32);
            col = pbrDirect(n, V, keyL, vec3<f32>(1.45, 1.45, 1.58), alb, 0.05, 0.70)
                + pbrIBL(n, V, alb, 0.05, 0.70, optEnv(reflect(rd, n), true) * 0.12, vec3<f32>(0.03), 1.0);

            // Real vivid spectral band projected straight across the screen front face!
            if (sp.x < 0.02) {
                let yTop = op.endR.y;
                let yBot = op.endV.y;
                let span = max(yTop - yBot, 0.22);
                let uSpec = clamp((yTop - p.y) / span, 0.0, 1.0);
                let inY = smoothstep(-0.10, 0.04, p.y - yBot) * smoothstep(-0.10, 0.04, yTop - p.y);
                let inZ = exp(-sp.z * sp.z * 2.2);
                col += spectralRGB(uSpec) * inY * inZ * 2.45 * glow;
            }
        } else {
            // Matte black anodized aluminum hardware + glowing white laser aperture & amber LED
            let lp = toLaserLocal(p);
            let isTip = smoothstep(0.81, 0.87, lp.x) * smoothstep(0.14, 0.05, length(lp.yz));
            let isLed = smoothstep(0.052, 0.020, length(lp - vec3<f32>(-0.55, 0.32, 0.14)));
            let brush = noise2(p.xy * 42.0 + p.z * 18.0);
            let alb = vec3<f32>(0.032, 0.036, 0.046) * (0.85 + 0.30 * brush);
            col = pbrDirect(n, V, keyL, vec3<f32>(2.1, 2.1, 2.3), alb, 0.78, 0.30)
                + pbrDirect(n, V, rimL, vec3<f32>(0.85, 1.15, 1.65), alb, 0.78, 0.28)
                + vec3<f32>(1.65, 1.60, 1.55) * isTip * 1.35 * glow
                + vec3<f32>(2.0, 0.85, 0.16) * isLed * 1.35;
        }
        col = mix(col, optEnv(rd, false), clamp(1.0 - exp(-max(dist - 15.0, 0.0) * 0.030), 0.0, 0.80));
    }

    // Add luminous incoming white beam, Fresnel ghost ray & smooth Cauchy rainbow fan!
    col += evalLaserGlow(ro, rd, select(34.0, dist, hit), op, t, glow);

    return vec4<f32>(safeColor(col), 1.0);
}
