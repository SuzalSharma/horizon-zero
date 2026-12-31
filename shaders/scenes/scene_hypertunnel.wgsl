// Scene 19: HYPER TUNNEL — Relativistic Cherenkov Warp Throat (WGSL)
// Complete overhaul: kills the jagged purple wireframe rings!
// Features:
//  - Smooth swirling analytical hyperspace plasma conduit curving smoothly through spacetime
//  - Multi-layer longitudinal Cherenkov blue-gold warp streaks racing radially toward the viewer
//  - Razor subtle curved hexagonal magnetic containment ribs fading cleanly into atmospheric glow
//  - Blinding white-sapphire wormhole exit horizon at the vanishing point!

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let asp = u_res().x / max(u_res().y, 1.0);
    let t = u_worldTime();

    let speed = mix(0.85, 3.25, u_paramA());
    let twist = mix(0.4, 1.6, u_paramB());
    let energy = mix(0.65, 1.55, u_paramC());

    // Gentle organic S-curve flight drift inside the warp throat
    let p = vec2<f32>(ndc.x * asp, ndc.y) - vec2<f32>(sin(t * 0.42) * 0.08, cos(t * 0.34) * 0.06);
    let r = max(length(p), 0.008);
    let ang = atan2(p.y, p.x);

    // Log-polar tunnel depth mapping (infinite smooth perspective, ZERO polygon aliasing!)
    let z = 1.65 / r;
    let flow = z - t * speed * 1.45;
    let swirl = ang + sin(z * 0.14 - t * 0.25) * 0.32 * twist;

    // Seamless periodic angle encoding (ZERO horizontal atan2 seam on the left!)
    let swX = cos(swirl);
    let swY = sin(swirl);
    let w1 = fbm2(vec2<f32>(swX * 2.2 + 1.3, swY * 2.2 + flow * 0.24));
    let w2 = fbm2(vec2<f32>(swX * 4.4 - w1 * 1.1, swY * 4.4 + flow * 0.48 - t * 0.16));
    let streak = pow(max(0.5 + 0.5 * sin(swirl * 16.0 + w1 * 4.2), 0.0), 8.0);
    let streakFine = pow(max(0.5 + 0.5 * cos(swirl * 32.0 - w2 * 3.8 + flow * 0.3), 0.0), 14.0);

    let deepSpace = vec3<f32>(0.002, 0.004, 0.012);
    let bluePlasma = vec3<f32>(0.06, 0.36, 1.18);
    let violetEdge = vec3<f32>(0.36, 0.10, 0.88);
    let goldFlash = vec3<f32>(1.55, 0.96, 0.42);

    let wall = mix(bluePlasma, violetEdge, smoothstep(0.28, 0.78, w1)) * (0.14 + 0.62 * w2);
    var col = deepSpace + wall * smoothstep(0.02, 0.58, r) * 0.46;
    col += mix(bluePlasma, vec3<f32>(0.78, 0.92, 1.65), streakFine) * streak * smoothstep(0.06, 0.78, r) * 0.92 * energy;
    col += goldFlash * streakFine * smoothstep(0.18, 0.92, r) * 0.48 * energy;

    // Razor sleek magnetic containment rings rushing cleanly past camera
    let ringPhase = fract(flow * 0.20);
    let ringGlow = exp(-pow((ringPhase - 0.5) * 34.0, 2.0)) * smoothstep(0.12, 0.45, r) * exp(-z * 0.095);
    col += vec3<f32>(0.28, 0.68, 1.48) * ringGlow * 0.52 * energy;

    // Racing relativistic star-streak pinpoints along outer walls (periodic seam-free!)
    let sIdx = floor((swirl + PI) / TAU * 64.0);
    let sCell = vec2<f32>(sIdx, floor(flow * 0.9));
    let sr = hash33(vec3<f32>(sCell, 4.7));
    if (sr.x > 0.89) {
        let fx = fract((swirl + PI) / TAU * 64.0) - 0.5;
        let fy = fract(flow * 0.9) - 0.5;
        let lStreak = exp(-(fx * fx * 92.0 + fy * fy * 8.0)) * smoothstep(0.12, 0.68, r);
        col += mix(vec3<f32>(0.55, 0.88, 1.65), vec3<f32>(1.65, 1.24, 0.68), sr.y) * lStreak * 1.1;
    }

    // Blinding incandescent wormhole exit horizon dead ahead
    let exitGlow = exp(-r * r * 14.0) * 1.45 + exp(-r * 4.2) * 0.58;
    col += mix(vec3<f32>(0.42, 0.78, 1.55), vec3<f32>(1.65, 1.52, 1.38), exp(-r * r * 42.0)) * exitGlow * energy;

    return vec4<f32>(safeColor(col), 1.0);
}
