// Scene 11: EVENT RING — Curved Orbital Megastructure Ringworld (WGSL)

fn ringSurfaceColor(uv: vec2<f32>, t: f32, cloudAmt: f32, seedOff: f32) -> vec3<f32> {
    let edge = abs(uv.y);
    if (edge > 1.0) { return vec3<f32>(0.0); }
    let p = vec2<f32>(uv.x * 4.5, uv.y * 3.8 + seedOff * 2.1);
    let cont = fbm2(p);
    let detail = fbm2(p * 3.4 + vec2<f32>(4.2, 1.7));
    let elev = cont * 0.72 + detail * 0.34;
    let ocean = mix(vec3<f32>(0.015, 0.085, 0.24), vec3<f32>(0.03, 0.24, 0.44), smoothstep(0.2, 0.52, elev));
    var land = mix(vec3<f32>(0.08, 0.30, 0.14), vec3<f32>(0.32, 0.36, 0.20), smoothstep(0.55, 0.74, elev));
    land = mix(land, vec3<f32>(0.68, 0.66, 0.64), smoothstep(0.76, 0.90, elev));
    var col = mix(ocean, land, smoothstep(0.49, 0.53, elev));
    let coast = smoothstep(0.47, 0.52, elev) * (1.0 - smoothstep(0.52, 0.58, elev));
    let city = pow(max(noise2(p * 26.0), 0.0), 5.0) * coast;
    col += vec3<f32>(1.15, 0.78, 0.34) * city * 0.95;
    let cloud = smoothstep(mix(0.72, 0.38, cloudAmt), 0.90, fbm2(p * 1.45 + vec2<f32>(t * 0.08, 0.0)));
    col = mix(col, vec3<f32>(0.86, 0.90, 0.96), cloud * 0.72);
    let rim = smoothstep(0.88, 0.97, edge);
    col = mix(col, vec3<f32>(0.58, 0.66, 0.78), rim);
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let ringSpin = mix(0.04, 0.38, u_paramA());
    let cloudAmt = clamp(u_paramB(), 0.1, 0.95);
    let sunPhase = mix(0.0, TAU, u_paramC()) + t * 0.08;

    let R = 8.2;
    let W = 1.65;
    let ro = vec3<f32>(u_camPos().x * 0.42, clamp(u_camPos().y * 0.35 - 1.8, -5.8, 3.5), u_camPos().z * 0.42);
    let rd = getCameraRay(ndc);
    var col = deepSpaceSky(rd, u_seed() + 0.29) * 0.95;

    let sunPos = vec3<f32>(cos(sunPhase) * 2.1, 0.55 + sin(sunPhase * 0.5) * 0.4, sin(sunPhase) * 2.1);
    let toSun = normalize(sunPos - ro);
    let sDot = max(dot(rd, toSun), 0.0);
    col += vec3<f32>(1.15, 0.88, 0.54) * pow(sDot, 16.0) * 0.35;
    col += vec3<f32>(2.2, 1.85, 1.35) * smoothstep(0.996, 0.999, sDot) * 1.9;

    let a = rd.x * rd.x + rd.y * rd.y;
    let b = 2.0 * (ro.x * rd.x + ro.y * rd.y);
    let c = ro.x * ro.x + ro.y * ro.y - R * R;
    let disc = b * b - 4.0 * a * c;

    var tBest = 1e6;
    var hitInner = false;
    var hitOuter = false;
    var hitP = vec3<f32>(0.0);

    if (disc >= 0.0 && a > 1e-5) {
        let sq = sqrt(disc);
        for (var k = 0; k < 2; k++) {
            let th = select((-b + sq) / (2.0 * a), (-b - sq) / (2.0 * a), k == 0);
            if (th > 0.08 && th < tBest) {
                let p = ro + rd * th;
                if (abs(p.z) <= W) {
                    tBest = th;
                    hitP = p;
                    hitInner = (dot(rd, normalize(vec3<f32>(p.x, p.y, 0.0))) > 0.0);
                    hitOuter = !hitInner;
                }
            }
        }
    }

    if (!hitInner && !hitOuter) {
        let cAtm = ro.x * ro.x + ro.y * ro.y - (R + 0.32) * (R + 0.32);
        let dAtm = b * b - 4.0 * a * cAtm;
        if (dAtm > 0.0 && a > 1e-5) {
            let ta = (-b + sqrt(dAtm)) / (2.0 * a);
            if (ta > 0.08) {
                let ap = ro + rd * ta;
                if (abs(ap.z) < W * 1.12) { col += vec3<f32>(0.24, 0.68, 1.15) * 0.16; }
            }
        }
    }

    if (hitInner || hitOuter) {
        var n = normalize(vec3<f32>(hitP.x, hitP.y, 0.0));
        if (hitInner) { n = -n; }
        let lDir = normalize(sunPos - hitP);
        let ndl = max(dot(n, lDir), 0.0);
        let ang = atan2(hitP.y, hitP.x) + t * ringSpin;
        let v = hitP.z / W;
        if (hitInner) {
            let surf = ringSurfaceColor(vec2<f32>(ang, v), t, cloudAmt, u_seed());
            let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 2.8);
            let day = smoothstep(-0.08, 0.25, dot(n, lDir));
            let nightGlow = vec3<f32>(0.06, 0.12, 0.22) * 0.28 + surf * 0.09;
            col = mix(nightGlow, surf * (0.14 + ndl * 1.18), day);
            col += vec3<f32>(0.28, 0.72, 1.18) * fres * (0.25 + 0.65 * day);
            let halfV = normalize(lDir - rd);
            let spec = pow(max(dot(n, halfV), 0.0), 48.0) * day;
            col += vec3<f32>(1.15, 0.92, 0.65) * spec * 0.42;
        } else {
            let rib = 0.55 + 0.45 * sin(ang * 48.0);
            let panel = step(0.84, fract(v * 9.0));
            let litWin = step(0.76, hash12(floor(vec2<f32>(ang * 55.0, v * 28.0))));
            col = vec3<f32>(0.11, 0.14, 0.20) * rib * (0.16 + ndl * 0.95);
            col += vec3<f32>(0.32, 0.85, 1.25) * (panel * 0.35 + litWin * 0.55);
        }
        let fog = 1.0 - exp(-tBest * 0.018);
        col = mix(col, vec3<f32>(0.04, 0.10, 0.22), fog * 0.35);
    }
    return vec4<f32>(safeColor(col), 1.0);
}
