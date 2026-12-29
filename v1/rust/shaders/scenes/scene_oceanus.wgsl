// Scene 08: OCEANUS — Deep Twilight Alien Ocean, Gerstner Waves & Ringed Gas Giant (WGSL)
// Matched waveHeight across march & normal to eliminate foreground wave-layer seam!

fn seaOctave(uv_in: vec2<f32>, choppy: f32) -> f32 {
    let uv = uv_in + (noise2(uv_in) * 2.0 - 1.0);
    var wv = 1.0 - abs(sin(uv));
    let swv = abs(cos(uv));
    wv = mix(wv, swv, wv);
    return pow(max(1.0 - pow(max(wv.x * wv.y, 0.0), 0.65), 0.0), choppy);
}

fn waveHeight(p: vec2<f32>, t: f32, energy: f32, octaves: i32) -> f32 {
    var freq = 0.21;
    var amp = 0.60 * energy;
    var choppy = 2.65;
    // Slight diagonal wind rotation + asymmetric domain offset eliminates bottom-center mirror seam!
    var uv = rot2(0.31) * (p * vec2<f32>(0.88, 1.04) + vec2<f32>(7.3, -4.1));
    var h = 0.0;
    let octM = mat2x2<f32>(1.62, 1.18, -1.18, 1.62);
    for (var i = 0; i < 4; i++) {
        if (i >= octaves) { break; }
        let d = seaOctave((uv + vec2<f32>(t * 0.44, -t * 0.14)) * freq, choppy)
              + seaOctave((uv - vec2<f32>(t * 0.31, t * 0.22) + vec2<f32>(3.7, 5.2)) * freq, choppy);
        h += d * amp;
        uv = octM * uv + vec2<f32>(1.9, -2.3);
        freq *= 1.89;
        amp *= 0.28;
        choppy = mix(choppy, 1.0, 0.22);
    }
    return h * 0.72;
}

fn oceanSky(rd: vec3<f32>, sunDir: vec3<f32>, t: f32, cloudDens: f32) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let elev = max(d.y, 0.0);
    // Rich cinematic twilight palette: deep cobalt-indigo -> dusty violet-magenta -> fiery apricot horizon
    let zenith = mix(vec3<f32>(0.008, 0.022, 0.088), vec3<f32>(0.020, 0.012, 0.072), fract(u_seed() * 0.29));
    let midSky = vec3<f32>(0.18, 0.10, 0.26);
    let horizon = mix(vec3<f32>(0.96, 0.34, 0.12), vec3<f32>(0.36, 0.50, 0.78), smoothstep(0.08, 0.55, sunDir.y));
    var sky = mix(horizon, midSky, smoothstep(0.0, 0.20, elev));
    sky = mix(sky, zenith, smoothstep(0.14, 0.68, elev));

    let sDot = max(dot(d, sunDir), 0.0);
    sky += vec3<f32>(1.45, 0.62, 0.20) * pow(sDot, 12.0) * 0.34;
    sky += vec3<f32>(2.8, 1.85, 1.15) * smoothstep(0.9978, 0.9994, sDot) * 1.9;

    let sun2 = normalize(vec3<f32>(0.56, 0.13, -1.0));
    let s2 = max(dot(d, sun2), 0.0);
    sky += vec3<f32>(0.36, 0.78, 1.42) * (pow(s2, 34.0) * 0.20 + smoothstep(0.9986, 0.9996, s2) * 1.35);

    // Upper-zenith crisp twilight stars poking through thin atmosphere
    sky += deepSpaceSky(d, u_seed() + 0.19) * smoothstep(0.24, 0.72, elev) * 0.32;

    let gDir = normalize(vec3<f32>(-0.08, 0.145, -1.0));
    let gPos = gDir * 12.0;
    let gR = 1.48;
    let b = dot(gPos, d);
    let disc = b * b - (dot(gPos, gPos) - gR * gR);
    var hitG = 1e6;
    if (disc > 0.0 && b > 0.0 && d.y > -0.02) {
        hitG = b - sqrt(disc);
        let gp = d * hitG;
        let gn = normalize(gp - gPos);
        let band = 0.5 + 0.5 * sin(gn.y * 18.0 + fbm3Fast(gn * 3.4) * 2.4);
        let lit = max(dot(gn, sunDir), 0.0);
        let rim = pow(max(1.0 - max(dot(gn, -d), 0.0), 0.0), 3.4);
        var pCol = mix(vec3<f32>(0.28, 0.22, 0.40), vec3<f32>(0.78, 0.52, 0.32), band) * (0.05 + lit * 0.92);
        pCol += vec3<f32>(0.95, 0.64, 0.42) * rim * lit * 0.55;
        let edgeAA = smoothstep(0.0, 0.08, disc / (gR * gR));
        let atmBlend = smoothstep(0.04, 0.28, d.y);
        sky = mix(sky, mix(sky, pCol, 0.32 + 0.68 * atmBlend), smoothstep(-0.02, 0.05, d.y) * 0.90 * edgeAA);
    }
    let rn = normalize(vec3<f32>(0.24, 0.94, 0.22));
    let dn = dot(d, rn);
    if (abs(dn) > 1e-4 && d.y > 0.01) {
        let rt = dot(gPos, rn) / dn;
        if (rt > 0.0 && rt < hitG) {
            let rRel = d * rt - gPos;
            let rr = length(rRel);
            if (rr > 1.95 && rr < 3.45) {
                let rb = 0.5 + 0.5 * sin(rr * 22.0);
                let cassini = 1.0 - 0.86 * smoothstep(2.68, 2.75, rr) * (1.0 - smoothstep(2.86, 2.94, rr));
                let sDist = length(cross(rRel, sunDir));
                let inShadow = select(0.0, smoothstep(gR * 1.03, gR * 0.88, sDist), dot(rRel, sunDir) < 0.0);
                let a = smoothstep(1.95, 2.15, rr) * smoothstep(3.45, 3.15, rr) * (0.28 + 0.58 * rb) * cassini;
                let rCol = mix(horizon, vec3<f32>(0.95, 0.78, 0.62), 0.45) * mix(1.0, 0.14, inShadow);
                sky = mix(sky, rCol, a * 0.62 * smoothstep(0.01, 0.09, d.y));
            }
        }
    }

    if (d.y > 0.02) {
        let planeT = 2.6 / d.y;
        let cuv = d.xz * planeT * 0.20 + vec2<f32>(t * 0.032, -t * 0.016);
        let c1 = fbm2(cuv);
        let c2 = fbm2(cuv * 2.5 + vec2<f32>(1.7, -t * 0.02));
        let cov = smoothstep(mix(0.70, 0.32, cloudDens), 0.92, c1 * 0.72 + c2 * 0.40);
        let rimLit = smoothstep(0.22, 0.95, sDot) * 0.85 + 0.15;
        let cDark = vec3<f32>(0.024, 0.030, 0.072);
        let cBright = mix(vec3<f32>(1.18, 0.48, 0.18), vec3<f32>(0.96, 0.76, 0.58), clamp(sunDir.y * 2.0, 0.0, 1.0));
        let cCol = mix(cDark, cBright, smoothstep(0.28, 0.86, c2 * rimLit + 0.22 * sDot));
        let fade = smoothstep(0.02, 0.17, d.y) * exp(-planeT * 0.044);
        sky = mix(sky, cCol, cov * fade * 0.88);
    }
    return sky;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let energy = mix(0.35, 1.5, u_paramA());
    let sunElev = mix(0.065, 0.38, u_paramB());
    let cloudDens = clamp(u_paramC(), 0.15, 0.92);

    let ro = vec3<f32>(u_camPos().x * 0.3, max(1.6 + u_camPos().y * 0.32, 1.15), u_camPos().z * 0.3 - t * 0.45);
    let rd = getCameraRay(ndc);
    let sunDir = normalize(vec3<f32>(0.36, sunElev, -1.0));

    var col = oceanSky(rd, sunDir, t, cloudDens);

    if (rd.y < 0.04) {
        let q = u_quality();
        let steps = select(select(64, 52, q == 1), 38, q == 0);
        var dist = 0.0;
        var hit = false;
        var p = ro;
        // Native D3D12/Vulkan runs full 3-octave matched march with zero wave seam!
        for (var i = 0; i < 66; i++) {
            if (i >= steps) { break; }
            p = ro + rd * dist;
            let h = waveHeight(p.xz, t, energy, 3);
            let diff = p.y - h;
            if (diff < 0.028 * (1.0 + dist * 0.05)) { hit = true; break; }
            dist += max(diff * 0.60, 0.10 + dist * 0.028);
            if (dist > 82.0) { break; }
        }
        if (hit) {
            let e = 0.06 + dist * 0.008;
            let h0 = waveHeight(p.xz, t, energy, 4);
            let hx = waveHeight(p.xz + vec2<f32>(e, 0.0), t, energy, 4);
            let hz = waveHeight(p.xz + vec2<f32>(0.0, e), t, energy, 4);
            var n = normalize(vec3<f32>(h0 - hx, e * 1.45, h0 - hz));
            let cap1 = noise2(p.xz * 4.8 + vec2<f32>(t * 0.9, -t * 0.5)) - 0.5;
            let cap2 = noise2(p.xz * 9.2 - vec2<f32>(t * 0.6, t * 0.8)) - 0.5;
            n = normalize(n + vec3<f32>((cap1 * 0.08 + cap2 * 0.04) * exp(-dist * 0.03), 0.0, (cap2 * 0.08 - cap1 * 0.04) * exp(-dist * 0.03)));

            let ndv = clamp(dot(n, -rd), 0.0, 1.0);
            let fres = 0.02 + 0.98 * pow(max(1.0 - ndv, 0.0), 4.6);
            var refl = reflect(rd, n);
            refl.y = abs(refl.y) + 0.015;
            let skyRefl = oceanSky(refl, sunDir, t, cloudDens);

            let deepSea = vec3<f32>(0.001, 0.008, 0.028);
            let crest = smoothstep(0.22 * energy, 0.64 * energy, h0);
            let sss = vec3<f32>(0.014, 0.42, 0.48) * pow(max(dot(n, sunDir), 0.0), 1.8) * crest * (0.48 + 0.52 * pow(max(dot(rd, sunDir), 0.0), 2.0));
            var water = mix(deepSea + sss * 1.15, skyRefl * 0.92, fres);
            let foam = smoothstep(0.54 * energy, 0.82 * energy, h0) * smoothstep(0.32, 0.84, noise2(p.xz * 5.2 + t * 0.3));
            water = mix(water, vec3<f32>(0.82, 0.86, 0.92) * (0.30 + 0.70 * max(dot(n, sunDir), 0.0)), foam * 0.58);
            water += pbrDirect(n, -rd, sunDir, vec3<f32>(2.5, 1.38, 0.66), vec3<f32>(0.04), 0.0, 0.11) * 1.35;
            let fog = 1.0 - exp(-dist * 0.024);
            col = mix(water, oceanSky(vec3<f32>(rd.x, 0.02, rd.z), sunDir, t, cloudDens), fog);
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
