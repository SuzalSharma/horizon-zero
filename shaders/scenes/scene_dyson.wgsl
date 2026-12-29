// Scene 16: DYSON SPHERE — Dark-Titanium Kardashev Type-II Megastructure (WGSL)

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);

    let t = u_worldTime();
    let openGap = mix(0.32, 0.62, u_paramA());
    let starHeat = mix(0.85, 1.38, u_paramB());
    let conduitGlow = mix(0.55, 1.55, u_paramC());

    var col = deepSpaceSky(rd, u_seed() + 0.49) * 0.85;
    let coreCol = vec3<f32>(1.55, 0.56, 0.12) * starHeat;
    let techCol = mix(vec3<f32>(0.10, 0.86, 1.48), vec3<f32>(0.24, 1.25, 0.92), fract(u_seed() * 0.41));

    let starR = 1.62;
    let bS = dot(ro, rd);
    let discS = bS * bS - (dot(ro, ro) - starR * starR);
    var tHit = 1e6;
    var hitStar = false;
    if (discS > 0.0) {
        let th = -bS - sqrt(discS);
        if (th > 0.0) {
            tHit = th;
            hitStar = true;
            let sp = ro + rd * th;
            let sn = normalize(sp);
            let ndv = clamp(dot(sn, -rd), 0.0, 1.0);
            let gran = ridgedFbm3(sn * 7.8 + vec3<f32>(t * 0.22, -t * 0.15, 0.0));
            let cell = fbm3Fast(sn * 13.5 - vec3<f32>(0.0, t * 0.10, t * 0.18));
            let heat = clamp(gran * 0.68 + cell * 0.44, 0.0, 1.0);
            col = mix(vec3<f32>(0.92, 0.10, 0.01), vec3<f32>(2.15, 1.06, 0.22), heat) * (0.42 + 1.05 * pow(ndv, 0.58)) * starHeat;
            col += vec3<f32>(1.78, 0.34, 0.04) * pow(max(1.0 - ndv, 0.0), 2.8) * 1.25;
        }
    }

    let shellR = 3.15;
    let bD = dot(ro, rd);
    let discD = bD * bD - (dot(ro, ro) - shellR * shellR);
    var hitFrontShell = false;
    if (discD > 0.0) {
        let sq = sqrt(discD);
        for (var k = 0; k < 2; k++) {
            let side = 1 - k;
            let th = select(-bD + sq, -bD - sq, side == 0);
            if (th <= 0.05 || (side == 0 && th > tHit)) { continue; }
            if (side == 1 && hitStar && th > tHit) { continue; }
            let p = ro + rd * th;
            let n = normalize(p);
            var rn = n;
            let rxz = rot2(t * 0.08) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;
            let rxy = rot2(0.18) * rn.xy;
            rn.x = rxy.x; rn.y = rxy.y;

            let lat = asin(clamp(rn.y, -1.0, 1.0));
            let lon = atan2(rn.z, rn.x);
            let eqSlot = smoothstep(0.05, 0.12, abs(lat));
            let latTruss = smoothstep(0.964, 0.990, abs(cos(lat * 6.0)));
            let lonFreq = mix(6.0, 12.0, smoothstep(0.95, 0.25, abs(rn.y)));
            let lonTruss = smoothstep(0.962, 0.988, abs(cos(lon * lonFreq)));
            let diagTruss = smoothstep(0.976, 0.995, abs(cos(lon * 6.0 + lat * 6.0))) * eqSlot;
            let diagTruss2 = smoothstep(0.976, 0.995, abs(cos(lon * 6.0 - lat * 6.0))) * eqSlot;
            let tileId = floor(vec2<f32>(lon / TAU * 12.0, lat / PI * 6.0));
            let plateOn = step(openGap + 0.08, hash12(tileId + vec2<f32>(7.3))) * eqSlot;
            let solid = max(max(latTruss, lonTruss * eqSlot), max(max(diagTruss, diagTruss2) * 0.85, plateOn));
            if (solid < 0.42) { continue; }

            let surfN = select(-n, n, side == 0);
            let V = -rd;
            let ndv = clamp(dot(surfN, V), 0.0, 1.0);
            let fres = pow(max(1.0 - ndv, 0.0), 3.2);
            let envSpec = envReflection(reflect(rd, surfN), vec3<f32>(0.26, 0.62, 1.08), vec3<f32>(0.05, 0.10, 0.22));

            let panelSeam = smoothstep(0.90, 0.985, abs(sin(lat * 42.0))) + smoothstep(0.93, 0.99, abs(sin(lon * 48.0)));
            let greeble = step(0.72, noise2(vec2<f32>(lon * 18.0, lat * 26.0)));
            let brushed = noise2(vec2<f32>(lon * 34.0, lat * 110.0));
            let rough = mix(0.20, 0.44, brushed) + clamp(panelSeam * 0.25, 0.0, 0.3);
            let albedo = mix(vec3<f32>(0.028, 0.034, 0.050), vec3<f32>(0.010, 0.013, 0.022), clamp(panelSeam, 0.0, 1.0)) * mix(1.0, 1.35, greeble * 0.35);

            let keyL = normalize(vec3<f32>(0.72, 0.56, 0.42));
            var panelCol = pbrDirect(surfN, V, keyL, vec3<f32>(1.05, 1.18, 1.42) * 1.42, albedo, 0.92, rough);
            panelCol += pbrIBL(surfN, V, albedo, 0.92, rough, envSpec * 0.62, vec3<f32>(0.014, 0.022, 0.042), 1.0 - clamp(panelSeam * 0.38, 0.0, 0.48));

            let ventEdge = smoothstep(0.14, 0.04, abs(abs(lat) - 0.11));
            // Razor-thin gold/cyan power conduits + warm amber radiator micro-fins
            let conduit = smoothstep(0.992, 0.999, max(abs(cos(lat * 6.0)), abs(cos(lon * 6.0)))) * conduitGlow;
            let radFin = smoothstep(0.95, 0.992, abs(sin(lon * 28.0 + lat * 6.0))) * greeble * step(0.55, plateOn);
            let innerBounce = select(0.008, 0.42, side == 1);
            panelCol += coreCol * (innerBounce * 0.36 + ventEdge * 0.46 * select(0.14, 1.0, side == 1) + fres * select(0.08, 0.48, side == 1) + radFin * 0.22);
            panelCol += techCol * conduit * 0.48;
            col = panelCol;
            if (side == 0) { tHit = th; hitFrontShell = true; }
        }
    }

    let rNorm = normalize(vec3<f32>(0.16, 0.97, 0.16));
    let dn = dot(rd, rNorm);
    if (abs(dn) > 1e-4) {
        let rt = -dot(ro, rNorm) / dn;
        if (rt > 0.1 && rt < tHit) {
            let rp = ro + rd * rt;
            let rr = length(rp);
            if (rr > 3.92 && rr < 4.90) {
                let ang = atan2(rp.z, rp.x) - t * 0.18;
                let fineRing = smoothstep(0.03, 0.06, abs(rr - 4.42)) * 1.0;
                let fSeg = fract(ang / TAU * 36.0);
                let seg = smoothstep(0.08, 0.16, fSeg) * smoothstep(0.92, 0.84, fSeg) * (1.0 - step(4.36, rr) * step(rr, 4.48));
                let rail = exp(-abs(rr - 4.00) * 34.0) + exp(-abs(rr - 4.82) * 34.0);
                if (seg > 0.12 || rail > 0.12) {
                    let innerGlow = exp(-(rr - 3.92) * 6.8);
                    let outerRim = smoothstep(4.74, 4.88, rr);
                    let envR = envReflection(reflect(rd, rNorm), vec3<f32>(0.34, 0.72, 1.18), vec3<f32>(0.10, 0.16, 0.30));
                    let rc = vec3<f32>(0.012, 0.016, 0.028) + envR * 0.42 + techCol * (outerRim * 0.85 + rail * 0.42) * conduitGlow + coreCol * innerGlow * 0.62 * fineRing;
                    col = mix(col, rc, clamp(max(seg * 0.92, rail * 0.85), 0.0, 1.0));
                }
            }
        }
    }

    if (!hitFrontShell) {
        let b = length(cross(ro, rd));
        col += coreCol * exp(-max(b - starR, 0.0) * 1.45) * smoothstep(0.0, 1.5, -dot(ro, rd)) * 0.24;
    }
    for (var i = 0; i < 20; i++) {
        let s = 0.8 + f32(i) * 0.72;
        let p = ro + rd * s;
        let dAxis = length(p.xz);
        if (abs(p.y) > 3.1 && dAxis < 0.72) {
            let pulse = 0.6 + 0.4 * sin(abs(p.y) * 3.8 - t * 10.5);
            col += techCol * exp(-dAxis * dAxis * 26.0) * exp(-abs(p.y) * 0.11) * pulse * conduitGlow * 0.34;
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
