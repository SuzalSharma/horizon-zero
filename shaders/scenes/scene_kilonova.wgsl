// Scene 13: KILONOVA — Rayleigh-Taylor Supernova Remnant & Pulsar Wind Nebula (WGSL)

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let fc = in.uv * u_res();
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let expansion = mix(0.68, 1.32, u_paramA());
    let filament = mix(0.55, 1.55, u_paramB());
    let shockGlow = mix(0.42, 1.35, u_paramC());

    let shellR = (2.85 + 0.65 * sin(t * 0.28)) * expansion;
    let coreC = vec3<f32>(0.28, 0.78, 1.45);
    let filA = mix(vec3<f32>(1.25, 0.22, 0.18), vec3<f32>(1.18, 0.18, 0.72), fract(u_seed() * 0.43));
    let filB = mix(vec3<f32>(0.18, 0.88, 1.15), vec3<f32>(1.22, 0.68, 0.18), fract(u_seed() * 0.71));

    var col = deepSpaceSky(rd, u_seed() + 0.91) * 0.92;
    // Bounding sphere early-out: skips entire volumetric loop on empty background rays!
    let boundR = shellR + 2.4;
    let bSph = dot(ro, rd);
    let discSph = bSph * bSph - (dot(ro, ro) - boundR * boundR);
    if (discSph <= 0.0) {
        return vec4<f32>(safeColor(col), 1.0);
    }
    let sqSph = sqrt(discSph);
    let tStart = max(0.5, -bSph - sqSph);
    let tEnd = -bSph + sqSph;
    if (tEnd <= tStart) {
        return vec4<f32>(safeColor(col), 1.0);
    }

    let q = u_quality();
    let steps = select(select(select(74, 58, q == 2), 44, q == 1), 32, q == 0);
    let dt = (tEnd - tStart) / f32(steps);
    let jitter = (hash12(fc + vec2<f32>(fract(u_time()) * 23.7)) - 0.5) * 0.14;
    var dist = tStart + dt * (0.5 + jitter);
    var accum = vec3<f32>(0.0);
    var trans = 1.0;

    for (var i = 0; i < 76; i++) {
        if (i >= steps || trans < 0.04) { break; }
        let p = ro + rd * dist;
        let r = length(p);
        let n = p / max(r, 0.05);
        let wob = noise3(n * 2.6 + vec3<f32>(t * 0.08, -t * 0.05, u_seed())) * 0.68 + noise3(n * 5.2 - vec3<f32>(0.0, t * 0.06, u_seed())) * 0.32;
        let rLocal = shellR * (0.84 + 0.28 * wob);
        let dShell = abs(r - rLocal);
        if (dShell < 1.15) {
            let rn1 = 1.0 - abs(noise3(p * 1.65 - vec3<f32>(t * 0.12)) * 2.0 - 1.0);
            let rn2 = 1.0 - abs(noise3(p * 3.4 - vec3<f32>(t * 0.16, 4.1, 2.7)) * 2.0 - 1.0);
            let ridge = rn1 * rn1 * 0.66 + rn2 * rn2 * 0.34;
            let shellEnv = exp(-dShell * dShell * 4.2);
            let web = pow(smoothstep(0.42, 0.90, ridge), 1.45) * filament * 1.45;
            let sCol = mix(filA, filB, smoothstep(0.28, 0.80, wob));
            let outerRim = exp(-pow((r - (rLocal + 0.32)) * 8.5, 2.0));
            let emit = (sCol * web * 0.72 + coreC * outerRim * 0.32 * shockGlow) * shellEnv;
            let sigma = (web * 0.65 + outerRim * 0.12) * shellEnv;
            accum += trans * emit * dt * 0.78;
            trans *= exp(-sigma * dt * 0.95);
        }
        if (r < shellR * 0.72) {
            let pwn = noise3(p * 1.3 + vec3<f32>(0.0, t * 0.18, 0.0));
            let glowW = exp(-r * 1.15) * pow(pwn, 2.4) * shockGlow;
            accum += trans * coreC * glowW * dt * 0.22;
        }
        let coreDot = exp(-r * r * 26.0) * (1.2 + 0.4 * sin(t * 6.0));
        accum += trans * vec3<f32>(1.1, 1.35, 1.75) * coreDot * dt * 0.85;
        if (abs(p.y) < 0.28 && r > 1.8 && r < shellR * 1.55) {
            let rn = noise2(vec2<f32>(p.x, p.z + t * 0.10));
            let ring = exp(-p.y * p.y * 28.0) * exp(-abs(r - shellR * 1.12) * 2.2) * smoothstep(0.35, 0.85, rn);
            accum += trans * mix(filB, vec3<f32>(1.15, 0.76, 0.28), 0.45) * ring * dt * 0.36 * shockGlow;
        }
        dist += dt;
    }
    return vec4<f32>(safeColor(accum + trans * col), 1.0);
}
