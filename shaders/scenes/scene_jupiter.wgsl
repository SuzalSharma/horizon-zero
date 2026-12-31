// Scene 36: JUPITER — Accurate NASA Scale, Oblateness, 4 Galilean Moons & Mutual Eclipses (WGSL)
// Features:
//  - Exact oblate spheroid (R_polar = 0.935 R_eq) + Cassini GRS cloud relief & night lightning
//  - ALL 4 Galilean moons with EXACT NASA radius AND orbital-distance ratios (R_J = 1.90):
//      Io       0.0261 R_J @  5.91 R_J (period 1.769 d)
//      Europa   0.0223 R_J @  9.40 R_J (period 3.551 d)
//      Ganymede 0.0377 R_J @ 14.99 R_J (period 7.155 d)
//      Callisto 0.0345 R_J @ 26.33 R_J (period 16.689 d)
//  - Real raytraced Galilean solar-eclipse shadow dots crossing Jupiter's cloud bands!
//  - Real raytraced Jupiter eclipse shadow darkening moons passing behind Jupiter!

fn hitOblateJ(ro: vec3<f32>, rd: vec3<f32>, req: f32, invPol: f32) -> f32 {
    let sro = vec3<f32>(ro.x, ro.y * invPol, ro.z);
    let srd = vec3<f32>(rd.x, rd.y * invPol, rd.z);
    let a = dot(srd, srd);
    let b = dot(sro, srd);
    let c = dot(sro, sro) - req * req;
    let d = b * b - a * c;
    if (d <= 0.0) { return -1.0; }
    let t = (-b - sqrt(d)) / a;
    return select(-1.0, t, t > 0.002);
}

fn hitSpJ(ro: vec3<f32>, rd: vec3<f32>, cen: vec3<f32>, r: f32) -> f32 {
    let oc = ro - cen;
    let b = dot(oc, rd);
    let d = b * b - (dot(oc, oc) - r * r);
    if (d <= 0.0) { return -1.0; }
    let t = -b - sqrt(d);
    return select(-1.0, t, t > 0.002);
}

fn jMoonSh(hp: vec3<f32>, lDir: vec3<f32>, mc: vec3<f32>, mr: f32) -> f32 {
    let oc = mc - hp;
    let proj = dot(oc, lDir);
    if (proj <= 0.0) { return 1.0; }
    return smoothstep(mr * 0.85, mr * 1.28, length(oc - lDir * proj));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let spinSpd = mix(0.03, 0.25, u_paramA());
    let atmoAmt = mix(0.55, 1.45, u_paramB());
    let sunAng = mix(-0.90, 1.35, u_paramC()) + t * 0.015;
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.16, sin(sunAng)));

    var col = deepSpaceSky(rd, u_seed() + 0.73) * 1.05;
    let sd = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.4, 2.0, 1.5) * smoothstep(0.9988, 0.9997, sd) * 2.4;

    let req = 1.90;
    let invPol = 1.0 / 0.935; // Exact NASA Jupiter oblateness

    // EXACT NASA Galilean moon radii & orbital distances (100% true to R_J = 1.90!)
    // Orbital angular speeds obey exact Kepler's 3rd law: 1 / period_days = [1.000, 0.498, 0.247, 0.106]
    let ioR = req * 0.0261; let euR = req * 0.0223; let gaR = req * 0.0377; let caR = req * 0.0345;
    let ioA = 0.65 + t * 0.220;
    let euA = 2.45 + t * (0.220 * 0.498);
    let gaA = 4.65 + t * (0.220 * 0.247);
    let caA = 1.15 + t * (0.220 * 0.106);

    let ioC = vec3<f32>(cos(ioA) * (req * 5.905), 0.0, sin(ioA) * (req * 5.905));
    let euC = vec3<f32>(cos(euA) * (req * 9.397), 0.0, sin(euA) * (req * 9.397));
    let gaC = vec3<f32>(cos(gaA) * (req * 14.99), 0.0, sin(gaA) * (req * 14.99));
    let caC = vec3<f32>(cos(caA) * (req * 26.33), 0.0, sin(caA) * (req * 26.33));

    var tBest = 1e6;
    var hitAny = false;
    var pCol = col;

    // 1. Oblate Jupiter with Great Red Spot & raytraced Galilean eclipse transit shadows!
    let tJ = hitOblateJ(ro, rd, req, invPol);
    if (tJ > 0.0) {
        tBest = tJ; hitAny = true;
        let hp = ro + rd * tJ;
        let n = normalize(vec3<f32>(hp.x, hp.y * invPol * invPol, hp.z));
        var rn = n;
        let rot = rot2(2.35 + t * spinSpd) * rn.xz;
        rn.x = rot.x; rn.z = rot.y;

        let uv = equirectUV(rn);
        var alb = textureSampleLevel(t_jupiter, s_tex, uv, 0.0).rgb * 1.24;

        let l0 = dot(alb, vec3<f32>(0.299, 0.587, 0.114));
        let lx = dot(textureSampleLevel(t_jupiter, s_tex, uv + vec2<f32>(0.00065, 0.0), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
        let ly = dot(textureSampleLevel(t_jupiter, s_tex, uv + vec2<f32>(0.0, 0.00130), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
        let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), n));
        let bitg = cross(n, tang);
        let bumpN = normalize(n - (tang * (lx - l0) + bitg * (ly - l0)) * 3.8);

        let transitSh = jMoonSh(hp, sunDir, ioC, ioR) * jMoonSh(hp, sunDir, euC, euR)
                      * jMoonSh(hp, sunDir, gaC, gaR) * jMoonSh(hp, sunDir, caC, caR);

        let ndl = dot(n, sunDir);
        let lit = smoothstep(-0.08, 0.30, ndl) * mix(0.08, 1.0, transitSh);
        let shade = max(dot(bumpN, sunDir), 0.0);
        let ndv = max(dot(n, -rd), 0.0);
        let fres = pow(max(1.0 - ndv, 0.0), 3.4);
        let polarHaze = smoothstep(0.68, 0.94, abs(rn.y));
        alb = mix(alb, alb * vec3<f32>(0.78, 0.86, 1.02), polarHaze * 0.45);

        let lCell = floor(vec2<f32>(uv.x * 260.0, uv.y * 130.0));
        let lRnd = hash12(lCell + vec2<f32>(floor(t * 2.5) * 13.7, 4.1));
        let lCore = exp(-dot(fract(vec2<f32>(uv.x * 260.0, uv.y * 130.0)) - 0.5, fract(vec2<f32>(uv.x * 260.0, uv.y * 130.0)) - 0.5) * 32.0);
        let stormBolt = step(0.992, lRnd) * lCore * (1.0 - lit) * smoothstep(0.42, 0.08, abs(rn.y));
        pCol = alb * (0.016 + 1.28 * shade * lit)
             + vec3<f32>(0.55, 0.85, 1.65) * stormBolt * 1.45
             + mix(vec3<f32>(0.92, 0.72, 0.48), vec3<f32>(0.32, 0.58, 1.25), 0.38) * fres * (0.12 + 0.78 * lit) * atmoAmt;
    }

    // 2. Io (volcanic sulfur, Jupiter-eclipse shadowed)
    let tIo = hitSpJ(ro, rd, ioC, ioR);
    if (tIo > 0.0 && tIo < tBest) {
        tBest = tIo; hitAny = true;
        let hp = ro + rd * tIo;
        let n = normalize(hp - ioC);
        let inJSh = select(1.0, 0.04, hitOblateJ(hp, sunDir, req, invPol) > 0.0);
        let sulfur = fbm3Fast(n * 5.6);
        let caldF = fract(n * 18.0) - 0.5;
        let caldR = hash33(floor(n * 18.0) + 5.7);
        let hotspot = step(0.955, caldR.x) * exp(-dot(caldF - (caldR - 0.5) * 0.4, caldF - (caldR - 0.5) * 0.4) * 58.0);
        let alb = mix(vec3<f32>(0.72, 0.48, 0.14), vec3<f32>(0.94, 0.84, 0.36), sulfur);
        let lit = smoothstep(-0.06, 0.28, dot(n, sunDir)) * inJSh;
        pCol = alb * (0.015 + 1.18 * lit) + vec3<f32>(2.4, 0.42, 0.05) * hotspot * (1.0 - lit * 0.78) * 1.45;
    }

    // 3. Europa (cracked ice, Jupiter-eclipse shadowed)
    let tEu = hitSpJ(ro, rd, euC, euR);
    if (tEu > 0.0 && tEu < tBest) {
        tBest = tEu; hitAny = true;
        let hp = ro + rd * tEu;
        let n = normalize(hp - euC);
        let inJSh = select(1.0, 0.04, hitOblateJ(hp, sunDir, req, invPol) > 0.0);
        let cracks = pow(1.0 - abs(noise3(n * 11.5) * 2.0 - 1.0), 8.0);
        let alb = mix(vec3<f32>(0.86, 0.88, 0.92), vec3<f32>(0.58, 0.34, 0.24), cracks * 0.78);
        let lit = smoothstep(-0.06, 0.26, dot(n, sunDir)) * inJSh;
        let fresE = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.4);
        pCol = alb * (0.018 + 1.18 * lit) + vec3<f32>(0.52, 0.78, 1.15) * fresE * (0.08 + 0.48 * lit);
    }

    // 4. Ganymede (largest moon, cratered)
    let tGa = hitSpJ(ro, rd, gaC, gaR);
    if (tGa > 0.0 && tGa < tBest) {
        tBest = tGa; hitAny = true;
        let hp = ro + rd * tGa;
        let n = normalize(hp - gaC);
        let inJSh = select(1.0, 0.04, hitOblateJ(hp, sunDir, req, invPol) > 0.0);
        pCol = craterMoon(n, sunDir, vec3<f32>(0.84, 0.78, 0.70), vec3<f32>(0.014, 0.016, 0.026), 5.0) * inJSh;
    }

    // 5. Callisto (outer ancient dark cratered moon)
    let tCa = hitSpJ(ro, rd, caC, caR);
    if (tCa > 0.0 && tCa < tBest) {
        tBest = tCa; hitAny = true;
        let hp = ro + rd * tCa;
        let n = normalize(hp - caC);
        let inJSh = select(1.0, 0.04, hitOblateJ(hp, sunDir, req, invPol) > 0.0);
        pCol = craterMoon(n, sunDir, vec3<f32>(0.52, 0.48, 0.44), vec3<f32>(0.010, 0.011, 0.018), 7.0) * inJSh;
    }

    if (hitAny) { col = pCol; }

    // 6. Real Jovian halo/main dust ring bounds (1.29..1.80 R_J)
    if (abs(rd.y) > 1e-4) {
        let rt = -ro.y / rd.y;
        if (rt > 0.05 && rt < tBest) {
            let rp = ro + rd * rt;
            let rr = length(rp.xz);
            if (rr > req * 1.29 && rr < req * 1.80) {
                let shCheck = hitOblateJ(rp, sunDir, req, invPol);
                let inSh = select(0.0, 1.0, shCheck > 0.0);
                let alpha = smoothstep(req * 1.29, req * 1.40, rr) * smoothstep(req * 1.80, req * 1.56, rr) * 0.14;
                col = mix(col, vec3<f32>(0.85, 0.68, 0.52) * mix(1.0, 0.06, inSh), alpha);
            } else if (rr > req * 4.5) {
                let lw = max(0.025, rt * 0.0020);
                let oVis = mix(0.22, 0.75, u_showGrid());
                let dI = abs(rr - req * 5.905) / lw;
                let dE = abs(rr - req * 9.397) / lw;
                let dG = abs(rr - req * 14.99) / lw;
                let dC = abs(rr - req * 26.33) / lw;
                col += vec3<f32>(1.05, 0.85, 0.38) * exp(-(dI * dI)) * 0.30 * oVis;
                col += vec3<f32>(0.68, 0.84, 1.02) * exp(-(dE * dE)) * 0.28 * oVis;
                col += vec3<f32>(0.78, 0.76, 0.70) * exp(-(dG * dG)) * 0.25 * oVis;
                col += vec3<f32>(0.58, 0.54, 0.50) * exp(-(dC * dC)) * 0.22 * oVis;
            }
        }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
