// Scene 09: CARINA PILLARS — Volumetric Emission Nebula & Newborn Protostars (WGSL)

fn pillarDensity(p: vec3<f32>, t: f32, densScale: f32) -> f32 {
    let h = p.y;
    let col0 = length(p.xz - vec2<f32>(sin(h * 0.35) * 0.9, cos(h * 0.28) * 0.4)) - mix(2.35, 0.72, smoothstep(-5.5, 3.8, h));
    let col1 = length(p.xz - vec2<f32>(-3.8 + cos(h * 0.3) * 0.7, -1.6 + sin(h * 0.25) * 0.5)) - mix(1.95, 0.58, smoothstep(-5.5, 2.4, h));
    let col2 = length(p.xz - vec2<f32>(3.6 + sin(h * 0.4) * 0.6, -2.1 - cos(h * 0.2) * 0.6)) - mix(2.05, 0.65, smoothstep(-5.5, 2.9, h));
    let base = min(min(col0, col1), col2);
    // Bounding early-out: skips expensive 3D fBM on empty sky voxels!
    if (base > 1.35 || h > 4.65 || h < -7.55) { return 0.0; }
    let q = p * 0.62 + vec3<f32>(0.0, -t * 0.035, u_seed() * 0.5);
    let warp = noise3(q * 0.85) * 0.72 + noise3(q * 1.75 + vec3<f32>(4.1, 2.3, 1.7)) * 0.28;
    let eroded = noise3(q * 1.45 + vec3<f32>(warp * 1.65)) * 0.64 + noise3(q * 2.9 + vec3<f32>(warp * 1.1, 5.2, 1.9)) * 0.36;
    var dens = smoothstep(0.95, -1.15, base + (eroded - 0.48) * 2.85);
    dens *= smoothstep(4.6, 2.8, h) * smoothstep(-7.5, -4.5, h);
    return max(dens * densScale, 0.0);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let fc = in.uv * u_res();
    let ro = u_camPos();
    let rd = getCameraRay(ndc);

    let t = u_worldTime();
    let densScale = mix(0.65, 1.85, u_paramA());
    let starPower = mix(0.55, 1.65, u_paramB());
    let ionGlow = mix(0.4, 1.5, u_paramC());

    let ionCyan = mix(vec3<f32>(0.24, 0.88, 1.25), vec3<f32>(0.32, 1.15, 0.92), fract(u_seed() * 0.41));
    let hAlpha = mix(vec3<f32>(1.22, 0.44, 0.26), vec3<f32>(1.18, 0.36, 0.72), fract(u_seed() * 0.67));
    let oStar = vec3<f32>(0.92, 1.08, 1.55);

    var bg = deepSpaceSky(rd, u_seed() + 0.83) * 1.15;
    let lightDir = normalize(vec3<f32>(0.42, 0.68, -0.58));
    let sunD = max(dot(rd, lightDir), 0.0);
    bg += ionCyan * pow(sunD, 5.0) * 0.42 + oStar * pow(sunD, 64.0) * 1.8;

    let sA = vec3<f32>(sin(3.0 * 0.35) * 0.9, 3.1, cos(3.0 * 0.28) * 0.4);
    let sB = vec3<f32>(-3.8 + cos(1.9 * 0.3) * 0.7, 1.9, -1.6 + sin(1.9 * 0.25) * 0.5);
    let sC = vec3<f32>(3.6 + sin(2.4 * 0.4) * 0.6, 2.35, -2.1);

    let q = u_quality();
    let steps = select(select(select(76, 58, q == 2), 44, q == 1), 32, q == 0);
    let maxD = 26.0;
    let dt = maxD / f32(steps);
    let jitter = (hash12(fc + vec2<f32>(fract(u_time()) * 19.1)) - 0.5) * 0.16;
    var dist = 1.2 + dt * (0.5 + jitter);

    var accum = vec3<f32>(0.0);
    var trans = 1.0;
    var cachedShadow = 0.65;

    for (var i = 0; i < 78; i++) {
        if (i >= steps || trans < 0.025) { break; }
        let p = ro + rd * dist;
        let d = pillarDensity(p, t, densScale);
        if (d > 0.008) {
            if (d > 0.06 && (i & 1) == 0) {
                let dLight = pillarDensity(p + lightDir * 1.05, t, densScale);
                cachedShadow = exp(-dLight * 2.25);
            }
            let selfShadow = cachedShadow;
            let rim = smoothstep(0.55, 0.06, d) * selfShadow;

            let coreCol = mix(vec3<f32>(0.06, 0.022, 0.014), vec3<f32>(0.78, 0.34, 0.12), smoothstep(0.92, 0.18, d));
            var litCol = coreCol + mix(vec3<f32>(1.15, 0.52, 0.18), ionCyan * 0.85, smoothstep(-1.2, 3.0, p.y)) * selfShadow;
            litCol += vec3<f32>(1.45, 0.92, 0.38) * rim * ionGlow * 1.15;

            let lA = exp(-length(p - sA) * 1.15);
            let lB = exp(-length(p - sB) * 1.35);
            let lC = exp(-length(p - sC) * 1.30);
            litCol += (oStar * lA + vec3<f32>(1.25, 0.58, 0.22) * lB + ionCyan * lC) * starPower * 0.85;

            let sigma = d * 1.25;
            accum += trans * litCol * sigma * dt;
            trans *= exp(-sigma * dt * 1.45);
        }

        let gA = exp(-length(p - sA) * 2.6);
        let gB = exp(-length(p - sB) * 3.0);
        let gC = exp(-length(p - sC) * 2.9);
        accum += trans * (oStar * gA + hAlpha * gB + ionCyan * gC) * starPower * dt * 0.24 * (0.85 + 0.25 * u_audioHigh());

        let jetQ = p - sA;
        let jetDir = normalize(vec3<f32>(0.32, 0.92, -0.22));
        let jetAxis = dot(jetQ, jetDir);
        let jetPerp = length(jetQ - jetDir * jetAxis);
        let cone = 0.05 + abs(jetAxis) * 0.038;
        let jetMask = exp(-jetPerp * jetPerp / (cone * cone)) * exp(-abs(jetAxis) * 0.36);
        accum += trans * mix(ionCyan, vec3<f32>(1.2, 1.1, 1.45), 0.4) * jetMask * dt * 0.38 * starPower;
        dist += dt;
    }

    return vec4<f32>(safeColor(accum + trans * bg), 1.0);
}
