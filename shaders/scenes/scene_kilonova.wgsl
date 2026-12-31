// Scene 13: KILONOVA — GW170817 Relativistic Neutron-Star Merger Remnant (WGSL)
// Complete overhaul: kills the fuzzy pink cotton-candy blob!
// Features:
//  - Domain-warped spherical Rayleigh-Taylor supernova shock filaments (crisp curl-like tendrils!)
//  - Authentic dual-component kilonova ejecta:
//      * Crimson-gold heavy-element (r-process lanthanide) equatorial torus
//      * Luminous electric sapphire-cyan polar shock cocoon
//  - Razored collimated relativistic gamma-ray bipolar micro-jets with helical knots
//  - Crisp blazing newborn millisecond magnetar core + expanding outer synchrotron blast wave!

fn knRidged3(p: vec3<f32>) -> f32 {
    let n = 1.0 - abs(noise3(p) * 2.0 - 1.0);
    return n * n;
}

fn knCurlFilaments(p_in: vec3<f32>, t: f32) -> f32 {
    // Domain-warp before ridged octaves so tendrils swirl organically with ZERO axis-aligned grid artifacts!
    let q = p_in * 1.35 + vec3<f32>(t * 0.04, -t * 0.03, t * 0.025);
    let w = vec3<f32>(
        noise3(q + vec3<f32>(0.0, 4.1, 1.9)) - 0.5,
        noise3(q + vec3<f32>(5.3, 0.0, 2.7)) - 0.5,
        noise3(q + vec3<f32>(2.1, 7.4, 0.0)) - 0.5
    );
    let pw = p_in * 2.25 + w * 2.45;
    let r1 = knRidged3(pw);
    let r2 = knRidged3(pw * 2.15 + w * 1.35 + vec3<f32>(3.1, 1.7, 8.2));
    let r3 = knRidged3(pw * 4.2 + vec3<f32>(t * 0.06));
    return pow(clamp(r1 * 0.52 + r2 * 0.34 + r3 * 0.14, 0.0, 1.0), 2.1);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let expR = mix(2.85, 4.15, u_paramA()) + sin(t * 0.25) * 0.16;
    let filGain = mix(0.75, 1.75, u_paramB());
    let shockGlow = mix(0.65, 1.55, u_paramC());

    var col = deepSpaceSky(rd, u_seed() + 0.67) * 0.92;

    // Intersect outer bounding sphere of blast wave for fast high-detail volumetric marching
    let bR = expR * 1.48;
    let b = dot(ro, rd);
    let c = dot(ro, ro) - bR * bR;
    let disc = b * b - c;

    var accum = vec3<f32>(0.0);
    var trans = 1.0;

    if (disc > 0.0) {
        let sq = sqrt(disc);
        let t0 = max(-b - sq, 0.1);
        let t1 = -b + sq;
        let q = u_quality();
        let steps = select(select(select(68, 56, q == 2), 42, q == 1), 32, q == 0);
        let dt = (t1 - t0) / f32(steps);
        let jitter = hash12(in.pos.xy + fract(t) * 91.0);
        var s = t0 + dt * jitter;

        for (var i = 0; i < 72; i++) {
            if (i >= steps || trans < 0.025) { break; }
            let p = ro + rd * s;
            let r = length(p);
            let dir = p / max(r, 1e-4);
            let polar = abs(dir.y); // 0=equator (r-process gold/crimson), 1=pole (blue lanthanide-poor!)

            // Slightly oblate equatorial disk swell + pinched polar shock cones
            let rTarget = expR * mix(1.06, 0.86, polar);
            let shellDist = (r - rTarget) / max(rTarget * 0.24, 0.25);
            let shellEnv = exp(-shellDist * shellDist * 1.65);

            // Inner glowing filamentary web carved with DEEP dark voids (zero white cotton blowout!)
            let innerFil = knCurlFilaments(dir * 2.45 + p * 0.34, t);
            let filSharp = pow(smoothstep(0.18, 0.88, innerFil), 2.4);
            let edgeShock = exp(-pow((r - rTarget * 1.14) * 5.6, 2.0)) * (0.18 + 0.82 * filSharp);

            let dens = (shellEnv * filSharp * 0.58 + edgeShock * 0.24) * smoothstep(0.55, 1.35, r);
            if (dens > 0.008) {
                let eqCol = mix(vec3<f32>(0.88, 0.14, 0.08), vec3<f32>(1.45, 0.68, 0.16), smoothstep(0.24, 0.88, filSharp));
                let polCol = mix(vec3<f32>(0.08, 0.42, 1.28), vec3<f32>(0.58, 0.84, 1.55), smoothstep(0.28, 0.90, filSharp));
                let pCol = mix(eqCol, polCol, smoothstep(0.32, 0.80, polar));
                let shockCol = mix(vec3<f32>(0.24, 0.58, 1.38), vec3<f32>(1.25, 0.64, 0.28), 1.0 - polar);
                let em = pCol * shellEnv * filSharp * 0.64 * filGain + shockCol * edgeShock * 0.72 * shockGlow;
                accum += trans * em * dt * 0.86;
                trans *= exp(-dens * dt * 0.85);
            }
            s += dt;
        }
    }

    // Analytical collimated relativistic gamma-ray bipolar jets (zero noise stipple!)
    let jAxis = normalize(vec3<f32>(0.08, 1.0, 0.04));
    let w = ro;
    let jd = dot(rd, jAxis);
    let denom = max(1.0 - jd * jd, 1e-4);
    let sj = max((jd * dot(jAxis, w) - dot(rd, w)) / denom, 0.0);
    let kj = (dot(jAxis, w) - jd * dot(rd, w)) / denom;
    let jetDist = length((ro + rd * sj) - jAxis * kj);
    let coneW = 0.065 + abs(kj) * 0.055;
    let jetEnv = exp(-jetDist * jetDist / (coneW * coneW)) * exp(-abs(kj) * 0.14) * smoothstep(0.18, 0.55, abs(kj));
    let knot = 0.68 + 0.32 * sin(abs(kj) * 5.2 - t * 6.5);
    let jetCol = mix(vec3<f32>(0.28, 0.76, 1.65), vec3<f32>(1.65, 1.85, 2.45), exp(-jetDist * jetDist / max(coneW * coneW * 0.16, 1e-4)));
    accum += jetCol * jetEnv * knot * 1.45 * shockGlow;

    // Razor central newborn millisecond magnetar remnant + crisp accretion ring glow
    let pMid = length(cross(ro, rd));
    if (-dot(ro, rd) > 0.0) {
        let starCore = exp(-pMid * pMid * 68.0) * 3.8;
        let halo = exp(-pMid * 2.8) * 0.65;
        accum += vec3<f32>(1.35, 1.68, 2.35) * starCore + vec3<f32>(0.42, 0.72, 1.45) * halo * shockGlow;
    }

    col = col * mix(0.28, 1.0, trans) + accum;
    return vec4<f32>(safeColor(col), 1.0);
}
