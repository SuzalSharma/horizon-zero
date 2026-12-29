// Scene 17: AURORA FJORD — Arctic Glacial Lake & Volumetric Northern Lights (WGSL)

fn mountainH(p: vec2<f32>) -> f32 {
    let ridge = abs(p.x) * 0.24 - 1.2;
    let n = fbm2(p * 0.11) * 4.8 + fbm2(p * 0.28) * 1.6;
    return max(-0.2, ridge + n * smoothstep(3.5, 16.0, abs(p.x)) * 0.92 + smoothstep(22.0, 62.0, -p.y) * n * 0.75);
}

fn evalAurora(ro: vec3<f32>, rd: vec3<f32>, t: f32, intensity: f32, curtainSpeed: f32) -> vec3<f32> {
    if (rd.y < 0.015) { return vec3<f32>(0.0); }
    var acc = vec3<f32>(0.0);
    let cGreen = mix(vec3<f32>(0.08, 1.18, 0.56), vec3<f32>(0.18, 1.05, 0.98), fract(u_seed() * 0.37));
    let cViolet = mix(vec3<f32>(0.78, 0.18, 1.12), vec3<f32>(1.12, 0.28, 0.62), fract(u_seed() * 0.61));
    for (var i = 0; i < 14; i++) {
        let fi = f32(i) / 13.0;
        let planeH = mix(3.2, 11.5, fi);
        let s = planeH / max(rd.y, 0.04);
        if (s > 95.0) { continue; }
        let p = ro + rd * s;
        let wave1 = sin(p.x * 0.14 + t * 0.35 * curtainSpeed + fi * 0.55) * 3.8 + sin(p.z * 0.08 - t * 0.22 * curtainSpeed) * 2.4;
        let ribbonDist1 = abs(p.z + 24.0 - wave1);
        let ribbonDist2 = abs(p.z + 42.0 + sin(p.x * 0.11 - t * 0.28 * curtainSpeed) * 6.5);
        let ray = 0.45 + 0.55 * noise2(vec2<f32>(p.x * 0.52 + t * 0.18 * curtainSpeed, fi * 1.6));
        let d1 = exp(-ribbonDist1 * 0.38) * ray;
        let d2 = exp(-ribbonDist2 * 0.32) * (0.55 + 0.45 * noise2(vec2<f32>(p.x * 0.4 - t * 0.15, fi * 2.2)));
        let c = mix(cGreen, cViolet, smoothstep(0.18, 0.88, fi));
        let vFade = smoothstep(0.0, 0.18, fi) * smoothstep(1.0, 0.32, fi);
        acc += c * (d1 + d2 * 0.72) * vFade * smoothstep(0.015, 0.18, rd.y) * exp(-s * 0.012) * 0.19 * intensity;
    }
    return acc;
}

fn polarSky(ro: vec3<f32>, rd: vec3<f32>, t: f32, intensity: f32, speed: f32) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    var col = mix(vec3<f32>(0.018, 0.042, 0.068), vec3<f32>(0.006, 0.012, 0.032), pow(max(d.y, 0.0), 0.55));
    col += deepSpaceSky(d, u_seed() + 0.73) * smoothstep(0.04, 0.45, d.y) * 0.65;
    col += evalAurora(ro, d, t, intensity, speed);
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let intensity = mix(0.55, 1.65, u_paramA());
    let speed = mix(0.35, 1.6, u_paramB());
    let ripple = mix(0.0, 0.028, u_paramC());

    let ro = vec3<f32>(u_camPos().x * 0.32, max(1.45 + u_camPos().y * 0.25, 0.65), 2.5 + u_camPos().z * 0.25);
    let rd = getCameraRay(ndc);
    var col = polarSky(ro, rd, t, intensity, speed);

    if (rd.y < -0.002) {
        let wt = -ro.y / rd.y;
        let wp = ro + rd * wt;
        let rip = (noise2(wp.xz * 1.4 + vec2<f32>(t * 0.32, -t * 0.18)) - 0.5) * ripple;
        let rip2 = (noise2(wp.xz * 2.8 - vec2<f32>(t * 0.2, t * 0.24)) - 0.5) * ripple * 0.55;
        let wn = normalize(vec3<f32>(rip, 1.0, rip2));
        var reflRd = reflect(rd, wn);
        reflRd.y = max(reflRd.y, 0.005);
        let fres = 0.22 + 0.78 * pow(1.0 - max(dot(wn, -rd), 0.0), 3.6);
        let refl = polarSky(wp, reflRd, t, intensity, speed);
        var mHit = 0.0;
        for (var i = 0; i < 16; i++) {
            let s = 4.0 + f32(i) * 3.8;
            let mp = wp + reflRd * s;
            if (mp.y < mountainH(mp.xz)) { mHit = 1.0; break; }
        }
        col = mix(vec3<f32>(0.004, 0.012, 0.024), mix(refl, vec3<f32>(0.01, 0.022, 0.036), mHit * 0.85), fres);
        col = mix(col, vec3<f32>(0.025, 0.068, 0.088), (1.0 - exp(-wt * 0.016)) * 0.55);
    } else {
        let steps = select(42, 28, u_quality() == 0);
        var s = 4.0;
        var hit = false;
        var p = ro;
        for (var i = 0; i < 44; i++) {
            if (i >= steps) { break; }
            p = ro + rd * s;
            let h = mountainH(p.xz);
            if (p.y < h) { hit = true; break; }
            s += max((p.y - h) * 0.65, 0.85 + s * 0.04);
            if (s > 78.0) { break; }
        }
        if (hit) {
            let e = 0.45;
            let h0 = mountainH(p.xz);
            let n = normalize(vec3<f32>(h0 - mountainH(p.xz + vec2<f32>(e, 0.0)), e * 1.4, h0 - mountainH(p.xz + vec2<f32>(0.0, e))));
            let snow = smoothstep(0.55, 0.82, n.y) * smoothstep(0.8, 3.2, p.y);
            let rock = mix(vec3<f32>(0.022, 0.030, 0.048), vec3<f32>(0.18, 0.34, 0.32), snow * 0.72);
            col = rock * (0.35 + max(n.y, 0.0) * 0.95) * intensity;
            col = mix(col, vec3<f32>(0.02, 0.055, 0.075), 1.0 - exp(-s * 0.018));
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
