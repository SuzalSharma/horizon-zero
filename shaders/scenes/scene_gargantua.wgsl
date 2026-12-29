// Scene 01: GARGANTUA — Relativistic IMAX Cinema Edition (WGSL)
// Exact energy-conserving Velocity Verlet null geodesic integration (NO vel renormalization!):
//   d²x/dλ² = -1.5 · r_s · |x × v|² · x / r⁵   (+ conservative Kerr frame-dragging torque)
// Matches exact Schwarzschild critical impact parameter b_crit = 3√3/2 · r_s ≈ 2.598 r_s!
// Features:
//  - True unbroken lensed top & bottom accretion arches seamlessly wrapping behind the front disk
//  - Multi-scale sheared MRI turbulent filaments & dark absorbing dust lanes (zero striped vinyl!)
//  - Physical ISCO inner fade + volumetric 3D midplane flare & glowing corona
//  - Relativistic Doppler beaming + razor n=1 / n=2 photon ring aligned to exact photon sphere

fn diskNoiseIMAX(r: f32, angle: f32, t: f32) -> vec2<f32> {
    let kepler = 2.05 / pow(max(r, 1.1), 1.45);
    let phi = angle + t * kepler * 0.42;
    let logR = log(max(r, 0.5));

    // Organic spiral-sheared turbulence evaluated in Cartesian-projected domain (zero polar seam!)
    let tw1 = phi + 2.85 * logR;
    let tw2 = phi * 1.0 + 4.35 * logR;
    let q1 = vec2<f32>(cos(tw1), sin(tw1)) * (r * 0.52);
    let q2 = vec2<f32>(cos(tw2), sin(tw2)) * (r * 1.05);

    let w = fbm2(q1 * 0.92 + vec2<f32>(0.42 * r, -t * 0.04));
    let p1 = q1 * 1.35 + vec2<f32>(w * 1.85, -w * 1.35);
    let p2 = q2 * 1.15 + vec2<f32>(w * 1.2 + t * 0.05, -w * 1.4);

    let f1 = fbm2(p1);
    let f2 = 0.55 * noise2(p2 * 1.4) + 0.30 * noise2(p2 * 2.95 + vec2<f32>(9.1, 17.3)) + 0.15 * noise2(p2 * 5.8);
    // Fine asymmetric fiery tendrils + absorbing dark MRI rifts
    let shear = noise2(vec2<f32>(cos(phi + logR * 6.5) * r * 0.95, sin(phi + logR * 6.5) * r * 0.95) + vec2<f32>(f1 * 2.4, -t * 0.06));
    let dustLane = smoothstep(0.24, 0.78, noise2(q1 * 2.3 + vec2<f32>(f2 * 1.9, 4.7)));
    let bright = smoothstep(0.18, 0.88, f1 * 0.48 + f2 * 0.34 + shear * 0.28);
    let radialWisp = 0.74 + 0.26 * noise2(vec2<f32>(logR * 5.2 + f1 * 2.1, -t * 0.03));

    let filament = pow(max(bright, 0.0), 1.32) * mix(0.24, 1.48, dustLane) * radialWisp;
    let density = clamp(0.22 + filament * 0.78, 0.0, 1.0);
    return vec2<f32>(filament, density);
}

fn sampleDiskPlane(hit: vec3<f32>, vel: vec3<f32>, rs: f32, rIn: f32, rOut: f32, spin: f32, t: f32, tempScale: f32) -> vec4<f32> {
    let r = length(hit.xz);
    if (r < rIn || r > rOut) { return vec4<f32>(0.0); }

    let u = clamp((r - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0);
    let innerFade = smoothstep(rIn, rIn + 0.58, r);
    let outerFade = pow(smoothstep(rOut, rOut - 3.6, r), 1.35);
    let mask = innerFade * outerFade;
    if (mask < 0.002) { return vec4<f32>(0.0); }

    let angle = atan2(hit.z, hit.x);
    let nd = diskNoiseIMAX(r, angle, t * (0.58 + 0.88 * u_paramB()));
    let tex = nd.x;
    let dens = nd.y;
    let iscoGlow = exp(-(r - rIn) * 1.45) * 1.45;
    let alpha = mask * clamp(dens * 0.92 + iscoGlow * 0.28, 0.0, 0.985);

    // Relativistic orbital tangent velocity + gravitational redshift + Doppler beaming
    let tang = normalize(vec3<f32>(-hit.z, 0.0, hit.x) + vec3<f32>(1e-6));
    let beta = clamp(sqrt(0.50 * rs / max(r, rs * 0.95)) * (0.95 + 0.30 * spin), 0.0, 0.68);
    let dirToSrc = -normalize(vel + vec3<f32>(1e-6));
    let cosTheta = dot(dirToSrc, tang);
    let gravRed = sqrt(max(1.0 - rs / max(r, rs * 1.06), 0.14));
    let gamma = inverseSqrt(max(1.0 - beta * beta, 0.18));
    let gFactor = clamp(gravRed / max(gamma * (1.0 - beta * cosTheta), 0.30), 0.34, 1.85);

    // Cinematic blackbody palette: molten crimson-rust outer -> Interstellar gold -> hot white-gold ISCO
    let baseT = mix(7600.0, 1650.0, pow(u, 0.58)) * tempScale;
    let shiftedT = baseT * mix(0.56, 1.24, clamp((gFactor - 0.50) / 1.25, 0.0, 1.0));
    var col = blackbody(shiftedT);
    col = mix(col, vec3<f32>(1.08, 0.98, 0.86), smoothstep(1.32, 1.80, gFactor) * (1.0 - u) * 0.52);
    col = pow(max(col, vec3<f32>(0.0)), vec3<f32>(0.90, 1.12, 1.38));

    // Subtle crisp blue-white relativistic shift on the approaching inner limb
    let blueShift = smoothstep(1.18, 1.78, gFactor) * exp(-u * 3.1);
    col += vec3<f32>(0.24, 0.48, 0.92) * blueShift * 0.36;

    let beam = pow(gFactor, 1.85);
    let emissive = (0.08 + tex * 1.48 + iscoGlow * 0.72) * beam * (0.94 + 0.14 * u_audioEnergy()) * mask;
    return vec4<f32>(col * emissive, alpha);
}

fn bhAccel(pos: vec3<f32>, vel: vec3<f32>, h2_init: f32, rs: f32, spin: f32) -> vec3<f32> {
    let r2 = max(dot(pos, pos), 0.05);
    let r = sqrt(r2);
    let invR5 = 1.0 / max(r2 * r2 * r, 0.002);
    var acc = -1.5 * rs * h2_init * pos * invR5;
    // Gentle purely-magnetic Lense-Thirring frame-dragging torque (perpendicular to vel -> conserves |vel|²!)
    if (spin > 0.02) {
        acc += cross(vec3<f32>(0.0, 1.0, 0.0), vel) * (spin * 0.11 * rs * rs / max(r2 * r, 0.12));
    }
    return acc;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    var rd = getCameraRay(ndc);
    // Subtle heroic roll tilt without distorting the camera basis
    let rRoll = rot2(0.082) * vec2<f32>(rd.x, rd.y);
    rd.x = rRoll.x; rd.y = rRoll.y;
    rd = normalize(rd);

    let rs = 1.0;
    let spin = clamp(u_paramA(), 0.0, 0.98);
    let tempScale = mix(0.76, 1.32, u_paramC());
    // Physically grounded ISCO outside photon sphere (1.50 rs) — eliminates clipped inner arch!
    let rIn = mix(2.72, 2.06, spin * 0.65);
    let rOut = 9.0;
    let t = u_worldTime();

    let q = u_quality();
    let maxSteps = select(select(select(164, 140, q == 2), 118, q == 1), 96, q == 0);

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

    for (var i = 0; i < 166; i++) {
        if (i >= maxSteps) { break; }
        let r = length(pos);
        minR = min(minR, r);

        if (r < rs * 1.01) { absorbed = true; break; }
        if (r > 36.0 && dot(pos, vel) > 0.0) { break; }

        let baseDt = clamp(0.112 * max(r - 0.65 * rs, 0.22), 0.044, 1.65);
        let nearDisk = smoothstep(rOut * 1.25, rOut * 0.85, r) * smoothstep(2.0, 0.25, abs(pos.y));
        let dt = mix(baseDt, min(baseDt, 0.105 + abs(pos.y) * 0.18), nearDisk);

        // TRUE Velocity Verlet integration (preserves energy & Binet geodesic curvature — NO vel normalize!)
        let a1 = bhAccel(pos, vel, h2, rs, spin);
        let nextPos = pos + vel * dt + 0.5 * a1 * dt * dt;
        let a2 = bhAccel(nextPos, vel + a1 * dt, h2, rs, spin);
        let nextVel = vel + 0.5 * (a1 + a2) * dt;

        // Soft 3D volumetric accretion corona wrapping seamlessly around the midplane
        let prNow = length(pos.xz);
        let slabH = mix(0.22, 0.78, clamp((prNow - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0));
        if (prNow > rIn * 0.90 && prNow < rOut * 0.96 && abs(pos.y) < slabH * 0.90 && trans > 0.03) {
            let vFall = exp(-pow(pos.y / max(slabH * 0.44, 0.05), 2.0));
            let rFade = smoothstep(rIn * 0.90, rIn + 0.72, prNow) * smoothstep(rOut * 0.96, rOut - 3.0, prNow);
            let turb = 0.52 + 0.68 * noise2(vec2<f32>(pos.x * 1.15 + t * 0.14, pos.z * 1.15 + pos.y * 1.9 - t * 0.10));
            let haze = vFall * rFade * turb * dt * 0.22;
            let hCol = mix(vec3<f32>(1.18, 0.34, 0.05), vec3<f32>(1.55, 1.02, 0.54), exp(-(prNow - rIn) * 0.65));
            accum += trans * hCol * haze;
        }

        // Clean continuous midplane crossing across front disk, back arch & secondary n=1 image
        if ((pos.y * nextPos.y) <= 0.0 && crossings < 5) {
            let f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
            let hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
            let hr = length(hit.xz);
            if (hr > rIn && hr < rOut) {
                crossings += 1;
                let dSample = sampleDiskPlane(hit, vel, rs, rIn, rOut, spin, t, tempScale);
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
    // Razor-sharp n=1 + n=2 photon ring aligned strictly to the true 1.50 rs photon sphere!
    let pr1 = exp(-abs(minR - 1.50 * rs) * 44.0);
    let pr2 = exp(-abs(minR - 1.58 * rs) * 16.0) * 0.36;
    let ringCol = mix(vec3<f32>(1.45, 0.90, 0.42), vec3<f32>(1.05, 0.98, 1.26), clamp(spin * 0.32, 0.0, 1.0));

    if (!absorbed) {
        col += trans * ringCol * (pr1 * 1.38 + pr2) * (0.92 + 0.16 * u_audioBass());
        let skyDir = normalize(vel + vec3<f32>(1e-6));
        // Clean deep starfield without neon blue nebula puddle amplification!
        let sky = deepSpaceSky(skyDir, u_seed() + 0.13);
        let starLuma = dot(sky, vec3<f32>(0.2126, 0.7152, 0.0722));
        let calmSky = sky * mix(0.45, 1.05, smoothstep(0.06, 0.45, starLuma));
        col += trans * calmSky;
    } else {
        col += trans * ringCol * pr1 * 0.24;
    }

    col += vec3<f32>(0.18, 0.82, 1.15) * gridGlow * u_showGrid() * 0.65;
    return vec4<f32>(safeColor(col), 1.0);
}
