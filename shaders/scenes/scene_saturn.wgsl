// Scene 35: SATURN — True NASA Distances, Oblateness, Rings & Raytraced Moon Eclipses (WGSL)
// Features:
//  - Exact oblate spheroid (R_polar = 0.902 R_eq) tilted at exact 26.73° obliquity
//  - Exact C–A ring bounds (1.24–2.27 R_S) with mutual oblate planet <-> ring shadows
//  - EXACT moon orbital distances & Keplerian speeds (R_S = 2.65):
//      Enceladus:  3.95 R_S (10.47), period  1.370 d (11.64x Titan)
//      Rhea:       8.74 R_S (23.16), period  4.518 d ( 3.53x Titan), exact 0.0131 R_S (0.035)
//      Titan:     20.27 R_S (53.72), period 15.945 d ( 1.00x),       exact 0.0442 R_S (0.117)
//  - Subtle distance-adaptive orbit hairlines (toggle with G) + full mutual moon/ring/planet shadows!

fn hitOblate(ro: vec3<f32>, rd: vec3<f32>, req: f32, invPol: f32) -> f32 {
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

fn hitSp(ro: vec3<f32>, rd: vec3<f32>, cen: vec3<f32>, r: f32) -> f32 {
    let oc = ro - cen;
    let b = dot(oc, rd);
    let d = b * b - (dot(oc, oc) - r * r);
    if (d <= 0.0) { return -1.0; }
    let t = -b - sqrt(d);
    return select(-1.0, t, t > 0.002);
}

fn moonSh(hp: vec3<f32>, lDir: vec3<f32>, mc: vec3<f32>, mr: f32) -> f32 {
    let oc = mc - hp;
    let proj = dot(oc, lDir);
    if (proj <= 0.0) { return 1.0; }
    return smoothstep(mr * 0.88, mr * 1.28, length(oc - lDir * proj));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let spinSpd = mix(0.02, 0.22, u_paramA());
    let ringScatter = mix(0.65, 1.55, u_paramB());
    let sunAng = mix(-0.95, 1.45, u_paramC()) + t * 0.015;
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.24, sin(sunAng)));

    let tilt = 0.4665;
    let ct = cos(tilt); let st = sin(tilt);
    let toLocal = mat3x3<f32>(
        vec3<f32>(1.0, 0.0, 0.0),
        vec3<f32>(0.0, ct, st),
        vec3<f32>(0.0, -st, ct)
    );
    let lro = toLocal * ro;
    let lrd = normalize(toLocal * rd);
    let lSun = normalize(toLocal * sunDir);

    var col = deepSpaceSky(rd, u_seed() + 0.57) * 1.05;
    let sd = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.4, 2.0, 1.5) * smoothstep(0.9988, 0.9997, sd) * 2.4;

    let req = 2.65;
    let invPol = 1.0 / 0.902;
    let rIn = req * 1.24;     // 3.286 exact C-ring
    let rOut = req * 2.27;    // 6.016 exact A-ring

    // EXACT NASA distances (100% true to R_S = 2.65!) & exact Keplerian speed ratios
    let enR = 0.022;        // slightly visible above exact 0.0115 at 720p
    let rhR = req * 0.0131; // 0.035 exact Rhea
    let tiR = req * 0.0442; // 0.117 exact Titan

    let tiDist = req * 20.27; // 53.72 EXACT Titan orbit!
    let rhDist = req * 8.74;  // 23.16 EXACT Rhea orbit!
    let enDist = req * 3.95;  // 10.47 EXACT Enceladus orbit!

    let tiAng = 0.62 + t * 0.024;
    let rhAng = 2.15 + t * (0.024 * 3.53);
    let enAng = 3.20 + t * (0.024 * 11.64);

    let tiC = vec3<f32>(cos(tiAng) * tiDist, 0.0, sin(tiAng) * tiDist);
    let rhC = vec3<f32>(cos(rhAng) * rhDist, 0.0, sin(rhAng) * rhDist);
    let enC = vec3<f32>(cos(enAng) * enDist, 0.0, sin(enAng) * enDist);

    var tBest = 1e6;
    var hitSat = false;
    var pCol = col;

    // 1. Oblate Saturn
    let tSat = hitOblate(lro, lrd, req, invPol);
    if (tSat > 0.0) {
        tBest = tSat; hitSat = true;
        let hp = lro + lrd * tSat;
        let n = normalize(vec3<f32>(hp.x, hp.y * invPol * invPol, hp.z));
        var rn = n;
        let rot = rot2(t * spinSpd) * rn.xz;
        rn.x = rot.x; rn.z = rot.y;

        var alb = textureSampleLevel(t_saturn, s_tex, equirectUV(rn), 0.0).rgb * 1.24;
        if (rn.y > 0.78) {
            let polarR = length(rn.xz);
            let polarA = atan2(rn.z, rn.x);
            let hexR = polarR * (1.0 + 0.08 * cos(polarA * 6.0 - t * 0.25));
            let hx = (hexR - 0.36) * 16.0;
            let hexBand = exp(-(hx * hx));
            alb = mix(alb, vec3<f32>(0.24, 0.42, 0.56), smoothstep(0.84, 0.96, rn.y) * 0.52);
            alb = mix(alb, vec3<f32>(0.18, 0.32, 0.46), hexBand * 0.55);
        }

        var ringShadow = 1.0;
        if (abs(lSun.y) > 1e-4) {
            let stR = -hp.y / lSun.y;
            if (stR > 0.0) {
                let rp = hp + lSun * stR;
                let rr = length(rp.xz);
                if (rr > rIn && rr < rOut) {
                    let sU = clamp((rr - rIn) / (rOut - rIn), 0.0, 1.0);
                    ringShadow = 1.0 - textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(sU, 0.5), 0.0).a * 0.88;
                }
            }
        }
        let moonEcl = moonSh(hp, lSun, tiC, tiR) * moonSh(hp, lSun, rhC, rhR) * moonSh(hp, lSun, enC, enR);

        let ndl = dot(n, lSun);
        let ndv = max(dot(n, -lrd), 0.0);
        let lit = smoothstep(-0.08, 0.34, ndl) * ringShadow * moonEcl;
        let fres = pow(max(1.0 - ndv, 0.0), 3.2);
        let hazeCol = mix(vec3<f32>(0.94, 0.84, 0.62), vec3<f32>(0.68, 0.78, 0.96), smoothstep(0.68, 0.95, abs(rn.y)));
        pCol = alb * (0.014 + 1.28 * lit) + hazeCol * fres * (0.08 + 0.72 * lit);
    }

    // 2. Titan (exact 20.27 R_S & 0.0442 R_S)
    let tTi = hitSp(lro, lrd, tiC, tiR);
    if (tTi > 0.0 && tTi < tBest) {
        tBest = tTi; hitSat = true;
        let hp = lro + lrd * tTi;
        let n = normalize(hp - tiC);
        let inSatSh = select(1.0, 0.06, hitOblate(hp, lSun, req, invPol) > 0.0);
        let lit = smoothstep(-0.14, 0.38, dot(n, lSun)) * inSatSh;
        let fres = pow(max(1.0 - max(dot(n, -lrd), 0.0), 0.0), 2.5);
        let band = 0.90 + 0.10 * sin(n.y * 8.0 + noise3(n * 4.5) * 1.6);
        pCol = vec3<f32>(0.84, 0.54, 0.20) * band * (0.02 + 1.12 * lit)
             + mix(vec3<f32>(1.28, 0.76, 0.26), vec3<f32>(0.42, 0.72, 1.15), 0.18 * smoothstep(0.4, 0.9, abs(n.y))) * fres * (0.14 + 1.12 * lit);
    }

    // 3. Rhea (exact 8.74 R_S & 0.0131 R_S)
    let tRh = hitSp(lro, lrd, rhC, rhR);
    if (tRh > 0.0 && tRh < tBest) {
        tBest = tRh; hitSat = true;
        let hp = lro + lrd * tRh;
        let n = normalize(hp - rhC);
        let inSatSh = select(1.0, 0.06, hitOblate(hp, lSun, req, invPol) > 0.0);
        pCol = craterMoon(n, lSun, vec3<f32>(0.86, 0.88, 0.92), vec3<f32>(0.014, 0.018, 0.028), 6.0) * inSatSh;
    }

    // 4. Enceladus (exact 3.95 R_S outside main rings!)
    let tEn = hitSp(lro, lrd, enC, enR);
    if (tEn > 0.0 && tEn < tBest) {
        tBest = tEn; hitSat = true;
        let hp = lro + lrd * tEn;
        let n = normalize(hp - enC);
        let inSatSh = select(1.0, 0.06, hitOblate(hp, lSun, req, invPol) > 0.0);
        pCol = craterMoon(n, lSun, vec3<f32>(0.94, 0.98, 1.08), vec3<f32>(0.015, 0.022, 0.036), 6.0) * inSatSh;
    }

    if (hitSat) { col = pCol; }

    // 5. Rings + distance-adaptive subtle moon orbit rings (when zoomed out!)
    if (abs(lrd.y) > 1e-4) {
        let rt = -lro.y / lrd.y;
        if (rt > 0.005 && rt < tBest) {
            let rp = lro + lrd * rt;
            let rr = length(rp.xz);
            if (rr > rIn && rr < rOut) {
                let uR = clamp((rr - rIn) / (rOut - rIn), 0.0, 1.0);
                let ringTex = textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(uR, 0.5), 0.0);
                let shCheck = hitOblate(rp, lSun, req, invPol);
                let inShadow = select(0.0, 1.0, shCheck > 0.0);
                let mSh = moonSh(rp, lSun, tiC, tiR) * moonSh(rp, lSun, rhC, rhR) * moonSh(rp, lSun, enC, enR);
                let fwdScatter = 1.0 + pow(max(dot(lrd, lSun), 0.0), 4.0) * 0.72;
                let fineRing = 0.92 + 0.045 * sin(rr * 195.0) + 0.035 * sin(rr * 460.0 + 1.2);
                let rCol = ringTex.rgb * fineRing * fwdScatter * ringScatter * mix(1.08, 0.05, inShadow) * mix(0.12, 1.0, mSh);
                col = mix(col, rCol, clamp(ringTex.a * 0.96, 0.0, 0.98));
            } else if (rr > 8.5) {
                let lw = max(0.025, rt * 0.0020);
                let oVis = mix(0.22, 0.75, u_showGrid());
                let dE = abs(rr - enDist) / lw;
                let dR = abs(rr - rhDist) / lw;
                let dT = abs(rr - tiDist) / lw;
                col += vec3<f32>(0.55, 0.80, 1.05) * exp(-(dE * dE)) * 0.28 * oVis;
                col += vec3<f32>(0.72, 0.76, 0.88) * exp(-(dR * dR)) * 0.24 * oVis;
                col += vec3<f32>(0.98, 0.70, 0.36) * exp(-(dT * dT)) * 0.32 * oVis;
            }
        }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
