// Scene 10: CHRONOS ORRERY — Horology Brass Astrolabe & Gemstone Planets (WGSL)

fn sdGearRing(p: vec3<f32>, R: f32, thickness: f32, width: f32, teeth: f32, rotAngle: f32) -> f32 {
    let ang = atan2(p.z, p.x) + rotAngle;
    let tooth = 0.062 * smoothstep(-0.42, 0.42, sin(ang * teeth));
    let rad = length(p.xz) - R;
    let q = vec2<f32>(abs(rad) - width * 0.5 - tooth * 0.5, abs(p.y) - thickness * 0.5);
    return length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0) - 0.024;
}

fn mapOrrery(p: vec3<f32>, t: f32, speed: f32, tilt: f32) -> vec2<f32> {
    var res = vec2<f32>(length(p) - 0.68 - 0.03 * sin(t * 4.0), 2.0);

    var p1 = p;
    let p1xy = rot2(tilt * 0.7 + t * 0.22 * speed) * p1.xy; p1.x = p1xy.x; p1.y = p1xy.y;
    let p1yz = rot2(0.32) * p1.yz; p1.y = p1yz.x; p1.z = p1yz.y;
    let r1 = sdGearRing(p1, 2.2, 0.14, 0.18, 24.0, t * 0.35 * speed);
    if (r1 < res.x) { res = vec2<f32>(r1, 0.0); }

    var p2 = p;
    let p2yz = rot2(-0.58 + t * 0.18 * speed) * p2.yz; p2.y = p2yz.x; p2.z = p2yz.y;
    let p2xz = rot2(t * 0.28 * speed) * p2.xz; p2.x = p2xz.x; p2.z = p2xz.y;
    let r2 = sdGearRing(p2, 3.05, 0.16, 0.22, 36.0, -t * 0.24 * speed);
    if (r2 < res.x) { res = vec2<f32>(r2, 0.0); }

    var p3 = p;
    let p3xy = rot2(0.45 - t * 0.10 * speed) * p3.xy; p3.x = p3xy.x; p3.y = p3xy.y;
    let r3 = sdGearRing(p3, 4.15, 0.18, 0.26, 48.0, t * 0.15 * speed);
    if (r3 < res.x) { res = vec2<f32>(r3, 1.0); }

    var p4 = p;
    let p4yz = rot2(1.18) * p4.yz; p4.y = p4yz.x; p4.z = p4yz.y;
    let r4 = sdTorus(p4, vec2<f32>(4.75, 0.095));
    if (r4 < res.x) { res = vec2<f32>(r4, 0.0); }

    let dAxle = max(length(p.xz) - 0.075, abs(p.y) - 4.78);
    if (dAxle < res.x) { res = vec2<f32>(dAxle, 1.0); }

    let w1 = vec3<f32>(cos(t * 1.15 * speed) * 1.55, sin(t * 1.15 * speed) * 0.22, sin(t * 1.15 * speed) * 1.55);
    let dw1 = length(p - w1) - 0.24;
    if (dw1 < res.x) { res = vec2<f32>(dw1, 3.0); }

    let w2 = vec3<f32>(cos(-t * 0.72 * speed + 1.8) * 2.62, sin(t * 0.5) * 0.45, sin(-t * 0.72 * speed + 1.8) * 2.62);
    let dw2 = length(p - w2) - 0.34;
    if (dw2 < res.x) { res = vec2<f32>(dw2, 4.0); }

    let w3 = vec3<f32>(cos(t * 0.44 * speed + 4.1) * 3.62, -0.35 + cos(t * 0.35) * 0.25, sin(t * 0.44 * speed + 4.1) * 3.62);
    let dw3 = length(p - w3) - 0.30;
    let dw3Ring = max(abs(length((p - w3).xz) - 0.56) - 0.048, abs((p - w3).y) - 0.02);
    if (dw3 < res.x) { res = vec2<f32>(dw3, 5.0); }
    if (dw3Ring < res.x) { res = vec2<f32>(dw3Ring, 0.0); }

    let dTracks = min(min(sdTorus(p, vec2<f32>(1.55, 0.024)), sdTorus(p, vec2<f32>(2.62, 0.026))), sdTorus(p, vec2<f32>(3.62, 0.028)));
    if (dTracks < res.x) { res = vec2<f32>(dTracks, 0.0); }
    return res;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let speed = mix(0.25, 1.85, u_paramA());
    let brassHeat = mix(0.75, 1.35, u_paramB());
    let tilt = mix(0.0, 1.2, u_paramC());

    var bg = mix(vec3<f32>(0.002, 0.003, 0.008), vec3<f32>(0.010, 0.008, 0.020), smoothstep(-0.6, 0.7, rd.y));
    bg += deepSpaceSky(rd, u_seed() + 0.51) * 0.45;
    let bC = length(cross(ro, rd));
    bg += vec3<f32>(1.15, 0.68, 0.22) * exp(-bC * 1.15) * 0.22;

    let q = u_quality();
    let maxSteps = select(select(96, 74, q == 1), 54, q == 0);
    var dist = 0.0;
    var matId = 0.0;
    var hit = false;
    var p = ro;
    var glow = vec3<f32>(0.0);

    for (var i = 0; i < 100; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        let m = mapOrrery(p, t, speed, tilt);
        glow += vec3<f32>(1.45, 0.84, 0.28) * exp(-length(p) * 2.2) * 0.014 * (0.9 + 0.2 * u_audioBass());
        if (m.x < 0.004 * (1.0 + dist * 0.045)) { hit = true; matId = m.y; break; }
        dist += max(m.x * 0.86, 0.012);
        if (dist > 26.0) { break; }
    }

    var col = bg;
    if (hit) {
        let e = 0.006;
        let d0 = mapOrrery(p, t, speed, tilt).x;
        let n = normalize(vec3<f32>(
            mapOrrery(p + vec3<f32>(e, 0.0, 0.0), t, speed, tilt).x - d0,
            mapOrrery(p + vec3<f32>(0.0, e, 0.0), t, speed, tilt).x - d0,
            mapOrrery(p + vec3<f32>(0.0, 0.0, e), t, speed, tilt).x - d0
        ) + vec3<f32>(1e-6));

        var ao = 0.0;
        var wAO = 1.0;
        for (var j = 1; j <= 4; j++) {
            let h = 0.065 * f32(j);
            ao += (h - mapOrrery(p + n * h, t, speed, tilt).x) * wAO;
            wAO *= 0.62;
        }
        ao = clamp(1.0 - ao * 2.1, 0.16, 1.0);

        let lSun = normalize(-p + vec3<f32>(1e-6));
        let d2 = max(dot(p, p), 0.75);
        let sunCol = vec3<f32>(4.8, 2.9, 1.25) / d2;
        let lKey = normalize(vec3<f32>(0.62, 0.74, 0.42));
        let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);
        let env = envReflection(reflect(rd, n), vec3<f32>(1.55, 1.08, 0.50), vec3<f32>(0.38, 0.76, 1.35));

        if (matId == 2.0) {
            var sn = n;
            let sr = rot2(t * 0.14) * sn.xz;
            sn.x = sr.x; sn.z = sr.y;
            col = solarPhotosphere(sn, t * 1.4, 1.1) * mix(vec3<f32>(0.65, 0.25, 0.08), vec3<f32>(1.25, 1.05, 0.88), pow(max(dot(n, -rd), 0.0), 0.55));
            col += vec3<f32>(1.8, 0.52, 0.10) * fres * 1.25;
        } else if (matId == 0.0) {
            let engrave = 0.78 + 0.22 * sin(atan2(p.z, p.x) * 72.0 + p.y * 18.0);
            let brass = vec3<f32>(0.94, 0.66, 0.26) * brassHeat * engrave;
            let rough = mix(0.18, 0.34, noise2(vec2<f32>(atan2(p.z, p.x) * 18.0, p.y * 20.0)));
            col = pbrDirect(n, -rd, lSun, sunCol * 2.1, brass, 0.96, rough) * ao;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(1.2, 1.3, 1.5), brass, 0.96, rough) * ao;
            col += pbrIBL(n, -rd, brass, 0.96, rough, env * 0.86, vec3<f32>(0.03), ao);
        } else if (matId == 1.0) {
            let steel = vec3<f32>(0.26, 0.32, 0.44);
            let rough = 0.28;
            col = pbrDirect(n, -rd, lSun, sunCol * 1.8, steel, 0.92, rough) * ao;
            col += pbrDirect(n, -rd, lKey, vec3<f32>(1.1, 1.25, 1.5), steel, 0.92, rough) * ao;
            col += pbrIBL(n, -rd, steel, 0.92, rough, env * 0.78, vec3<f32>(0.02), ao);
        } else {
            let wuv = equirectUV(n);
            let pAlb = select(
                select(textureSampleLevel(t_saturn, s_tex, wuv, 0.0).rgb, textureSampleLevel(t_mars, s_tex, wuv, 0.0).rgb, matId == 4.0),
                textureSampleLevel(t_earth_day, s_tex, wuv, 0.0).rgb,
                matId == 3.0
            ) * 1.22;
            col = pbrDirect(n, -rd, lSun, sunCol * 2.4, pAlb, 0.04, 0.28) * ao;
            col += pbrIBL(n, -rd, pAlb, 0.04, 0.28, env * 0.35, pAlb * 0.14, ao);
            col += vec3<f32>(0.24, 0.62, 1.35) * fres * step(matId, 3.5) * 0.55;
        }
        col = mix(col, bg, 1.0 - exp(-dist * 0.022));
    }
    return vec4<f32>(safeColor(col + glow), 1.0);
}
