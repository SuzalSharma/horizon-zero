// Scene 18: BINARY HORIZON — Twin Inspiraling Black Holes & Lensed Einstein Rings (WGSL)
// Exact Velocity Verlet two-body null geodesic integrator (NO vel renormalization!)
// with Doppler-beamed turbulent accretion disks, tidal L1 plasma bridge & clean deep starfield.

fn binDiskTexHQ(p: vec3<f32>, c: vec3<f32>, t: f32, phiOff: f32) -> vec2<f32> {
    let q = p - c;
    let r = length(q.xz);
    let a = atan2(q.z, q.x) + phiOff + t * (1.45 / pow(max(r, 0.9), 1.32));
    let logR = log(max(r, 0.45));
    let uv = vec2<f32>(cos(a + logR * 3.1), sin(a + logR * 3.1)) * (r * 0.65);
    let warp = fbm2(uv * 0.88 + vec2<f32>(r * 0.28, -t * 0.04));
    let n1 = fbm2(uv * 1.25 + vec2<f32>(warp * 1.45, -warp * 0.85));
    let wisps = noise2(uv * 2.8 + vec2<f32>(n1 * 2.4, t * 0.07));
    let dust = smoothstep(0.24, 0.78, noise2(uv * 2.1 + vec2<f32>(3.1, warp * 1.8)));
    let bright = smoothstep(0.18, 0.88, n1 * 0.56 + wisps * 0.42);
    let fil = pow(max(bright, 0.0), 1.25) * mix(0.26, 1.42, dust);
    return vec2<f32>(fil, clamp(0.22 + fil * 0.78, 0.0, 1.0));
}

fn binAccel(pos: vec3<f32>, vel: vec3<f32>, bh1: vec3<f32>, bh2: vec3<f32>, rs1: f32, rs2: f32) -> vec3<f32> {
    let q1 = pos - bh1;
    let q2 = pos - bh2;
    let r1_2 = max(dot(q1, q1), 0.08);
    let r2_2 = max(dot(q2, q2), 0.08);
    let r1 = sqrt(r1_2);
    let r2 = sqrt(r2_2);
    let h1 = cross(q1, vel);
    let h2 = cross(q2, vel);
    return -1.5 * rs1 * dot(h1, h1) * q1 / max(r1_2 * r1_2 * r1, 0.005)
           -1.5 * rs2 * dot(h2, h2) * q2 / max(r2_2 * r2_2 * r2, 0.005);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let orbitSpd = mix(0.22, 1.15, u_paramA());
    let sep = mix(3.15, 4.45, u_paramB());
    let plasma = mix(0.62, 1.42, u_paramC());

    let ph = t * orbitSpd;
    let bh1 = vec3<f32>(cos(ph) * sep, 0.0, sin(ph) * sep);
    let bh2 = -bh1;
    let rs1 = 0.86;
    let rs2 = 0.72;
    let q = u_quality();
    let maxSteps = select(select(select(168, 144, q == 2), 122, q == 1), 98, q == 0);

    var pos = ro;
    var vel = rd;
    var accum = vec3<f32>(0.0);
    var trans = 1.0;
    var minD1 = 999.0;
    var minD2 = 999.0;
    var absorbed = false;
    var crossings = 0;

    for (var i = 0; i < 170; i++) {
        if (i >= maxSteps) { break; }
        let r1 = length(pos - bh1);
        let r2 = length(pos - bh2);
        minD1 = min(minD1, r1);
        minD2 = min(minD2, r2);
        if (r1 < rs1 * 1.01 || r2 < rs2 * 1.01) { absorbed = true; break; }
        let rMin = min(r1, r2);
        if (length(pos) > 38.0 && dot(pos, vel) > 0.0) { break; }

        let baseDt = clamp(0.106 * max(rMin - 0.56, 0.22), 0.042, 1.55);
        let dt = select(baseDt, min(baseDt, 0.105 + abs(pos.y) * 0.18), rMin < 7.2 && abs(pos.y) < 1.2);

        // Exact Velocity Verlet (no velocity renormalization!)
        let a1 = binAccel(pos, vel, bh1, bh2, rs1, rs2);
        let nextPos = pos + vel * dt + 0.5 * a1 * dt * dt;
        let a2 = binAccel(nextPos, vel + a1 * dt, bh1, bh2, rs1, rs2);
        let nextVel = vel + 0.5 * (a1 + a2) * dt;

        // Continuous midplane crossings (cleanly spaced disks + soft tidal L1 plasma bridge)
        if ((pos.y * nextPos.y) <= 0.0 && crossings < 5) {
            let f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
            let hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
            let d1 = length(hit.xz - bh1.xz);
            let d2 = length(hit.xz - bh2.xz);
            let hitR = length(hit.xz);

            let w1 = smoothstep(rs1 * 1.92, rs1 * 2.55, d1) * pow(smoothstep(4.25, 2.05, d1), 1.25);
            let w2 = smoothstep(rs2 * 1.92, rs2 * 2.55, d2) * pow(smoothstep(3.75, 1.85, d2), 1.25);
            // Tidal plasma stream curving around the L1 Lagrange point between both horizons
            let bridge = exp(-pow(hitR / max(sep * 0.92, 1.0), 2.2)) * exp(-pow(abs(d1 - d2) * 0.72, 2.0)) * smoothstep(rs1 * 1.75, rs1 * 2.4, min(d1, d2)) * 0.55;
            let mask = clamp(w1 + w2 + bridge * 0.65, 0.0, 1.0);

            if (mask > 0.01) {
                crossings += 1;
                let nd1 = binDiskTexHQ(hit, bh1, t, 0.0);
                let nd2 = binDiskTexHQ(hit, bh2, -t * 1.12, 2.1);
                let tex = max(nd1.x * w1, nd2.x * w2) + bridge * 0.42 * (nd1.x + nd2.x);
                let dens = clamp(max(nd1.y * w1, nd2.y * w2) + bridge * 0.35, 0.0, 0.95);

                // Relativistic Doppler beaming per orbiting accretion disk
                let dirSrc = -normalize(vel + vec3<f32>(1e-6));
                let q1h = hit - bh1; let q2h = hit - bh2;
                let tang1 = normalize(vec3<f32>(-q1h.z, 0.0, q1h.x) + vec3<f32>(1e-6));
                let tang2 = normalize(vec3<f32>(q2h.z, 0.0, -q2h.x) + vec3<f32>(1e-6));
                let dop1 = clamp(1.0 + 0.42 * dot(dirSrc, tang1), 0.55, 1.55);
                let dop2 = clamp(1.0 + 0.42 * dot(dirSrc, tang2), 0.55, 1.55);
                let blend = smoothstep(0.08, 0.92, w2 / max(w1 + w2, 0.01));
                let dop = mix(dop1, dop2, blend);

                let c1 = mix(vec3<f32>(1.05, 0.34, 0.05), vec3<f32>(1.65, 1.15, 0.60), clamp(tex * 1.15, 0.0, 1.0));
                let c2 = mix(vec3<f32>(0.10, 0.52, 1.38), vec3<f32>(0.78, 0.92, 1.65), clamp(tex * 1.15, 0.0, 1.0));
                let dCol = mix(c1, c2, blend);
                let orderGain = select(select(0.50, 0.85, crossings == 2), 1.0, crossings == 1);
                let emit = dCol * (0.06 + tex * 1.28) * pow(dop, 1.35) * plasma * mask * orderGain;
                accum += trans * emit;
                trans *= (1.0 - clamp(dens * mask * orderGain, 0.0, 0.95));
            }
        }
        if (trans < 0.016) { break; }
        pos = nextPos;
        vel = nextVel;
    }

    var col = accum;
    let pr1 = exp(-abs(minD1 - rs1 * 1.50) * 40.0);
    let pr2 = exp(-abs(minD2 - rs2 * 1.50) * 40.0);
    let ring = vec3<f32>(1.45, 0.86, 0.34) * pr1 + vec3<f32>(0.42, 0.92, 1.55) * pr2;
    if (!absorbed) {
        col += trans * ring * 1.15;
        let sky = deepSpaceSky(normalize(vel + vec3<f32>(1e-6)), u_seed() + 0.21);
        let starLuma = dot(sky, vec3<f32>(0.2126, 0.7152, 0.0722));
        col += trans * sky * mix(0.40, 1.05, smoothstep(0.06, 0.45, starLuma));
    } else {
        col += trans * ring * 0.22;
    }
    return vec4<f32>(safeColor(col), 1.0);
}
