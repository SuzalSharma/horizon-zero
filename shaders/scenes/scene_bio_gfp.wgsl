// Scene 27 BG: GFP · 1EMA — Deep Pacific Abyssal Macro Photography (WGSL)
// Dramatic dark ocean column, sharp diagonal surface caustic shafts, delicate distant
// Aequorea victoria crystal jellyfish silhouette & fine bioluminescent marine snow bokeh.

fn jellySilhouette(p: vec3<f32>, t: f32) -> vec2<f32> {
    let pulse = sin(t * 1.4);
    let q = vec3<f32>(p.x / (1.0 + 0.12 * pulse), p.y / (1.0 - 0.08 * pulse), p.z / (1.0 + 0.12 * pulse));
    let ang = atan2(q.z, q.x);
    let rib = 0.035 * cos(ang * 16.0) * smoothstep(-0.2, 0.8, q.y);
    let dOuter = length(q * vec3<f32>(1.0, 1.42, 1.0)) - (1.85 + rib);
    let dInner = length((q - vec3<f32>(0.0, -0.22, 0.0)) * vec3<f32>(1.0, 1.52, 1.0)) - 1.58;
    let shell = max(max(dOuter, -dInner), -(q.y + 0.34 + 0.05 * sin(ang * 12.0 + t * 1.6)));
    let canals = pow(max(cos(ang * 8.0) * 0.5 + 0.5, 0.0), 10.0);
    return vec2<f32>(shell, canals);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    // Moody National-Geographic midnight ocean gradient (deep obsidian bottom -> faint sapphire above)
    let abyss = vec3<f32>(0.001, 0.004, 0.012);
    let mid = vec3<f32>(0.002, 0.018, 0.042);
    let top = vec3<f32>(0.008, 0.085, 0.145);
    var col = mix(abyss, mid, smoothstep(-0.6, 0.3, rd.y));
    col = mix(col, top, smoothstep(0.15, 0.95, rd.y));

    // Crisp diagonal volumetric sunlit caustic shafts piercing down from the ocean surface
    let rayCoord = (ndc.x * 1.15 - ndc.y * 0.42);
    let beam1 = pow(max(sin(rayCoord * 5.2 + t * 0.12) * 0.5 + 0.5, 0.0), 8.0);
    let beam2 = pow(max(cos(rayCoord * 9.8 - t * 0.18 + 1.4) * 0.5 + 0.5, 0.0), 12.0);
    let caustics = (beam1 * 0.65 + beam2 * 0.45) * smoothstep(-0.45, 0.78, rd.y) * smoothstep(1.3, 0.15, abs(ndc.x));
    col += vec3<f32>(0.032, 0.24, 0.38) * caustics * 0.62;

    // Subtle localized 509nm emerald glow strictly beneath the GFP barrel chromophore
    let rC = length(ndc * vec2<f32>(1.25, 1.0));
    col += vec3<f32>(0.02, 0.32, 0.14) * exp(-rC * rC * 6.5) * (0.38 + 0.08 * sin(t * 2.0));

    // Single elegant translucent Aequorea victoria jellyfish swimming silently far in the abyss
    let jc = vec3<f32>(8.2 + sin(t * 0.14) * 1.2, 2.2 + cos(t * 0.18) * 0.8, -16.5);
    let bLine = length(cross(ro - jc, rd));
    if (bLine < 3.2 && -dot(ro - jc, rd) > 0.0) {
        var s = max(-dot(ro - jc, rd) - 2.6, 0.5);
        let sEnd = -dot(ro - jc, rd) + 2.6;
        let dt = (sEnd - s) / 20.0;
        for (var i = 0; i < 20; i++) {
            var p = (ro + rd * s) - jc;
            let rt = rot2(-0.32) * p.xy;
            p.x = rt.x; p.y = rt.y;
            let jb = jellySilhouette(p, t);
            if (jb.x < 0.28) {
                let glow = exp(-max(jb.x, 0.0) * 16.0);
                let c = mix(vec3<f32>(0.04, 0.34, 0.62), vec3<f32>(0.10, 1.15, 0.52), jb.y * 0.8 + 0.2);
                col += c * glow * 0.065 * dt * 2.0;
            }
            if (p.y < -0.15 && p.y > -3.2) {
                let fall = smoothstep(-3.2, -0.2, p.y);
                for (var k = 0; k < 4; k++) {
                    let fk = f32(k);
                    let tx = (fk - 1.5) * 0.48 + sin(p.y * 2.2 - t * 2.0 + fk * 1.4) * 0.22 * abs(p.y);
                    let tz = cos(fk * 1.9) * 0.32;
                    let td = length(vec2<f32>(p.x - tx, p.z - tz));
                    if (td < 0.14) {
                        col += vec3<f32>(0.08, 0.92, 0.56) * exp(-td * td * 280.0) * fall * 0.065;
                    }
                }
            }
            s += dt;
        }
    }

    // Ultra-fine photographic marine snow flecks
    for (var layer = 0; layer < 2; layer++) {
        let sc = select(42.0, 22.0, layer == 0);
        let p = rd * sc + vec3<f32>(t * 0.03, -t * 0.06, t * 0.02);
        let id = floor(p);
        let f = fract(p) - 0.5;
        let rnd = hash33(id + f32(layer) * 23.1);
        if (rnd.x > 0.945) {
            let d = length(f - (rnd - 0.5) * 0.62);
            let sz = select(0.055, 0.095, layer == 0);
            col += mix(vec3<f32>(0.18, 0.62, 0.85), vec3<f32>(0.24, 1.15, 0.68), rnd.y) * exp(-d * d / (sz * sz)) * 0.22;
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
