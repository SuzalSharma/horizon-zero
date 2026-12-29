// Scene 01: GARGANTUA — IMAX Interstellar Cinema Edition (WGSL)
// Features:
//  - Multi-scale sheared MRI turbulent accretion plasma + dark absorbing dust lanes (zero flat rings!)
//  - Volumetric 3D midplane thickness & fiery corona haze wrapping seamlessly over the bottom arch
//  - Relativistic Doppler beaming (incandescent blue-white approaching limb, crimson-amber receding)
//  - Razor double photon sub-ring (n=1 + n=2) & gravitationally-lensed Milky Way dust band

fn diskNoiseIMAX(r: f32, angle: f32, t: f32) -> vec2<f32> {
    let kepler = 1.85 / pow(max(r, 0.9), 1.42);
    let phi = angle + t * kepler * 0.38;
    let logR = log(max(r, 0.42));

    // Multi-frequency sheared domain-warped spiral coordinates
    let twist1 = phi + 4.6 * logR;
    let twist2 = phi * 2.0 + 7.2 * logR;
    let uv1 = vec2<f32>(cos(twist1), sin(twist1)) * (r * 0.44);
    let uv2 = vec2<f32>(cos(twist2), sin(twist2)) * (r * 0.82);

    let warp = noise2(uv1 * 0.85 + vec2<f32>(r * 0.55, -t * 0.05));
    let p1 = uv1 * 1.15 + vec2<f32>(warp * 1.65, -warp * 1.15);
    let f1 = 0.52 * noise2(p1) + 0.28 * noise2(p1 * 2.08 + vec2<f32>(13.7, 29.3)) + 0.20 * noise2(p1 * 4.21 + vec2<f32>(5.1, 11.4));
    let p2 = uv2 + vec2<f32>(f1 * 2.1, t * 0.06);
    let f2 = 0.62 * noise2(p2) + 0.38 * noise2(p2 * 2.15 + vec2<f32>(17.1, 9.4));
    let knots = noise2(vec2<f32>(phi * 3.0 + logR * 9.0, r * 2.8 - t * 0.12));

    // Fine asymmetric fiery plasma wisps broken by dark turbulent dust rifts
    let dust = smoothstep(0.28, 0.76, noise2(uv1 * 1.9 + vec2<f32>(4.1, warp * 2.2)));
    let bright = smoothstep(0.18, 0.86, f1 * 0.52 + f2 * 0.36 + knots * 0.22);
    let filament = pow(max(bright, 0.0), 1.25) * mix(0.22, 1.38, dust);
    let density = clamp(0.32 + filament * 0.72, 0.0, 1.0);
    return vec2<f32>(filament, density);
}

fn sampleDiskPlane(hit: vec3<f32>, vel: vec3<f32>, rs: f32, rIn: f32, rOut: f32, spin: f32, t: f32, tempScale: f32) -> vec4<f32> {
    let r = length(hit.xz);
    if (r < rIn || r > rOut) { return vec4<f32>(0.0); }

    let u = clamp((r - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0);
    let innerFade = smoothstep(rIn, rIn + 0.24, r);
    let outerFade = pow(smoothstep(rOut, rOut - 3.1, r), 1.15);
    let mask = innerFade * outerFade;
    if (mask < 0.002) { return vec4<f32>(0.0); }

    let angle = atan2(hit.z, hit.x);
    let nd = diskNoiseIMAX(r, angle, t * (0.62 + 0.85 * u_paramB()));
    let tex = nd.x;
    let dens = nd.y;
    let isco = exp(-(r - rIn) * 2.1) * 2.2;
    let alpha = mask * clamp(dens * 0.88 + isco * 0.25, 0.0, 0.992);

    let tang = normalize(vec3<f32>(-hit.z, 0.0, hit.x) + vec3<f32>(1e-6));
    let beta = clamp(sqrt(0.55 * rs / max(r, rs * 0.70)) * (0.98 + 0.34 * spin), 0.0, 0.72);
    let cosTheta = dot(-normalize(vel + vec3<f32>(1e-6)), tang);
    let gravRed = sqrt(max(1.0 - rs / max(r, rs * 1.04), 0.10));
    let gamma = inverseSqrt(max(1.0 - beta * beta, 0.14));
    let gFactor = clamp(gravRed / max(gamma * (1.0 - beta * cosTheta), 0.26), 0.30, 1.95);

    // Rich Interstellar amber-gold palette: deep crimson outer dusk -> molten amber -> white-gold ISCO
    let baseT = mix(7200.0, 1550.0, pow(u, 0.56)) * tempScale;
    let shiftedT = baseT * mix(0.52, 1.24, clamp((gFactor - 0.52) / 1.28, 0.0, 1.0));
    var col = blackbody(shiftedT);
    col = mix(col, vec3<f32>(1.05, 0.96, 0.84), smoothstep(1.38, 1.90, gFactor) * (1.0 - u) * 0.55);
    col = pow(max(col, vec3<f32>(0.0)), vec3<f32>(0.92, 1.12, 1.38));

    // Approaching side gets subtle crisp icy-blue relativistic shift hint in hot ISCO
    let blueShift = smoothstep(1.18, 1.85, gFactor) * exp(-u * 2.8);
    col += vec3<f32>(0.24, 0.45, 0.88) * blueShift * 0.42;

    let beam = pow(gFactor, 1.58);
    let emissive = (0.10 + tex * 1.38 + isco * 0.86) * beam * (0.94 + 0.16 * u_audioEnergy()) * mask;
    return vec4<f32>(col * emissive, alpha);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    // Slight cinematic Interstellar roll tilt for monumental scale!
    var rd = getCameraRay(ndc);
    let rRoll = rot2(0.085) * vec2<f32>(rd.x, rd.y);
    rd.x = rRoll.x; rd.y = rRoll.y;
    rd = normalize(rd);

    let rs = 1.0;
    let spin = clamp(u_paramA(), 0.0, 0.98);
    let tempScale = mix(0.76, 1.34, u_paramC());
    let rIn = mix(1.98, 1.56, spin * 0.72);
    let rOut = 8.4;
    let t = u_worldTime();

    let q = u_quality();
    let maxSteps = select(select(select(116, 88, q == 2), 68, q == 1), 52, q == 0);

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

    for (var i = 0; i < 118; i++) {
        if (i >= maxSteps) { break; }
        let r = length(pos);
        minR = min(minR, r);

        let rHorizon = rs * (0.72 + 0.28 * sqrt(max(1.0 - spin * spin * 0.6, 0.16)));
        if (r < rHorizon * 1.01) { absorbed = true; break; }
        if (r > 32.0 && dot(pos, vel) > 0.0) { break; }

        let baseDt = clamp(0.088 * max(r - rHorizon * 0.85, 0.22), 0.040, 1.55);
        // Smooth radial/vertical step clamp eliminates horizontal crease at disk-arch boundary!
        let nearDisk = smoothstep(rOut * 1.25, rOut * 0.90, r) * smoothstep(1.9, 0.2, abs(pos.y));
        let dt = mix(baseDt, min(baseDt, 0.098 + abs(pos.y) * 0.15), nearDisk);

        let r2 = max(r * r, 0.06);
        let invR5 = 1.0 / max(r2 * r2 * r, 0.003);
        var acc = -1.5 * rs * h2 * pos * invR5;
        if (spin > 0.02) {
            acc += cross(vec3<f32>(0.0, 1.0, 0.0), vel) * (spin * 0.32 * rs * rs / max(r2 * r, 0.08));
        }

        let nextVel = normalize(vel + acc * dt);
        let nextPos = pos + (vel + nextVel) * (0.5 * dt);

        // Rich volumetric plasma slab & soft flared accretion corona (seamless 3D thickness!)
        let prNow = length(pos.xz);
        let slabH = mix(0.16, 0.72, clamp((prNow - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0));
        if (prNow > rIn * 0.96 && prNow < rOut * 0.94 && abs(pos.y) < slabH * 0.82 && trans > 0.03) {
            let vFall = exp(-pow(pos.y / max(slabH * 0.44, 0.04), 2.0));
            let rFade = smoothstep(rIn * 0.96, rIn + 0.42, prNow) * smoothstep(rOut * 0.94, rOut - 2.6, prNow);
            let turb = 0.55 + 0.65 * noise2(vec2<f32>(pos.x * 1.3 + t * 0.15, pos.z * 1.3 + pos.y * 2.1 - t * 0.12));
            let haze = vFall * rFade * turb * dt * 0.24;
            let hCol = mix(vec3<f32>(1.15, 0.34, 0.06), vec3<f32>(1.55, 1.02, 0.52), exp(-(prNow - rIn) * 0.85));
            accum += trans * hCol * haze;
        }

        // Subtle midplane disk crossing (clamped arch & smooth alpha eliminates vertical pinch spikes!)
        if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {
            let f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
            let hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
            let hr = length(hit.xz);
            if (hr > rIn && hr < rOut) {
                crossings += 1;
                let dSample = sampleDiskPlane(hit, vel, rs, rIn, rOut, spin, t, tempScale);
                let archBoost = select(select(0.58, 0.80, crossings == 2), 1.0, crossings == 1);
                let seamFade = select(smoothstep(rIn, rIn + 0.36, hr), 1.0, crossings == 1);
                let contrib = select(min(dSample.rgb, vec3<f32>(2.1)) * seamFade, dSample.rgb, crossings == 1);
                accum += trans * contrib * archBoost;
                let opac = smoothstep(0.06, 0.78, dSample.a) * seamFade;
                trans *= (1.0 - clamp(max(dSample.a * 0.94 * seamFade, opac * 0.988), 0.0, 0.994));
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
    // Ultra-sharp n=1 + n=2 photon rings + warm glowing halo
    let pr1 = exp(-abs(minR - 1.50 * rs) * 48.0);
    let pr2 = exp(-abs(minR - 1.57 * rs) * 14.0) * 0.40;
    let einsteinHalo = exp(-abs(minR - 1.76 * rs) * 4.2) * 0.16;
    let ringCol = mix(vec3<f32>(1.35, 0.82, 0.36), vec3<f32>(0.90, 0.96, 1.32), clamp(spin * 0.42, 0.0, 1.0));

    if (!absorbed) {
        col += trans * ringCol * (pr1 * 2.65 + pr2 + einsteinHalo) * (0.9 + 0.18 * u_audioBass());
        let starBoost = 1.0 + 1.15 * exp(-max(minR - 1.52 * rs, 0.0) * 0.58);
        col += trans * deepSpaceSky(vel, u_seed() + 0.13) * starBoost * 1.18;
    } else {
        col += trans * ringCol * pr1 * 0.46;
    }

    col += vec3<f32>(0.18, 0.82, 1.15) * gridGlow * u_showGrid() * 0.65;
    return vec4<f32>(safeColor(col), 1.0);
}
