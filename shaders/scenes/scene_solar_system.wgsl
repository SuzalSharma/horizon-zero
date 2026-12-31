// Scene 34: UNIFIED SOLAR SYSTEM — Active SDO Sun + 8 Planets + 46 Named NASA Moons (WGSL)
// Features:
//  - MERGED active Sun (formerly separate "SOLARIS PRIME"): supergranulation, sunspot umbra/penumbra/faculae,
//    H-alpha spicule rim, 3D organic corona (zero pinwheel strobe!), & braided magnetic prominence loops!
//  - EXACT 1:1 AU semi-major axis gap ratios when "True 1:1 Scale" (paramB) = 1.0 (default)
//  - ALL 46 major/named moons across Earth (1), Mars (2), Jupiter (12), Saturn (14), Uranus (9), Neptune (8)
//    with hierarchical bounding-sphere early-out so wide views stay blazing fast!
//  - Exact mirrored constants & local orbital frames shared verbatim with `src/solar.rs` (55 clickable bodies!)

fn hitSphere(ro: vec3<f32>, rd: vec3<f32>, c: vec3<f32>, r: f32) -> f32 {
    let oc = ro - c;
    let b = dot(oc, rd);
    let d = b * b - (dot(oc, oc) - r * r);
    if (d <= 0.0) { return -1.0; }
    let t = -b - sqrt(d);
    return select(-1.0, t, t > 0.002);
}

fn hitOblateLocal(lro: vec3<f32>, lrd: vec3<f32>, req: f32, invPol: f32) -> f32 {
    let sro = vec3<f32>(lro.x, lro.y * invPol, lro.z);
    let srd = vec3<f32>(lrd.x, lrd.y * invPol, lrd.z);
    let a = dot(srd, srd);
    let b = dot(sro, srd);
    let c = dot(sro, sro) - req * req;
    let d = b * b - a * c;
    if (d <= 0.0) { return -1.0; }
    let t = (-b - sqrt(d)) / a;
    return select(-1.0, t, t > 0.002);
}

fn rayNearSphere(ro: vec3<f32>, rd: vec3<f32>, c: vec3<f32>, r: f32) -> bool {
    let oc = ro - c;
    let proj = -dot(oc, rd);
    let closest = oc + rd * max(proj, 0.0);
    return dot(closest, closest) <= r * r;
}

fn sphereShadow(hp: vec3<f32>, lDir: vec3<f32>, occC: vec3<f32>, occR: f32) -> f32 {
    let oc = occC - hp;
    let proj = dot(oc, lDir);
    if (proj <= 0.0) { return 1.0; }
    let dPerp = length(oc - lDir * proj);
    return smoothstep(occR * 0.86, occR * 1.30, dPerp);
}

fn keplerPos(aVis: f32, ecc: f32, incRad: f32, omegaNode: f32, nu: f32) -> vec3<f32> {
    let r = aVis * (1.0 - ecc * ecc) / (1.0 + ecc * cos(nu));
    let xO = cos(nu) * r; let zO = sin(nu) * r;
    let yI = zO * sin(incRad); let zI = zO * cos(incRad);
    let cn = cos(omegaNode); let sn = sin(omegaNode);
    return vec3<f32>(xO * cn - zI * sn, yI, xO * sn + zI * cn);
}

fn drawMoonTrack(
    lro: vec3<f32>, lrd: vec3<f32>, tBest: f32, rOrb: f32, minW: f32, tint: vec3<f32>,
    fade: f32, moonAng: f32
) -> vec3<f32> {
    if (fade <= 0.004 || abs(lrd.y) <= 1e-5) { return vec3<f32>(0.0); }
    let rt = -lro.y / lrd.y;
    if (rt <= 0.004 || rt >= tBest) { return vec3<f32>(0.0); }
    let pp = lro + lrd * rt;
    let rr = length(pp.xz);
    let lw = max(minW, rt * 0.0014);
    let dr = abs(rr - rOrb);
    if (dr >= lw * 4.0) { return vec3<f32>(0.0); }
    let dN = dr / lw;
    let line = exp(-(dN * dN));
    let phi = atan2(pp.z, pp.x);
    let behind = atan2(sin(moonAng - phi), cos(moonAng - phi));
    let trail = mix(1.0, 0.28, smoothstep(0.0, 2.5, max(behind, 0.0)));
    let wake = mix(0.28, trail, smoothstep(-0.10, 0.0, behind));
    return tint * line * wake * fade;
}

fn shadeActiveSun(ro: vec3<f32>, rd: vec3<f32>, th: f32, sunR: f32, t: f32, flareAmt: f32) -> vec3<f32> {
    let p = ro + rd * th;
    let n = normalize(p);
    let ndv = max(dot(n, -rd), 0.0);
    var rn = n;
    let rxz = rot2(t * 0.032) * rn.xz;
    rn.x = rxz.x; rn.z = rxz.y;

    var surf = solarPhotosphere(rn, t, 1.32);
    // Supergranulation ridges & active sunspot groups (merged from SOLARIS PRIME!)
    if (length(ro) < sunR * 12.0) {
        let granFine = ridgedFbm3(rn * 22.0 + vec3<f32>(t * 0.02, -t * 0.015, 0.0));
        surf *= 0.84 + 0.34 * granFine;
        let spotField = fbm3(rn * 4.4 + vec3<f32>(u_seed() * 1.7 + 1.2, 0.3, -0.8));
        let latDiff = (abs(rn.y) - 0.28) * 5.2;
        let latBand = exp(-(latDiff * latDiff));
        let spotMask = spotField * (0.45 + 0.55 * latBand);
        let penumbra = smoothstep(0.64, 0.72, spotMask);
        let umbra = smoothstep(0.71, 0.78, spotMask);
        let faculae = smoothstep(0.56, 0.65, spotMask) * (1.0 - penumbra) * flareAmt;
        surf = mix(surf, surf * vec3<f32>(0.28, 0.14, 0.06), penumbra * 0.72);
        surf = mix(surf, vec3<f32>(0.04, 0.012, 0.004), umbra * 0.88);
        surf += vec3<f32>(2.4, 1.48, 0.62) * faculae * 0.52;
    }

    let ld = mix(vec3<f32>(0.44, 0.14, 0.03), vec3<f32>(1.18, 1.05, 0.88), pow(ndv, 0.52));
    surf *= ld;
    let spiculeN = noise3(rn * 48.0 + vec3<f32>(0.0, t * 0.18, 0.0));
    let rim = pow(max(1.0 - ndv, 0.0), 4.4) * (0.78 + 0.50 * spiculeN);
    surf += vec3<f32>(2.25, 0.44, 0.04) * rim * 1.48;
    return surf;
}

fn solarProminences(ro: vec3<f32>, rd: vec3<f32>, tHit: f32, hit: bool, sunR: f32, t: f32, flareAmt: f32, uv: vec2<f32>) -> vec3<f32> {
    let camD = length(ro);
    if (camD > sunR * 10.5 || !rayNearSphere(ro, rd, vec3<f32>(0.0), sunR * 1.85)) {
        return vec3<f32>(0.0);
    }
    let cR = sunR * 1.82;
    let b = dot(ro, rd);
    let discC = b * b - (dot(ro, ro) - cR * cR);
    if (discC <= 0.0) { return vec3<f32>(0.0); }
    let sqC = sqrt(discC);
    let t0 = max(0.0, -b - sqC);
    let t1 = min(select(1e6, tHit, hit), -b + sqC);
    if (t1 <= t0) { return vec3<f32>(0.0); }

    let q = u_quality();
    let steps = select(select(select(52, 42, q == 2), 32, q == 1), 22, q == 0);
    let dt = (t1 - t0) / f32(steps);
    let jitter = (hash12(uv * u_res() + vec2<f32>(fract(u_time()) * 17.3)) - 0.5) * 0.08;
    let fade = 1.0 - smoothstep(sunR * 6.0, sunR * 10.5, camD);
    var accum = vec3<f32>(0.0);
    let invS = 1.0 / max(sunR, 0.1);
    for (var i = 0; i < 56; i++) {
        if (i >= steps) { break; }
        let dRay = t0 + (f32(i) + 0.5 + jitter) * dt;
        let p = (ro + rd * dRay) * invS; // normalized to unit Sun radius!
        let h = length(p) - 1.0;
        if (h < -0.02 || h > 0.72) { continue; }
        let ang = atan2(p.z, p.x) - t * 0.032;
        for (var k = 0; k < 5; k++) {
            let fk = f32(k);
            let baseAng = fk * 1.2566 + 0.35;
            let dAng = atan2(sin(ang - baseAng), cos(ang - baseAng));
            let span = 0.44 + 0.14 * sin(fk * 2.3);
            let uA = dAng / span;
            if (abs(uA) < 1.0) {
                let archMax = 0.25 + 0.22 * fract(sin(fk * 19.7) * 43.1);
                let archH = archMax * pow(max(1.0 - uA * uA, 0.0), 0.62);
                let latOff = p.y - (sin(fk * 2.7 + 0.5) * 0.26);
                let tw = uA * 5.2 + fk * 1.4;
                let sA = length(vec2<f32>(h - archH, latOff - sin(tw) * 0.016));
                let sB = length(vec2<f32>(h - archH * 0.88 - cos(tw) * 0.012, latOff + sin(tw + 2.1) * 0.018));
                let minD = min(sA, sB);
                if (minD < 0.09) {
                    let flow = 0.64 + 0.36 * sin(uA * 10.0 - t * 3.4 + fk * 2.1);
                    let eA = exp(-sA * sA * 950.0) * flow;
                    let eB = exp(-sB * sB * 1250.0) * (1.12 - flow * 0.35) * 0.76;
                    let halo = exp(-minD * 42.0) * 0.08;
                    let footFade = smoothstep(-0.02, 0.05, h);
                    let cLoop = mix(vec3<f32>(1.85, 0.42, 0.05), vec3<f32>(2.4, 1.62, 0.68), exp(-minD * 38.0));
                    accum += cLoop * (eA + eB + halo) * footFade * flareAmt * dt * invS * 2.4 * fade;
                }
            }
        }
    }
    return accum;
}

// Silky NASA JunoCam/Cassini altitude-adaptive 3D micro-detail (soft velvety eddies, zero harsh cracks!)
fn jupCloudHeight(rn: vec3<f32>, t: f32, isSaturn: f32) -> f32 {
    let stretch = mix(vec3<f32>(9.0, 34.0, 9.0), vec3<f32>(6.5, 26.0, 6.5), isSaturn);
    let jet = sin(rn.y * mix(26.0, 20.0, isSaturn)) * 0.36 + sin(rn.y * 54.0) * 0.12;
    let p = rn * stretch + vec3<f32>(jet + t * 0.018, 0.0, -jet * 0.62 - t * 0.012);
    let w = noise3(p * 0.72) - 0.5;
    let p1 = p * 1.85 + vec3<f32>(w * 1.55, w * 0.55, -w * 1.25);
    let b1 = noise3(p1);
    let b2 = noise3(p1 * 2.25 + vec3<f32>(b1 * 1.15, -w * 0.7, 0.6));
    let b3 = noise3(p1 * 4.8 + vec3<f32>(b2 * 0.85, 0.3, -b1 * 0.7));
    return b1 * 0.50 + b2 * 0.32 + b3 * 0.18;
}

fn gasMacroApply(n: vec3<f32>, rn: vec3<f32>, baseAlb: vec3<f32>, alt: f32, t: f32, isSaturn: f32) -> vec4<f32> {
    let w1 = 1.0 - smoothstep(0.35, 3.0, alt);
    if (w1 <= 0.005) { return vec4<f32>(baseAlb, 0.5); }
    let w2 = 1.0 - smoothstep(0.06, 1.1, alt);

    let h0 = jupCloudHeight(rn, t, isSaturn);
    let wisp = noise3(rn * vec3<f32>(38.0, 118.0, 38.0) + vec3<f32>(h0 * 1.6, 0.0, 0.0));
    let h = mix(h0, h0 * 0.74 + wisp * 0.26, w2);

    // Subtle rich natural contrast (keeps real NASA Great Red Spot & zones creamy and painterly!)
    let lum = dot(baseAlb, vec3<f32>(0.299, 0.587, 0.114));
    let satBoost = mix(baseAlb, vec3<f32>(lum) + (baseAlb - vec3<f32>(lum)) * mix(1.16, 1.08, isSaturn), w1 * 0.75);
    var outC = satBoost * (1.0 + (h - 0.50) * mix(0.28, 0.16, isSaturn) * w1);
    let puffMask = smoothstep(0.60, 0.88, h) * w1;
    let puffTint = mix(vec3<f32>(1.04, 1.01, 0.96), vec3<f32>(1.02, 0.98, 0.90), isSaturn);
    outC = mix(outC, outC * puffTint + vec3<f32>(0.025, 0.022, 0.018), puffMask * mix(0.34, 0.20, isSaturn));
    outC *= 1.0 + (wisp - 0.5) * mix(0.14, 0.08, isSaturn) * w2;
    return vec4<f32>(max(outC, vec3<f32>(0.0)), h0);
}

fn gasMacroBump(n: vec3<f32>, rn: vec3<f32>, h0: f32, alt: f32, t: f32, isSaturn: f32) -> vec3<f32> {
    let w1 = 1.0 - smoothstep(0.35, 2.4, alt);
    if (w1 <= 0.005) { return n; }
    let eps = clamp(alt * 0.0055, 0.0004, 0.008);
    let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), n));
    let bitg = cross(n, tang);
    let tR = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), rn));
    let bR = cross(rn, tR);
    let hx = jupCloudHeight(normalize(rn + tR * eps), t, isSaturn);
    let hy = jupCloudHeight(normalize(rn + bR * eps), t, isSaturn);
    let strg = mix(0.20, 0.10, isSaturn) * w1;
    return normalize(n - (tang * (hx - h0) + bitg * (hy - h0)) / max(eps * 48.0, 0.018) * strg);
}

fn craterCell3(p: vec3<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p) - 0.5;
    let rnd = hash33(i + vec3<f32>(11.7, 23.3, 37.9)) - 0.5;
    let d = length(f - rnd * 0.42);
    let bowl = -smoothstep(0.30, 0.08, d) * 0.65;
    let rimD = (d - 0.28) * 14.0;
    return bowl + exp(-(rimD * rimD)) * 0.48;
}

fn rockyHeight3(rn: vec3<f32>, freq: f32) -> f32 {
    let c1 = craterCell3(rn * freq);
    let c2 = craterCell3(rn * (freq * 2.4) + vec3<f32>(7.1, 3.2, 5.4)) * 0.52;
    let grit = noise3(rn * (freq * 4.2)) * 0.48 + noise3(rn * (freq * 11.5)) * 0.26;
    return c1 + c2 + (grit - 0.37) * 0.85;
}

fn rockyMicroShade(n: vec3<f32>, rn: vec3<f32>, alt: f32, freq: f32, bumpAmp: f32) -> vec4<f32> {
    let w = 1.0 - smoothstep(0.25, 3.4, alt);
    if (w <= 0.005) { return vec4<f32>(n, 1.0); }
    let eps = clamp(alt * 0.0040, 0.00025, 0.0055);
    let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), n));
    let bitg = cross(n, tang);
    let tR = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), rn));
    let bR = cross(rn, tR);
    let h0 = rockyHeight3(rn, freq);
    let hx = rockyHeight3(normalize(rn + tR * eps), freq);
    let hy = rockyHeight3(normalize(rn + bR * eps), freq);
    let bN = normalize(n - (tang * (hx - h0) + bitg * (hy - h0)) / max(eps * 42.0, 0.015) * bumpAmp * w);
    let sc = clamp(1.0 + h0 * 0.16 * w, 0.78, 1.22);
    return vec4<f32>(bN, sc);
}

fn shadeSimplePlanet(
    ro: vec3<f32>, rd: vec3<f32>, th: f32, center: vec3<f32>, pR: f32, kind: i32,
    spinAng: f32, t: f32, earthC: vec3<f32>, earthR: f32, moonC: vec3<f32>, moonR: f32, axialTilt: f32
) -> vec3<f32> {
    let hp = ro + rd * th;
    let n = normalize(hp - center);
    let lDir = normalize(-center + vec3<f32>(1e-6));
    let ndl = dot(n, lDir);
    let lit = smoothstep(-0.08, 0.28, ndl);
    let ndv = max(dot(n, -rd), 0.0);
    let fres = pow(max(1.0 - ndv, 0.0), 3.6);
    let alt = max((th / max(pR, 1e-4)) - 1.0, 0.004);
    let closeW = 1.0 - smoothstep(0.25, 3.2, alt);

    let ct = cos(axialTilt); let st = sin(axialTilt);
    var rn = vec3<f32>(n.x, n.y * ct - n.z * st, n.y * st + n.z * ct);
    let rr = rot2(spinAng) * rn.xz;
    rn.x = rr.x; rn.z = rr.y;
    let uv = equirectUV(rn);

    if (kind == 3) {
        var cn = vec3<f32>(n.x, n.y * ct - n.z * st, n.y * st + n.z * ct);
        let cr = rot2(spinAng - t * 0.008) * cn.xz;
        cn.x = cr.x; cn.z = cr.y;
        let ecl = sphereShadow(hp, lDir, moonC, moonR);
        return universeEarth(n, rn, cn, rd, lDir, 0.48, t, 0.92) * mix(0.14, 1.0, ecl);
    }
    if (kind == 9) {
        let ecl = sphereShadow(hp, lDir, earthC, earthR);
        var rawMoon = craterMoon(rn, lDir, vec3<f32>(1.05, 1.02, 0.96), vec3<f32>(0.015, 0.018, 0.028), 6.0);
        if (closeW > 0.005) {
            let rm = rockyMicroShade(n, rn, alt, 22.0, 0.72);
            let mShade = 0.72 + 0.56 * max(dot(rm.xyz, lDir), 0.0);
            rawMoon *= rm.w * mix(1.0, mShade, closeW * 0.65);
        }
        return mix(rawMoon * vec3<f32>(0.92, 0.20, 0.07) * 0.42, rawMoon, ecl);
    }

    var alb = vec3<f32>(0.5);
    var atmoCol = vec3<f32>(0.0);
    var surfN = n;
    if (kind == 1) {
        alb = sampleOuterPlanet(uv, 0) * 1.22;
        if (closeW > 0.005) {
            let rm = rockyMicroShade(n, rn, alt, 24.0, 0.80);
            surfN = rm.xyz; alb *= rm.w;
        }
    } else if (kind == 2) {
        alb = sampleOuterPlanet(uv, 1) * 1.20;
        atmoCol = vec3<f32>(0.98, 0.78, 0.44) * 0.58;
        if (closeW > 0.005) {
            let md = gasMacroApply(n, rn, alb, alt, t * 0.6, 1.0);
            alb = md.rgb;
            surfN = gasMacroBump(n, rn, md.w, alt, t * 0.6, 1.0);
        }
    } else if (kind == 4) {
        alb = textureSampleLevel(t_mars, s_tex, uv, 0.0).rgb * 1.24;
        atmoCol = vec3<f32>(0.92, 0.46, 0.26) * 0.30;
        if (closeW > 0.005) {
            let rm = rockyMicroShade(n, rn, alt, 28.0, 0.75);
            let dune = sin(rn.x * 165.0 + fbm3Fast(rn * 48.0) * 6.0) * 0.5 + 0.5;
            surfN = rm.xyz;
            alb *= rm.w * (1.0 + (dune - 0.5) * 0.14 * closeW);
        }
    } else if (kind == 7) {
        alb = sampleOuterPlanet(uv, 2) * 1.24;
        atmoCol = vec3<f32>(0.42, 0.86, 0.96) * 0.52;
        if (closeW > 0.005) {
            let cirrus = smoothstep(0.60, 0.88, fbm3Fast(rn * vec3<f32>(12.0, 48.0, 12.0) + vec3<f32>(t * 0.02, 0.0, 0.0)));
            let haze = fbm3Fast(rn * vec3<f32>(22.0, 72.0, 22.0)) - 0.5;
            alb = alb * (1.0 + haze * 0.18 * closeW) + vec3<f32>(0.24, 0.34, 0.38) * cirrus * 0.45 * closeW;
        }
    } else {
        alb = sampleOuterPlanet(uv, 3) * 1.26;
        atmoCol = vec3<f32>(0.24, 0.56, 1.38) * 0.66;
        if (closeW > 0.005) {
            let cirrus = smoothstep(0.54, 0.84, fbm3Fast(rn * vec3<f32>(18.0, 62.0, 18.0) + vec3<f32>(t * 0.04, 0.0, 0.0)));
            let band = noise3(rn * vec3<f32>(20.0, 74.0, 20.0)) - 0.5;
            alb = alb * (1.0 + band * 0.30 * closeW) + vec3<f32>(0.48, 0.72, 0.98) * cirrus * 0.62 * closeW;
        }
    }

    let shade = select(1.0, clamp(max(dot(surfN, lDir), 0.0) / max(dot(n, lDir), 0.08), 0.38, 1.55), closeW > 0.005 && ndl > 0.04);
    let ambient = select(0.022, 0.042, kind >= 5);
    return alb * (ambient + 1.28 * lit * shade) + atmoCol * fres * (0.12 + 0.88 * lit);
}

fn shadeGenericMoon(
    hp: vec3<f32>, lrd: vec3<f32>, mc: vec3<f32>, mr: f32, th: f32, lSun: vec3<f32>,
    pR: f32, invPol: f32, tint: vec3<f32>, rough: f32, mKind: i32
) -> vec3<f32> {
    let n = normalize(hp - mc);
    let inSh = select(1.0, 0.05, hitOblateLocal(hp, lSun, pR, invPol) > 0.0);
    let alt = max((th / max(mr, 1e-4)) - 1.0, 0.004);
    let closeW = 1.0 - smoothstep(0.25, 3.2, alt);

    if (mKind == 1) { // Io volcanic sulfur + caldera micro-relief
        let sulfur = fbm3Fast(n * 5.6);
        let fineS = fbm3Fast(n * 28.0) * closeW;
        let caldF = fract(n * 18.0) - 0.5;
        let caldR = hash33(floor(n * 18.0) + 5.7);
        let dHot = caldF - (caldR - 0.5) * 0.4;
        let hotspot = step(0.955, caldR.x) * exp(-dot(dHot, dHot) * 58.0);
        let microN = select(n, rockyMicroShade(n, n, alt, 24.0, 0.62).xyz, closeW > 0.005);
        let alb = mix(vec3<f32>(0.68, 0.44, 0.12), vec3<f32>(0.96, 0.86, 0.36), clamp(sulfur + (fineS - 0.25) * 0.45, 0.0, 1.0));
        let lit = smoothstep(-0.06, 0.28, dot(n, lSun)) * inSh;
        let shade = max(dot(microN, lSun), 0.0) / max(dot(n, lSun), 0.12);
        return alb * (0.018 + 1.20 * lit * mix(1.0, clamp(shade, 0.45, 1.45), closeW))
             + vec3<f32>(2.4, 0.42, 0.05) * hotspot * (1.0 - lit * 0.78) * 1.45;
    }
    if (mKind == 2) { // Europa multi-octave cracked ice lineae + icy bump
        let c1 = pow(max(1.0 - abs(noise3(n * 11.5) * 2.0 - 1.0), 0.0), 8.0);
        let c2 = pow(max(1.0 - abs(fbm3Fast(n * 34.0) * 2.0 - 1.0), 0.0), 9.0) * closeW;
        let c3 = pow(max(1.0 - abs(noise3(n * 92.0) * 2.0 - 1.0), 0.0), 8.0) * closeW;
        let cracks = clamp(c1 + c2 * 0.72 + c3 * 0.42, 0.0, 1.0);
        let rm = rockyMicroShade(n, n, alt, 36.0, 0.42);
        let alb = mix(vec3<f32>(0.88, 0.90, 0.94), vec3<f32>(0.54, 0.30, 0.20), cracks * 0.82) * mix(1.0, rm.w, 0.55);
        let lit = smoothstep(-0.06, 0.26, dot(n, lSun)) * inSh;
        let fresE = pow(max(1.0 - max(dot(n, -lrd), 0.0), 0.0), 3.4);
        let bumpF = mix(1.0, clamp(0.68 + 0.58 * max(dot(rm.xyz, lSun), 0.0), 0.55, 1.32), closeW);
        return alb * (0.018 + 1.20 * lit * bumpF) + vec3<f32>(0.52, 0.78, 1.15) * fresE * (0.08 + 0.48 * lit);
    }
    if (mKind == 3) { // Titan stratified hydrocarbon haze
        let lit = smoothstep(-0.14, 0.38, dot(n, lSun)) * inSh;
        let fres = pow(max(1.0 - max(dot(n, -lrd), 0.0), 0.0), 2.5);
        let band = 0.88 + 0.12 * sin(n.y * 12.0 + fbm3Fast(n * 6.5) * 2.2) + (fbm3Fast(n * 32.0) - 0.5) * 0.12 * closeW;
        return vec3<f32>(0.84, 0.54, 0.20) * band * (0.02 + 1.15 * lit)
             + mix(vec3<f32>(1.28, 0.76, 0.26), vec3<f32>(0.42, 0.72, 1.15), 0.18 * smoothstep(0.4, 0.9, abs(n.y))) * fres * (0.14 + 1.12 * lit);
    }
    if (mKind == 4) { // Iapetus yin-yang two-tone + crater micro-relief
        let twoTone = smoothstep(-0.22, 0.28, n.x + noise3(n * 4.0) * 0.18);
        let c = mix(vec3<f32>(0.24, 0.18, 0.14), vec3<f32>(0.92, 0.90, 0.88), twoTone);
        let rm = rockyMicroShade(n, n, alt, 24.0, 0.72);
        let base = craterMoon(n, lSun, c, vec3<f32>(0.012, 0.014, 0.022), rough) * inSh;
        return base * rm.w * mix(1.0, clamp(0.68 + 0.62 * max(dot(rm.xyz, lSun), 0.0), 0.5, 1.4), closeW);
    }
    let rm = rockyMicroShade(n, n, alt, 24.0, 0.74);
    let base = craterMoon(n, lSun, tint, vec3<f32>(0.014, 0.017, 0.026), rough) * inSh;
    return base * rm.w * mix(1.0, clamp(0.68 + 0.62 * max(dot(rm.xyz, lSun), 0.0), 0.5, 1.4), closeW);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let orbitSpd = mix(0.20, 2.20, u_paramA());
    let trueScale = u_paramB();
    let sunGlow = mix(0.65, 1.55, u_paramC());

    var col = deepSpaceSky(rd, u_seed() + 0.31) * 1.05;
    let sunR = mix(1.65, 1.50, trueScale);

    // Smooth 3D organic solar corona anchored to real Sun (zero screen-center pinwheel strobe!)
    let sunFwd = smoothstep(-0.18, 0.35, -dot(normalize(ro + vec3<f32>(1e-6)), rd));
    if (sunFwd > 0.002) {
        let proj = max(-dot(ro, rd), 0.0);
        let closestPt = ro + rd * proj;
        let hSun = max(length(closestPt) - sunR, 0.0);
        let cpDir = normalize(closestPt + vec3<f32>(1e-6));
        let wisp = 0.85 + 0.15 * fbm3Fast(cpDir * 2.6 + vec3<f32>(t * 0.04, -t * 0.03, t * 0.02));
        let glowScale = hSun / max(sunR, 0.25);
        let corona = (exp(-glowScale * 2.05) * 0.60 + exp(-glowScale * 0.62) * 0.15) * wisp * sunGlow * sunFwd;
        col += mix(vec3<f32>(1.95, 0.78, 0.18), vec3<f32>(1.05, 0.32, 0.05), smoothstep(0.0, 2.8, glowScale)) * corona;
    }

    let showOrbits = mix(0.42, 1.0, u_showGrid());

    // Exact NASA JPL orbital parameters (mirrored verbatim in src/solar.rs!)
    let ecc     = array<f32, 8>(0.2056, 0.0067, 0.0167, 0.0934, 0.0489, 0.0565, 0.0457, 0.0113);
    let incDeg  = array<f32, 8>(7.00, 3.39, 0.00, 1.85, 1.30, 2.49, 0.77, 1.77);
    let node    = array<f32, 8>(0.84, 1.34, 0.00, 0.86, 1.75, 1.98, 1.29, 2.30);
    let tiltDeg = array<f32, 8>(0.03, 177.4, 23.44, 25.19, 3.13, 26.73, 97.77, 28.32);
    let pPhase  = array<f32, 8>(0.42, 2.15, 0.92, 3.84, 1.25, 0.55, 2.35, 3.95);
    let aOrr    = array<f32, 8>(2.85, 3.85, 5.15, 6.45, 9.15, 12.15, 14.85, 17.25);
    let aTrue   = array<f32, 8>(2.71, 5.06, 7.00, 10.67, 36.43, 67.08, 134.53, 210.77);
    let kSpeed  = array<f32, 8>(4.152, 1.625, 1.000, 0.531, 0.0843, 0.0339, 0.0119, 0.0061);
    let oSpeed  = array<f32, 8>(1.55, 1.12, 0.82, 0.62, 0.34, 0.24, 0.17, 0.13);
    let trueRad = array<f32, 8>(0.048, 0.119, 0.125, 0.067, 1.401, 1.181, 0.501, 0.485);
    let orrRad  = array<f32, 8>(0.24,  0.36,  0.40,  0.28,  0.96,  0.80,  0.54,  0.52);
    let orbTint = array<vec3<f32>, 8>(
        vec3<f32>(0.72, 0.70, 0.66), vec3<f32>(0.96, 0.78, 0.48), vec3<f32>(0.28, 0.76, 1.25),
        vec3<f32>(1.05, 0.48, 0.30), vec3<f32>(0.92, 0.68, 0.46), vec3<f32>(0.96, 0.84, 0.58),
        vec3<f32>(0.42, 0.88, 0.98), vec3<f32>(0.28, 0.56, 1.35)
    );

    var pPos = array<vec3<f32>, 8>();
    var pRad = array<f32, 8>();
    for (var i = 0; i < 8; i++) {
        let aUse = mix(aOrr[i], aTrue[i], trueScale);
        let spd = mix(oSpeed[i], kSpeed[i] * 0.52, trueScale);
        let ang = pPhase[i] + t * spd * orbitSpd * 0.42;
        pPos[i] = keplerPos(aUse, ecc[i], radians(incDeg[i]), node[i], ang);
        pRad[i] = mix(orrRad[i], trueRad[i], trueScale);
    }

    // Orthonormal local frames matching src/solar.rs `planet_frame()` verbatim!
    let moonNorm = normalize(vec3<f32>(0.0, cos(0.0898), sin(0.0898)));
    let moonRight = vec3<f32>(1.0, 0.0, 0.0);
    let moonFwd = cross(moonNorm, moonRight);
    let eR = pRad[2];
    let mR = mix(0.11, eR * 0.273, trueScale);
    let mOrbit = mix(0.76, 0.52, trueScale);
    let mAng = t * mix(2.4, 6.9, trueScale) * orbitSpd * 0.42;
    let mPos = pPos[2] + (moonRight * cos(mAng) + moonFwd * sin(mAng)) * mOrbit;

    var tBest = 1e6;
    var bestCol = col;
    var hitAny = false;

    // Deferred single-call shading slots (collapses 52 unrolled loop copies down to 2 — ~10x faster DX12 compile!)
    var spHit = false; var spT = 1e6; var spPos = vec3<f32>(0.0); var spRad = 1.0;
    var spKind = 0; var spSpin = 0.0; var spTilt = 0.0;
    var gmHit = false; var gmT = 1e6; var gmHp = vec3<f32>(0.0); var gmRd = vec3<f32>(0.0);
    var gmMc = vec3<f32>(0.0); var gmMr = 1.0; var gmSun = vec3<f32>(0.0, 1.0, 0.0);
    var gmPR = 1.0; var gmInvPol = 1.0; var gmTint = vec3<f32>(1.0); var gmF = 6.0; var gmKind = 0;

    // 0. Active SDO Sun
    let ts = hitSphere(ro, rd, vec3<f32>(0.0), sunR);
    if (ts > 0.0 && ts < tBest) {
        tBest = ts; hitAny = true;
        bestCol = shadeActiveSun(ro, rd, ts, sunR, t, sunGlow);
    }

    // 1. Spherical planets: Merc (0), Venus (1), Earth (2), Mars (3), Uranus (6), Neptune (7)
    for (var i = 0; i < 8; i++) {
        if (i == 4 || i == 5) { continue; }
        let tp = hitSphere(ro, rd, pPos[i], pRad[i]);
        if (tp > 0.0 && tp < tBest) {
            tBest = tp; hitAny = true;
            // Realistic West->East rotation sign (-t) for prograde planets (+t for retrograde Venus/Uranus!)
            let spinDir = select(-1.0, 1.0, i == 1 || i == 6);
            let spin = select(t * (0.06 + 0.02 * f32(i)) * spinDir, t * 0.065 * spinDir, i == 2);
            spHit = true; spT = tp; spPos = pPos[i]; spRad = pRad[i];
            spKind = i + 1; spSpin = spin; spTilt = radians(tiltDeg[i]);
        }
    }
    // Earth's Moon
    let tm = hitSphere(ro, rd, mPos, mR);
    if (tm > 0.0 && tm < tBest) {
        tBest = tm; hitAny = true;
        spHit = true; spT = tm; spPos = mPos; spRad = mR;
        spKind = 9; spSpin = -mAng; spTilt = radians(6.68);
    }

    // 2. Mars: Phobos & Deimos (100% of Mars's real moons!)
    let marR = pRad[3];
    let marNear = rayNearSphere(ro, rd, pPos[3], marR * 8.2);
    let marNorm = normalize(vec3<f32>(0.0, cos(radians(25.19)), sin(radians(25.19))));
    let marRight = vec3<f32>(1.0, 0.0, 0.0);
    let marFwd = cross(marNorm, marRight);
    if (marNear) {
        let lro = vec3<f32>(dot(ro - pPos[3], marRight), dot(ro - pPos[3], marNorm), dot(ro - pPos[3], marFwd));
        let lrd = vec3<f32>(dot(rd, marRight), dot(rd, marNorm), dot(rd, marFwd));
        let lSunW = normalize(-pPos[3] + vec3<f32>(1e-6));
        let lSun = vec3<f32>(dot(lSunW, marRight), dot(lSunW, marNorm), dot(lSunW, marFwd));
        let mAngs = array<f32, 2>(0.80 + t * 1.45 * orbitSpd, 3.25 + t * 0.365 * orbitSpd);
        let mDists = array<f32, 2>(marR * 2.76, marR * 6.92);
        let mRads = array<f32, 2>(max(0.005, marR * 0.082), max(0.0036, marR * 0.056));
        for (var k = 0; k < 2; k++) {
            let mc = vec3<f32>(cos(mAngs[k]) * mDists[k], 0.0, sin(mAngs[k]) * mDists[k]);
            let th = hitSphere(lro, lrd, mc, mRads[k]);
            if (th > 0.0 && th < tBest) {
                tBest = th; hitAny = true;
                gmHit = true; gmT = th; gmHp = lro + lrd * th; gmRd = lrd;
                gmMc = mc; gmMr = mRads[k]; gmSun = lSun; gmPR = marR; gmInvPol = 1.0;
                gmTint = select(vec3<f32>(0.68, 0.62, 0.56), vec3<f32>(0.76, 0.70, 0.62), k == 1);
                gmF = 7.0; gmKind = 0;
            }
        }
    }

    // 3. Jupiter System: oblate 0.935 + GRS + 12 named moons (4 inner, 4 Galilean, 4 irregular)!
    let jupR = pRad[4];
    let jInvPol = 1.0 / 0.935;
    let jupBound = jupR * 44.0;
    let jupNear = rayNearSphere(ro, rd, pPos[4], jupBound);
    let jNorm0 = normalize(vec3<f32>(0.0546, 0.9985, 0.0));
    let jRight0 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), jNorm0));
    let jFwd0 = cross(jNorm0, jRight0);
    let jNorm1 = normalize(vec3<f32>(0.46, 0.88, 0.12));
    let jRight1 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), jNorm1));
    let jFwd1 = cross(jNorm1, jRight1);
    var lroJ0 = vec3<f32>(0.0); var lrdJ0 = vec3<f32>(0.0); var lSunJ0 = vec3<f32>(0.0);
    var lroJ1 = vec3<f32>(0.0); var lrdJ1 = vec3<f32>(0.0); var lSunJ1 = vec3<f32>(0.0);
    let jSpecs = array<vec4<f32>, 12>(
        vec4<f32>(1.79, 0.0048, 0.440, 0.20),   // 0 Metis
        vec4<f32>(1.81, 0.0040, 0.432, 2.75),   // 1 Adrastea
        vec4<f32>(2.54, 0.0085, 0.340, 4.10),   // 2 Amalthea
        vec4<f32>(3.11, 0.0068, 0.295, 1.55),   // 3 Thebe
        vec4<f32>(5.905, 0.0261, 0.220, 0.65),  // 4 Io
        vec4<f32>(9.397, 0.0223, 0.1096, 2.45), // 5 Europa
        vec4<f32>(14.99, 0.0377, 0.0543, 4.65), // 6 Ganymede
        vec4<f32>(26.33, 0.0345, 0.0233, 1.15), // 7 Callisto
        vec4<f32>(31.0, 0.0055, 0.015, 0.90),   // 8 Leda (irr)
        vec4<f32>(34.0, 0.0105, 0.013, 3.60),   // 9 Himalia (irr)
        vec4<f32>(36.8, 0.0075, 0.011, 5.10),   // 10 Elara (irr)
        vec4<f32>(41.0, 0.0065, -0.009, 2.15)   // 11 Pasiphae (irr retro)
    );
    let jMinR = array<f32, 12>(0.0065, 0.0055, 0.0110, 0.0090, 0.0200, 0.0180, 0.0240, 0.0220, 0.0110, 0.0160, 0.0130, 0.0120);
    if (jupNear) {
        let lSunW = normalize(-pPos[4] + vec3<f32>(1e-6));
        lroJ0 = vec3<f32>(dot(ro - pPos[4], jRight0), dot(ro - pPos[4], jNorm0), dot(ro - pPos[4], jFwd0));
        lrdJ0 = vec3<f32>(dot(rd, jRight0), dot(rd, jNorm0), dot(rd, jFwd0));
        lSunJ0 = vec3<f32>(dot(lSunW, jRight0), dot(lSunW, jNorm0), dot(lSunW, jFwd0));
        lroJ1 = vec3<f32>(dot(ro - pPos[4], jRight1), dot(ro - pPos[4], jNorm1), dot(ro - pPos[4], jFwd1));
        lrdJ1 = vec3<f32>(dot(rd, jRight1), dot(rd, jNorm1), dot(rd, jFwd1));
        lSunJ1 = vec3<f32>(dot(lSunW, jRight1), dot(lSunW, jNorm1), dot(lSunW, jFwd1));

        let tJ = hitOblateLocal(lroJ0, lrdJ0, jupR, jInvPol);
        if (tJ > 0.0 && tJ < tBest) {
            tBest = tJ; hitAny = true;
            let hp = lroJ0 + lrdJ0 * tJ;
            let n = normalize(vec3<f32>(hp.x, hp.y * jInvPol * jInvPol, hp.z));
            var rn = n; let rot = rot2(2.35 + t * 0.09) * rn.xz; rn.x = rot.x; rn.z = rot.y;
            let uv = equirectUV(rn);
            var alb = textureSampleLevel(t_jupiter, s_tex, uv, 0.0).rgb * 1.24;
            let l0 = dot(alb, vec3<f32>(0.299, 0.587, 0.114));
            let lx = dot(textureSampleLevel(t_jupiter, s_tex, uv + vec2<f32>(0.00065, 0.0), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
            let ly = dot(textureSampleLevel(t_jupiter, s_tex, uv + vec2<f32>(0.0, 0.00130), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
            let altJ = max((tJ / max(jupR, 1e-4)) - 1.0, 0.004);
            let mdJ = gasMacroApply(n, rn, alb, altJ, t, 0.0);
            alb = mdJ.rgb;
            let microNJ = gasMacroBump(n, rn, mdJ.w, altJ, t, 0.0);
            let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), n));
            let bumpN = normalize(mix(n - (tang * (lx - l0) + cross(n, tang) * (ly - l0)) * 2.4, microNJ, 1.0 - smoothstep(0.35, 2.8, altJ)));
            var transitSh = 1.0;
            for (var g = 4; g < 8; g++) {
                let sp = jSpecs[g];
                let ang = sp.w + t * sp.z * orbitSpd;
                let mc = vec3<f32>(cos(ang) * (jupR * sp.x), 0.0, sin(ang) * (jupR * sp.x));
                transitSh *= sphereShadow(hp, lSunJ0, mc, max(jMinR[g], jupR * sp.y));
            }
            let ndl = dot(n, lSunJ0);
            let lit = smoothstep(-0.08, 0.30, ndl) * mix(0.08, 1.0, transitSh);
            let fres = pow(max(1.0 - max(dot(n, -lrdJ0), 0.0), 0.0), 3.4);
            alb = mix(alb, alb * vec3<f32>(0.78, 0.86, 1.02), smoothstep(0.68, 0.94, abs(rn.y)) * 0.45);
            let gUv = vec2<f32>(uv.x * 260.0, uv.y * 130.0);
            let lRnd = hash12(floor(gUv) + vec2<f32>(floor(t * 2.5) * 13.7, 4.1));
            let lF = fract(gUv) - 0.5;
            let stormBolt = step(0.992, lRnd) * exp(-dot(lF, lF) * 32.0) * (1.0 - lit) * smoothstep(0.42, 0.08, abs(rn.y));
            bestCol = alb * (0.018 + 1.28 * max(dot(bumpN, lSunJ0), 0.0) * lit)
                    + vec3<f32>(0.55, 0.85, 1.65) * stormBolt * 1.45
                    + mix(vec3<f32>(0.92, 0.72, 0.48), vec3<f32>(0.32, 0.58, 1.25), 0.38) * fres * (0.12 + 0.78 * lit);
        }

        for (var k = 0; k < 12; k++) {
            let sp = jSpecs[k];
            let ang = sp.w + t * sp.z * orbitSpd;
            let mc = vec3<f32>(cos(ang) * (jupR * sp.x), 0.0, sin(ang) * (jupR * sp.x));
            let mr = max(jMinR[k], jupR * sp.y);
            let useRo = select(lroJ0, lroJ1, k >= 8);
            let useRd = select(lrdJ0, lrdJ1, k >= 8);
            let useSun = select(lSunJ0, lSunJ1, k >= 8);
            let th = hitSphere(useRo, useRd, mc, mr);
            if (th > 0.0 && th < tBest) {
                tBest = th; hitAny = true;
                gmHit = true; gmT = th; gmHp = useRo + useRd * th; gmRd = useRd;
                gmMc = mc; gmMr = mr; gmSun = useSun; gmPR = jupR; gmInvPol = jInvPol;
                gmTint = select(vec3<f32>(0.76, 0.70, 0.64), vec3<f32>(0.84, 0.54, 0.42), k == 2 || k == 3);
                gmF = select(6.0, 5.0, k == 6);
                gmKind = select(0, 1, k == 4) + select(0, 2, k == 5);
            }
        }
    }

    // 4. Saturn System: 26.73° oblate 0.902 + polar hexagon + 8K C–A rings + 14 named moons!
    let satR = pRad[5];
    let sInvPol = 1.0 / 0.902;
    let sRin = satR * 1.24;
    let sRout = satR * 2.27;
    let satBound = satR * 40.0;
    let satNear = rayNearSphere(ro, rd, pPos[5], satBound);
    let sNorm0 = normalize(vec3<f32>(0.20, 0.893, 0.404));
    let sRight0 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), sNorm0));
    let sFwd0 = cross(sNorm0, sRight0);
    let sNorm1 = normalize(vec3<f32>(-0.26, 0.92, -0.29));
    let sRight1 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), sNorm1));
    let sFwd1 = cross(sNorm1, sRight1);
    var lroS0 = vec3<f32>(0.0); var lrdS0 = vec3<f32>(0.0); var lSunS0 = vec3<f32>(0.0);
    var lroS1 = vec3<f32>(0.0); var lrdS1 = vec3<f32>(0.0); var lSunS1 = vec3<f32>(0.0);
    let sSpecs = array<vec4<f32>, 14>(
        vec4<f32>(2.22, 0.0042, 0.85, 0.40),   // 0 Pan
        vec4<f32>(2.31, 0.0052, 0.81, 2.05),   // 1 Prometheus
        vec4<f32>(2.35, 0.0048, 0.79, 4.70),   // 2 Pandora
        vec4<f32>(2.51, 0.0055, 0.74, 1.25),   // 3 Epimetheus
        vec4<f32>(2.51, 0.0068, 0.74, 4.39),   // 4 Janus
        vec4<f32>(3.08, 0.0078, 0.69, 5.10),   // 5 Mimas
        vec4<f32>(3.95, 0.0085, 0.640, 3.20),  // 6 Enceladus
        vec4<f32>(4.89, 0.0108, 0.465, 1.05),  // 7 Tethys
        vec4<f32>(6.26, 0.0112, 0.321, 4.25),  // 8 Dione
        vec4<f32>(8.74, 0.0131, 0.194, 2.15),  // 9 Rhea
        vec4<f32>(20.27, 0.0442, 0.055, 0.62), // 10 Titan
        vec4<f32>(24.55, 0.0082, 0.041, 3.90), // 11 Hyperion
        vec4<f32>(31.2, 0.0135, 0.018, 5.45),  // 12 Iapetus
        vec4<f32>(36.5, 0.0078, -0.014, 1.75)  // 13 Phoebe (irr retro)
    );
    let sMinR = array<f32, 14>(0.0055, 0.0060, 0.0058, 0.0065, 0.0075, 0.0090, 0.0100, 0.0120, 0.0125, 0.0150, 0.0280, 0.0110, 0.0160, 0.0120);
    if (satNear) {
        let lSunW = normalize(-pPos[5] + vec3<f32>(1e-6));
        lroS0 = vec3<f32>(dot(ro - pPos[5], sRight0), dot(ro - pPos[5], sNorm0), dot(ro - pPos[5], sFwd0));
        lrdS0 = vec3<f32>(dot(rd, sRight0), dot(rd, sNorm0), dot(rd, sFwd0));
        lSunS0 = vec3<f32>(dot(lSunW, sRight0), dot(lSunW, sNorm0), dot(lSunW, sFwd0));
        lroS1 = vec3<f32>(dot(ro - pPos[5], sRight1), dot(ro - pPos[5], sNorm1), dot(ro - pPos[5], sFwd1));
        lrdS1 = vec3<f32>(dot(rd, sRight1), dot(rd, sNorm1), dot(rd, sFwd1));
        lSunS1 = vec3<f32>(dot(lSunW, sRight1), dot(lSunW, sNorm1), dot(lSunW, sFwd1));

        let tSat = hitOblateLocal(lroS0, lrdS0, satR, sInvPol);
        if (tSat > 0.0 && tSat < tBest) {
            tBest = tSat; hitAny = true;
            let hp = lroS0 + lrdS0 * tSat;
            let n = normalize(vec3<f32>(hp.x, hp.y * sInvPol * sInvPol, hp.z));
            var rn = n; let rot = rot2(t * 0.08) * rn.xz; rn.x = rot.x; rn.z = rot.y;
            var alb = textureSampleLevel(t_saturn, s_tex, equirectUV(rn), 0.0).rgb * 1.24;
            if (rn.y > 0.78) {
                let polarR = length(rn.xz); let polarA = atan2(rn.z, rn.x);
                let hx = (polarR * (1.0 + 0.08 * cos(polarA * 6.0 - t * 0.25)) - 0.36) * 16.0;
                alb = mix(alb, vec3<f32>(0.24, 0.42, 0.56), smoothstep(0.84, 0.96, rn.y) * 0.52);
                alb = mix(alb, vec3<f32>(0.18, 0.32, 0.46), exp(-(hx * hx)) * 0.55);
            }
            var ringShadow = 1.0;
            if (abs(lSunS0.y) > 1e-4) {
                let stR = -hp.y / lSunS0.y;
                if (stR > 0.0) {
                    let rr = length((hp + lSunS0 * stR).xz);
                    if (rr > sRin && rr < sRout) {
                        ringShadow = 1.0 - textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(clamp((rr - sRin) / (sRout - sRin), 0.0, 1.0), 0.5), 0.0).a * 0.88;
                    }
                }
            }
            let enA = sSpecs[6].w + t * sSpecs[6].z * orbitSpd;
            let rhA = sSpecs[9].w + t * sSpecs[9].z * orbitSpd;
            let tiA = sSpecs[10].w + t * sSpecs[10].z * orbitSpd;
            let moonEcl = sphereShadow(hp, lSunS0, vec3<f32>(cos(enA) * satR * sSpecs[6].x, 0.0, sin(enA) * satR * sSpecs[6].x), max(sMinR[6], satR * sSpecs[6].y))
                        * sphereShadow(hp, lSunS0, vec3<f32>(cos(rhA) * satR * sSpecs[9].x, 0.0, sin(rhA) * satR * sSpecs[9].x), max(sMinR[9], satR * sSpecs[9].y))
                        * sphereShadow(hp, lSunS0, vec3<f32>(cos(tiA) * satR * sSpecs[10].x, 0.0, sin(tiA) * satR * sSpecs[10].x), max(sMinR[10], satR * sSpecs[10].y));
            let altS = max((tSat / max(satR, 1e-4)) - 1.0, 0.004);
            let mdS = gasMacroApply(n, rn, alb, altS, t * 0.7, 1.0);
            alb = mdS.rgb;
            let satN = gasMacroBump(n, rn, mdS.w, altS, t * 0.7, 1.0);
            let satShade = clamp(max(dot(satN, lSunS0), 0.0) / max(dot(n, lSunS0), 0.12), 0.55, 1.38);
            let lit = smoothstep(-0.08, 0.34, dot(n, lSunS0)) * ringShadow * moonEcl * mix(1.0, satShade, 1.0 - smoothstep(0.35, 2.8, altS));
            let fres = pow(max(1.0 - max(dot(n, -lrdS0), 0.0), 0.0), 3.2);
            let hazeCol = mix(vec3<f32>(0.94, 0.84, 0.62), vec3<f32>(0.68, 0.78, 0.96), smoothstep(0.68, 0.95, abs(rn.y)));
            bestCol = alb * (0.018 + 1.28 * lit) + hazeCol * fres * (0.08 + 0.72 * lit);
        }

        for (var k = 0; k < 14; k++) {
            let sp = sSpecs[k];
            let ang = sp.w + t * sp.z * orbitSpd;
            let mc = vec3<f32>(cos(ang) * (satR * sp.x), 0.0, sin(ang) * (satR * sp.x));
            let mr = max(sMinR[k], satR * sp.y);
            let useRo = select(lroS0, lroS1, k == 13);
            let useRd = select(lrdS0, lrdS1, k == 13);
            let useSun = select(lSunS0, lSunS1, k == 13);
            let th = hitSphere(useRo, useRd, mc, mr);
            if (th > 0.0 && th < tBest) {
                tBest = th; hitAny = true;
                gmHit = true; gmT = th; gmHp = useRo + useRd * th; gmRd = useRd;
                gmMc = mc; gmMr = mr; gmSun = useSun; gmPR = satR; gmInvPol = sInvPol;
                gmTint = select(vec3<f32>(0.86, 0.88, 0.94), vec3<f32>(0.76, 0.66, 0.58), k == 11 || k == 13);
                gmF = 6.0;
                gmKind = select(0, 3, k == 10) + select(0, 4, k == 12);
            }
        }
    }

    // 5. Uranus System: 97.77° tilt + icy rings + 9 named moons (ALL 5 major spherical + 3 inner + Sycorax)!
    let uraR = pRad[6];
    let uraNear = rayNearSphere(ro, rd, pPos[6], uraR * 34.0);
    let uNorm0 = normalize(vec3<f32>(0.988, -0.135, 0.075));
    let uRight0 = normalize(cross(vec3<f32>(0.0, 1.0, 0.0), uNorm0));
    let uFwd0 = cross(uNorm0, uRight0);
    let uNorm1 = normalize(vec3<f32>(0.82, 0.48, -0.31));
    let uRight1 = normalize(cross(vec3<f32>(0.0, 1.0, 0.0), uNorm1));
    let uFwd1 = cross(uNorm1, uRight1);
    var lroU0 = vec3<f32>(0.0); var lrdU0 = vec3<f32>(0.0);
    var lroU1 = vec3<f32>(0.0); var lrdU1 = vec3<f32>(0.0);
    let uSpecs = array<vec4<f32>, 9>(
        vec4<f32>(2.52, 0.0085, 0.42, 0.55),   // 0 Juliet
        vec4<f32>(2.58, 0.0098, 0.40, 3.30),   // 1 Portia
        vec4<f32>(3.36, 0.0108, 0.32, 1.80),   // 2 Puck
        vec4<f32>(5.08, 0.0140, 0.24, 4.45),   // 3 Miranda
        vec4<f32>(7.47, 0.0228, 0.195, 2.10),  // 4 Ariel
        vec4<f32>(10.40, 0.0230, 0.165, 5.20), // 5 Umbriel
        vec4<f32>(17.0, 0.0310, 0.140, 1.10),  // 6 Titania
        vec4<f32>(22.8, 0.0300, 0.0904, 3.85), // 7 Oberon
        vec4<f32>(31.0, 0.0125, -0.045, 0.25)  // 8 Sycorax (retro)
    );
    let uMinR = array<f32, 9>(0.0060, 0.0068, 0.0075, 0.0095, 0.0125, 0.0125, 0.0155, 0.0150, 0.0090);
    if (uraNear) {
        let lSunW = normalize(-pPos[6] + vec3<f32>(1e-6));
        lroU0 = vec3<f32>(dot(ro - pPos[6], uRight0), dot(ro - pPos[6], uNorm0), dot(ro - pPos[6], uFwd0));
        lrdU0 = vec3<f32>(dot(rd, uRight0), dot(rd, uNorm0), dot(rd, uFwd0));
        let lSunU0 = vec3<f32>(dot(lSunW, uRight0), dot(lSunW, uNorm0), dot(lSunW, uFwd0));
        lroU1 = vec3<f32>(dot(ro - pPos[6], uRight1), dot(ro - pPos[6], uNorm1), dot(ro - pPos[6], uFwd1));
        lrdU1 = vec3<f32>(dot(rd, uRight1), dot(rd, uNorm1), dot(rd, uFwd1));
        let lSunU1 = vec3<f32>(dot(lSunW, uRight1), dot(lSunW, uNorm1), dot(lSunW, uFwd1));
        for (var k = 0; k < 9; k++) {
            let sp = uSpecs[k];
            let ang = sp.w + t * sp.z * orbitSpd;
            let mc = vec3<f32>(cos(ang) * (uraR * sp.x), 0.0, sin(ang) * (uraR * sp.x));
            let mr = max(uMinR[k], uraR * sp.y);
            let useRo = select(lroU0, lroU1, k == 8);
            let useRd = select(lrdU0, lrdU1, k == 8);
            let useSun = select(lSunU0, lSunU1, k == 8);
            let th = hitSphere(useRo, useRd, mc, mr);
            if (th > 0.0 && th < tBest) {
                tBest = th; hitAny = true;
                gmHit = true; gmT = th; gmHp = useRo + useRd * th; gmRd = useRd;
                gmMc = mc; gmMr = mr; gmSun = useSun; gmPR = uraR; gmInvPol = 1.0;
                gmTint = select(vec3<f32>(0.78, 0.84, 0.90), vec3<f32>(0.68, 0.64, 0.66), k == 5 || k == 8);
                gmF = 6.0; gmKind = 0;
            }
        }
    }

    // 6. Neptune System: 8 named moons (5 inner + retrograde Triton + eccentric Nereid + Halimede)!
    let nepR = pRad[7];
    let nepNear = rayNearSphere(ro, rd, pPos[7], nepR * 34.0);
    let nNorm0 = normalize(vec3<f32>(0.16, 0.88, 0.44));
    let nRight0 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), nNorm0));
    let nFwd0 = cross(nNorm0, nRight0);
    let nNorm1 = normalize(vec3<f32>(0.18, 0.918, -0.352));
    let nRight1 = normalize(cross(vec3<f32>(0.0, 0.0, 1.0), nNorm1));
    let nFwd1 = cross(nNorm1, nRight1);
    var lroN0 = vec3<f32>(0.0); var lrdN0 = vec3<f32>(0.0);
    var lroN1 = vec3<f32>(0.0); var lrdN1 = vec3<f32>(0.0);
    let nSpecs = array<vec4<f32>, 8>(
        vec4<f32>(2.02, 0.0088, 0.48, 0.30),  // 0 Thalassa
        vec4<f32>(2.12, 0.0098, 0.45, 2.50),  // 1 Despina
        vec4<f32>(2.50, 0.0105, 0.39, 4.80),  // 2 Galatea
        vec4<f32>(2.97, 0.0112, 0.33, 1.40),  // 3 Larissa
        vec4<f32>(4.75, 0.0165, 0.24, 3.60),  // 4 Proteus
        vec4<f32>(14.3, 0.0550, -0.18, 0.75), // 5 Triton (retro)
        vec4<f32>(24.5, 0.0155, 0.055, 5.10), // 6 Nereid
        vec4<f32>(31.0, 0.0110, -0.038, 1.95) // 7 Halimede (retro)
    );
    let nMinR = array<f32, 8>(0.0058, 0.0065, 0.0070, 0.0075, 0.0100, 0.0265, 0.0105, 0.0085);
    if (nepNear) {
        let lSunW = normalize(-pPos[7] + vec3<f32>(1e-6));
        lroN0 = vec3<f32>(dot(ro - pPos[7], nRight0), dot(ro - pPos[7], nNorm0), dot(ro - pPos[7], nFwd0));
        lrdN0 = vec3<f32>(dot(rd, nRight0), dot(rd, nNorm0), dot(rd, nFwd0));
        let lSunN0 = vec3<f32>(dot(lSunW, nRight0), dot(lSunW, nNorm0), dot(lSunW, nFwd0));
        lroN1 = vec3<f32>(dot(ro - pPos[7], nRight1), dot(ro - pPos[7], nNorm1), dot(ro - pPos[7], nFwd1));
        lrdN1 = vec3<f32>(dot(rd, nRight1), dot(rd, nNorm1), dot(rd, nFwd1));
        let lSunN1 = vec3<f32>(dot(lSunW, nRight1), dot(lSunW, nNorm1), dot(lSunW, nFwd1));
        for (var k = 0; k < 8; k++) {
            let sp = nSpecs[k];
            let ang = sp.w + t * sp.z * orbitSpd;
            let mc = vec3<f32>(cos(ang) * (nepR * sp.x), 0.0, sin(ang) * (nepR * sp.x));
            let mr = max(nMinR[k], nepR * sp.y);
            let useRo = select(lroN0, lroN1, k >= 5);
            let useRd = select(lrdN0, lrdN1, k >= 5);
            let useSun = select(lSunN0, lSunN1, k >= 5);
            let th = hitSphere(useRo, useRd, mc, mr);
            if (th > 0.0 && th < tBest) {
                tBest = th; hitAny = true;
                gmHit = true; gmT = th; gmHp = useRo + useRd * th; gmRd = useRd;
                gmMc = mc; gmMr = mr; gmSun = useSun; gmPR = nepR; gmInvPol = 1.0;
                gmTint = select(vec3<f32>(0.72, 0.78, 0.88), vec3<f32>(0.88, 0.80, 0.82), k == 5);
                gmF = 5.5; gmKind = 0;
            }
        }
    }

    if (spHit && spT <= tBest + 1e-5) {
        bestCol = shadeSimplePlanet(ro, rd, spT, spPos, spRad, spKind, spSpin, t, pPos[2], eR, mPos, mR, spTilt);
    }
    if (gmHit && gmT <= tBest + 1e-5) {
        bestCol = shadeGenericMoon(gmHp, gmRd, gmMc, gmMr, gmT, gmSun, gmPR, gmInvPol, gmTint, gmF, gmKind);
    }
    if (hitAny) { col = bestCol; }

    // Braided magnetic prominence loops arcing from active Sun regions (only when close to Sun!)
    col += solarProminences(ro, rd, tBest, hitAny, sunR, t, sunGlow, in.uv);

    // 7. Planetary Rings & Razor-Thin Distance-Faded Moon Tracks
    if (satNear && abs(lrdS0.y) > 1e-4) {
        let rtS = -lroS0.y / lrdS0.y;
        if (rtS > 0.005 && rtS < tBest) {
            let rp = lroS0 + lrdS0 * rtS; let rr = length(rp.xz);
            if (rr > sRin && rr < sRout) {
                let ringTex = textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(clamp((rr - sRin) / (sRout - sRin), 0.0, 1.0), 0.5), 0.0);
                let inSh = select(0.0, 1.0, hitOblateLocal(rp, lSunS0, satR, sInvPol) > 0.0);
                let enA = sSpecs[6].w + t * sSpecs[6].z * orbitSpd; let rhA = sSpecs[9].w + t * sSpecs[9].z * orbitSpd; let tiA = sSpecs[10].w + t * sSpecs[10].z * orbitSpd;
                let mSh = sphereShadow(rp, lSunS0, vec3<f32>(cos(enA) * satR * sSpecs[6].x, 0.0, sin(enA) * satR * sSpecs[6].x), max(sMinR[6], satR * sSpecs[6].y))
                        * sphereShadow(rp, lSunS0, vec3<f32>(cos(rhA) * satR * sSpecs[9].x, 0.0, sin(rhA) * satR * sSpecs[9].x), max(sMinR[9], satR * sSpecs[9].y))
                        * sphereShadow(rp, lSunS0, vec3<f32>(cos(tiA) * satR * sSpecs[10].x, 0.0, sin(tiA) * satR * sSpecs[10].x), max(sMinR[10], satR * sSpecs[10].y));
                let fwdScatter = 1.0 + pow(max(dot(lrdS0, lSunS0), 0.0), 4.0) * 0.68;
                let fineRing = 0.92 + 0.045 * sin(rr * 420.0) + 0.035 * sin(rr * 960.0 + 1.2);
                col = mix(col, ringTex.rgb * fineRing * fwdScatter * mix(1.18, 0.06, inSh) * mix(0.14, 1.0, mSh), clamp(ringTex.a * 0.95, 0.0, 0.97));
            }
        }
        let sFade = (1.0 - smoothstep(satR * 36.0, satR * 68.0, length(ro - pPos[5]))) * showOrbits * 0.36;
        let sTrackIdx = array<i32, 7>(5, 6, 7, 8, 9, 10, 12);
        for (var q = 0; q < 7; q++) {
            let sp = sSpecs[sTrackIdx[q]];
            let tc = select(vec3<f32>(0.72, 0.80, 0.94), vec3<f32>(0.98, 0.72, 0.38), sTrackIdx[q] == 10);
            col += drawMoonTrack(lroS0, lrdS0, tBest, satR * sp.x, satR * 0.0020, tc, sFade, sp.w + t * sp.z * orbitSpd);
        }
        col += drawMoonTrack(lroS1, lrdS1, tBest, satR * sSpecs[13].x, satR * 0.0020, vec3<f32>(0.76, 0.62, 0.62), sFade * 0.85, sSpecs[13].w + t * sSpecs[13].z * orbitSpd);
    }

    if (jupNear && abs(lrdJ0.y) > 1e-4) {
        let rtJ = -lroJ0.y / lrdJ0.y;
        if (rtJ > 0.005 && rtJ < tBest) {
            let rp = lroJ0 + lrdJ0 * rtJ; let rr = length(rp.xz);
            if (rr > jupR * 1.29 && rr < jupR * 1.80) {
                let inSh = select(0.0, 1.0, hitOblateLocal(rp, lSunJ0, jupR, jInvPol) > 0.0);
                let alpha = smoothstep(jupR * 1.29, jupR * 1.44, rr) * smoothstep(jupR * 1.80, jupR * 1.50, rr) * 0.038;
                col = mix(col, vec3<f32>(0.85, 0.70, 0.56) * mix(1.0, 0.14, inSh), alpha);
            }
        }
        let jFade = (1.0 - smoothstep(jupR * 38.0, jupR * 72.0, length(ro - pPos[4]))) * showOrbits * 0.38;
        let jTrackCols = array<vec3<f32>, 4>(vec3<f32>(1.05, 0.85, 0.38), vec3<f32>(0.68, 0.84, 1.02), vec3<f32>(0.78, 0.76, 0.70), vec3<f32>(0.58, 0.54, 0.50));
        for (var q = 0; q < 4; q++) {
            let sp = jSpecs[q + 4];
            col += drawMoonTrack(lroJ0, lrdJ0, tBest, jupR * sp.x, jupR * 0.0020, jTrackCols[q], jFade, sp.w + t * sp.z * orbitSpd);
        }
        col += drawMoonTrack(lroJ1, lrdJ1, tBest, jupR * jSpecs[9].x, jupR * 0.0020, vec3<f32>(0.68, 0.64, 0.56), jFade * 0.72, jSpecs[9].w + t * jSpecs[9].z * orbitSpd);
    }

    if (uraNear && abs(lrdU0.y) > 1e-4) {
        let rtU = -lroU0.y / lrdU0.y;
        if (rtU > 0.005 && rtU < tBest) {
            let rp = lroU0 + lrdU0 * rtU; let rr = length(rp.xz);
            if (rr > uraR * 1.52 && rr < uraR * 2.00) {
                let uRings = 0.18 + 0.82 * pow(abs(sin(rr * 84.0)), 6.0) + 0.45 * pow(abs(sin(rr * 170.0 + 0.8)), 10.0);
                let alpha = smoothstep(uraR * 1.52, uraR * 1.58, rr) * smoothstep(uraR * 2.00, uraR * 1.92, rr) * clamp(uRings, 0.0, 1.0);
                col = mix(col, vec3<f32>(0.62, 0.90, 1.0) * 0.78, alpha * 0.30);
            }
        }
        let uFade = (1.0 - smoothstep(uraR * 32.0, uraR * 64.0, length(ro - pPos[6]))) * showOrbits * 0.36;
        for (var q = 3; q < 8; q++) {
            let sp = uSpecs[q];
            col += drawMoonTrack(lroU0, lrdU0, tBest, uraR * sp.x, uraR * 0.0020, vec3<f32>(0.64, 0.86, 0.96), uFade, sp.w + t * sp.z * orbitSpd);
        }
        col += drawMoonTrack(lroU1, lrdU1, tBest, uraR * uSpecs[8].x, uraR * 0.0020, vec3<f32>(0.78, 0.66, 0.70), uFade * 0.75, uSpecs[8].w + t * uSpecs[8].z * orbitSpd);
    }

    if (nepNear) {
        let nFade = (1.0 - smoothstep(nepR * 30.0, nepR * 60.0, length(ro - pPos[7]))) * showOrbits * 0.38;
        col += drawMoonTrack(lroN0, lrdN0, tBest, nepR * nSpecs[4].x, nepR * 0.0020, vec3<f32>(0.58, 0.78, 0.98), nFade, nSpecs[4].w + t * nSpecs[4].z * orbitSpd);
        col += drawMoonTrack(lroN1, lrdN1, tBest, nepR * nSpecs[5].x, nepR * 0.0020, vec3<f32>(0.82, 0.68, 0.92), nFade, nSpecs[5].w + t * nSpecs[5].z * orbitSpd);
        col += drawMoonTrack(lroN1, lrdN1, tBest, nepR * nSpecs[6].x, nepR * 0.0020, vec3<f32>(0.62, 0.74, 0.96), nFade * 0.75, nSpecs[6].w + t * nSpecs[6].z * orbitSpd);
    }

    if (rayNearSphere(ro, rd, pPos[2], mOrbit * 1.25)) {
        let lroE = vec3<f32>(dot(ro - pPos[2], moonRight), dot(ro - pPos[2], moonNorm), dot(ro - pPos[2], moonFwd));
        let lrdE = vec3<f32>(dot(rd, moonRight), dot(rd, moonNorm), dot(rd, moonFwd));
        let eFade = (1.0 - smoothstep(4.5, 16.0, length(ro - pPos[2]))) * showOrbits * 0.44;
        col += drawMoonTrack(lroE, lrdE, tBest, mOrbit, 0.0012, vec3<f32>(0.70, 0.82, 0.98), eFade, mAng);
    }

    if (marNear) {
        let lroM = vec3<f32>(dot(ro - pPos[3], marRight), dot(ro - pPos[3], marNorm), dot(ro - pPos[3], marFwd));
        let lrdM = vec3<f32>(dot(rd, marRight), dot(rd, marNorm), dot(rd, marFwd));
        let mFade = (1.0 - smoothstep(1.2, 5.0, length(ro - pPos[3]))) * showOrbits * 0.44;
        col += drawMoonTrack(lroM, lrdM, tBest, marR * 2.76, 0.0008, vec3<f32>(0.96, 0.64, 0.44), mFade, 0.80 + t * 1.45 * orbitSpd);
        col += drawMoonTrack(lroM, lrdM, tBest, marR * 6.92, 0.0008, vec3<f32>(0.86, 0.72, 0.56), mFade, 3.25 + t * 0.365 * orbitSpd);
    }

    // 8. Primary inclined planetary orbital tracks
    if (showOrbits > 0.02) {
        for (var i = 0; i < 8; i++) {
            let incR = radians(incDeg[i]); let ci = cos(incR); let si = sin(incR);
            let cn = cos(node[i]); let sn = sin(node[i]);
            let uAx = vec3<f32>(cn, 0.0, sn);
            let vAx = vec3<f32>(-sn * ci, si, cn * ci);
            let nOrb = vec3<f32>(si * sn, ci, -si * cn);
            let denom = dot(rd, nOrb);
            if (abs(denom) > 1e-4) {
                let tO = -dot(ro, nOrb) / denom;
                if (tO > 0.02 && tO < tBest) {
                    let pp = ro + rd * tO;
                    let xO = dot(pp, uAx); let zO = dot(pp, vAx);
                    let rP = length(vec2<f32>(xO, zO)); let nuP = atan2(zO, xO);
                    let aUse = mix(aOrr[i], aTrue[i], trueScale);
                    let rEll = aUse * (1.0 - ecc[i] * ecc[i]) / (1.0 + ecc[i] * cos(nuP));
                    let lineW = max(0.0018, tO * 0.0016);
                    let nearFade = smoothstep(0.04, 0.45, tO);
                    let dr = abs(rP - rEll);
                    if (dr < lineW * 4.0) {
                        let dN = dr / lineW;
                        let spd = mix(oSpeed[i], kSpeed[i] * 0.52, trueScale);
                        let nuPlanet = pPhase[i] + t * spd * orbitSpd * 0.42;
                        let behind = atan2(sin(nuPlanet - nuP), cos(nuPlanet - nuP));
                        let trail = mix(1.0, 0.24, smoothstep(0.0, 2.2, max(behind, 0.0)));
                        let wake = mix(0.24, trail, smoothstep(-0.08, 0.0, behind));
                        col += orbTint[i] * exp(-(dN * dN)) * wake * nearFade * 0.50 * showOrbits;
                    }
                }
            }
        }
    }

    // 9. Main Asteroid Belt (2.20–3.20 AU)
    if (abs(rd.y) > 1e-4) {
        let tPlane = -ro.y / rd.y;
        if (tPlane > 0.02 && tPlane < tBest) {
            let pp = ro + rd * tPlane; let pr = length(pp.xz); let pAng = atan2(pp.z, pp.x);
            let bMin = mix(7.20, 15.40, trueScale); let bMax = mix(8.42, 22.40, trueScale);
            if (pr > bMin && pr < bMax) {
                let bFade = smoothstep(bMin, bMin + 0.9, pr) * smoothstep(bMax, bMax - 1.1, pr);
                let g1 = vec2<f32>(pAng * 72.0 - t * 0.045 * orbitSpd, pr * 12.0);
                let g2 = vec2<f32>(pAng * 128.0 - t * 0.032 * orbitSpd, pr * 22.0);
                let c1 = floor(g1); let r1 = hash33(vec3<f32>(c1, 3.1)).xy;
                let d1 = length(fract(g1) - (0.2 + 0.6 * r1));
                let rock1 = step(0.68, r1.x) * exp(-d1 * d1 * 64.0) * (0.45 + 0.90 * r1.y);
                let c2 = floor(g2); let r2 = hash33(vec3<f32>(c2, 19.7)).xy;
                let d2 = length(fract(g2) - (0.2 + 0.6 * r2));
                let rock2 = step(0.74, r2.x) * exp(-d2 * d2 * 82.0) * (0.35 + 0.70 * r2.y);
                let dust = 0.012 * (0.4 + 0.6 * noise2(vec2<f32>(pAng * 12.0, pr * 6.0)));
                col += mix(vec3<f32>(0.58, 0.52, 0.46), vec3<f32>(0.92, 0.84, 0.72), r1.y) * (dust + rock1 * 0.85 + rock2 * 0.55) * bFade;
            }
        }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
