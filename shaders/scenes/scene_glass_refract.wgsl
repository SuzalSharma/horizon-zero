// Scene 20: PRISM MONOLITH — Photoreal Optical Crown-Glass Prism & Cauchy Laser Dispersion (WGSL)
// Complete overhaul: removes 1998 vaporwave torus, floating sphere & rainbow bullseye floor!
// Features:
//  - Precision-ground equilateral BK7 crown-glass prism mounted on a dark brushed anodized steel post
//  - Authentic dark matte optical laboratory breadboard table with machined M6 tapped hole grid
//  - Crisp white collimated beam striking the glass face & dispersing into a physical Cauchy spectrum
//    (680nm deep red -> amber -> emerald -> cyan -> 400nm violet) fanned onto the slate bench!

struct OptHit {
    d: f32,
    mat: i32, // 0=optical bench, 1=crown-glass prism, 2=machined stainless mount, 3=collimator lens barrel
};

fn sdEqPrism(p: vec3<f32>, r: f32, h: f32) -> f32 {
    let k = sqrt(3.0);
    var q = abs(p.x);
    let py = p.y;
    var tri = vec2<f32>(q - r, py + r / k);
    if (tri.x + k * tri.y > 0.0) {
        tri = vec2<f32>(tri.x - k * tri.y, -k * tri.x - tri.y) * 0.5;
    }
    tri.x -= clamp(tri.x, -2.0 * r, 0.0);
    let dTri = -length(tri) * sign(tri.y);
    let dZ = abs(p.z) - h;
    return max(dTri, dZ) - 0.032; // micro optical bevel catches specular laser glint!
}

fn mapOptics(p: vec3<f32>, t: f32) -> OptHit {
    let dBench = p.y + 1.95;
    var best = OptHit(dBench, 0);

    // Hero rotating crown-glass equilateral prism seated on low stainless turntable base
    var qp = p - vec3<f32>(0.0, 0.12, 0.0);
    let qxz = rot2(0.14 + sin(t * 0.22) * 0.12) * qp.xz;
    qp.x = qxz.x; qp.z = qxz.y;
    let dPrism = sdEqPrism(qp - vec3<f32>(0.0, 0.15, 0.0), 1.62, 1.35);
    if (dPrism < best.d) { best = OptHit(dPrism, 1); }

    // Brushed stainless steel cylindrical pedestal base & clamping ring
    let dBase = max(length(p.xz) - 1.48, abs(p.y + 1.72) - 0.23) - 0.03;
    let dCollar = max(length(p.xz) - 0.72, abs(p.y + 1.35) - 0.16) - 0.02;
    let dMount = min(dBase, dCollar);
    if (dMount < best.d) { best = OptHit(dMount, 2); }

    // Precision black anodized laser collimator barrel on left optical rail
    let dBarrel = max(length(p.yz - vec2<f32>(0.16, 0.0)) - 0.34, abs(p.x + 5.65) - 0.95) - 0.02;
    let dPost = max(length((p + vec3<f32>(5.65, 0.0, 0.0)).xz) - 0.16, max(p.y - 0.16, -p.y - 1.95));
    let dLaser = min(dBarrel, dPost);
    if (dLaser < best.d) { best = OptHit(dLaser, 3); }
    return best;
}

fn optEnv(rd: vec3<f32>, isRefl: bool) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let base = mix(vec3<f32>(0.008, 0.011, 0.018), vec3<f32>(0.002, 0.003, 0.006), smoothstep(-0.15, 0.8, d.y));
    if (!isRefl) { return base + vec3<f32>(0.014, 0.020, 0.032) * exp(-abs(d.y) * 5.0); }
    let softbox1 = smoothstep(0.76, 0.92, dot(d, normalize(vec3<f32>(0.42, 0.78, 0.45))));
    let softbox2 = smoothstep(0.80, 0.95, dot(d, normalize(vec3<f32>(-0.72, 0.48, -0.45))));
    let rimBar = smoothstep(0.92, 0.985, abs(dot(d, normalize(vec3<f32>(0.25, 0.12, -0.96)))));
    return base
        + vec3<f32>(2.8, 2.75, 2.95) * softbox1 * 0.95
        + vec3<f32>(0.85, 1.25, 1.85) * softbox2 * 0.65
        + vec3<f32>(0.45, 0.62, 0.92) * rimBar * 0.45;
}

// Smooth spectral wavelength RGB approximation (680nm red -> 400nm violet)
fn spectralRGB(u: f32) -> vec3<f32> {
    let r = smoothstep(0.45, 0.12, u) + smoothstep(0.82, 0.98, u) * 0.48;
    let g = smoothstep(0.05, 0.34, u) * smoothstep(0.82, 0.50, u);
    let b = smoothstep(0.42, 0.76, u);
    return vec3<f32>(r, g * 0.98, b * 1.15);
}

fn evalLaserGlow(ro: vec3<f32>, rd: vec3<f32>, maxD: f32, disp: f32, gain: f32) -> vec3<f32> {
    var acc = vec3<f32>(0.0);
    // 1. Incoming crisp collimated white beam (from collimator nozzle x=-4.7 -> left prism face x=-0.9)
    let pA = vec3<f32>(-4.70, 0.16, 0.0);
    let dA = vec3<f32>(1.0, 0.0, 0.0);
    let w0 = ro - pA;
    let bD = dot(rd, dA);
    let den = max(1.0 - bD * bD, 1e-4);
    let sR = (bD * dot(dA, w0) - dot(rd, w0)) / den;
    let sB = (dot(dA, w0) - bD * dot(rd, w0)) / den;
    if (sR > 0.1 && sR < maxD && sB > 0.0 && sB < 4.0) {
        let dl = length((ro + rd * sR) - (pA + dA * sB));
        acc += vec3<f32>(2.4, 2.38, 2.35) * (exp(-dl * dl * 2600.0) * 1.6 + exp(-dl * 28.0) * 0.12) * gain;
    }

    // 2. Smooth continuous volumetric Cauchy spectrum wedge exiting cleanly behind the right prism facet!
    if (abs(rd.z) > 1e-4) {
        let sP = -ro.z / rd.z;
        if (sP > 0.2 && sP < maxD - 0.12) {
            let hp = ro + rd * sP;
            if (hp.x > 0.55 && hp.x < 11.5) {
                let dx = hp.x - 0.55;
                let yTop = 0.22 - dx * 0.08;
                let yBot = 0.06 - dx * (0.48 + disp * 1.45);
                if (hp.y < yTop + 0.30 && hp.y > yBot - 0.30) {
                    let span = max(yTop - yBot, 0.10);
                    let uSpec = clamp((yTop - hp.y) / span, 0.0, 1.0);
                    let inside = smoothstep(-0.14, 0.05, hp.y - yBot) * smoothstep(-0.14, 0.05, yTop - hp.y);
                    let fadeX = smoothstep(0.0, 0.28, dx) * exp(-dx * 0.13);
                    acc += spectralRGB(uSpec) * inside * fadeX * 0.96 * gain;
                }
            }
        }
    }
    return acc;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let disp = mix(0.03, 0.14, u_paramA());
    let glow = mix(0.75, 1.55, u_paramB());

    var col = optEnv(rd, false);
    let q = u_quality();
    let steps = select(select(116, 86, q == 1), 62, q == 0);
    var dist = 0.2;
    var oh = OptHit(1e6, 0);
    var hit = false;
    var p = ro;
    for (var i = 0; i < 120; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        oh = mapOptics(p, t);
        if (oh.d < 0.004 * (1.0 + dist * 0.02)) { hit = true; break; }
        dist += max(oh.d * 0.78, 0.016);
        if (dist > 36.0) { break; }
    }

    let keyL = normalize(vec3<f32>(0.48, 0.76, 0.42));
    if (hit) {
        let eps = 0.005;
        let d0 = mapOptics(p, t).d;
        let n = normalize(vec3<f32>(
            mapOptics(p + vec3<f32>(eps, 0.0, 0.0), t).d - d0,
            mapOptics(p + vec3<f32>(0.0, eps, 0.0), t).d - d0,
            mapOptics(p + vec3<f32>(0.0, 0.0, eps), t).d - d0
        ) + vec3<f32>(1e-6));
        let V = -rd;
        let ndv = max(dot(n, V), 0.0);

        if (oh.mat == 0) {
            // Precision dark anodized aluminum optical breadboard with M6 tapped mounting hole grid!
            let cell = fract(p.xz * 1.15) - 0.5;
            let holeR = length(cell);
            let holeMask = smoothstep(0.088, 0.068, holeR);
            let chamfer = smoothstep(0.112, 0.088, holeR) * (1.0 - holeMask);
            let brush = noise2(vec2<f32>(p.x * 4.5, p.z * 85.0)) * 0.45 + noise2(p.xz * 18.0) * 0.55;
            let baseAlb = mix(vec3<f32>(0.014, 0.016, 0.022), vec3<f32>(0.042, 0.046, 0.056), brush * 0.4 + chamfer * 0.8) * (1.0 - holeMask * 0.92);
            let rough = mix(0.28, 0.55, brush * 0.5);
            let refl = optEnv(reflect(rd, n), true) * (0.28 + 0.5 * (1.0 - holeMask));
            let sh = smoothstep(0.45, 2.25, length(p.xz));
            col = pbrDirect(n, V, keyL, vec3<f32>(1.9, 1.85, 2.0) * mix(0.28, 1.0, sh), baseAlb, 0.65, rough);
            col += pbrIBL(n, V, baseAlb, 0.62, rough, refl, vec3<f32>(0.02, 0.025, 0.036), mix(0.35, 1.0, sh));

            if (p.x > 0.8 && abs(p.z) < 0.85 + p.x * 0.14) {
                let fanU = clamp((p.x - 1.8) / 5.2, 0.0, 1.0);
                let widthZ = 0.22 + (p.x - 0.8) * 0.12;
                let zW = p.z / widthZ;
                let zFade = exp(-(zW * zW));
                let rFade = smoothstep(0.8, 2.2, p.x) * exp(-max(p.x - 2.6, 0.0) * 0.24);
                col += spectralRGB(1.0 - fanU) * zFade * rFade * 1.15 * glow;
            }
            if (p.x < -0.5 && p.x > -4.8) {
                col += vec3<f32>(1.1, 1.15, 1.25) * exp(-p.z * p.z * 9.5) * 0.14 * glow;
            }
        } else if (oh.mat == 1) {
            // Crystal-clear BK7 optical crown glass with visible internal refracted spectral beam & sharp specular!
            let refl = optEnv(reflect(rd, n), true);
            let rr = optEnv(refract(rd, n, 1.0 / (1.51 - disp * 0.35)), true);
            let rg = optEnv(refract(rd, n, 1.0 / 1.525), true);
            let rb = optEnv(refract(rd, n, 1.0 / (1.54 + disp * 0.45)), true);
            // Dark obsidian-teal studio contrast behind crystal glass so facets read unmistakably glassy!
            let refrDirG = refract(rd, n, 1.0 / 1.52);
            let backTint = mix(vec3<f32>(0.008, 0.016, 0.032), vec3<f32>(0.04, 0.09, 0.18), smoothstep(-0.3, 0.5, refrDirG.y));
            let refr = vec3<f32>(rr.x, rg.y, rb.z) * 0.58 + backTint * 0.92;
            let fres = 0.05 + 0.95 * pow(max(1.0 - ndv, 0.0), 4.0);
            // Clean single horizontal->fanned optical beam visible INSIDE the prism glass (no X overlap!)
            let beamY = 0.16 - max(p.x + 0.82, 0.0) * 0.14;
            let fanH = 0.05 + max(p.x + 0.65, 0.0) * 0.22;
            let iY = (p.y - beamY) / fanH;
            let innerRay = exp(-(iY * iY) * 2.2) * smoothstep(1.35, 0.1, abs(p.z));
            let innerU = clamp(0.5 - iY * 0.5, 0.0, 1.0);
            let innerTint = mix(vec3<f32>(1.65, 1.65, 1.75), spectralRGB(innerU) * 1.45, smoothstep(-0.55, 0.65, p.x));
            let edgeHighlight = pow(max(1.0 - ndv, 0.0), 2.8) * vec3<f32>(0.36, 0.58, 0.92);
            let specKey = pbrDirect(n, V, keyL, vec3<f32>(7.2, 7.0, 7.6), vec3<f32>(0.048), 0.0, 0.025);
            col = mix(refr, refl * 1.18, clamp(fres * 1.12, 0.0, 0.92)) + edgeHighlight * 0.52 + innerTint * innerRay * 0.85 * glow + specKey;
        } else if (oh.mat == 2) {
            let brush = noise2(vec2<f32>(atan2(p.z, p.x) * 32.0, p.y * 85.0));
            let alb = vec3<f32>(0.68, 0.70, 0.74) * (0.85 + 0.25 * brush);
            let refl = optEnv(reflect(rd, n), true);
            col = pbrDirect(n, V, keyL, vec3<f32>(2.4, 2.35, 2.5), alb, 0.94, 0.24)
                + pbrIBL(n, V, alb, 0.94, 0.22, refl, vec3<f32>(0.04), 1.0);
        } else {
            let isTip = smoothstep(-4.78, -4.70, p.x) * smoothstep(0.18, 0.06, length(p.yz - vec2<f32>(0.16, 0.0)));
            let alb = vec3<f32>(0.024, 0.026, 0.032);
            col = pbrDirect(n, V, keyL, vec3<f32>(1.8), alb, 0.78, 0.34)
                + vec3<f32>(2.6, 2.5, 2.4) * isTip * 1.8 * glow;
        }
        col = mix(col, optEnv(rd, false), clamp(1.0 - exp(-max(dist - 12.0, 0.0) * 0.032), 0.0, 0.80));
    }

    // Add sharp volumetric optical laser beam & dispersed rainbow rays across foreground!
    col += evalLaserGlow(ro, rd, select(36.0, dist, hit), disp, glow);

    return vec4<f32>(safeColor(col), 1.0);
}
