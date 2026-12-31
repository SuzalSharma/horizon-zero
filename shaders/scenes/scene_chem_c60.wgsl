// Scene 31 Backdrop: Laser-Vaporization & Cryo-TEM Dark-Field Chamber (C60)
// Smooth obsidian optical vacuum stage with subtle airy diffraction rings & argon laser scatter.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let ro = u_camPos();
    let t = u_worldTime();

    let vig = length(ndc * vec2<f32>(1.05, 0.95));
    var col = mix(vec3<f32>(0.018, 0.044, 0.072), vec3<f32>(0.003, 0.005, 0.012), smoothstep(0.0, 1.35, vig));

    // Faint concentric cryo-TEM electron-diffraction Airy halo (replaces retro Tron grid!)
    let airy = pow(0.5 + 0.5 * cos(vig * 26.0 - t * 0.35), 14.0) * exp(-vig * 2.6);
    col += vec3<f32>(0.18, 0.62, 0.96) * airy * 0.14;

    // Subtle smooth reflective brushed-obsidian vacuum chamber floor below cage (no wireframe lines!)
    if (rd.y < -0.025) {
        let hitT = (-6.2 - ro.y) / rd.y;
        if (hitT > 0.0 && hitT < 75.0) {
            let hp = ro + rd * hitT;
            let dist = length(hp.xz);
            let ringGlow = exp(-pow((dist - 4.8) * 1.6, 2.0)) * 0.16 + exp(-pow((dist - 8.2) * 0.9, 2.0)) * 0.05;
            let specPool = exp(-dist * dist * 0.055) * 0.085;
            let fade = smoothstep(75.0, 14.0, hitT);
            col += (vec3<f32>(0.14, 0.48, 0.86) * ringGlow + vec3<f32>(0.24, 0.58, 0.92) * specPool) * fade;
        }
    }

    // Diagonal faint argon-ion laser scatter beam traversing dark vacuum
    let bDist = abs(ndc.x * 0.52 + ndc.y * 0.85 - 0.12);
    col += vec3<f32>(0.16, 0.64, 1.0) * exp(-bDist * bDist * 52.0) * 0.045;

    // Sparse cosmic soot & graphite nanoparticle micro-glints
    let p2 = rd * 24.0 + vec3<f32>(t * 0.03, -t * 0.04, t * 0.02);
    let cell = floor(p2);
    let f = fract(p2) - 0.5;
    let rnd = hash33(cell + 31.7);
    if (rnd.x > 0.958) {
        let dd = length(f - (rnd - 0.5) * 0.5);
        col += vec3<f32>(0.42, 0.78, 1.0) * exp(-dd * dd * 72.0) * 0.22;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
