// Scene 06: SOLARIS PRIME — Photoreal MHD Solar Photosphere & Braided Coronal Loops (WGSL)
// Eliminates stipple noise & flat cutoff arches: smooth multi-strand plasma flux tubes arcing
// across active latitudes + crisp convective granulation + warm white-gold limb glow.

fn solarGranulationHQ(n: vec3<f32>, t: f32) -> f32 {
    let p = n * 5.4;
    let w1 = fbm3Fast(p * 1.1 + vec3<f32>(t * 0.06, -t * 0.05, t * 0.05));
    let w2 = fbm3Fast(p * 2.25 + vec3<f32>(w1 * 1.35 + t * 0.05));
    let cells = ridgedFbm3(p * 5.2 + vec3<f32>(w2 * 0.95, -t * 0.04, 0.0));
    let fine = fbm3Fast(p * 14.5 + vec3<f32>(t * 0.07, w1 * 1.4, 0.0));
    return clamp(cells * 0.62 + w2 * 0.20 + fine * 0.24, 0.0, 1.45);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let flareAmt = mix(0.50, 1.55, u_paramA());
    let granDetail = mix(0.75, 1.55, u_paramB());
    let coronaAmt = mix(0.50, 1.45, u_paramC());

    let starR = 2.40;
    var col = deepSpaceSky(rd, u_seed() + 0.67) * 0.85;

    let b = dot(ro, rd);
    let disc = b * b - (dot(ro, ro) - starR * starR);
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
            let rxz = rot2(t * 0.045) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;

            let gran = solarGranulationHQ(rn, t * 0.85) * granDetail;
            let spotField = fbm3Fast(rn * 2.8 + vec3<f32>(u_seed(), t * 0.015, 0.0));
            let umbra = smoothstep(0.66, 0.78, spotField);
            let penumbra = smoothstep(0.58, 0.68, spotField) * (1.0 - umbra);
            let faculae = smoothstep(0.53, 0.60, spotField) * (1.0 - smoothstep(0.60, 0.68, spotField)) * flareAmt;

            let heat = clamp(smoothstep(0.22, 1.04, gran), 0.0, 1.0) * (1.0 - 0.92 * umbra - 0.38 * penumbra);
            let limb = pow(ndv, 0.62);
            var surf = mix(vec3<f32>(0.10, 0.008, 0.001), vec3<f32>(0.92, 0.19, 0.012), smoothstep(0.0, 0.44, heat));
            surf = mix(surf, vec3<f32>(1.56, 0.72, 0.10), smoothstep(0.40, 0.84, heat));
            surf = mix(surf, vec3<f32>(2.15, 1.48, 0.62), smoothstep(0.82, 1.0, heat) * 0.72);
            surf *= mix(0.28, 1.15, limb);
            surf += vec3<f32>(1.85, 0.92, 0.24) * faculae * 0.65;

            let rim = pow(max(1.0 - ndv, 0.0), 3.4);
            surf += vec3<f32>(1.78, 0.34, 0.04) * rim * 1.38 * (0.9 + 0.16 * u_audioBass());
            col = surf;
        }
    }

    // Silky noise-free radial corona glow outside photosphere
    let bLine = length(cross(ro, rd));
    if (!hit || bLine > starR * 0.98) {
        let hOut = max(bLine - starR, 0.0);
        let ang2d = atan2(cross(ro, rd).y, dot(cross(ro, rd), normalize(vec3<f32>(0.3, 0.0, 0.9))));
        let streamers = 0.68 + 0.32 * noise2(vec2<f32>(ang2d * 4.5 + t * 0.08, hOut * 0.9));
        let glow = (exp(-hOut * 2.15) * 0.42 + exp(-hOut * 0.72) * 0.14) * streamers * coronaAmt;
        col += mix(vec3<f32>(1.45, 0.48, 0.08), vec3<f32>(1.05, 0.24, 0.03), smoothstep(0.0, 1.8, hOut)) * glow;
    }

    // Smooth braided magnetic flux-loop arches (zero stipple jitter!)
    let cR = starR + 2.05;
    let discC = b * b - (dot(ro, ro) - cR * cR);
    var accum = vec3<f32>(0.0);
    if (discC > 0.0) {
        let sqC = sqrt(discC);
        let t0 = max(0.0, -b - sqC);
        let t1 = min(select(1e6, tHit, hit), -b + sqC);
        if (t1 > t0) {
            let q = u_quality();
            let steps = select(select(select(46, 36, q == 2), 26, q == 1), 20, q == 0);
            let dt = (t1 - t0) / f32(steps);
            let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 17.3)) - 0.5) * 0.16;
            for (var i = 0; i < 48; i++) {
                if (i >= steps) { break; }
                let dRay = t0 + (f32(i) + 0.5 + jitter) * dt;
                let p = ro + rd * dRay;
                let r = length(p);
                let h = r - starR;
                if (h < -0.05 || h > 1.85) { continue; }

                let ang = atan2(p.z, p.x) - t * 0.045;
                for (var k = 0; k < 4; k++) {
                    let fk = f32(k);
                    let baseAng = fk * 1.5708 + 0.52;
                    let dAng = atan2(sin(ang - baseAng), cos(ang - baseAng));
                    let span = 0.52 + 0.12 * sin(fk * 2.1);
                    let uA = dAng / span;
                    if (abs(uA) < 1.0) {
                        let archMax = 0.92 + 0.42 * fract(sin(fk * 12.7) * 43.1);
                        let archH = archMax * sqrt(max(1.0 - uA * uA, 0.0));
                        let latOff = p.y - sin(fk * 2.4 + 0.4) * 0.68;
                        let strand1 = length(vec2<f32>(h - archH, latOff));
                        let strand2 = length(vec2<f32>(h - archH * 0.78, latOff + 0.09 * sin(uA * 3.14)));
                        if (min(strand1, strand2) < 0.24) {
                            let flow = 0.62 + 0.38 * sin(uA * 9.0 - t * 4.2 + fk * 1.9);
                            let s1 = exp(-strand1 * strand1 * 115.0) * flow;
                            let s2 = exp(-strand2 * strand2 * 145.0) * (1.15 - flow * 0.4) * 0.72;
                            let footFade = smoothstep(-0.04, 0.16, h);
                            let cLoop = mix(vec3<f32>(1.65, 0.40, 0.05), vec3<f32>(2.15, 1.38, 0.42), exp(-min(strand1, strand2) * 14.0));
                            accum += cLoop * (s1 + s2) * footFade * flareAmt * dt * 1.25;
                        }
                    }
                }
            }
        }
    }
    return vec4<f32>(safeColor(col + accum), 1.0);
}
