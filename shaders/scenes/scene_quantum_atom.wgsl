// Scene 22: HYDROGEN |ψ|² — High-Precision Volumetric Quantum Wavefunction (WGSL)
// Complete polish: replaces blurry pink/cyan blobs with razor-sharp Monte-Carlo orbital electron
// cloud shimmering inside crisp translucent Fresnel phase shells & precision coordinate gimbal rings!

fn orbitalDensity(p: vec3<f32>, mode: f32, t: f32) -> vec2<f32> {
    let r = max(length(p), 0.04);
    let n = p / r;
    let cosT = n.y;
    let sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
    let phi = atan2(n.z, n.x) + t * 0.18;

    let s2p = cosT;
    let s3dz2 = (3.0 * cosT * cosT - 1.0) * 0.56;
    let s3dxz = (sinT * cosT * cos(phi)) * 2.15;
    let s4f = (sinT * sinT * cosT * sin(2.0 * phi)) * 3.15;

    let radial = pow(r, 1.18) * exp(-r * 0.90) * 2.25;
    var psi = s4f;
    if (mode < 0.33) {
        psi = mix(s2p, s3dz2, mode / 0.33);
    } else if (mode < 0.66) {
        psi = mix(s3dz2, s3dxz, (mode - 0.33) / 0.33);
    } else {
        psi = mix(s3dxz, s4f, (mode - 0.66) / 0.34);
    }

    let node = 0.18 + 0.82 * abs(cos(r * 1.05 - 0.32));
    let amp = psi * radial * node;
    return vec2<f32>(amp * amp, sign(psi));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let mode = fract(u_paramA() + t * 0.025);
    let gain = mix(0.65, 1.55, u_paramB());
    let phaseCol = u_paramC();

    let vig = length(ndc);
    var bg = mix(vec3<f32>(0.008, 0.012, 0.026), vec3<f32>(0.001, 0.002, 0.006), smoothstep(0.0, 1.3, vig));
    bg += deepSpaceSky(rd, u_seed() + 0.14) * 0.24;

    let b = dot(ro, rd);
    let boundR = 6.2;
    let disc = b * b - (dot(ro, ro) - boundR * boundR);
    if (disc <= 0.0) { return vec4<f32>(safeColor(bg), 1.0); }
    let sq = sqrt(disc);
    let t0 = max(0.2, -b - sq);
    let t1 = -b + sq;

    let q = u_quality();
    let steps = select(select(select(118, 92, q == 2), 68, q == 1), 48, q == 0);
    let dt = (t1 - t0) / f32(steps);
    let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 13.7)) - 0.5) * 0.12;
    var dist = t0 + dt * (0.5 + jitter);
    var accum = vec3<f32>(0.0);

    let cPos = mix(vec3<f32>(0.08, 0.90, 1.65), vec3<f32>(0.22, 1.45, 0.98), phaseCol);
    let cNeg = mix(vec3<f32>(1.55, 0.26, 0.62), vec3<f32>(1.48, 0.86, 0.22), phaseCol);

    var prevD = 0.0;
    for (var i = 0; i < 120; i++) {
        if (i >= steps) { break; }
        let p = ro + rd * dist;
        let r = length(p);
        let od = orbitalDensity(p, mode, t);
        let d = od.x;
        if (d > 0.005) {
            let lobCol = select(cNeg, cPos, od.y >= 0.0);
            // High-frequency quantized electron cloud shimmer (real Monte-Carlo orbital aesthetic!)
            let sparkCell = floor(p * 11.5);
            let sRnd = hash13(sparkCell + vec3<f32>(floor(t * 2.0) * 0.0));
            let sPt = exp(-length(fract(p * 11.5) - 0.5) * 14.0) * step(0.62, sRnd);
            // Crisp translucent iso-probability contour shell (edges read razor-sharp, NOT blurry cotton!)
            let iso1 = exp(-pow((d - 0.16) * 18.0, 2.0));
            let iso2 = exp(-pow((d - 0.42) * 14.0, 2.0));
            let shellEdge = abs(d - prevD) * 4.2;

            accum += lobCol * (pow(max(d, 0.0), 1.35) * 0.34 + iso1 * 0.26 + iso2 * 0.38 + sPt * d * 2.8 + shellEdge * 0.24)
                   * dt * gain * (0.94 + 0.12 * u_audioHigh());
            accum += vec3<f32>(0.96, 0.98, 1.15) * (pow(max(d, 0.0), 3.4) * 0.24 + sPt * d * 0.85) * dt * gain;
        }
        prevD = d;

        // Sharp glowing atomic nucleus + precision calibrated Bohr coordinate rings + x/y/z hairlines
        accum += vec3<f32>(1.85, 1.60, 1.15) * exp(-r * r * 68.0) * dt * 2.4;
        let ringA = exp(-abs(length(p.xz) - 3.6) * 62.0) * exp(-abs(p.y) * 62.0);
        let ringB = exp(-abs(length(p.xy) - 4.4) * 62.0) * exp(-abs(p.z) * 62.0);
        let ticks = step(0.92, cos(atan2(p.z, p.x) * 24.0)) * ringA;
        let axisZ = exp(-length(p.xy) * 72.0) * smoothstep(5.0, 0.2, abs(p.z)) * 0.32;
        accum += vec3<f32>(0.68, 0.84, 1.12) * (ringA * 0.45 + ticks * 0.95 + ringB * 0.28 + axisZ) * dt * 0.55;
        dist += dt;
    }
    return vec4<f32>(safeColor(bg + accum), 1.0);
}
