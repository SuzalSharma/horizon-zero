// Scene 19: HYPER TUNNEL — Smooth Rounded-Hex Warp Corridor (WGSL)

fn tunnelCenter(z: f32, twist: f32) -> vec2<f32> {
    return vec2<f32>(sin(z * 0.13) * 1.65 * twist, cos(z * 0.10) * 1.10 * twist);
}

fn sdTunnel(p: vec3<f32>, twist: f32, tubeR: f32) -> f32 {
    let ctr = tunnelCenter(p.z, twist);
    let rel = p.xy - ctr;
    let r = length(rel);
    let ang = select(0.0, atan2(rel.y, rel.x) + p.z * 0.08, r > 1e-4);
    let wallR = tubeR * (1.0 - 0.085 * cos(ang * 6.0));
    return wallR - r;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let speed = mix(3.2, 14.0, u_paramA());
    let twist = mix(0.22, 1.15, u_paramB());
    let neonAmt = mix(0.55, 1.55, u_paramC());

    let z0 = -t * speed;
    let c0 = tunnelCenter(z0, twist);
    let ro = vec3<f32>(c0.x + u_camPos().x * 0.06, c0.y + u_camPos().y * 0.06, z0);

    let cAhead = tunnelCenter(z0 - 4.2, twist);
    let fwd = normalize(vec3<f32>((cAhead.x - c0.x) * 0.75 + u_camFwd().x * 0.38, (cAhead.y - c0.y) * 0.75 + u_camFwd().y * 0.38, -1.0));
    let right = normalize(cross(fwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(fwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let q = u_quality();
    let maxSteps = select(select(96, 76, q == 1), 56, q == 0);
    var dist = 0.0;
    let maxD = 56.0;
    var hit = false;
    var p = ro;
    let tubeR = 2.75;

    for (var i = 0; i < 96; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        let d = sdTunnel(p, twist, tubeR);
        if (d < 0.022) { hit = true; break; }
        dist += max(d * 0.65, 0.075);
        if (dist > maxD) { break; }
    }

    let cA = mix(vec3<f32>(0.06, 0.88, 1.42), vec3<f32>(1.25, 0.16, 0.72), fract(u_seed() * 0.37));
    let cB = mix(vec3<f32>(1.22, 0.18, 0.74), vec3<f32>(0.38, 0.44, 1.45), fract(u_seed() * 0.63));
    let portalCore = vec3<f32>(0.008, 0.012, 0.035) + mix(cA, cB, 0.5 + 0.5 * sin(t * 1.1)) * 0.08;
    var col = portalCore;

    if (hit) {
        let ctr = tunnelCenter(p.z, twist);
        let rel = p.xy - ctr;
        let ang = select(0.0, atan2(rel.y, rel.x) + p.z * 0.08, length(rel) > 1e-4);
        let n = normalize(vec3<f32>(-rel.x, -rel.y, 0.0) + vec3<f32>(1e-6));

        let aaZ = 0.015 + dist * 0.002;
        let ringZ = abs(fract(p.z * 0.28) - 0.5);
        let gate = smoothstep(0.042 + aaZ, 0.008, ringZ);
        let rail = pow(max(0.5 + 0.5 * cos(ang * 6.0), 0.0), 28.0);
        let pulse = pow(max(0.5 + 0.5 * sin(p.z * 0.52 + t * 6.8), 0.0), 4.0);
        let checker = 0.45 + 0.55 * step(0.5, fract(floor(p.z * 0.65) * 0.5 + floor((ang + 10.0) * 0.955) * 0.5));

        let neon = mix(cA, cB, 0.5 + 0.5 * sin(p.z * 0.16 + ang * 0.5));
        let env = envReflection(reflect(rd, n), cA * 0.35, cB * 0.35);
        var wall = vec3<f32>(0.003, 0.004, 0.012) * checker + env * 0.16;
        wall += neon * (gate * (0.48 + 1.45 * pulse) + rail * 0.65) * neonAmt * (0.9 + 0.22 * u_audioBass());
        col = mix(wall, portalCore, 1.0 - exp(-dist * 0.050));
    }
    return vec4<f32>(safeColor(col), 1.0);
}
