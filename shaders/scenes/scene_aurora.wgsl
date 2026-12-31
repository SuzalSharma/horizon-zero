// Scene 17: AURORA FJORD — Photorealistic Lofoten Arctic Night Edition (WGSL)
// Fixed framing: craggy snow-laced Lofoten peaks stay low (bottom ~22% of frame) so sweeping
// field-aligned emerald/violet aurora borealis curtains dominate the polar night sky and mirror
// cleanly across an obsidian wind-rippled fjord lined with warm Norwegian shoreline cabins!

fn auRidged(p: vec2<f32>) -> f32 {
    let n = 1.0 - abs(noise2(p) * 2.0 - 1.0);
    return n * n;
}

fn auPeakH(x: f32, seedOff: f32, rugged: f32) -> f32 {
    let r1 = auRidged(vec2<f32>(x * 1.15 + seedOff, seedOff * 0.5));
    let r2 = auRidged(vec2<f32>(x * 2.65 - seedOff * 0.3, 2.7 + seedOff));
    let r3 = auRidged(vec2<f32>(x * 5.80 + 1.4, 5.1));
    // Natural low fjord amphitheater: tall jagged horns left & right, wide central channel open to the aurora!
    let hLx = (x + 0.72) * 1.95;
    let hRx = (x - 0.76) * 1.85;
    let hornL = exp(-(hLx * hLx)) * 0.145;
    let hornR = exp(-(hRx * hRx)) * 0.132;
    let midLow = 0.024 + 0.028 * smoothstep(0.18, 0.95, abs(x));
    let peaks = r1 * 0.52 + r2 * 0.30 + r3 * 0.18;
    return (midLow + (hornL + hornR) * (0.42 + 0.95 * peaks)) * rugged;
}

// Physically inspired altitude-colored aurora borealis ribbons with crisp geomagnetic ray striations!
fn auEvalAurora(rd: vec3<f32>, t: f32, speed: f32, power: f32) -> vec3<f32> {
    if (rd.y < 0.025) { return vec3<f32>(0.0); }
    var sum = vec3<f32>(0.0);
    let q = u_quality();
    let layers = select(select(16, 12, q == 2), 9, q <= 1);
    for (var i = 0; i < 16; i++) {
        if (i >= layers) { break; }
        let alt = f32(i) / max(f32(layers - 1), 1.0);
        // Project ray onto curved upper-atmosphere altitude shell (100 km -> 280 km)
        let shellY = 0.52 + alt * 0.78;
        let p = rd.xz * (shellY / max(rd.y + 0.11, 0.11));

        let flow = fbm2(p * 0.38 + vec2<f32>(t * 0.028 * speed, -t * 0.018 * speed));
        let warp = fbm2(p * 0.72 + vec2<f32>(flow * 1.8 - t * 0.016 * speed, flow * 0.9));

        // Two distinct sinuous ribbons with crisp starry sky visible BETWEEN them!
        let py = abs(p.y);
        let c1 = py - 1.38 - sin(p.x * 0.56 + flow * 2.5 + t * 0.08 * speed) * 0.55 - (warp - 0.5) * 0.52;
        let c2 = py - 2.65 + cos(p.x * 0.48 - flow * 2.2 - t * 0.06 * speed) * 0.58 + (warp - 0.5) * 0.48;
        let rib1 = exp(-(c1 * c1) * 11.5);
        let rib2 = exp(-(c2 * c2) * 10.5) * 0.65;

        // Sharp vertical magnetic field-aligned curtain rays (the signature photograph look!)
        let rayCoord = p.x * 6.8 + warp * 4.2 + sin(py * 1.4 + t * 0.06 * speed) * 0.6;
        let rayNoise = noise2(vec2<f32>(rayCoord * 2.8, t * 0.14 * speed + alt * 0.25));
        let rayFine = noise2(vec2<f32>(rayCoord * 8.4, t * 0.18 * speed));
        let rays = 0.28 + 0.72 * pow(max(rayNoise * 0.62 + rayFine * 0.38, 0.0), 1.85);

        // Authentic O(¹S) 557.7nm bright green base -> cyan -> N₂⁺/O(¹D) 630nm violet-crimson top!
        let sharpBottom = smoothstep(0.0, 0.10, alt);
        let altFade = sharpBottom * exp(-alt * 2.35);
        let colLow = vec3<f32>(0.06, 1.32, 0.52);
        let colMid = vec3<f32>(0.08, 0.80, 0.88);
        let colTop = vec3<f32>(0.78, 0.18, 0.96);
        let bandCol = mix(mix(colLow, colMid, smoothstep(0.08, 0.48, alt)), colTop, smoothstep(0.42, 0.88, alt));

        sum += bandCol * (rib1 + rib2) * rays * altFade * (1.85 / f32(layers));
    }
    return sum * smoothstep(0.03, 0.16, rd.y) * smoothstep(0.96, 0.45, rd.y) * power;
}

fn auSkyAndPeaks(rd: vec3<f32>, t: f32, speed: f32, power: f32, isRefl: bool) -> vec3<f32> {
    let skyBase = mix(vec3<f32>(0.012, 0.028, 0.048), vec3<f32>(0.002, 0.005, 0.014), smoothstep(0.0, 0.62, max(rd.y, 0.0)));
    var col = skyBase + deepSpaceSky(rd, u_seed() + 0.89) * select(0.45, 0.82, !isRefl);

    let aur = auEvalAurora(rd, t, speed, power);
    col += aur;

    // Distant hazy blue-slate alpine range framing the open fjord gap
    let hBack = auPeakH(rd.x * 1.15 + 0.14, 3.7, 0.72);
    if (rd.y < hBack && rd.y >= -0.02) {
        let cragB = fbm2(vec2<f32>(rd.x * 16.0, rd.y * 28.0));
        let snowB = smoothstep(0.46, 0.84, cragB * 0.55 + (rd.y / max(hBack, 0.04)) * 0.52);
        let rockB = vec3<f32>(0.007, 0.012, 0.022);
        let iceB = vec3<f32>(0.038, 0.072, 0.088);
        col = mix(rockB, iceB, snowB * 0.68);
    }

    // Foreground sharp obsidian Lofoten horns with delicate snow ridges & glowing cabin dots
    let hFront = auPeakH(rd.x * 1.08 - 0.05, 11.2, 1.05);
    if (rd.y < hFront && rd.y >= -0.02) {
        let crag = auRidged(vec2<f32>(rd.x * 26.0, rd.y * 34.0));
        let gully = fbm2(vec2<f32>(rd.x * 14.0 + crag * 0.45, rd.y * 22.0));
        let snowM = smoothstep(0.56, 0.84, gully * 0.62 + (rd.y / max(hFront, 0.04)) * 0.44);
        let rim = exp(-max(hFront - rd.y, 0.0) * 110.0);

        let darkBasalt = vec3<f32>(0.003, 0.005, 0.009) * (0.65 + 0.55 * crag);
        let moonSnow = vec3<f32>(0.038, 0.076, 0.088) + vec3<f32>(0.018, 0.062, 0.042) * clamp(power, 0.4, 1.4);
        col = mix(darkBasalt, moonSnow, snowM * 0.58) + vec3<f32>(0.08, 0.44, 0.28) * rim * 0.16 * power;

        // Warm golden Rorbu cabin windows twinkling softly right along the dark fjord shoreline
        if (rd.y < 0.014 && rd.y > 0.001 && abs(rd.x) > 0.24) {
            let cx = floor(rd.x * 52.0);
            let cr = hash12(vec2<f32>(cx, 7.1));
            if (cr > 0.82) {
                let lx = fract(rd.x * 52.0) - 0.5;
                let ly = (rd.y - 0.0065) * 180.0;
                col += vec3<f32>(1.85, 0.96, 0.34) * exp(-(lx * lx * 95.0 + ly * ly * 2.5)) * 1.15;
            }
        }
    }
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let ro = u_camPos();
    let t = u_worldTime();

    let power = mix(0.75, 1.55, u_paramA());
    let speed = mix(0.35, 1.65, u_paramB());
    let rippleAmt = mix(0.006, 0.028, u_paramC());

    var col = vec3<f32>(0.0);
    if (rd.y >= 0.0) {
        col = auSkyAndPeaks(rd, t, speed, power, false);
    } else {
        // Obsidian arctic fjord mirror faithfully reflecting aurora curtains & snow-capped peaks!
        let dist = clamp(-2.0 / min(rd.y, -0.012), 0.5, 120.0);
        let wp = ro.xz + rd.xz * dist;
        let n1 = noise2(wp * 1.15 + vec2<f32>(t * 0.22, -t * 0.14)) - 0.5;
        let n2 = noise2(wp * 3.4 - vec2<f32>(t * 0.16, t * 0.20)) - 0.5;
        let wn = normalize(vec3<f32>((n1 + n2 * 0.45) * rippleAmt, 1.0, (n1 * 0.7 - n2 * 0.40) * rippleAmt));
        let rdir = reflect(rd, wn);
        let safeR = vec3<f32>(rdir.x, abs(rdir.y), rdir.z);
        let refl = auSkyAndPeaks(safeR, t, speed, power, true);
        let fres = pow(max(1.0 - max(dot(wn, -rd), 0.0), 0.0), 3.0);
        let deep = vec3<f32>(0.002, 0.007, 0.014);
        col = mix(deep, refl * 0.84, 0.34 + 0.62 * fres);
        // Subtle shoreline mist right on the horizon seam
        col = mix(col, vec3<f32>(0.012, 0.036, 0.048), exp(rd.y * 34.0) * 0.36);
    }

    return vec4<f32>(safeColor(col), 1.0);
}
