// Scene 18: BINARY HORIZON — Twin Inspiraling Black Holes & Lensed Einstein Rings (WGSL)

fn binDiskTexHQ(p: vec3<f32>, c: vec3<f32>, t: f32, phiOff: f32) -> f32 {
    let q = p - c;
    let r = length(q.xz);
    let a = atan2(q.z, q.x) + phiOff + t * (1.3 / pow(max(r, 0.8), 1.25));
    let logR = log(max(r, 0.4));
    let uv = vec2<f32>(cos(a + logR * 2.8), sin(a + logR * 2.8)) * r * 0.62;
    let warp = fbm2(uv * 0.78 + vec2<f32>(r * 0.25, -t * 0.03));
    let n1 = fbm2(uv + vec2<f32>(warp * 1.15, -warp * 0.65));
    let wisps = noise2(uv * 2.4 + vec2<f32>(n1 * 2.2, t * 0.06));
    let rings = 0.40 + 0.60 * pow(max(0.5 + 0.5 * sin(r * 8.5 + n1 * 4.4), 0.0), 1.9);
    return max(smoothstep(0.18, 0.88, n1 * 0.62 + wisps * 0.44) * rings, 0.0);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let orbitSpd = mix(0.25, 1.3, u_paramA());
    let sep = mix(2.45, 3.65, u_paramB());
    let plasma = mix(0.58, 1.45, u_paramC());

    let ph = t * orbitSpd;
    let bh1 = vec3<f32>(cos(ph) * sep, 0.0, sin(ph) * sep);
    let bh2 = -bh1;
    let rs1 = 0.90;
    let rs2 = 0.78;
    let q = u_quality();
    let maxSteps = select(select(124, 98, q == 1), 72, q == 0);

    var pos = ro;
    var vel = rd;
    var accum = vec3<f32>(0.0);
    var trans = 1.0;
    var minD1 = 999.0;
    var minD2 = 999.0;
    var absorbed = false;
    var crossings = 0;

    for (var i = 0; i < 128; i++) {
        if (i >= maxSteps) { break; }
        let q1 = pos - bh1;
        let q2 = pos - bh2;
        let r1 = length(q1);
        let r2 = length(q2);
        minD1 = min(minD1, r1);
        minD2 = min(minD2, r2);
        if (r1 < rs1 * 0.98 || r2 < rs2 * 0.98) { absorbed = true; break; }
        let rMin = min(r1, r2);
        if (length(pos) > 36.0 && dot(pos, vel) > 0.0) { break; }

        var dt = clamp(0.068 * max(rMin - 0.65, 0.22), 0.036, 1.25);
        if (rMin < 6.5 && abs(pos.y) < 1.0) { dt = min(dt, 0.095 + abs(pos.y) * 0.16); }

        let h1 = cross(q1, vel);
        let h2 = cross(q2, vel);
        let r1_2 = max(r1 * r1, 0.10);
        let r2_2 = max(r2 * r2, 0.10);
        let acc = -1.5 * rs1 * dot(h1, h1) * q1 / max(r1_2 * r1_2 * r1, 0.008)
                  -1.5 * rs2 * dot(h2, h2) * q2 / max(r2_2 * r2_2 * r2, 0.008);

        let nextVel = normalize(vel + acc * dt);
        let nextPos = pos + (vel + nextVel) * (0.5 * dt);

        if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {
            let f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
            let hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
            let d1 = length(hit.xz - bh1.xz);
            let d2 = length(hit.xz - bh2.xz);
            let hitR = length(hit.xz);
            let w1 = smoothstep(3.85, 1.55, d1) * smoothstep(rs1 * 1.48, rs1 * 1.95, d1);
            let w2 = smoothstep(3.45, 1.35, d2) * smoothstep(rs2 * 1.48, rs2 * 1.85, d2);
            let br = exp(-pow(hitR / max(sep * 1.05, 1.0), 2.4)) * exp(-pow(abs(d1 - d2) * 0.85, 2.0)) * 0.42;
            let mask = clamp(w1 * 0.96 + w2 * 0.96 + br * 0.65, 0.0, 1.0);
            if (mask > 0.02) {
                crossings += 1;
                let tex = max(binDiskTexHQ(hit, bh1, t, 0.0) * w1, binDiskTexHQ(hit, bh2, -t, 2.1) * w2);
                let blend = smoothstep(0.05, 0.95, w2 / max(w1 + w2, 0.01));
                let c1 = mix(vec3<f32>(0.95, 0.34, 0.06), vec3<f32>(1.52, 1.06, 0.56), clamp(tex * 1.15, 0.0, 1.0));
                let c2 = mix(vec3<f32>(0.08, 0.48, 1.32), vec3<f32>(0.76, 0.88, 1.55), clamp(tex * 1.15, 0.0, 1.0));
                let dCol = mix(c1, c2, blend);
                let edgeSoft = smoothstep(0.02, 0.35, mask);
                let brTex = br * (0.25 + 0.75 * tex);
                let emit = dCol * (0.08 + tex * 1.12 + brTex * 0.45) * plasma * edgeSoft * select(0.76, 1.0, crossings == 1);
                accum += trans * select(min(emit, vec3<f32>(2.4)), emit, crossings == 1);
                let opac = smoothstep(0.08, 0.72, mask);
                trans *= (1.0 - clamp(max(mask * 0.94, opac * 0.985), 0.0, 0.992));
            }
        }
        if (trans < 0.02) { break; }
        pos = nextPos;
        vel = nextVel;
    }

    var col = accum;
    let pr1 = exp(-abs(minD1 - rs1 * 1.48) * 38.0);
    let pr2 = exp(-abs(minD2 - rs2 * 1.48) * 38.0);
    let ring = vec3<f32>(1.25, 0.76, 0.28) * pr1 + vec3<f32>(0.38, 0.88, 1.45) * pr2;
    col += select(trans * (ring * 1.65 + deepSpaceSky(vel, u_seed() + 0.21)), trans * ring * 0.52, absorbed);
    return vec4<f32>(safeColor(col), 1.0);
}
