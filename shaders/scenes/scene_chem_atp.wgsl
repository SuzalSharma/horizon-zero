// Scene 30 Backdrop: Mitochondrial Inner Cristae Matrix Habitat (ATP · 5957)
// Deep warm burgundy-indigo biological cavern, folded lipid cristae membranes,
// proton-gradient golden shafts, and drifting bioenergetic spark motes.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let vig = length(ndc * vec2<f32>(1.05, 0.95));
    let baseDeep = vec3<f32>(0.012, 0.008, 0.022);
    let warmMatrix = vec3<f32>(0.115, 0.042, 0.030);
    var col = mix(warmMatrix, baseDeep, smoothstep(0.0, 1.38, vig));

    // Soft sculpted lipid cristae membrane folds curving along top & bottom edges
    let w1 = fbm2(vec2<f32>(rd.x * 2.6 + t * 0.02, rd.z * 2.2 - t * 0.015));
    let cristae = pow(0.5 + 0.5 * sin(rd.y * 11.0 + w1 * 5.2), 3.0);
    let edgeMask = smoothstep(0.10, 0.82, abs(ndc.y) * 0.85 + abs(ndc.x) * 0.30);
    col += mix(vec3<f32>(0.24, 0.068, 0.042), vec3<f32>(0.68, 0.34, 0.10), cristae * 0.55) * edgeMask * (0.28 + 0.42 * cristae);

    // Warm electrochemical proton-gradient light shafts filtering down from upper cristae
    let shaftU = ndc.x * 0.82 + ndc.y * 0.42;
    let shafts = pow(0.5 + 0.5 * sin(shaftU * 6.5 + w1 * 2.2 + t * 0.08), 6.0);
    col += vec3<f32>(0.98, 0.58, 0.18) * shafts * smoothstep(-0.6, 0.9, ndc.y) * 0.085;

    // Gentle golden halo behind the high-energy triphosphate tail
    col += vec3<f32>(0.68, 0.32, 0.07) * exp(-vig * vig * 2.6) * (0.18 + 0.04 * sin(t * 1.1));

    // Fine drifting bioenergetic proton/electron bokeh sparks
    let sp = rd * 18.0 + vec3<f32>(t * 0.05, -t * 0.11, t * 0.04);
    let cell = floor(sp);
    let f = fract(sp) - 0.5;
    let rnd = hash33(cell + 19.3);
    if (rnd.x > 0.942) {
        let dd = length(f - (rnd - 0.5) * 0.52);
        let warm = mix(vec3<f32>(1.0, 0.62, 0.18), vec3<f32>(0.42, 0.78, 1.0), step(0.75, rnd.y));
        col += warm * exp(-dd * dd * 54.0) * (0.28 + 0.18 * sin(t * 2.4 + rnd.z * 12.0));
    }

    return vec4<f32>(safeColor(col), 1.0);
}
