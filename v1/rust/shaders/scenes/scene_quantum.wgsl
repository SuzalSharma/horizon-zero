// Scene 05: MANDELBOX IV — Mirror-Gold & Obsidian Architectural Sanctuary (WGSL)

fn mapSanctuary(p: vec3<f32>, morph: f32, twistT: f32) -> vec3<f32> {
    var q = p;
    let qxz = rot2(twistT * 0.12) * q.xz;
    q.x = qxz.x; q.z = qxz.y;

    var d = sdBox(q, vec3<f32>(1.85)) - 0.04;
    var s = 1.0;
    var crev = 0.0;
    let gapScale = mix(0.28, 0.38, morph);

    for (var i = 0; i < 3; i++) {
        let a = mod2_pos((q * s).xy + 1.0, vec2<f32>(2.0)) - 1.0;
        let az = modf_pos(q.z * s + 1.0, 2.0) - 1.0;
        let av = vec3<f32>(a.x, a.y, az);
        s *= 3.0;
        let r = abs(vec3<f32>(1.0) - 3.0 * abs(av));
        let c = (min(max(r.x, r.y), min(max(r.y, r.z), max(r.z, r.x))) - (1.0 + gapScale * 0.45)) / s;
        d = max(d, c);
        crev += smoothstep(0.065, 0.0, abs(c)) * (0.48 / f32(i + 1));
    }

    let dCore = length(p) - 0.64;
    let dR1 = sdTorus(p, vec2<f32>(2.68, 0.095));
    var p2 = p;
    let p2xy = rot2(0.82 + twistT * 0.24) * p2.xy;
    p2.x = p2xy.x; p2.y = p2xy.y;
    let dR2 = sdTorus(p2, vec2<f32>(3.15, 0.072));
    var p3 = p;
    let p3yz = rot2(-0.62 - twistT * 0.18) * p3.yz;
    p3.y = p3yz.x; p3.z = p3yz.y;
    let dR3 = sdTorus(p3, vec2<f32>(3.55, 0.048));

    let dRings = min(min(dR1, dR2), dR3);
    if (dCore < d && dCore < dRings) { return vec3<f32>(dCore, 2.0, crev); }
    if (dRings < d) { return vec3<f32>(dRings, 1.0, crev); }
    return vec3<f32>(d, 0.0, clamp(crev, 0.0, 1.0));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let morph = clamp(u_paramA(), 0.0, 1.0);
    let glowAmt = mix(0.45, 1.5, u_paramB());
    let specAmt = mix(0.6, 1.55, u_paramC());

    var bg = mix(vec3<f32>(0.0012, 0.0018, 0.0042), vec3<f32>(0.0045, 0.0048, 0.0115), smoothstep(-0.5, 0.7, rd.y));
    bg += deepSpaceSky(rd, u_seed() + 0.9) * 0.36;

    let q = u_quality();
    let maxSteps = select(select(100, 76, q == 1), 54, q == 0);
    var dist = 0.0;
    var hit = false;
    var mc = vec3<f32>(0.0);
    var p = ro;

    for (var i = 0; i < 104; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        mc = mapSanctuary(p, morph, t);
        if (mc.x < 0.0035 * (1.0 + dist * 0.05)) { hit = true; break; }
        dist += max(mc.x * 0.88, 0.009);
        if (dist > 20.0) { break; }
    }

    let gold = vec3<f32>(1.22, 0.76, 0.20);
    let cyan = vec3<f32>(0.14, 0.88, 1.38);

    var col = bg;
    if (hit) {
        let e = 0.005;
        let d0 = mapSanctuary(p, morph, t).x;
        let n = normalize(vec3<f32>(
            mapSanctuary(p + vec3<f32>(e, 0.0, 0.0), morph, t).x - d0,
            mapSanctuary(p + vec3<f32>(0.0, e, 0.0), morph, t).x - d0,
            mapSanctuary(p + vec3<f32>(0.0, 0.0, e), morph, t).x - d0
        ) + vec3<f32>(1e-6));

        var ao = 0.0;
        var wAO = 1.0;
        for (var j = 1; j <= 4; j++) {
            let h = 0.075 * f32(j);
            ao += (h - mapSanctuary(p + n * h, morph, t).x) * wAO;
            wAO *= 0.6;
        }
        ao = clamp(1.0 - ao * 1.85, 0.10, 1.0);

        let lCore = normalize(-p + vec3<f32>(1e-6));
        let d2 = max(dot(p, p), 0.75);
        let lKey = normalize(vec3<f32>(0.66, 0.72, 0.42));
        let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);
        let env = envReflection(reflect(rd, n), gold, cyan);

        if (mc.y > 1.5) {
            col = mix(cyan, vec3<f32>(1.25, 1.18, 1.05), 0.35 + 0.3 * sin(t * 2.2)) * (0.72 + 1.25 * fres) * glowAmt;
        } else if (mc.y > 0.5) {
            let brush = 0.85 + 0.15 * noise2(vec2<f32>(atan2(p.z, p.x) * 28.0, p.y * 12.0));
            let rG = mix(0.14, 0.28, brush);
            col = pbrDirect(n, -rd, lCore, cyan * (4.0 / d2) * glowAmt, gold * brush, 0.98, rG) * ao;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(1.5, 1.35, 1.15), gold * brush, 0.98, rG) * ao;
            col += pbrIBL(n, -rd, gold * brush, 0.98, rG, env * (0.95 * specAmt), vec3<f32>(0.02), ao);
        } else {
            let seamAA = smoothstep(0.045 + dist * 0.008, 0.12 + dist * 0.016, 1.0 - mc.z);
            let micro = noise3(p * 14.0);
            let obsidian = mix(vec3<f32>(0.022, 0.026, 0.038), vec3<f32>(0.010, 0.012, 0.020), micro);
            let rObs = mix(0.26, 0.52, micro);
            col = pbrDirect(n, -rd, lCore, mix(cyan, vec3<f32>(1.0, 0.82, 0.48), 0.22) * (5.2 / d2) * glowAmt, obsidian, 0.15, rObs) * ao;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(0.75, 0.88, 1.18), obsidian, 0.15, rObs) * ao;
            col += pbrIBL(n, -rd, obsidian, 0.22, rObs, env * (0.68 * specAmt), vec3<f32>(0.015, 0.020, 0.036), ao);
            col += mix(gold, cyan, 0.35) * pow(max(1.0 - seamAA, 0.0), 2.2) * (0.18 * glowAmt) * smoothstep(14.0, 4.0, dist);
        }
        col = mix(col, bg, 1.0 - exp(-dist * 0.055));
    } else {
        let b = length(cross(ro, rd));
        col += cyan * exp(-b * 1.45) * 0.22 * glowAmt;
    }
    return vec4<f32>(safeColor(col), 1.0);
}
