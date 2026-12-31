// Scene 28 BG: B-DNA · 1BNA — Dramatic Cryo-EM / Science-Cover Cell Nucleus Stage (WGSL)
// Zero goofy cartoon stickers: deep obsidian-indigo macro depth, soft volumetric backlight cone,
// out-of-focus receding secondary chromatin helix silhouettes & delicate nucleoplasm bokeh.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    // Rich dark obsidian-indigo microscope stage (dramatic contrast behind luminous B-DNA!)
    let rC = length(ndc * vec2<f32>(1.1, 0.95));
    var col = mix(vec3<f32>(0.008, 0.018, 0.054), vec3<f32>(0.001, 0.003, 0.010), smoothstep(0.05, 1.25, rC));

    // Soft overhead diagonal volumetric microscopy light shaft
    let cone = exp(-pow((ndc.x * 0.92 + ndc.y * 0.28) * 1.45, 2.0)) * smoothstep(-0.85, 0.95, ndc.y);
    col += vec3<f32>(0.025, 0.088, 0.195) * cone * 0.72;

    // Subtle organic fibrous chromatin haze far behind the crystal helix
    let hWarp = fbm2(vec2<f32>(rd.x * 2.8, rd.y * 2.2) + vec2<f32>(t * 0.012, -t * 0.008));
    let fiber1 = exp(-pow((ndc.x * 1.3 + sin(ndc.y * 2.1 + hWarp * 1.8 + t * 0.08) * 0.52 + 0.85) * 4.2, 2.0));
    let fiber2 = exp(-pow((ndc.x * 1.3 - sin(ndc.y * 1.8 - hWarp * 1.5 - t * 0.06) * 0.56 - 0.92) * 3.8, 2.0));
    let rungs1 = 0.55 + 0.45 * sin(ndc.y * 18.0 + t * 0.35);
    col += vec3<f32>(0.06, 0.22, 0.52) * fiber1 * rungs1 * 0.18;
    col += vec3<f32>(0.34, 0.09, 0.28) * fiber2 * (1.1 - rungs1 * 0.45) * 0.14;

    // Soft localized rim halo behind center DNA helix
    col += mix(vec3<f32>(0.04, 0.24, 0.48), vec3<f32>(0.28, 0.08, 0.26), 0.35) * exp(-rC * rC * 6.2) * 0.32;

    // Subtle out-of-focus deep-field nucleoplasm micro-bokeh
    for (var layer = 0; layer < 2; layer++) {
        let sc = select(36.0, 18.0, layer == 0);
        let p = rd * sc + vec3<f32>(t * 0.03 * select(1.0, -0.7, layer == 0), -t * 0.025, t * 0.02);
        let id = floor(p);
        let f = fract(p) - 0.5;
        let rnd = hash33(id + f32(layer) * 29.1 + 3.7);
        if (rnd.x > 0.942) {
            let d = length(f - (rnd - 0.5) * 0.55);
            let sz = select(0.075, 0.135, layer == 0);
            col += mix(vec3<f32>(0.18, 0.55, 0.98), vec3<f32>(0.78, 0.26, 0.62), rnd.y) * exp(-d * d / (sz * sz)) * 0.16;
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
