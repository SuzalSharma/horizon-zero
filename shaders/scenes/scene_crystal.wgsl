// Scene 14: CRYSTALLINE — Amethyst & Sapphire Geode with 1-Bounce Obsidian Mirror Pool (WGSL)

fn sdHexSpire(p: vec3<f32>, h: f32, r: f32) -> f32 {
    let lenXZ = length(p.xz);
    let ang = select(0.0, atan2(p.z, p.x), lenXZ > 1e-4);
    let sector = TAU / 6.0;
    let hex = cos(floor(0.5 + ang / sector) * sector - ang) * lenXZ;
    let taper = clamp((h - p.y) / max(h * 0.34, 0.12), 0.0, 1.0);
    return max(hex - r * mix(0.02, 1.0, taper), max(-p.y, p.y - h)) - 0.018;
}

fn mapGeode(p: vec3<f32>, t: f32, spireScale: f32) -> vec2<f32> {
    var res = vec2<f32>(p.y + 2.55, 0.0);

    let coreC = vec3<f32>(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);
    var q = p - coreC;
    let qxz = rot2(t * 0.48) * q.xz;
    q.x = qxz.x; q.z = qxz.y;
    let qxy = rot2(t * 0.28 + 0.35) * q.xy;
    q.x = qxy.x; q.y = qxy.y;
    let aq = abs(q);
    let dOcta = (aq.x + aq.y + aq.z - 1.08) * 0.577;
    if (dOcta < res.x) { res = vec2<f32>(dOcta, 2.0); }

    let rXZ = length(p.xz);
    let ang = select(0.0, atan2(p.z, p.x), rXZ > 1e-4);
    let sec6 = TAU / 6.0;
    let id6 = floor(ang / sec6 + 0.5);
    let a6 = ang - id6 * sec6;
    var sp1 = vec3<f32>(cos(a6) * rXZ - 2.95, p.y + 2.55, sin(a6) * rXZ);
    let s1xy = rot2(-0.26) * sp1.xy;
    sp1.x = s1xy.x; sp1.y = s1xy.y;
    let h1 = (3.85 + 0.85 * sin(id6 * 2.1 + u_seed())) * spireScale;
    let d1 = sdHexSpire(sp1, h1, 0.58);
    if (d1 < res.x) { res = vec2<f32>(d1, 1.0 + 0.5 * step(0.5, fract(abs(id6) * 0.5))); }

    let ang2 = ang + sec6 * 0.5;
    let id2 = floor(ang2 / sec6 + 0.5);
    let a2 = ang2 - id2 * sec6;
    var sp2 = vec3<f32>(cos(a2) * rXZ - 4.35, p.y + 2.55, sin(a2) * rXZ);
    let s2xy = rot2(-0.38) * sp2.xy;
    sp2.x = s2xy.x; sp2.y = s2xy.y;
    let h2 = (2.35 + 0.65 * cos(id2 * 1.9 + u_seed() * 0.7)) * spireScale;
    let d2 = sdHexSpire(sp2, h2, 0.44);
    if (d2 < res.x) { res = vec2<f32>(d2, 1.5 - 0.5 * step(0.5, fract(abs(id2) * 0.5))); }

    return res;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let spireScale = mix(0.76, 1.24, u_paramA());
    let glowAmt = mix(0.58, 1.52, u_paramB());
    let irid = mix(0.25, 1.25, u_paramC());

    let cAmethyst = mix(vec3<f32>(0.68, 0.12, 1.55), vec3<f32>(0.14, 0.86, 1.42), fract(u_seed() * 0.41));
    let cSapphire = mix(vec3<f32>(0.08, 0.56, 1.62), vec3<f32>(1.38, 0.18, 0.72), fract(u_seed() * 0.63));
    let corePos = vec3<f32>(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);

    var bg = mix(vec3<f32>(0.008, 0.004, 0.022), vec3<f32>(0.001, 0.002, 0.009), smoothstep(-0.2, 0.7, rd.y));
    bg += deepSpaceSky(rd, u_seed() + 0.33) * 0.42;

    let q = u_quality();
    let maxSteps = select(select(76, 62, q == 1), 46, q == 0);
    var dist = 0.0;
    var matId = 0.0;
    var hit = false;
    var p = ro;
    var glow = vec3<f32>(0.0);

    for (var i = 0; i < 78; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        let m = mapGeode(p, t, spireScale);
        let dCore = length(p - corePos);
        glow += mix(cAmethyst, cSapphire, 0.5 + 0.5 * sin(t * 0.9)) * exp(-dCore * 1.55) * 0.026 * glowAmt;
        if (m.x < 0.014 * (1.0 + dist * 0.04)) { hit = true; matId = m.y; break; }
        dist += max(m.x * 0.78, 0.035);
        if (dist > 28.0) { break; }
    }

    var col = bg;
    if (hit) {
        let e = 0.018;
        let d0 = mapGeode(p, t, spireScale).x;
        let n = normalize(vec3<f32>(
            mapGeode(p + vec3<f32>(e, 0.0, 0.0), t, spireScale).x - d0,
            mapGeode(p + vec3<f32>(0.0, e, 0.0), t, spireScale).x - d0,
            mapGeode(p + vec3<f32>(0.0, 0.0, e), t, spireScale).x - d0
        ) + vec3<f32>(1e-6));

        var ao = 0.0;
        var wAO = 1.0;
        for (var j = 1; j <= 4; j++) {
            let h = 0.10 * f32(j);
            ao += (h - mapGeode(p + n * h, t, spireScale).x) * wAO;
            wAO *= 0.62;
        }
        ao = clamp(1.0 - ao * 1.45, 0.18, 1.0);

        let toCore = corePos - p;
        let d2Core = max(dot(toCore, toCore), 0.5);
        let lCore = normalize(toCore + vec3<f32>(1e-6));
        let lKey = normalize(vec3<f32>(0.65, 0.72, 0.38));
        let ndv = clamp(dot(n, -rd), 0.0, 1.0);
        let fres = pow(max(1.0 - ndv, 0.0), 3.0);
        let env = envReflection(reflect(rd, n), cAmethyst, cSapphire);

        if (matId > 1.8) {
            let irCol = palette(fres * 1.45 + t * 0.28, vec3<f32>(0.55), vec3<f32>(0.45), vec3<f32>(1.0), vec3<f32>(0.65, 0.35, 0.08));
            col = mix(cSapphire * 0.55, vec3<f32>(1.65, 1.42, 1.85), 0.35 + fres * 0.58) * (0.48 + 1.45 * fres) * glowAmt;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(3.4, 3.0, 3.6), cSapphire, 0.24, 0.035) + env * 0.72 + irCol * fres * irid * 0.58;
        } else if (matId > 0.5) {
            // Deep translucent jewel crystal shading: organic diagonal inclusions (zero zebra stripes!)
            let baseC = select(cSapphire * 0.34, cAmethyst * 0.34, matId < 1.25);
            let inclusion = ridgedFbm3(p * 2.15 + vec3<f32>(0.0, -t * 0.12, u_seed()));
            let vein = pow(smoothstep(0.38, 0.92, inclusion), 2.2);
            let inner = pow(clamp(1.0 - smoothstep(-2.4, 2.0, p.y) * 0.72, 0.0, 1.0), 1.9);
            let edgeGlow = pow(max(1.0 - ndv, 0.0), 3.6);
            let sssCore = pow(max(dot(-rd, lCore), 0.0), 3.2) * 0.78 + inner * 0.56;
            let disp = palette(fres * 2.0 + p.y * 0.25 + inclusion * 0.35, vec3<f32>(0.5), vec3<f32>(0.5), vec3<f32>(1.0), vec3<f32>(0.62, 0.32, 0.08));
            col = pbrDirect(n, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (12.8 / d2Core) * glowAmt, baseC * (0.78 + 0.44 * vein), 0.24, 0.022) * ao;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(3.4, 3.1, 3.8), baseC, 0.24, 0.026) * ao;
            col += pbrIBL(n, -rd, baseC, 0.38, 0.026, env * 1.48, baseC * 0.12 * inner, ao);
            col += select(cSapphire, cAmethyst, matId < 1.25) * (edgeGlow * 1.52 + sssCore * 0.46 + vein * inner * 0.55) * glowAmt * ao;
            col += disp * edgeGlow * irid * 0.42;
        } else {
            let rr = length(p.xz);
            let micro = noise2(p.xz * 7.5);
            let fn_n = normalize(n + vec3<f32>((micro - 0.5) * 0.010, 0.0, (micro - 0.5) * 0.010));
            let rDir = reflect(rd, fn_n);
            var rCol = envReflection(rDir, cAmethyst, cSapphire) * 0.32;
            var rDist = 0.06;
            for (var k = 0; k < 28; k++) {
                let rp = p + fn_n * 0.04 + rDir * rDist;
                let rm = mapGeode(rp, t, spireScale);
                if (rm.x < 0.022) {
                    let rc = select(select(cSapphire * 0.95, cAmethyst * 0.95, rm.y < 1.25), vec3<f32>(1.52, 1.32, 1.75) * 1.5, rm.y > 1.8);
                    rCol = rc * exp(-rDist * 0.12);
                    break;
                }
                rDist += max(rm.x * 0.85, 0.07);
                if (rDist > 12.0) { break; }
            }
            let halo = exp(-rr * 0.44) * 0.56;
            let basalt = vec3<f32>(0.004, 0.004, 0.010);
            let poolF = 0.28 + 0.68 * pow(max(1.0 - ndv, 0.0), 2.2);
            col = pbrDirect(fn_n, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (7.2 / d2Core) * glowAmt, basalt, 0.10, 0.05) * ao;
            col += mix(basalt, rCol, poolF * ao) + mix(cAmethyst, cSapphire, 0.5) * halo * glowAmt * 0.24 * ao;
        }
        col = mix(col, bg, 1.0 - exp(-dist * 0.042));
    }
    return vec4<f32>(safeColor(col + glow), 1.0);
}
