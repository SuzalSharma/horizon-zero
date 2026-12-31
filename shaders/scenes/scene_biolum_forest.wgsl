// Scene 23: SPORE GROVE — Photorealistic Twilight Pacific-Northwest / Avatar Redwood Sanctuary (WGSL)
// Complete overhaul: removes flat grey straws & floating smudge brook!
// Features:
//  - True cylindrical normal-lit gnarled ancient redwood trunks with furrowed bark, flaring roots & limbs
//  - Delicate backlit fern fronds framing the ground, glossy mossy river boulders & Fresnel-reflective brook
//  - Diagonal moonlit volumetric shafts slicing through lacy layered canopy silhouettes
//  - Drifting golden fireflies, cyan bioluminescent foxfire moss veins & ground mist!

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let ro = u_camPos();
    let t = u_worldTime();

    let mistAmt = mix(0.65, 1.35, u_paramA());
    let sporeAmt = mix(0.65, 1.65, u_paramB());
    let moonGain = mix(0.75, 1.45, u_paramC());

    let moonDir = normalize(vec3<f32>(0.24, 0.62, -0.74));
    let skyTop = vec3<f32>(0.005, 0.018, 0.038);
    let mistCol = vec3<f32>(0.020, 0.072, 0.096);
    var col = mix(mistCol, skyTop, smoothstep(-0.08, 0.68, rd.y));
    col += deepSpaceSky(rd, u_seed() + 0.19) * 0.28 * smoothstep(0.10, 0.65, rd.y);

    // Crisp distant moon glow filtering above the canopy opening
    let md = max(dot(rd, moonDir), 0.0);
    col += vec3<f32>(0.34, 0.62, 0.84) * pow(md, 14.0) * 0.65 * moonGain;
    col += vec3<f32>(1.15, 1.32, 1.45) * smoothstep(0.9965, 0.9994, md) * 0.95 * moonGain;

    // 3 Parallax layers of cylindrical gnarled redwood trunks with bark normal shading, limbs & foxfire!
    for (var li = 0; li < 3; li++) {
        let fl = f32(li);
        let depthT = fl / 2.0;
        let dens = mix(11.5, 4.2, depthT);
        let scrollX = rd.x * dens + (ro.x * 0.035 + t * 0.008) * (0.35 + fl * 0.45) + fl * 6.7;
        let cell = floor(scrollX);
        let h = hash12(vec2<f32>(cell, fl * 13.7 + 2.3));
        if (h > 0.34) {
            let centerOff = (0.28 + 0.44 * fract(h * 9.3));
            let localX = fract(scrollX) - centerOff;
            let curve = sin(rd.y * 1.9 + h * 14.0) * 0.032 + (noise2(vec2<f32>(rd.y * 2.5, h * 9.0)) - 0.5) * 0.025;
            let rootFlare = exp(-max(rd.y + 0.24, 0.0) * 8.5) * mix(0.08, 0.19, depthT);
            let trunkW = mix(0.052, 0.135, fract(h * 5.7)) + rootFlare;

            let dx = localX - curve;
            // Spreading diagonal gnarled branches high on foreground & mid trees
            var dBranch = 10.0;
            if (rd.y > 0.05 && li >= 1) {
                let bSide = select(-1.0, 1.0, fract(h * 7.1) > 0.5);
                let bY = 0.22 + fract(h * 11.3) * 0.18;
                let bCurve = bY + max(dx * bSide, 0.0) * 0.42 + sin(dx * 8.0) * 0.015;
                let bW = max(trunkW * 0.32 * exp(-abs(dx) * 3.5), 0.004);
                if (dx * bSide > -trunkW * 0.3 && abs(dx) < 0.48) {
                    dBranch = abs(rd.y - bCurve) - bW;
                }
            }

            let distT = abs(dx);
            let maskT = smoothstep(trunkW, trunkW * 0.80, distT);
            let maskB = smoothstep(0.012, -0.004, dBranch);
            let mask = max(maskT, maskB);

            if (mask > 0.01) {
                // Cylindrical surface normal facing viewer + furrowed vertical redwood bark relief
                let nx = clamp(dx / max(trunkW, 0.01), -1.0, 1.0);
                let nz = sqrt(max(1.0 - nx * nx, 0.0));
                let bark1 = fbm2(vec2<f32>(nx * 9.5 + cell * 3.1, rd.y * 22.0));
                let bark2 = noise2(vec2<f32>(nx * 26.0, rd.y * 46.0));
                let nCyl = normalize(vec3<f32>(nx * 0.88 + (bark1 - 0.5) * 0.35, (bark2 - 0.5) * 0.12, nz));
                let lDiff = max(dot(nCyl, normalize(vec3<f32>(0.42, 0.55, 0.65))), 0.0);
                let rim = pow(max(1.0 - nz, 0.0), 2.8) * smoothstep(-0.2, 0.6, nx * 0.5 + 0.5);

                // Subtle glowing cyan bioluminescent shelf-moss & bark veins near roots
                let moss = pow(max(fbm2(vec2<f32>(nx * 6.0 + cell, rd.y * 12.0 + h * 7.0)), 0.0), 5.5) * smoothstep(0.14, -0.24, rd.y);
                let litMoss = moss * step(0.55, fract(h * 4.3));

                let baseBark = vec3<f32>(0.012, 0.010, 0.009) * (0.45 + 0.95 * bark1 * 0.7 + 0.3 * bark2);
                let litTrunk = baseBark * (0.35 + 1.45 * lDiff)
                             + vec3<f32>(0.08, 0.36, 0.44) * rim * 0.38 * moonGain * (0.35 + 0.65 * depthT)
                             + vec3<f32>(0.06, 0.92, 0.74) * litMoss * 0.92 * sporeAmt;

                let fogMix = mix(0.76, 0.12, depthT) * clamp(mistAmt, 0.4, 1.35);
                col = mix(col, mix(litTrunk, mistCol * 0.88, clamp(fogMix, 0.0, 0.90)), mask);
            }
        }
    }

    // Diagonal volumetric moonlight shafts piercing between trunks
    let rProj = ndc.x * 0.78 - ndc.y * 0.46;
    let rN = fbm2(vec2<f32>(rProj * 4.2 + t * 0.018, ndc.y * 0.55));
    let shafts = pow(0.5 + 0.5 * sin(rProj * 11.0 + rN * 3.8), 6.0);
    col += vec3<f32>(0.16, 0.52, 0.66) * shafts * smoothstep(-0.32, 0.82, rd.y) * 0.24 * moonGain;

    // Lacy overhanging canopy foliage framing the top of the frame (pine/fern needles silhouette)
    let canN = fbm2(vec2<f32>(rd.x * 5.8, rd.y * 4.2 + 1.9)) * 0.55 + noise2(vec2<f32>(rd.x * 24.0, rd.y * 18.0)) * 0.45;
    let canMask = smoothstep(0.28, 0.56, rd.y + (canN - 0.52) * 0.34);
    col = mix(col, vec3<f32>(0.002, 0.007, 0.011), canMask * 0.88);

    // Lush mossy forest floor + Fresnel-reflective dark stream with organic rocks & dappled water sheen!
    if (rd.y < -0.025) {
        let th = (-2.35 - ro.y) / min(rd.y, -0.015);
        if (th > 0.0 && th < 58.0) {
            let hp = ro + rd * th;
            let streamX = sin(hp.z * 0.14) * 2.1 + cos(hp.z * 0.065) * 1.1;
            let streamW = 1.45 + 0.42 * noise2(vec2<f32>(hp.z * 0.25, 2.1));
            let dBank = abs(hp.x - streamX) - streamW;
            let inStream = smoothstep(0.32, -0.24, dBank);

            // Mossy soil + smooth dark river boulders along bank
            let mossF = fbm2(hp.xz * 1.6) * 0.62 + noise2(hp.xz * 7.8) * 0.38;
            let pebbles = smoothstep(0.62, 0.86, noise2(hp.xz * 4.8)) * smoothstep(1.2, 0.0, max(dBank, 0.0));
            let groundAlb = mix(vec3<f32>(0.007, 0.020, 0.018), vec3<f32>(0.022, 0.048, 0.036), mossF)
                          + vec3<f32>(0.04, 0.045, 0.052) * pebbles * 0.45
                          + vec3<f32>(0.03, 0.32, 0.26) * pow(max(mossF, 0.0), 4.6) * 0.42 * sporeAmt;

            // Glossy dark forest brook mirroring the moonlit sky & subtle teal ripples (NOT opaque grey slab!)
            let r1 = noise2(hp.xz * 2.8 + vec2<f32>(t * 0.20, -t * 0.36)) - 0.5;
            let r2 = noise2(hp.xz * 7.5 - vec2<f32>(t * 0.16, t * 0.44)) - 0.5;
            let wn = normalize(vec3<f32>((r1 + r2 * 0.45) * 0.085, 1.0, (r1 * 0.7 - r2 * 0.5) * 0.085));
            let rdir = reflect(rd, wn);
            let fres = pow(max(1.0 - max(dot(wn, -rd), 0.0), 0.0), 3.6);
            let skyRefl = mix(vec3<f32>(0.004, 0.014, 0.022), vec3<f32>(0.045, 0.20, 0.28), smoothstep(0.0, 0.45, abs(rdir.y)))
                        + vec3<f32>(0.55, 0.88, 1.0) * pow(max(dot(rdir, moonDir), 0.0), 52.0) * 1.85 * moonGain;
            let bankShadow = smoothstep(0.0, 0.9, max(-dBank, 0.0));
            let waterCol = mix(vec3<f32>(0.001, 0.005, 0.010), skyRefl * mix(0.28, 0.78, bankShadow), 0.22 + 0.65 * fres);

            let bankWet = smoothstep(0.0, 0.65, max(dBank, 0.0));
            let fCol = mix(waterCol, groundAlb * mix(0.32, 1.0, bankWet), 1.0 - inStream);
            col = mix(mistCol * 0.58, fCol, exp(-th * 0.068));
        }
    }

    // Thick moody midnight-teal ground mist seamlessly dissolving tree bases into the mossy floor!
    let gfY = (rd.y + 0.03) * 7.2;
    let groundFog = exp(-(gfY * gfY)) * (0.76 + 0.24 * fbm2(vec2<f32>(rd.x * 4.5 + t * 0.018, rd.y * 2.5)));
    col = mix(col, mistCol * 0.74, clamp(groundFog * 0.94 * mistAmt, 0.0, 0.94));

    // Subtle soft glowing bioluminescent fern/spore tufts scattered naturally on the mossy banks (no squiggles!)
    if (rd.y < -0.14) {
        let mPt = vec2<f32>(rd.x * 16.0, rd.y * 24.0);
        let mId = floor(mPt);
        let mr = hash12(mId + vec2<f32>(7.3, 19.1));
        if (mr > 0.86) {
            let md = length(fract(mPt) - 0.5);
            let mTint = mix(vec3<f32>(0.08, 0.95, 0.78), vec3<f32>(0.32, 0.68, 1.15), fract(mr * 7.3));
            col += mTint * exp(-md * md * 28.0) * 0.28 * sporeAmt * smoothstep(-0.14, -0.45, rd.y);
        }
    }

    // Drifting emerald-cyan & warm amber fireflies with crisp core + delicate bokeh halo
    for (var l = 0; l < 2; l++) {
        let sc = select(13.0, 24.0, l == 1);
        let p = rd * sc + vec3<f32>(t * (0.032 + f32(l) * 0.018), -t * 0.042 + sin(t * 0.35) * 0.035, t * 0.02);
        let r = hash33(floor(p) + f32(l) * 17.1 + 3.7);
        if (r.x > 0.922) {
            let d = length((fract(p) - 0.5) - (r - 0.5) * 0.54);
            let blink = 0.42 + 0.58 * sin(t * (2.0 + r.y * 2.6) + r.z * 25.0);
            let sCol = mix(vec3<f32>(0.12, 1.18, 0.88), vec3<f32>(1.45, 0.96, 0.34), step(0.60, r.y));
            col += sCol * (exp(-d * d * 195.0) * 1.45 + exp(-d * 18.0) * 0.14) * blink * sporeAmt * select(0.55, 0.38, l == 1);
        }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
