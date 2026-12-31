// Scene 14: CRYSTALLINE — Smithsonian Macro Amethyst Geode Cavern (WGSL)
// Complete overhaul: removes horizontal zebra-stripe normal artifacts & goofy floating diamond!
// Features:
//  - Razor-faceted transparent hexagonal amethyst & smoky quartz spires with smooth glassy planes
//  - Secondary internal refraction + Beer-Lambert royal-violet absorption fading to pale milky bases
//  - Dark mossy chalcedony & vesicular volcanic basalt geode matrix with sparkling quartz druzy micro-glints
//  - Crisp museum-grade rim/key specular reflections & soft violet caustic bounce across the matrix!

struct CrHit {
    d: f32,
    mat: i32, // 0 = basalt/druzy matrix, 1 = royal amethyst, 2 = smoky quartz, 3 = clear quartz
    id: f32,
};

fn sdHexCrystal(p: vec3<f32>, r: f32, h: f32, tipH: f32) -> f32 {
    // Authentic flat-faceted hexagonal prism + crisp 6-sided pyramidal termination (zero wavy stripes!)
    let k = vec3<f32>(-0.8660254, 0.5, 0.57735027);
    var q = abs(p.xz);
    q -= 2.0 * min(dot(k.xy, q), 0.0) * k.xy;
    q -= vec2<f32>(clamp(q.x, -k.z * r, k.z * r), r);
    let dHex = length(q) * sign(q.y);

    // Linear cone taper for sharp crisp pyramidal crystal point (6 clean facets!)
    let tFrac = max((p.y - (h - tipH)) / max(tipH, 0.05), 0.0);
    let rTap = max(r * (1.0 - tFrac), 0.002);
    var qt = abs(p.xz);
    qt -= 2.0 * min(dot(k.xy, qt), 0.0) * k.xy;
    qt -= vec2<f32>(clamp(qt.x, -k.z * rTap, k.z * rTap), rTap);
    let dPyr = length(qt) * sign(qt.y) * 0.78; // lipschitz margin for sharp angled facets

    let dBody = select(dHex, max(dHex, dPyr), p.y > h - tipH);
    let dCap = max(p.y - h, -p.y);
    return max(dBody, dCap) - 0.008; // microscopic chamfer catches razor studio highlights!
}

fn crRotXZ(p: vec3<f32>, a: f32) -> vec3<f32> {
    let c = cos(a); let s = sin(a);
    return vec3<f32>(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
}

fn crTilt(p: vec3<f32>, ax: f32, az: f32) -> vec3<f32> {
    let cx = cos(ax); let sx = sin(ax);
    let q = vec3<f32>(p.x, p.y * cx - p.z * sx, p.y * sx + p.z * cx);
    let cz = cos(az); let sz = sin(az);
    return vec3<f32>(q.x * cz - q.y * sz, q.x * sz + q.y * cz, q.z);
}

fn mapGeode(p: vec3<f32>, hScale: f32) -> CrHit {
    // Organic vesicular basalt geode bed with stepped rock mound holding the crystal nest
    let r2 = dot(p.xz, p.xz);
    let mound = exp(-r2 * 0.14) * 0.85;
    let rimBowl = min(max(r2 - 6.5, 0.0) * 0.025, 1.8);
    let rock = fbm2(p.xz * 0.65) * 0.42 + noise2(p.xz * 2.1) * 0.16;
    let dFloor = p.y - (-1.65 + mound + rimBowl + rock * 0.62);
    var best = CrHit(dFloor, 0, 0.0);

    // Fast bounding sphere early-out skips all 14 hex prism SDFs for sky/background floor rays (~4x faster!)
    let cSphere = length(p - vec3<f32>(0.0, 0.45, 0.0)) - 3.95 * max(hScale, 1.0);
    if (cSphere > 0.35) {
        best.d = min(best.d, cSphere);
        return best;
    }

    // 14 naturally clustered hexagonal amethyst, smoky & clear quartz points radiating out of basalt
    let pos = array<vec3<f32>, 14>(
        vec3<f32>( 0.00, -1.18,  0.00),
        vec3<f32>( 0.82, -1.18,  0.34),
        vec3<f32>(-0.92, -1.16,  0.38),
        vec3<f32>( 0.36, -1.20, -0.88),
        vec3<f32>(-0.52, -1.22, -0.84),
        vec3<f32>( 1.56, -1.24, -0.45),
        vec3<f32>(-1.62, -1.20, -0.35),
        vec3<f32>( 0.72, -1.24,  1.26),
        vec3<f32>(-0.78, -1.22,  1.18),
        vec3<f32>( 1.98, -1.32,  0.74),
        vec3<f32>(-2.02, -1.32,  0.72),
        vec3<f32>( 0.12, -1.25,  1.72),
        vec3<f32>(-1.24, -1.30, -1.42),
        vec3<f32>( 1.22, -1.32, -1.38)
    );
    let rads = array<f32, 14>(0.48, 0.36, 0.40, 0.34, 0.28, 0.42, 0.38, 0.26, 0.30, 0.34, 0.32, 0.22, 0.28, 0.26);
    let hs   = array<f32, 14>(3.75, 2.85, 3.20, 2.65, 2.35, 3.45, 3.05, 2.05, 2.25, 2.35, 2.20, 1.55, 2.05, 1.90);
    let tips = array<f32, 14>(1.05, 0.85, 0.92, 0.82, 0.72, 0.98, 0.88, 0.65, 0.70, 0.72, 0.68, 0.52, 0.65, 0.62);
    let ax   = array<f32, 14>( 0.05, -0.18, -0.22,  0.34,  0.30,  0.22,  0.18, -0.38, -0.34, -0.22, -0.20, -0.48,  0.42,  0.44);
    let az   = array<f32, 14>( 0.02,  0.34, -0.38,  0.14, -0.20,  0.50, -0.52,  0.24, -0.26,  0.62, -0.60,  0.04, -0.38,  0.38);

    for (var i = 0; i < 14; i++) {
        let lp = crRotXZ(crTilt(p - pos[i], ax[i], az[i]), f32(i) * 1.17);
        let ds = sdHexCrystal(lp, rads[i], hs[i] * hScale, tips[i] * hScale);
        if (ds < best.d) {
            let mat = select(select(1, 2, i == 5 || i == 10 || i == 12), 3, i == 4 || i == 11);
            best = CrHit(ds, mat, f32(i));
        }
    }
    return best;
}

fn geodeStudioEnv(rd: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let base = mix(vec3<f32>(0.012, 0.008, 0.024), vec3<f32>(0.003, 0.002, 0.006), smoothstep(-0.2, 0.85, d.y));
    // Soft museum overhead key box + cool sapphire & magenta side rim strips
    let keyBox = smoothstep(0.86, 0.96, dot(d, normalize(vec3<f32>(0.52, 0.72, 0.45))));
    let rimL = smoothstep(0.82, 0.95, dot(d, normalize(vec3<f32>(-0.82, 0.34, -0.42))));
    let rimR = smoothstep(0.84, 0.96, dot(d, normalize(vec3<f32>(0.78, 0.25, -0.58))));
    let drift = 0.92 + 0.08 * sin(t * 0.6);
    return base
        + vec3<f32>(2.4, 2.2, 2.6) * keyBox * 1.15
        + vec3<f32>(0.58, 0.86, 1.55) * rimL * 0.85 * drift
        + vec3<f32>(1.35, 0.42, 1.58) * rimR * 0.72;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let hScale = mix(0.75, 1.25, u_paramA());
    let coreGlow = mix(0.65, 1.55, u_paramB());
    let iridAmt = mix(0.35, 1.15, u_paramC());

    let vig = length(ndc);
    var col = mix(vec3<f32>(0.024, 0.015, 0.044), vec3<f32>(0.002, 0.002, 0.005), smoothstep(0.0, 1.28, vig));

    let q = u_quality();
    let steps = select(select(select(92, 76, q == 2), 60, q == 1), 48, q == 0);
    var dist = 0.2;
    var hit = false;
    var ch = CrHit(1e6, 0, 0.0);
    var p = ro;
    for (var i = 0; i < 96; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        ch = mapGeode(p, hScale);
        if (ch.d < 0.0055 * (1.0 + dist * 0.02)) { hit = true; break; }
        dist += max(ch.d * 0.78, 0.028);
        if (dist > 34.0) { break; }
    }

    let keyDir = normalize(vec3<f32>(0.58, 0.72, 0.42));
    let rimDir = normalize(vec3<f32>(-0.78, 0.36, -0.52));
    let fillDir = normalize(vec3<f32>(0.42, 0.18, -0.88));

    if (hit) {
        let eps = 0.006;
        let d0 = mapGeode(p, hScale).d;
        let n = normalize(vec3<f32>(
            mapGeode(p + vec3<f32>(eps, 0.0, 0.0), hScale).d - d0,
            mapGeode(p + vec3<f32>(0.0, eps, 0.0), hScale).d - d0,
            mapGeode(p + vec3<f32>(0.0, 0.0, eps), hScale).d - d0
        ) + vec3<f32>(1e-6));

        let V = -rd;
        let ndv = max(dot(n, V), 0.0);
        let fres = 0.045 + 0.955 * pow(max(1.0 - ndv, 0.0), 4.2);
        let rdir = reflect(rd, n);

        if (ch.mat == 0) {
            // Vesicular dark basalt + pale chalcedony crust rim + crisp sparkling druzy micro-quartz!
            let rDist = length(p.xz);
            let basaltN = fbm2(p.xz * 3.8) * 0.55 + noise2(p.xz * 14.0) * 0.45;
            let druzy = smoothstep(0.91, 0.99, noise2(p.xz * 42.0 + vec2<f32>(p.y * 8.0)));
            let crustRing = exp(-pow(abs(rDist - 2.35) * 1.6, 2.0)) * smoothstep(0.38, 0.76, basaltN);
            let alb = mix(vec3<f32>(0.022, 0.020, 0.028) * (0.55 + 0.85 * basaltN), vec3<f32>(0.22, 0.24, 0.28), crustRing * 0.65);

            // Micro-bump normal for rough matte rock feel
            let bx = noise2(p.xz * 18.0 + vec2<f32>(0.08, 0.0)) - noise2(p.xz * 18.0);
            let bz = noise2(p.xz * 18.0 + vec2<f32>(0.0, 0.08)) - noise2(p.xz * 18.0);
            let rn = normalize(n + vec3<f32>(bx, 0.0, bz) * 1.45);
            let spec = pbrDirect(rn, V, keyDir, vec3<f32>(2.4, 2.1, 2.6), alb, 0.04, 0.74);
            let bounce = vec3<f32>(0.34, 0.10, 0.68) * exp(-rDist * 0.65) * 0.42 * coreGlow;
            let sparkle = druzy * pow(max(dot(reflect(rd, rn), keyDir), 0.0), 56.0) * 1.4;
            col = spec + alb * vec3<f32>(0.06, 0.05, 0.09) + bounce + vec3<f32>(0.88, 0.72, 1.0) * sparkle;
        } else {
            // Authentic glossy quartz/amethyst glass: clean smooth crystal facets & Beer-Lambert tip gradient!
            let tipH = clamp((p.y + 1.15) / (3.4 * hScale), 0.0, 1.0);
            let phantom = smoothstep(0.30, 0.85, fbm3Fast(p * 1.4 + vec3<f32>(ch.id * 1.3, 0.0, 0.0)));
            let depthAbs = select(
                mix(vec3<f32>(0.72, 0.66, 0.84), vec3<f32>(0.22, 0.038, 0.46), smoothstep(0.08, 0.72, tipH)),
                select(
                    mix(vec3<f32>(0.22, 0.18, 0.24), vec3<f32>(0.06, 0.05, 0.10), smoothstep(0.10, 0.80, tipH)),
                    mix(vec3<f32>(0.86, 0.84, 0.92), vec3<f32>(0.54, 0.50, 0.76), smoothstep(0.15, 0.88, tipH)),
                    ch.mat == 3
                ),
                ch.mat == 2
            );

            // Real glassy refraction into the lit museum studio + subtle internal violet phantom zoning (NO lightning squiggles!)
            let refrDir = refract(rd, n, 1.0 / 1.544);
            let refrEnv = geodeStudioEnv(refrDir, t);
            let beer = exp(-(vec3<f32>(1.0) - depthAbs) * mix(1.05, 2.8, tipH));
            let sssTint = select(vec3<f32>(0.48, 0.14, 0.92), vec3<f32>(0.32, 0.28, 0.42), ch.mat == 2);
            let internalLight = refrEnv * beer * (1.25 + 0.65 * coreGlow)
                              + sssTint * (0.14 + 0.28 * phantom) * (0.35 + 0.65 * (1.0 - tipH)) * coreGlow;

            let refl = geodeStudioEnv(rdir, t);
            let irid = 0.5 + 0.5 * cos(TAU * (fres * 1.15 + ch.id * 0.13 + vec3<f32>(0.0, 0.33, 0.67)));
            let specKey = pbrDirect(n, V, keyDir, vec3<f32>(6.8, 6.4, 7.2), vec3<f32>(0.048), 0.0, 0.032);
            let specRim = pbrDirect(n, V, rimDir, vec3<f32>(3.0, 2.2, 4.0), vec3<f32>(0.048), 0.0, 0.055);
            let specFill = pbrDirect(n, V, fillDir, vec3<f32>(1.4, 1.8, 3.0), vec3<f32>(0.048), 0.0, 0.075);

            col = mix(internalLight, mix(refl, refl * irid, 0.18 * iridAmt) * 1.35, clamp(fres * 1.25, 0.0, 0.96))
                + specKey + specRim + specFill;
        }
        col = mix(col, vec3<f32>(0.010, 0.006, 0.018), clamp(1.0 - exp(-max(dist - 9.0, 0.0) * 0.045), 0.0, 0.85));
    }

    // Crisp rare backlit mineral dust specks
    let mp = rd * 22.0 + vec3<f32>(t * 0.025, -t * 0.04, t * 0.015);
    let mR = hash33(floor(mp) + 9.1);
    if (mR.x > 0.968) {
        let md = length((fract(mp) - 0.5) - (mR - 0.5) * 0.55);
        col += vec3<f32>(0.84, 0.62, 1.0) * exp(-md * md * 110.0) * 0.18;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
