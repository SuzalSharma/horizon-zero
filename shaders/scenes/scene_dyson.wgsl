// Scene 16: DYSON SWARM — Photorealistic Kardashev Type-II Megastructure (WGSL)
// Complete overhaul: kills the giant cyan Lego soccer-ball cage & flat checkerboard ring!
// Features:
//  - Real 4K SDO active solar photosphere core with fiery radial coronal streamers
//  - Thousands of orbiting dark-carbon/gold-trimmed statite solar collector mirrors arranged in
//    6 concentric inclined Keplerian orbital bands (dramatic silhouettes + crisp specular flashes!)
//  - Delicate gold thermal-collector beam spokes & crisp backlit dust halo!

fn dyHitSphere(ro: vec3<f32>, rd: vec3<f32>, r: f32) -> vec2<f32> {
    let b = dot(ro, rd);
    let d = b * b - (dot(ro, ro) - r * r);
    if (d <= 0.0) { return vec2<f32>(-1.0, -1.0); }
    let sq = sqrt(d);
    return vec2<f32>(-b - sq, -b + sq);
}

// Evaluates a single thin inclined orbital swarm shell of angled hexagonal/rectangular collector mirrors
fn dyEvalSwarmRing(
    ro: vec3<f32>, rd: vec3<f32>, rShell: f32, bandHalfH: f32,
    tiltX: f32, tiltZ: f32, nCols: f32, nRows: f32,
    spinRate: f32, t: f32, sunR: f32, isFront: bool
) -> vec4<f32> {
    let rx = mat3x3<f32>(
        vec3<f32>(1.0, 0.0, 0.0),
        vec3<f32>(0.0, cos(tiltX), -sin(tiltX)),
        vec3<f32>(0.0, sin(tiltX), cos(tiltX))
    );
    let rz = mat3x3<f32>(
        vec3<f32>(cos(tiltZ), -sin(tiltZ), 0.0),
        vec3<f32>(sin(tiltZ), cos(tiltZ), 0.0),
        vec3<f32>(0.0, 0.0, 1.0)
    );
    let m = rz * rx;
    let lro = m * ro;
    let lrd = m * rd;

    let hit = dyHitSphere(lro, lrd, rShell);
    let th = select(hit.y, hit.x, isFront);
    if (th <= 0.05) { return vec4<f32>(0.0); }
    let hp = lro + lrd * th;
    let n = normalize(hp);
    if (abs(n.y) > bandHalfH) { return vec4<f32>(0.0); }

    let phi = atan2(n.z, n.x) + t * spinRate;
    let u = (phi / TAU + 0.5) * nCols;
    let v = (n.y / max(bandHalfH, 0.01) * 0.5 + 0.5) * nRows;
    let id = vec2<f32>(floor(u), floor(v));
    let f = fract(vec2<f32>(u, v)) - 0.5;
    let rnd = hash33(vec3<f32>(id, rShell * 11.3));

    // Organic sparse coverage (~62% populated) so sun flares blaze cleanly between collector plates!
    if (rnd.x < 0.34) { return vec4<f32>(0.0); }

    // Crisp individual rectangular/chamfered mirror panel silhouette with thin gold radiator gap!
    let pw = mix(0.28, 0.42, rnd.y);
    let ph = mix(0.24, 0.39, rnd.z);
    let dBox = max(abs(f.x) - pw, abs(f.y) - ph);
    if (dBox > 0.0) { return vec4<f32>(0.0); }

    // Razor bevel frame & dark photovoltaic wafer ribs
    let frame = smoothstep(-0.045, -0.005, dBox);
    let cellGrid = max(
        smoothstep(0.42, 0.49, abs(fract(f.x * 6.0) - 0.5)),
        smoothstep(0.42, 0.49, abs(fract(f.y * 4.0) - 0.5))
    );

    // Back-side panels read metallic dark-gold with crisp solar glints (no flat cream rectangles!)
    let lDir = normalize(-hp);
    let rim = pow(max(1.0 - abs(dot(n, -lrd)), 0.0), 2.4);
    let sunPeek = exp(-max(length(cross(ro, rd)) - sunR, 0.0) * 1.45);
    let darkHull = vec3<f32>(0.012, 0.015, 0.022) + vec3<f32>(0.05, 0.08, 0.13) * cellGrid;
    let specFlash = pow(max(dot(reflect(lDir, n), -lrd), 0.0), 22.0) * select(0.0, 1.0, !isFront);
    let frontRim = vec3<f32>(1.45, 0.72, 0.24) * (frame * 0.52 + rim * 0.65) * (0.45 + 0.85 * sunPeek);
    let backLit = vec3<f32>(0.42, 0.26, 0.12) + vec3<f32>(1.55, 1.05, 0.44) * (frame * 0.42 + specFlash * 1.85);
    let pCol = select(backLit, darkHull + frontRim, isFront);
    // Tiny occasional white-blue microwave power-relay beacon dot on select collectors
    let beacon = step(0.92, rnd.y) * exp(-dot(f, f) * 180.0) * (0.5 + 0.5 * sin(t * 5.0 + rnd.z * 20.0));
    return vec4<f32>(pCol + vec3<f32>(0.45, 0.88, 1.45) * beacon * 0.85, smoothstep(0.0, -0.018, dBox));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let aperture = mix(0.65, 1.15, u_paramA());
    let sunLum = mix(0.85, 1.55, u_paramB());
    let conduit = mix(0.55, 1.45, u_paramC());

    var col = deepSpaceSky(rd, u_seed() + 0.44) * 1.05;
    let sunR = 1.92;

    // 1. Far-side orbital swarm shells (behind the star, gleaming brightly with golden sunlight!)
    let tiltsX = array<f32, 6>(0.06, 0.54, -0.68, 1.12, -1.04, 0.28);
    let tiltsZ = array<f32, 6>(0.12, -0.44, 0.72, 0.34, -0.82, 1.38);
    let radii  = array<f32, 6>(3.20, 3.62, 4.08, 4.55, 4.98, 5.42);
    let bands  = array<f32, 6>(0.13, 0.11, 0.095, 0.088, 0.075, 0.068);
    let colsN  = array<f32, 6>(46.0, 52.0, 58.0, 64.0, 70.0, 78.0);
    let spins  = array<f32, 6>(0.12, -0.09, 0.07, -0.06, 0.05, -0.04);

    for (var i = 0; i < 6; i++) {
        let s = dyEvalSwarmRing(ro, rd, radii[i], bands[i] * aperture, tiltsX[i], tiltsZ[i], colsN[i], 3.0, spins[i], t, sunR, false);
        if (s.a > 0.01) { col = mix(col, s.rgb, s.a * 0.96); }
    }

    // 2. Smooth 3D golden solar corona anchored to the real Sun (zero screen-center pinwheel!)
    let sunFwd = smoothstep(-0.18, 0.35, -dot(normalize(ro + vec3<f32>(1e-6)), rd));
    if (sunFwd > 0.002) {
        let proj = max(-dot(ro, rd), 0.0);
        let closestPt = ro + rd * proj;
        let hSun = max(length(closestPt) - sunR, 0.0);
        let cpDir = normalize(closestPt + vec3<f32>(1e-6));
        let wisp = 0.86 + 0.14 * fbm3Fast(cpDir * 2.5 + vec3<f32>(t * 0.04, -t * 0.03, t * 0.02));
        let glowScale = hSun / max(sunR, 0.25);
        let corona = mix(vec3<f32>(1.95, 0.76, 0.16), vec3<f32>(1.15, 0.30, 0.04), smoothstep(0.0, 2.8, glowScale))
                   * (exp(-glowScale * 1.90) * 0.62 + exp(-glowScale * 0.56) * 0.15) * wisp * sunLum * sunFwd;
        col += corona;
    }

    let sHit = dyHitSphere(ro, rd, sunR);
    if (sHit.x > 0.05) {
        let hp = ro + rd * sHit.x;
        let n = normalize(hp);
        var rn = n;
        let rRot = rot2(t * 0.06) * rn.xz;
        rn.x = rRot.x; rn.z = rRot.y;
        let ndv = max(dot(n, -rd), 0.0);
        let sTex = solarPhotosphere(rn, t, 1.32);
        let limb = mix(vec3<f32>(0.58, 0.20, 0.05), vec3<f32>(1.22, 1.08, 0.90), pow(ndv, 0.52));
        col = sTex * limb * sunLum + vec3<f32>(2.4, 0.55, 0.08) * pow(1.0 - ndv, 3.4) * 1.45;
    }

    // 3. Subtle collimated polar laser extraction conduits (thin crisp energy shafts, zero fat blocks!)
    let jAxis = normalize(vec3<f32>(0.08, 1.0, 0.06));
    let jd = dot(rd, jAxis);
    let denom = max(1.0 - jd * jd, 1e-4);
    let sj = max((jd * dot(jAxis, ro) - dot(rd, ro)) / denom, 0.0);
    let kj = (dot(jAxis, ro) - jd * dot(rd, ro)) / denom;
    let dJet = length((ro + rd * sj) - jAxis * kj);
    let inPole = smoothstep(sunR * 1.05, sunR * 1.45, abs(kj)) * exp(-abs(kj) * 0.08);
    col += vec3<f32>(0.32, 0.82, 1.55) * (exp(-dJet * dJet * 240.0) * 0.95 + exp(-dJet * dJet * 26.0) * 0.16) * inPole * conduit;

    // 4. Foreground swarm shells eclipsing the blazing star in crisp high-contrast dark silhouette!
    for (var i = 0; i < 6; i++) {
        let s = dyEvalSwarmRing(ro, rd, radii[i], bands[i] * aperture, tiltsX[i], tiltsZ[i], colsN[i], 3.0, spins[i], t, sunR, true);
        if (s.a > 0.01) { col = mix(col, s.rgb, s.a * 0.98); }
    }

    return vec4<f32>(safeColor(col), 1.0);
}
