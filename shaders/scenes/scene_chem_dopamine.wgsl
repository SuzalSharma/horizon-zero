// Scene 33 Backdrop: Synaptic Cleft Neurobiology Macro Stage (DOPAMINE · 681)
// Deep velvet indigo-violet axon terminal silhouettes, vesicular bokeh, and bioluminescent pulses.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let vig = length(ndc * vec2<f32>(1.04, 0.96));
    let baseDeep = vec3<f32>(0.008, 0.006, 0.024);
    let midCleft = vec3<f32>(0.072, 0.036, 0.145);
    var col = mix(midCleft * 1.15, baseDeep, smoothstep(0.0, 1.38, vig));

    // Soft out-of-focus presynaptic & postsynaptic axon membranes framing left & right edges
    let w = fbm2(vec2<f32>(rd.y * 2.4 + t * 0.02, rd.z * 2.1));
    let membrane = exp(-pow(abs(ndc.x) - 0.98 - (w - 0.5) * 0.22, 2.0) * 9.5);
    let termCol = mix(vec3<f32>(0.18, 0.52, 0.95), vec3<f32>(0.84, 0.28, 0.72), smoothstep(-0.5, 0.5, ndc.x));
    col += termCol * membrane * 0.18;

    // Gentle neuro-pulse wave drifting across the cleft
    let pulse = exp(-pow(ndc.x - sin(t * 0.38) * 1.15, 2.0) * 4.5) * exp(-vig * 1.2);
    col += mix(vec3<f32>(0.24, 0.64, 1.0), vec3<f32>(0.96, 0.34, 0.76), 0.5) * pulse * 0.065;

    // Floating translucent synaptic vesicle bokeh orbs
    let vp = rd * 14.0 + vec3<f32>(t * 0.06, sin(t * 0.2) * 0.04, t * 0.03);
    let cell = floor(vp);
    let f = fract(vp) - 0.5;
    let rnd = hash33(cell + 43.9);
    if (rnd.x > 0.925) {
        let dd = length(f - (rnd - 0.5) * 0.5);
        let orb = smoothstep(0.24, 0.15, dd) * 0.7 + exp(-dd * dd * 52.0) * 0.8;
        let vcol = mix(vec3<f32>(0.28, 0.68, 1.0), vec3<f32>(0.96, 0.42, 0.78), rnd.y);
        col += vcol * orb * 0.075;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
