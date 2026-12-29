// Scientific Studio Backdrop for Structural Biology (RCSB PDB) & Chemistry (PubChem 3D)
// Deep obsidian-sapphire cyclorama, soft glowing rim aura, and faint laboratory depth grid.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let ro = u_camPos();
    let t = u_worldTime();

    // Accent hue determined by world param / seed so Bio (emerald/cyan) & Chem (cobalt/amber) feel distinct
    let mode = u_seed();
    let cA = mix(vec3<f32>(0.020, 0.088, 0.145), vec3<f32>(0.024, 0.125, 0.095), fract(mode * 0.37));
    let cB = mix(vec3<f32>(0.004, 0.009, 0.024), vec3<f32>(0.007, 0.006, 0.026), fract(mode * 0.71));

    // Smooth radial cyclorama spotlight centered behind molecule/protein
    let rCenter = length(ndc * vec2<f32>(1.15, 0.95));
    var col = mix(cA * 1.45, cB, smoothstep(0.0, 1.35, rCenter));
    col += vec3<f32>(0.055, 0.145, 0.240) * exp(-rCenter * rCenter * 2.6) * (0.85 + 0.15 * sin(t * 0.7));

    // Subtle reflective scientific bench horizon grid below the specimen (y = -6.2)
    if (rd.y < -0.02) {
        let hitT = (-6.4 - ro.y) / rd.y;
        if (hitT > 0.0 && hitT < 85.0) {
            let hp = ro + rd * hitT;
            let dist = length(hp.xz);
            let gx = abs(fract(hp.x * 0.45 + 0.5) - 0.5);
            let gz = abs(fract(hp.z * 0.45 + 0.5) - 0.5);
            let line = smoothstep(0.028, 0.007, min(gx, gz));
            let ring = smoothstep(0.08, 0.02, abs(dist - 5.2)) * 0.65 + smoothstep(0.08, 0.02, abs(dist - 8.4)) * 0.35;
            let fade = exp(-dist * 0.055) * smoothstep(85.0, 14.0, hitT);
            let gridCol = mix(vec3<f32>(0.10, 0.46, 0.78), vec3<f32>(0.12, 0.78, 0.54), fract(mode * 0.37));
            col += gridCol * (line * 0.24 + ring * 0.36) * fade;
        }
    }

    // Soft floating out-of-focus laboratory dust bokeh motes
    let p2 = rd * 16.0 + vec3<f32>(t * 0.04, -t * 0.08, t * 0.03);
    let cell = floor(p2);
    let f = fract(p2) - 0.5;
    let rnd = hash33(cell + 7.3);
    if (rnd.x > 0.945) {
        let dd = length(f - (rnd - 0.5) * 0.55);
        col += vec3<f32>(0.28, 0.68, 0.95) * exp(-dd * dd * 65.0) * 0.14;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
