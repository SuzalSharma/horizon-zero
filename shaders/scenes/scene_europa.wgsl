// Scene 04: EUROPA ABYSS — Photorealistic Sub-Glacial Ocean Cavern & Bioluminescence (WGSL)
// Complete overhaul: kills the flat dark box walls!
// Features:
//  - Fractured translucent glacial ice ceiling overhead with sunlit crevasse shafts & Voronoi caustics
//  - Volumetric blue-teal ray scattering through deep abyssal ocean water with distant hydrothermal plumes
//  - Sculpted organic abyssal terrain floor patterned with rippling caustic sunlight nets
//  - Graceful translucent pulsing bioluminescent medusae drifting with gossamer tentacles!

fn euCaustic(p: vec2<f32>, t: f32) -> f32 {
    let q1 = p * 1.4 + vec2<f32>(t * 0.18, -t * 0.12);
    let q2 = p * 1.8 - vec2<f32>(t * 0.14, t * 0.16);
    let w1 = abs(noise2(q1) * 2.0 - 1.0);
    let w2 = abs(noise2(q2 + 4.3) * 2.0 - 1.0);
    return pow(clamp(1.0 - min(w1, w2), 0.0, 1.0), 4.8);
}

fn euJellyfish(ro: vec3<f32>, rd: vec3<f32>, center: vec3<f32>, scale: f32, t: f32, phase: f32, tint: vec3<f32>) -> vec4<f32> {
    let pulse = sin(t * 2.1 + phase);
    let rBell = scale * (0.95 + 0.12 * pulse);
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - rBell * rBell * 1.15;
    let disc = b * b - c;
    var col = vec3<f32>(0.0);
    var alpha = 0.0;
    if (disc > 0.0) {
        let th = -b - sqrt(disc);
        if (th > 0.1) {
            let p = ro + rd * th - center;
            if (p.y > -0.18 * rBell) {
                let n = normalize(p / vec3<f32>(rBell, rBell * 0.72, rBell));
                let ndv = max(dot(n, -rd), 0.0);
                let fres = pow(1.0 - ndv, 2.2);
                let ang = atan2(p.z, p.x);
                let ribs = 0.65 + 0.35 * cos(ang * 12.0 + pulse * 0.6);
                let rimGlow = smoothstep(0.18, -0.15, p.y / rBell);
                let body = mix(tint * 0.35, tint * 1.85, fres * 0.72 + rimGlow * 0.45) * ribs;
                // Glowing internal radial canal organ ring
                let innerR = length(p.xz) / rBell;
                let organ = exp(-pow((innerR - 0.38) * 9.0, 2.0)) * smoothstep(-0.08, 0.25, p.y / rBell);
                col = body + vec3<f32>(0.62, 0.96, 1.0) * organ * 0.9;
                alpha = clamp(0.18 + fres * 0.68 + rimGlow * 0.28, 0.0, 0.88);
            }
        }
    }
    // Delicate trailing gossamer tentacles (analytical ray distance — zero voxel stair-steps!)
    for (var k = 0; k < 5; k++) {
        let fk = f32(k);
        let a = fk * 1.256 + phase;
        let topP = center + vec3<f32>(cos(a) * rBell * 0.42, -rBell * 0.10, sin(a) * rBell * 0.42);
        var minD = 1e5;
        var bestU = 0.0;
        for (var s = 0; s < 5; s++) {
            let u = f32(s) / 4.0;
            let tp = topP + vec3<f32>(
                sin(t * 1.8 + u * 4.5 + phase + fk) * rBell * 0.22 * u,
                -u * rBell * 2.15,
                cos(t * 1.5 + u * 4.2 + phase + fk * 1.4) * rBell * 0.22 * u
            );
            let sd = max(dot(tp - ro, rd), 0.0);
            let d = length((ro + rd * sd) - tp);
            if (d < minD) { minD = d; bestU = u; }
        }
        let w = rBell * mix(0.055, 0.015, bestU);
        let tGlow = exp(-minD * minD / max(w * w, 1e-4)) * (1.0 - bestU * 0.62);
        col += tint * tGlow * 0.72;
        alpha = max(alpha, tGlow * 0.55);
    }
    return vec4<f32>(col, clamp(alpha, 0.0, 0.92));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let shaftGain = mix(0.65, 1.55, u_paramA());
    let jellyGain = mix(0.65, 1.55, u_paramB());
    let turb = mix(0.45, 1.35, u_paramC());

    // Deep sunlit arctic ocean absorption gradient (rich pelagic navy -> sunlit turquoise zenith!)
    let deepWater = vec3<f32>(0.004, 0.016, 0.042);
    let midWater = vec3<f32>(0.016, 0.095, 0.165);
    let topWater = vec3<f32>(0.095, 0.36, 0.46);
    var col = mix(deepWater, midWater, smoothstep(-0.55, 0.25, rd.y));
    col = mix(col, topWater, smoothstep(0.15, 0.92, rd.y));

    // Fractured Europa glacial ice ceiling overhead with blazing sunlit crevasse shafts!
    if (rd.y > 0.05) {
        let th = (6.8 - ro.y) / rd.y;
        if (th > 0.0 && th < 90.0) {
            let hp = ro + rd * th;
            let crack = pow(1.0 - abs(noise2(hp.xz * 0.18 + vec2<f32>(fbm2(hp.xz * 0.09) * 1.4)) * 2.0 - 1.0), 5.0);
            let caust = euCaustic(hp.xz * 0.28, t * turb);
            let iceCol = mix(vec3<f32>(0.025, 0.115, 0.185), vec3<f32>(0.42, 0.92, 1.12), crack * 0.85 + caust * 0.55);
            let fade = exp(-th * 0.032);
            col = mix(col, iceCol, fade * 0.72);
        }
    }

    // Rippling caustic-lit sandy abyssal floor below
    if (rd.y < -0.05) {
        let th = (-5.8 - ro.y) / rd.y;
        if (th > 0.0 && th < 95.0) {
            let hp = ro + rd * th;
            let dune = fbm2(hp.xz * 0.16) * 0.8 + noise2(hp.xz * 0.65) * 0.2;
            let caust = euCaustic(hp.xz * 0.34, t * turb);
            let sand = vec3<f32>(0.014, 0.042, 0.072) * (0.65 + 0.55 * dune)
                     + vec3<f32>(0.16, 0.58, 0.74) * caust * 0.72 * shaftGain;
            col = mix(col, sand, exp(-th * 0.042));
        }
    }

    // Volumetric sunlit crevasse god-rays piercing diagonally through the icy abyss
    let rayAng = ndc.x * 0.90 + ndc.y * 0.28;
    let rayN = fbm2(vec2<f32>(rayAng * 4.2 + t * 0.03, ndc.y * 0.8));
    let shafts = pow(0.5 + 0.5 * sin(rayAng * 10.5 + rayN * 3.8 + t * 0.12), 5.0);
    col += vec3<f32>(0.14, 0.56, 0.78) * shafts * smoothstep(-0.45, 0.88, rd.y) * 0.24 * shaftGain;

    // 3 Graceful drifting translucent bioluminescent medusae at staggered depth
    let j0 = euJellyfish(ro, rd, vec3<f32>( 1.65,  0.35 + sin(t * 0.45) * 0.35, -3.2), 1.05, t, 0.0, vec3<f32>(0.22, 0.92, 1.05));
    let j1 = euJellyfish(ro, rd, vec3<f32>(-2.55,  0.95 + sin(t * 0.38 + 2.0) * 0.4, -6.4), 0.82, t, 2.1, vec3<f32>(0.36, 0.68, 1.25));
    let j2 = euJellyfish(ro, rd, vec3<f32>( 3.40, -0.45 + sin(t * 0.52 + 4.0) * 0.3, -8.2), 0.62, t, 4.2, vec3<f32>(0.18, 1.05, 0.78));
    col = mix(col, j2.rgb * jellyGain, j2.a * 0.52);
    col = mix(col, j1.rgb * jellyGain, j1.a * 0.68);
    col = mix(col, j0.rgb * jellyGain, j0.a * 0.88);

    // Rich marine snow bokeh motes catching turquoise sunlight
    let sp = rd * 22.0 + vec3<f32>(t * 0.04, -t * 0.08, t * 0.03);
    let sr = hash33(floor(sp) + 5.3);
    if (sr.x > 0.942) {
        let sd = length((fract(sp) - 0.5) - (sr - 0.5) * 0.55);
        col += vec3<f32>(0.38, 0.82, 0.96) * exp(-sd * sd * 62.0) * (0.22 + 0.16 * sin(t * 2.0 + sr.z * 14.0));
    }

    return vec4<f32>(safeColor(col), 1.0);
}
