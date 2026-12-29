// Scene 06: SOLARIS PRIME — Active Photosphere & Magnetic Coronal Loops (WGSL)

fn solarGranulationHQ(n: vec3<f32>, t: f32) -> f32 {
    let p = n * 4.8;
    let w1 = fbm3Fast(p * 1.15 + vec3<f32>(t * 0.08, -t * 0.06, t * 0.07));
    let w2 = fbm3Fast(p * 2.35 + vec3<f32>(w1 * 1.45 + t * 0.07));
    let cells = ridgedFbm3(p * 4.8 + vec3<f32>(w2 * 1.05, -t * 0.05, 0.0));
    let micro = fbm3Fast(p * 13.5 + vec3<f32>(t * 0.09, w1 * 1.6, 0.0));
    let fibrils = 0.5 + 0.5 * sin(micro * 16.0 + w2 * 8.0);
    return clamp(cells * 0.56 + w2 * 0.22 + micro * 0.18 + fibrils * 0.08, 0.0, 1.45);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);

    let t = u_worldTime();
    let flareAmt = mix(0.45, 1.55, u_paramA());
    let granDetail = mix(0.65, 1.5, u_paramB());
    let coronaAmt = mix(0.45, 1.45, u_paramC());

    let starR = 2.40;
    var col = deepSpaceSky(rd, u_seed() + 0.67);

    let b = dot(ro, rd);
    let c = dot(ro, ro) - starR * starR;
    let disc = b * b - c;
    var tHit = 1e6;
    var hit = false;

    if (disc > 0.0) {
        let th = -b - sqrt(disc);
        if (th > 0.0) {
            hit = true;
            tHit = th;
            let p = ro + rd * th;
            let n = normalize(p);
            let ndv = max(dot(n, -rd), 0.0);

            var rn = n;
            let rxz = rot2(t * 0.055) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;

            let gran = solarGranulationHQ(rn, t * 0.85) * granDetail;
            let spotField = fbm3Fast(rn * 2.5 + vec3<f32>(u_seed(), t * 0.02, 0.0));
            let umbra = smoothstep(0.65, 0.77, spotField);
            let faculae = smoothstep(0.54, 0.62, spotField) * (1.0 - smoothstep(0.62, 0.70, spotField)) * flareAmt;

            let heat = clamp(smoothstep(0.24, 1.02, gran), 0.0, 1.0) * (1.0 - 0.94 * umbra);
            let limb = pow(ndv, 0.82);
            let darkRed = vec3<f32>(0.14, 0.010, 0.002);
            let magma = vec3<f32>(0.88, 0.19, 0.015);
            let gold = vec3<f32>(1.48, 0.66, 0.09);
            let whiteHot = vec3<f32>(1.88, 1.24, 0.44);
            var surf = mix(darkRed, magma, smoothstep(0.0, 0.46, heat));
            surf = mix(surf, gold, smoothstep(0.42, 0.86, heat));
            surf = mix(surf, whiteHot, smoothstep(0.84, 1.0, heat) * 0.55);
            surf *= mix(0.24, 1.12, limb);
            surf += vec3<f32>(1.55, 0.68, 0.12) * faculae * 0.65;

            let rim = pow(max(1.0 - ndv, 0.0), 3.8);
            surf += vec3<f32>(1.65, 0.26, 0.03) * rim * 1.28 * (0.9 + 0.18 * u_audioBass());
            col = surf;
        }
    }

    let cR = starR + 2.15;
    let discC = b * b - (dot(ro, ro) - cR * cR);
    var accum = vec3<f32>(0.0);
    if (discC > 0.0) {
        let sqC = sqrt(discC);
        let t0 = max(0.0, -b - sqC);
        let t1 = min(select(1e6, tHit, hit), -b + sqC);
        if (t1 > t0) {
            let q = u_quality();
            let steps = select(select(select(34, 26, q == 2), 20, q == 1), 16, q == 0);
            let dt = (t1 - t0) / f32(steps);
            let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 17.3)) - 0.5) * 0.85;
            for (var i = 0; i < 36; i++) {
                if (i >= steps) { break; }
                let dRay = t0 + (f32(i) + 0.5 + jitter) * dt;
                let p = ro + rd * dRay;
                let r = length(p);
                let h = max(r - starR, 0.0);
                var n = p / max(r, 0.01);
                let nxz = rot2(t * 0.05) * n.xz;
                n.x = nxz.x; n.z = nxz.y;
                let cn = noise3(n * 3.8 + vec3<f32>(t * 0.14, -t * 0.10, r * 0.7)) * 0.68 + noise3(n * 7.6 - vec3<f32>(0.0, t * 0.12, r * 1.3)) * 0.32;
                let rayBurst = exp(-h * 2.25) * (0.14 + 0.92 * cn * cn);
                let cCol = mix(vec3<f32>(1.32, 0.22, 0.03), vec3<f32>(1.42, 0.64, 0.14), exp(-h * 2.4));
                accum += cCol * rayBurst * coronaAmt * dt * 0.20;

                if (h < 1.55) {
                    let ang = atan2(p.z, p.x) - t * 0.06;
                    for (var k = 0; k < 5; k++) {
                        let fk = f32(k);
                        let baseAng = fk * 1.256 + 0.35 + sin(fk * 2.3 + u_seed()) * 0.32;
                        let dAng = atan2(sin(ang - baseAng), cos(ang - baseAng));
                        let uAng = dAng * 2.0833;
                        let archH = 1.44 * (1.0 - uAng * uAng);
                        let lat = p.y - sin(fk * 1.9 + u_seed()) * 0.78;
                        if (archH > 0.02) {
                            let tube = length(vec2<f32>(h - archH, lat));
                            if (tube < 0.28) {
                                let flow = 0.62 + 0.38 * sin(dAng * 12.0 - t * 4.5 + fk * 1.7);
                                let lum = exp(-tube * tube * 34.0) * flow * flareAmt;
                                accum += vec3<f32>(1.68, 0.56, 0.10) * lum * dt * 0.92;
                            }
                        }
                    }
                }
            }
        }
    }
    return vec4<f32>(safeColor(col + accum), 1.0);
}
