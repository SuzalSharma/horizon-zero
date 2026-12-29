// Scene 22: HYDROGEN |ψ|² — Museum-Grade Volumetric 3D Atomic Wavefunctions (WGSL)
// Smooth silky probability density cloud with true radial/angular nodal structure, delicate
// glowing orbital reference rings, & crisp radiant nucleus (zero blobby opaque shells!).

fn orbitalDensity(p: vec3<f32>, mode: f32, t: f32) -> vec2<f32> {
    let r = max(length(p), 0.04);
    let n = p / r;
    let cosT = n.y;
    let sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
    let phi = atan2(n.z, n.x) + t * 0.22;

    let s2p = cosT;
    let s3dz2 = (3.0 * cosT * cosT - 1.0) * 0.56;
    let s3dxz = (sinT * cosT * cos(phi)) * 2.15;
    let s4f = (sinT * sinT * cosT * sin(2.0 * phi)) * 3.15;

    let radial = pow(r, 1.15) * exp(-r * 0.92) * 2.15;
    var psi = s4f;
    if (mode < 0.33) {
        psi = mix(s2p, s3dz2, mode / 0.33);
    } else if (mode < 0.66) {
        psi = mix(s3dz2, s3dxz, (mode - 0.33) / 0.33);
    } else {
        psi = mix(s3dxz, s4f, (mode - 0.66) / 0.34);
    }

    let node = 0.25 + 0.75 * abs(cos(r * 0.95 - 0.35));
    let amp = psi * radial * node;
    return vec2<f32>(amp * amp, sign(psi));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let mode = fract(u_paramA() + t * 0.032);
    let gain = mix(0.55, 1.65, u_paramB());
    let phaseCol = u_paramC();

    var bg = mix(vec3<f32>(0.002, 0.005, 0.014), vec3<f32>(0.005, 0.008, 0.022), smoothstep(-0.5, 0.6, rd.y));
    bg += deepSpaceSky(rd, u_seed() + 0.14) * 0.36;

    // Intersect sphere r = 6.2 analytically to concentrate all volume samples inside the orbital!
    let b = dot(ro, rd);
    let boundR = 6.2;
    let disc = b * b - (dot(ro, ro) - boundR * boundR);
    if (disc <= 0.0) { return vec4<f32>(safeColor(bg), 1.0); }
    let sq = sqrt(disc);
    let t0 = max(0.2, -b - sq);
    let t1 = -b + sq;

    let q = u_quality();
    let steps = select(select(select(96, 76, q == 2), 58, q == 1), 42, q == 0);
    let dt = (t1 - t0) / f32(steps);
    let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 13.7)) - 0.5) * 0.14;
    var dist = t0 + dt * (0.5 + jitter);
    var accum = vec3<f32>(0.0);

    let cPos = mix(vec3<f32>(0.10, 0.86, 1.55), vec3<f32>(0.24, 1.38, 0.92), phaseCol);
    let cNeg = mix(vec3<f32>(1.45, 0.24, 0.68), vec3<f32>(1.38, 0.82, 0.20), phaseCol);

    for (var i = 0; i < 98; i++) {
        if (i >= steps) { break; }
        let p = ro + rd * dist;
        let r = length(p);
        let od = orbitalDensity(p, mode, t);
        let d = od.x;
        if (d > 0.004) {
            let lobCol = select(cNeg, cPos, od.y >= 0.0);
            // Soft volumetric glow (richer inner core + silky outer mist!)
            let dens = pow(max(d, 0.0), 1.15);
            accum += lobCol * dens * dt * 0.62 * gain * (0.92 + 0.18 * u_audioHigh());
            accum += vec3<f32>(0.95, 0.98, 1.15) * pow(max(d, 0.0), 2.8) * dt * 0.22 * gain;
        }
        // Subtle glowing golden nucleus + fine Bohr-style reference plane rings
        accum += vec3<f32>(1.65, 1.48, 1.12) * exp(-r * r * 42.0) * dt * 1.65;
        let ringA = exp(-abs(length(p.xz) - 3.6) * 28.0) * exp(-abs(p.y) * 28.0);
        let ringB = exp(-abs(length(p.xy) - 4.4) * 28.0) * exp(-abs(p.z) * 28.0);
        accum += vec3<f32>(0.68, 0.82, 1.05) * (ringA + ringB * 0.65) * dt * 0.28;
        dist += dt;
    }
    return vec4<f32>(safeColor(bg + accum), 1.0);
}
