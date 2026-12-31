// Scene 32 Backdrop: Espresso-Amber Macro Glass Studio (CAFFEINE · 2519)
// Rich roasted mahogany-amber backlit bokeh with smooth ascending aromatic steam ribbons.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let vig = length(ndc * vec2<f32>(1.02, 0.94));
    let espresso = vec3<f32>(0.018, 0.008, 0.004);
    let crema = vec3<f32>(0.22, 0.11, 0.042);
    var col = mix(crema * 0.78, espresso, smoothstep(0.0, 1.32, vig));

    // Warm backlit cafe/laboratory studio rim spotlight
    let spot = exp(-length((ndc - vec2<f32>(0.18, 0.16)) * vec2<f32>(0.9, 1.1)) * 1.9);
    col += vec3<f32>(0.92, 0.52, 0.18) * spot * 0.22;

    // Smooth curling translucent steam wisps rising softly upward
    let sUV1 = vec2<f32>(ndc.x * 2.1 + sin(ndc.y * 2.4 - t * 0.18) * 0.35, ndc.y * 1.2 - t * 0.09);
    let sUV2 = vec2<f32>(ndc.x * 3.4 - cos(ndc.y * 2.0 - t * 0.14) * 0.28, ndc.y * 1.6 - t * 0.065);
    let wisp = fbm2(sUV1) * 0.65 + fbm2(sUV2) * 0.35;
    let steamMask = smoothstep(0.46, 0.88, wisp) * smoothstep(-1.1, 0.35, ndc.y) * smoothstep(1.25, 0.2, abs(ndc.x));
    col += vec3<f32>(0.88, 0.66, 0.44) * steamMask * 0.095;

    // Soft warm amber lens bokeh discs drifting gently
    let bp = rd * 12.0 + vec3<f32>(t * 0.025, -t * 0.055, t * 0.02);
    let cell = floor(bp);
    let f = fract(bp) - 0.5;
    let rnd = hash33(cell + 7.1);
    if (rnd.x > 0.915) {
        let dd = length(f - (rnd - 0.5) * 0.45);
        let disc = smoothstep(0.28, 0.18, dd) * (0.45 + 0.55 * smoothstep(0.18, 0.26, dd));
        col += vec3<f32>(0.98, 0.62, 0.24) * disc * 0.065;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
