// Scene 06: SOLARIS PRIME — NASA SDO AIA 171Å/304Å Photosphere, Sunspots & Braided Loops (WGSL)
// Features razor-crisp convective granulation, dark sunspot umbra/penumbra active regions,
// fine braided coronal magnetic flux ropes, spicules on the limb & delicate eclipse polar plumes!

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let flareAmt = mix(0.65, 1.55, u_paramA());
    let granDetail = mix(0.85, 1.65, u_paramB());
    let coronaAmt = mix(0.60, 1.45, u_paramC());

    let starR = 2.40;
    var col = deepSpaceSky(rd, u_seed() + 0.67) * 0.90;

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
            let rxz = rot2(t * 0.032) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;

            // Real SDO photosphere + fine crisp convection supergranulation network
            var surf = solarPhotosphere(rn, t, granDetail);
            let granFine = ridgedFbm3(rn * 22.0 + vec3<f32>(t * 0.02, -t * 0.015, 0.0));
            surf *= 0.84 + 0.34 * granFine;

            // Active magnetic sunspot groups (dark umbra + filamentary penumbra + bright faculae ring!)
            let spotField = fbm3(rn * 4.4 + vec3<f32>(u_seed() * 1.7 + 1.2, 0.3, -0.8));
            let latBand = exp(-pow((abs(rn.y) - 0.28) * 5.2, 2.0));
            let spotMask = spotField * (0.45 + 0.55 * latBand);
            let penumbra = smoothstep(0.64, 0.72, spotMask);
            let umbra = smoothstep(0.71, 0.78, spotMask);
            let faculae = smoothstep(0.56, 0.65, spotMask) * (1.0 - penumbra) * flareAmt;
            surf = mix(surf, surf * vec3<f32>(0.28, 0.14, 0.06), penumbra * 0.72);
            surf = mix(surf, vec3<f32>(0.04, 0.012, 0.004), umbra * 0.88);
            surf += vec3<f32>(2.4, 1.48, 0.62) * faculae * 0.52;

            // Authentic Eddington limb darkening (incandescent yellow-white core -> deep burnt-crimson limb)
            let ld = mix(vec3<f32>(0.42, 0.13, 0.03), vec3<f32>(1.18, 1.05, 0.88), pow(ndv, 0.52));
            surf *= ld;

            // Razor chromospheric H-alpha rim & fine spicule hairs
            let spiculeN = noise3(rn * 48.0 + vec3<f32>(0.0, t * 0.18, 0.0));
            let rim = pow(max(1.0 - ndv, 0.0), 4.6) * (0.75 + 0.55 * spiculeN);
            surf += vec3<f32>(2.25, 0.44, 0.04) * rim * 1.55 * (0.9 + 0.14 * u_audioBass());
            col = surf;
        }
    }

    // Crisp delicate eclipse-style radial coronal streamers & polar plumes (NO muddy orange screen wash!)
    let bLine = length(cross(ro, rd));
    if (!hit || bLine > starR * 0.985) {
        let hOut = max(bLine - starR, 0.0);
        let cp = ro + rd * (-b) + vec3<f32>(1e-6);
        let ang2d = atan2(cp.y, cp.x);
        // Fine radial streamers + gentle eclipse-style polar plumes (smooth silk, zero bicycle spokes!)
        let fineRays = 0.76 + 0.24 * fbm3Fast(vec3<f32>(cos(ang2d) * 3.4, sin(ang2d) * 3.4, hOut * 0.22 - t * 0.025));
        let plumes = 0.84 + 0.16 * sin(ang2d * 18.0 + noise2(vec2<f32>(ang2d * 5.0, hOut * 0.4)) * 2.2);
        let spiculeRim = exp(-hOut * 28.0) * (0.72 + 0.45 * noise2(vec2<f32>(ang2d * 48.0, t * 0.35)));
        let corona = (exp(-hOut * 3.1) * 0.48 + exp(-hOut * 0.95) * 0.10) * fineRays * plumes * coronaAmt;
        col += vec3<f32>(2.15, 0.52, 0.08) * spiculeRim * 0.72 * coronaAmt;
        col += mix(vec3<f32>(1.65, 0.68, 0.18), vec3<f32>(0.85, 0.24, 0.06), smoothstep(0.0, 1.5, hOut)) * corona;
    }

    // Smooth silky braided magnetic prominence flux ropes arcing cleanly out of active regions!
    let cR = starR + 1.95;
    let discC = b * b - (dot(ro, ro) - cR * cR);
    var accum = vec3<f32>(0.0);
    if (discC > 0.0) {
        let sqC = sqrt(discC);
        let t0 = max(0.0, -b - sqC);
        let t1 = min(select(1e6, tHit, hit), -b + sqC);
        if (t1 > t0) {
            let q = u_quality();
            let steps = select(select(select(76, 58, q == 2), 42, q == 1), 30, q == 0);
            let dt = (t1 - t0) / f32(steps);
            let jitter = (hash12(in.uv * u_res() + vec2<f32>(fract(u_time()) * 17.3)) - 0.5) * 0.08;
            for (var i = 0; i < 80; i++) {
                if (i >= steps) { break; }
                let dRay = t0 + (f32(i) + 0.5 + jitter) * dt;
                let p = ro + rd * dRay;
                let r = length(p);
                let h = r - starR;
                if (h < -0.04 || h > 1.75) { continue; }

                let ang = atan2(p.z, p.x) - t * 0.032;
                for (var k = 0; k < 5; k++) {
                    let fk = f32(k);
                    let baseAng = fk * 1.2566 + 0.35;
                    let dAng = atan2(sin(ang - baseAng), cos(ang - baseAng));
                    let span = 0.44 + 0.14 * sin(fk * 2.3);
                    let uA = dAng / span;
                    if (abs(uA) < 1.0) {
                        let archMax = 0.62 + 0.52 * fract(sin(fk * 19.7) * 43.1);
                        let archH = archMax * pow(max(1.0 - uA * uA, 0.0), 0.62);
                        let latOff = p.y - (sin(fk * 2.7 + 0.5) * 0.65);
                        let tw = uA * 5.2 + fk * 1.4;
                        let sA = length(vec2<f32>(h - archH, latOff - sin(tw) * 0.038));
                        let sB = length(vec2<f32>(h - archH * 0.88 - cos(tw) * 0.030, latOff + sin(tw + 2.1) * 0.042));
                        let sC = length(vec2<f32>(h - archH * 0.74, latOff + cos(tw + 1.0) * 0.046));
                        let minD = min(min(sA, sB), sC);
                        if (minD < 0.20) {
                            let flow = 0.64 + 0.36 * sin(uA * 10.0 - t * 3.4 + fk * 2.1);
                            let eA = exp(-sA * sA * 165.0) * flow;
                            let eB = exp(-sB * sB * 215.0) * (1.12 - flow * 0.35) * 0.76;
                            let eC = exp(-sC * sC * 265.0) * 0.58;
                            let halo = exp(-minD * 18.0) * 0.08;
                            let footFade = smoothstep(-0.04, 0.12, h);
                            let coreCol = vec3<f32>(2.4, 1.62, 0.68);
                            let edgeCol = vec3<f32>(1.85, 0.42, 0.05);
                            let cLoop = mix(edgeCol, coreCol, exp(-minD * 16.0));
                            accum += cLoop * (eA + eB + eC + halo) * footFade * flareAmt * dt * 1.35;
                        }
                    }
                }
            }
        }
    }
    return vec4<f32>(safeColor(col + accum), 1.0);
}
