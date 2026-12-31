// Scene 01: GARGANTUA — Relativistic IMAX Cinema Edition (All-Angle Polished, WGSL)
// Exact energy-conserving Velocity Verlet null geodesic integration (NO vel renormalization!):
//   d²x/dλ² = -1.5 · r_s · |x × v|² · x / r⁵   (+ gentle conservative frame-dragging torque)
// Fixes polar/top-down view:
//  - Single razor-sharp aligned photon ring (no double offset ring!)
//  - Plunging-region infall plasma tendrils connecting ISCO smoothly toward the photon sphere
//  - Asymmetric wispy outer spiral arms fading organically into deep space (no hard circular donut!)
//  - Crisp multi-scale ridged logarithmic MRI spiral turbulence that looks cinematic at 0°–90° inclination

fn ridged2(p: vec2<f32>) -> f32 {
    let n = 1.0 - abs(noise2(p) * 2.0 - 1.0);
    return n * n;
}

fn diskNoiseIMAX(r: f32, angle: f32, t: f32) -> vec3<f32> {
    let kepler = 1.95 / pow(max(r, 1.05), 1.48);
    let phi = angle + t * kepler * 0.42;
    let logR = log(max(r, 0.5));

    // Grand-design 2-arm + 3-arm relativistic spiral warp (reads like a glowing cosmic vortex from top-down!)
    let tw1 = phi + 2.65 * logR;
    let tw2 = phi + 4.85 * logR;
    let q1 = vec2<f32>(cos(tw1), sin(tw1)) * (r * 0.44);
    let q2 = vec2<f32>(cos(tw2), sin(tw2)) * (r * 0.92);
    let q3 = vec2<f32>(cos(phi + 7.2 * logR), sin(phi + 7.2 * logR)) * (r * 1.45);

    let warp = fbm2(q1 * 0.95 + vec2<f32>(0.36 * r, -t * 0.035));
    let p1 = q1 * 1.45 + vec2<f32>(warp * 2.1, -warp * 1.55);
    let p2 = q2 * 1.30 + vec2<f32>(warp * 1.4 + t * 0.04, -warp * 1.6);

    // Multi-scale crisp MRI filaments + ridged plasma shocks + dark absorbing dust rifts
    let f1 = fbm2(p1);
    let f2 = 0.55 * noise2(p2 * 1.6) + 0.30 * noise2(p2 * 3.3 + vec2<f32>(9.1, 17.3)) + 0.15 * noise2(p2 * 6.5);
    let streaks = ridged2(q3 * 1.25 + vec2<f32>(f1 * 2.8, -t * 0.05));
    let microStr = ridged2(vec2<f32>(cos(phi + logR * 10.5) * r * 1.35, sin(phi + logR * 10.5) * r * 1.35) + vec2<f32>(f2 * 1.6, 0.0));
    let dustLane = smoothstep(0.18, 0.78, noise2(q1 * 2.2 + vec2<f32>(f2 * 2.1, 4.7)));

    // Asymmetric outer spiral modulation so the disk dissolves into fiery wisps instead of a hard circle!
    let spiralArms = 0.62 + 0.38 * sin(phi * 2.0 + logR * 5.2 + warp * 3.2);
    let arm2 = 0.72 + 0.28 * cos(phi * 3.0 + logR * 7.6 - f1 * 2.4);
    let bright = smoothstep(0.14, 0.90, f1 * 0.36 + f2 * 0.26 + streaks * 0.26 + microStr * 0.18);

    let filament = pow(max(bright, 0.0), 1.35) * mix(0.20, 1.58, dustLane) * (0.68 + 0.52 * spiralArms * arm2);
    let density = clamp(0.16 + filament * 0.84, 0.0, 1.0);
    // Outward arm reach variation kills circular donut silhouette from polar views!
    let reachVar = (spiralArms * arm2 - 0.5) * 2.6 + (warp - 0.5) * 2.2;
    return vec3<f32>(filament, density, reachVar);
}

fn sampleDiskPlane(hit: vec3<f32>, vel: vec3<f32>, rs: f32, rIn: f32, rOutMax: f32, spin: f32, t: f32, tempScale: f32) -> vec4<f32> {
    let r = length(hit.xz);
    let rPlunge = rs * 1.54;
    if (r < rPlunge || r > rOutMax) { return vec4<f32>(0.0); }

    let angle = atan2(hit.z, hit.x);
    let nd = diskNoiseIMAX(r, angle, t * (0.55 + 0.85 * u_paramB()));
    let tex = nd.x;
    let dens = nd.y;
    let reachVar = nd.z;

    // Smooth plunging-region infall wisps from ISCO down to the photon sphere (no harsh dead donut hole!)
    let mainInner = smoothstep(rIn - 0.45, rIn + 0.52, r);
    let plungeWisp = smoothstep(rPlunge, rIn, r) * (0.14 + 0.28 * pow(tex, 1.4)) * exp(-(rIn - r) * 1.65);
    let innerFade = clamp(mainInner + plungeWisp, 0.0, 1.0);

    // Organic asymmetric outer fade — spiral arms dissolve gradually into deep cosmos!
    let localROut = clamp(9.4 + reachVar, 6.8, rOutMax);
    let outerFade = pow(smoothstep(localROut, localROut - 4.4, r), 1.65);
    let mask = innerFade * outerFade;
    if (mask < 0.002) { return vec4<f32>(0.0); }

    let u = clamp((r - rIn) / max(localROut - rIn, 1.0), 0.0, 1.0);
    let iscoGlow = exp(-max(r - rIn, 0.0) * 1.4) * smoothstep(rPlunge, rIn + 0.25, r) * 1.15;
    let alpha = mask * clamp(dens * 0.90 + iscoGlow * 0.22, 0.0, 0.975);

    // Relativistic orbital tangent velocity + gravitational redshift + Doppler beaming
    let tang = normalize(vec3<f32>(-hit.z, 0.0, hit.x) + vec3<f32>(1e-6));
    let beta = clamp(sqrt(0.50 * rs / max(r, rs * 0.95)) * (0.92 + 0.28 * spin), 0.0, 0.66);
    let dirToSrc = -normalize(vel + vec3<f32>(1e-6));
    let cosTheta = dot(dirToSrc, tang);
    let gravRed = sqrt(max(1.0 - rs / max(r, rs * 1.06), 0.14));
    let gamma = inverseSqrt(max(1.0 - beta * beta, 0.18));
    let gFactor = clamp(gravRed / max(gamma * (1.0 - beta * cosTheta), 0.32), 0.36, 1.82);

    // Cinematic blackbody palette: deep crimson-rust outer -> molten amber -> incandescent white-gold ISCO
    let baseT = mix(7800.0, 1450.0, pow(u, 0.56)) * tempScale;
    let shiftedT = baseT * mix(0.56, 1.22, clamp((gFactor - 0.50) / 1.25, 0.0, 1.0));
    var col = blackbody(shiftedT);
    col = mix(col, vec3<f32>(1.10, 0.98, 0.86), smoothstep(1.30, 1.80, gFactor) * (1.0 - u) * 0.50);
    col = pow(max(col, vec3<f32>(0.0)), vec3<f32>(0.88, 1.14, 1.40));

    // Cooler crimson plunging-infall shift inside ISCO
    let inISCO = 1.0 - mainInner;
    col = mix(col, vec3<f32>(1.15, 0.36, 0.08), inISCO * 0.65);

    // Subtle crisp blue-white relativistic shift on approaching inner limb
    let blueShift = smoothstep(1.22, 1.78, gFactor) * exp(-u * 3.0) * mainInner;
    col += vec3<f32>(0.22, 0.46, 0.92) * blueShift * 0.32;

    let beam = pow(gFactor, 1.80);
    let emissive = (0.06 + tex * 1.56 + iscoGlow * 0.58) * beam * (0.94 + 0.14 * u_audioEnergy()) * mask;
    return vec4<f32>(col * emissive, alpha);
}

fn bhAccel(pos: vec3<f32>, vel: vec3<f32>, h2_init: f32, rs: f32, spin: f32) -> vec3<f32> {
    let r2 = max(dot(pos, pos), 0.05);
    let r = sqrt(r2);
    let invR5 = 1.0 / max(r2 * r2 * r, 0.002);
    var acc = -1.5 * rs * h2_init * pos * invR5;
    // Subtle frame-dragging keeps the photon sphere & n=1 crossing razor-aligned at every angle!
    if (spin > 0.02) {
        acc += cross(vec3<f32>(0.0, 1.0, 0.0), vel) * (spin * 0.028 * rs * rs / max(r2 * r, 0.14));
    }
    return acc;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    var rd = getCameraRay(ndc);
    let polarFactor = abs(normalize(ro + vec3<f32>(1e-6)).y);
    // Keep horizon tilt subtle when equatorial, zero out gently when looking straight down the pole
    let rRoll = rot2(0.082 * (1.0 - smoothstep(0.55, 0.92, polarFactor))) * vec2<f32>(rd.x, rd.y);
    rd.x = rRoll.x; rd.y = rRoll.y;
    rd = normalize(rd);

    let rs = 1.0;
    let spin = clamp(u_paramA(), 0.0, 0.98);
    let tempScale = mix(0.76, 1.32, u_paramC());
    let rIn = mix(2.58, 2.04, spin * 0.65);
    let rOutMax = 13.5;
    let t = u_worldTime();

    let q = u_quality();
    let maxSteps = select(select(select(168, 144, q == 2), 120, q == 1), 98, q == 0);

    var pos = ro;
    var vel = rd;
    let hVec = cross(pos, vel);
    let h2 = dot(hVec, hVec);

    var accum = vec3<f32>(0.0);
    var trans = 1.0;
    var absorbed = false;
    var minR = 999.0;
    var gridGlow = 0.0;
    var crossings = 0;

    // Fade 3D volumetric midplane corona smoothly down when viewed polar so there's zero flat orange ring
    let hazeViewWeight = mix(1.0, 0.25, smoothstep(0.45, 0.90, polarFactor));

    for (var i = 0; i < 170; i++) {
        if (i >= maxSteps) { break; }
        let r = length(pos);
        minR = min(minR, r);

        if (r < rs * 1.01) { absorbed = true; break; }
        if (r > 38.0 && dot(pos, vel) > 0.0) { break; }

        let baseDt = clamp(0.112 * max(r - 0.65 * rs, 0.22), 0.044, 1.65);
        let nearDisk = smoothstep(rOutMax * 1.15, rOutMax * 0.78, r) * smoothstep(2.0, 0.25, abs(pos.y));
        let dt = mix(baseDt, min(baseDt, 0.105 + abs(pos.y) * 0.18), nearDisk);

        let a1 = bhAccel(pos, vel, h2, rs, spin);
        let nextPos = pos + vel * dt + 0.5 * a1 * dt * dt;
        let a2 = bhAccel(nextPos, vel + a1 * dt, h2, rs, spin);
        let nextVel = vel + 0.5 * (a1 + a2) * dt;

        // Soft 3D volumetric accretion corona wrapping seamlessly around the midplane
        let prNow = length(pos.xz);
        let slabH = mix(0.24, 0.85, clamp((prNow - rIn) / max(rOutMax - rIn, 0.01), 0.0, 1.0));
        if (prNow > rs * 1.65 && prNow < 10.5 && abs(pos.y) < slabH * 0.88 && trans > 0.03) {
            let vFall = exp(-pow(pos.y / max(slabH * 0.45, 0.05), 2.0));
            let rFade = smoothstep(rs * 1.65, rIn + 0.7, prNow) * smoothstep(10.5, 4.8, prNow);
            let turb = 0.50 + 0.65 * noise2(vec2<f32>(pos.x * 1.1 + t * 0.14, pos.z * 1.1 + pos.y * 1.9 - t * 0.10));
            let haze = vFall * rFade * turb * dt * 0.20 * hazeViewWeight;
            let hCol = mix(vec3<f32>(1.15, 0.34, 0.05), vec3<f32>(1.55, 1.02, 0.54), exp(-max(prNow - rIn, 0.0) * 0.6));
            accum += trans * hCol * haze;
        }

        // Clean continuous midplane crossing across front disk, back arch & secondary n=1 image
        if ((pos.y * nextPos.y) <= 0.0 && crossings < 5) {
            let f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
            let hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
            let hr = length(hit.xz);
            if (hr > rs * 1.54 && hr < rOutMax) {
                crossings += 1;
                let dSample = sampleDiskPlane(hit, vel, rs, rIn, rOutMax, spin, t, tempScale);
                let orderGain = select(select(0.46, 0.86, crossings == 2), 1.0, crossings == 1);
                accum += trans * dSample.rgb * orderGain;
                trans *= (1.0 - clamp(dSample.a * orderGain, 0.0, 0.96));
            }
        }

        if (u_showGrid() > 0.01 && r > 1.35 && r < 18.0) {
            let wellY = -3.2 / pow(max(r - 0.55, 0.5), 0.78) - 0.35;
            let nextR = length(nextPos);
            let nextWellY = -3.2 / pow(max(nextR - 0.55, 0.5), 0.78) - 0.35;
            let d0 = pos.y - wellY;
            let d1 = nextPos.y - nextWellY;
            if (d0 * d1 <= 0.0) {
                let gf = abs(d0) / max(abs(d1 - d0), 1e-5);
                let gp = mix(pos, nextPos, clamp(gf, 0.0, 1.0));
                let gr = length(gp.xz);
                if (gr > 1.4 && gr < 18.0) {
                    let lx = abs(fract(gp.x * 0.55 + 0.5) - 0.5);
                    let lz = abs(fract(gp.z * 0.55 + 0.5) - 0.5);
                    let line = smoothstep(0.032, 0.008, min(lx, lz));
                    let fade = smoothstep(18.0, 8.5, gr) * smoothstep(1.4, 2.8, gr);
                    gridGlow += line * fade * 0.88;
                }
            }
        }

        if (trans < 0.014) { break; }
        pos = nextPos;
        vel = nextVel;
    }

    var col = accum;
    // Single razor-clean aligned photon ring (n=1 + faint diffused shadow edge — zero misaligned double ring!)
    let pr1 = exp(-abs(minR - 1.50 * rs) * 42.0);
    let prSoft = exp(-abs(minR - 1.56 * rs) * 12.0) * 0.30;
    let ringCol = mix(vec3<f32>(1.52, 0.94, 0.44), vec3<f32>(1.10, 0.98, 1.24), clamp(spin * 0.25, 0.0, 1.0));

    if (!absorbed) {
        col += trans * ringCol * (pr1 * 1.18 + prSoft) * (0.92 + 0.16 * u_audioBass());
        let skyDir = normalize(vel + vec3<f32>(1e-6));
        let sky = deepSpaceSky(skyDir, u_seed() + 0.13);
        let starLuma = dot(sky, vec3<f32>(0.2126, 0.7152, 0.0722));
        // Dim noisy tightly-lensed secondary stars right inside the plunging shadow edge
        let innerClean = smoothstep(1.48, 2.05, minR);
        let calmSky = sky * mix(0.32, 1.05, smoothstep(0.05, 0.42, starLuma)) * mix(0.18, 1.0, innerClean);
        col += trans * calmSky;
    } else {
        col += trans * ringCol * pr1 * 0.18;
    }

    col += vec3<f32>(0.18, 0.82, 1.15) * gridGlow * u_showGrid() * 0.65;
    return vec4<f32>(safeColor(col), 1.0);
}
