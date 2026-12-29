// Scene 22: HYDROGEN |ψ|² — Volumetric 3D Atomic Wavefunctions (WGSL)

fn orbitalDensity(p: vec3<f32>, mode: f32, t: f32) -> f32 {
    let r = max(length(p), 0.05);
    let n = p / r;
    let cosT = n.y;
    let sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
    let phi = atan2(n.z, n.x) + t * 0.25;

    let y2p = abs(cosT);
    let y3dz2 = abs(3.0 * cosT * cosT - 1.0) * 0.52;
    let y3dxz = abs(sinT * cosT * cos(phi)) * 2.1;
    let y4f = abs(sinT * sinT * cosT * sin(2.0 * phi)) * 3.1;

    let radial = pow(r, 1.35) * exp(-r * 1.04) * 1.95;
    var psi = y4f;
    if (mode < 0.33) {
        psi = mix(y2p, y3dz2, mode / 0.33);
    } else if (mode < 0.66) {
        psi = mix(y3dz2, y3dxz, (mode - 0.33) / 0.33);
    } else {
        psi = mix(y3dxz, y4f, (mode - 0.66) / 0.34);
    }

    let node = abs(cos(r * 1.05 - 0.45));
    return pow(max(psi * radial * (0.35 + 0.65 * node), 0.0), 2.55);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let fc = in.uv * u_res();
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let mode = fract(u_paramA() + t * 0.035);
    let gain = mix(0.55, 1.75, u_paramB());
    let phaseCol = u_paramC();

    var bg = mix(vec3<f32>(0.002, 0.004, 0.010), vec3<f32>(0.006, 0.005, 0.016), smoothstep(-0.5, 0.6, rd.y));
    bg += deepSpaceSky(rd, u_seed() + 0.14) * 0.42;

    let q = u_quality();
    let steps = select(select(78, 62, q == 1), 46, q == 0);
    let maxD = 24.0;
    let dt = maxD / f32(steps);
    let jitter = (hash12(fc) - 0.5) * 0.5;
    var dist = 3.2 + dt * (0.5 + jitter);
    var accum = vec3<f32>(0.0);

    let cPos = mix(vec3<f32>(0.12, 0.88, 1.42), vec3<f32>(0.28, 1.25, 0.82), phaseCol);
    let cNeg = mix(vec3<f32>(1.32, 0.28, 0.68), vec3<f32>(1.28, 0.78, 0.22), phaseCol);

    for (var i = 0; i < 80; i++) {
        if (i >= steps) { break; }
        let p = ro + rd * dist;
        let r = length(p);
        if (r < 6.4) {
            let dens = orbitalDensity(p, mode, t);
            if (dens > 0.008) {
                let grain = 0.65 + 0.65 * pow(max(noise3(p * 12.0 + vec3<f32>(t * 0.8)), 0.0), 3.0);
                let lobCol = select(cNeg, cPos, p.y >= 0.0);
                accum += lobCol * dens * grain * dt * 1.12 * gain * (0.9 + 0.22 * u_audioHigh());
            }
            accum += vec3<f32>(1.45, 1.35, 1.15) * exp(-r * r * 38.0) * dt * 1.4;
        }
        dist += dt;
    }
    return vec4<f32>(safeColor(bg + accum), 1.0);
}
