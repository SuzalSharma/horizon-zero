// Scene 20: PRISM MONOLITH — Chromatic Glass Dispersion & Nero Marquina Marble (WGSL)

fn mapPrismScene(p: vec3<f32>, t: f32) -> vec2<f32> {
    let dFloor = p.y + 2.4;
    var q = p - vec3<f32>(0.0, 0.35 + sin(t * 0.65) * 0.22, 0.0);
    let qxz = rot2(t * 0.32) * q.xz; q.x = qxz.x; q.z = qxz.y;
    let qxy = rot2(t * 0.20 + 0.45) * q.xy; q.x = qxy.x; q.y = qxy.y;
    let dTorus = sdTorus(q, vec2<f32>(1.95, 0.46));
    let dCore = length(q) - 0.86;
    let dGlass = smin(dTorus, dCore, 0.14);
    if (dGlass < dFloor) { return vec2<f32>(dGlass, 1.0); }
    return vec2<f32>(dFloor, 0.0);
}

fn prismEnv(rd: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    var col = mix(vec3<f32>(0.008, 0.011, 0.026), vec3<f32>(0.002, 0.003, 0.009), smoothstep(-0.1, 0.8, d.y));
    col += envReflection(d, vec3<f32>(1.55, 0.72, 0.32), vec3<f32>(0.24, 0.88, 1.48)) * 0.48;
    let strip = smoothstep(0.96, 0.992, sin(d.x * 5.2 + d.y * 4.0 + t * 0.22));
    col += vec3<f32>(0.85, 0.38, 1.25) * strip * smoothstep(0.05, 0.65, d.y) * 0.26;
    col += deepSpaceSky(d, u_seed() + 0.39) * 0.42;
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let disp = mix(0.025, 0.14, u_paramA());
    let glow = mix(0.55, 1.55, u_paramB());

    var col = prismEnv(rd, t);
    let q = u_quality();
    let steps = select(select(78, 62, q == 1), 46, q == 0);
    var dist = 0.0;
    var matId = 0.0;
    var hit = false;
    var p = ro;
    for (var i = 0; i < 82; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        let m = mapPrismScene(p, t);
        matId = m.y;
        if (m.x < 0.004 * (1.0 + dist * 0.04)) { hit = true; break; }
        dist += max(m.x * 0.86, 0.018);
        if (dist > 32.0) { break; }
    }

    if (hit) {
        let e = 0.009;
        let d0 = mapPrismScene(p, t).x;
        let n = normalize(vec3<f32>(
            mapPrismScene(p + vec3<f32>(e, 0.0, 0.0), t).x - d0,
            mapPrismScene(p + vec3<f32>(0.0, e, 0.0), t).x - d0,
            mapPrismScene(p + vec3<f32>(0.0, 0.0, e), t).x - d0
        ) + vec3<f32>(1e-6));

        let ndv = max(dot(n, -rd), 0.0);
        let fres = 0.06 + 0.94 * pow(1.0 - ndv, 3.6);

        if (matId > 0.5) {
            let refl = prismEnv(reflect(rd, n), t);
            let rr = prismEnv(refract(rd, n, 0.65 - disp), t);
            let rg = prismEnv(refract(rd, n, 0.65), t);
            let rb = prismEnv(refract(rd, n, 0.65 + disp), t);
            let absorb = exp(-vec3<f32>(0.18, 0.05, 0.02) * (1.2 + 2.2 * ndv));
            let refr = vec3<f32>(rr.x, rg.y, rb.z) * absorb;
            let glassF = 0.04 + 0.96 * pow(max(1.0 - ndv, 0.0), 5.0);
            let irid = palette(fres * 1.55 + p.y * 0.28 + t * 0.08, vec3<f32>(0.55), vec3<f32>(0.45), vec3<f32>(1.0), vec3<f32>(0.0, 0.33, 0.67));
            let specKey = pbrDirect(n, -rd, normalize(vec3<f32>(0.72, 0.62, 0.35)), vec3<f32>(3.4, 3.1, 2.8), vec3<f32>(0.04), 0.0, 0.055);
            let specFill = pbrDirect(n, -rd, normalize(vec3<f32>(-0.75, 0.42, -0.45)), vec3<f32>(0.9, 1.5, 2.4), vec3<f32>(0.04), 0.0, 0.09);
            col = mix(refr, refl * 1.18, clamp(glassF * 1.35, 0.0, 1.0)) + irid * pow(max(1.0 - ndv, 0.0), 3.6) * 0.42 * glow + specKey + specFill;
        } else {
            let warp = fbm2(p.xz * 0.55);
            let vein = pow(max(1.0 - abs(sin((p.x * 0.85 + p.z * 0.55) * 2.0 + warp * 5.2)), 0.0), 10.0);
            let fineVein = pow(max(1.0 - abs(sin((p.x * -1.1 + p.z * 1.4) * 3.4 + warp * 6.5)), 0.0), 16.0);
            let goldVein = clamp(vein + fineVein * 0.55, 0.0, 1.0);
            let grain = noise2(p.xz * 6.2);
            let marble = mix(vec3<f32>(0.012, 0.014, 0.022), vec3<f32>(0.88, 0.68, 0.36), goldVein * 0.85);
            let rDir = reflect(rd, normalize(n + vec3<f32>((grain - 0.5) * 0.008, 0.0, (grain - 0.5) * 0.008)));
            var refl = prismEnv(rDir, t);
            var rDist = 0.08;
            for (var k = 0; k < 22; k++) {
                let rp = p + n * 0.05 + rDir * rDist;
                let rm = mapPrismScene(rp, t);
                if (rm.y > 0.5 && rm.x < 0.03) {
                    let irR = palette(rp.y * 0.4 + rDist * 0.12 + t * 0.08, vec3<f32>(0.55), vec3<f32>(0.45), vec3<f32>(1.0), vec3<f32>(0.0, 0.33, 0.67));
                    refl = mix(refl, irR * 1.15 + vec3<f32>(0.28, 0.42, 0.58), 0.78);
                    break;
                }
                rDist += max(rm.x * 0.88, 0.08);
                if (rDist > 10.0) { break; }
            }
            let rr = length(p.xz);
            let rip = 0.5 + 0.5 * sin(rr * 6.5 - t * 2.2 + warp * 3.5);
            let caust = exp(-pow(abs(rr - 2.15), 1.55) * 0.95) * (0.35 + 0.65 * rip);
            let innerC = exp(-rr * 1.15) * (0.28 + 0.38 * rip);
            let cCol = palette(rr * 0.28 - t * 0.12 + warp * 0.15, vec3<f32>(0.6), vec3<f32>(0.45), vec3<f32>(1.0), vec3<f32>(0.0, 0.33, 0.67));
            let sh = smoothstep(0.35, 2.35, rr);
            let keyL = normalize(vec3<f32>(0.65, 0.68, 0.35));
            col = pbrDirect(n, -rd, keyL, vec3<f32>(1.85, 1.65, 1.38) * mix(0.28, 1.0, sh), marble, mix(0.04, 0.65, goldVein), mix(0.10, 0.34, goldVein));
            col += pbrIBL(n, -rd, marble * mix(0.30, 1.0, sh), mix(0.06, 0.6, goldVein), mix(0.09, 0.28, goldVein), refl * 0.78, vec3<f32>(0.09, 0.10, 0.14), mix(0.42, 1.0, sh));
            col += cCol * (caust + innerC) * 0.58 * glow;
        }
        col = mix(col, prismEnv(rd, t), 1.0 - exp(-dist * 0.028));
    }
    return vec4<f32>(safeColor(col), 1.0);
}
