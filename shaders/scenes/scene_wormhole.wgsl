// Scene 07: EINSTEIN-ROSEN — Photoreal Morris-Thorne Wormhole & Dual Universe (WGSL)
// Features razor-thin spherical Einstein lensing rim, turbulent swirling exoplanet with Cassini
// ring divisions inside Universe B, chromatic throat distortion, and clean starfields.

fn universeB(dir: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    var col = vec3<f32>(0.008, 0.005, 0.022);
    let w = fbm3Fast(d * 2.2 + vec3<f32>(0.0, 0.0, t * 0.018) + vec3<f32>(u_seed() * 1.4));
    let n1 = fbm3(d * 3.8 + vec3<f32>(w * 1.15, -w * 0.6, 0.0));
    let n2 = ridgedFbm3(d * 6.5 + vec3<f32>(n1 * 0.9));
    let nebA = vec3<f32>(0.06, 0.68, 0.92);
    let nebB = vec3<f32>(0.92, 0.24, 0.68);
    let nebC = vec3<f32>(1.15, 0.62, 0.20);
    col += mix(nebA, nebB, smoothstep(0.28, 0.78, n1)) * pow(n1, 1.8) * 0.72;
    col += nebC * pow(n2, 2.8) * 0.42;

    // Pinpoint crisp Universe-B stars
    let sp = d * 210.0;
    let id = floor(sp);
    let f = fract(sp) - 0.5;
    let rnd = hash33(id + vec3<f32>(88.2));
    if (rnd.x > 0.946) {
        let dd = length(f - (rnd - 0.5) * 0.55);
        col += blackbody(mix(3800.0, 14000.0, rnd.y)) * exp(-dd * dd * 165.0) * 3.2;
    }

    // Photoreal turbulent gas giant with crescent terminator & translucent dusty Cassini rings
    let pCenter = vec3<f32>(0.0, 0.08, -19.0);
    let pR = 2.30;
    let b = dot(pCenter, d);
    let disc = b * b - (dot(pCenter, pCenter) - pR * pR);
    let sunL = normalize(vec3<f32>(-0.78, 0.36, 0.51));
    var pHitT = 1e6;
    var pCol = vec3<f32>(0.0);
    if (disc > 0.0 && b > 0.0) {
        pHitT = b - sqrt(disc);
        let hit = d * pHitT;
        let n = normalize(hit - pCenter);
        var rn = n;
        let rr = rot2(t * 0.025) * rn.xz;
        rn.x = rr.x; rn.z = rr.y;

        let latWarp = fbm3Fast(rn * 3.4 + vec3<f32>(t * 0.015, 0.0, 0.0)) * 0.22;
        let fineBand = fbm3(vec3<f32>(rn.x * 2.2, (rn.y + latWarp) * 14.0, rn.z * 2.2));
        let zonal = 0.5 + 0.5 * sin((rn.y + latWarp) * 24.0 + fineBand * 3.4);
        let storm = exp(-dot(rn - normalize(vec3<f32>(0.32, -0.22, 0.92)), rn - normalize(vec3<f32>(0.32, -0.22, 0.92))) * 28.0);
        let cream = vec3<f32>(0.86, 0.78, 0.66);
        let ochre = vec3<f32>(0.68, 0.40, 0.20);
        let slate = vec3<f32>(0.18, 0.28, 0.42);
        var alb = mix(ochre, cream, smoothstep(0.22, 0.78, zonal));
        alb = mix(alb, slate, smoothstep(0.45, 0.92, abs(rn.y)) * 0.68);
        alb = mix(alb, vec3<f32>(0.88, 0.34, 0.16), storm * 0.72);

        let ndl = dot(n, sunL);
        let lit = smoothstep(-0.12, 0.42, ndl);
        let ndv = max(dot(n, -d), 0.0);
        let fres = pow(max(1.0 - ndv, 0.0), 3.6);
        pCol = alb * (0.015 + 1.15 * lit) + vec3<f32>(0.36, 0.80, 1.32) * fres * (0.14 + 0.82 * lit);
    }

    let rNorm = normalize(vec3<f32>(0.26, 0.92, 0.29));
    let denom = dot(d, rNorm);
    if (abs(denom) > 1e-4) {
        let rt = dot(pCenter, rNorm) / denom;
        if (rt > 0.0 && rt < pHitT) {
            let rp = d * rt - pCenter;
            let rr = length(rp);
            if (rr > 3.55 && rr < 7.1) {
                let f1 = 0.5 + 0.5 * sin(rr * 22.0 + fbm3Fast(rp * 1.1) * 1.6);
                let f2 = 0.5 + 0.5 * cos(rr * 51.0);
                let cassini = smoothstep(5.02, 5.16, rr) * (1.0 - smoothstep(5.48, 5.62, rr));
                let encke = smoothstep(6.28, 6.34, rr) * (1.0 - smoothstep(6.42, 6.48, rr));
                let shadowDist = length(cross(rp, sunL));
                let inShadow = select(0.0, smoothstep(pR * 1.03, pR * 0.90, shadowDist), dot(rp, sunL) < 0.0);
                let edgeFade = smoothstep(3.55, 3.92, rr) * smoothstep(7.1, 6.45, rr);
                let rAlpha = edgeFade * (1.0 - 0.92 * cassini) * (1.0 - 0.72 * encke) * (0.28 + 0.56 * f1 + 0.18 * f2);
                let rCol = mix(vec3<f32>(0.88, 0.76, 0.58), vec3<f32>(0.54, 0.74, 0.94), f1 * 0.55) * mix(1.08, 0.08, inShadow);
                col = mix(col, rCol, rAlpha * 0.88);
            }
        }
    }
    if (pHitT < 1e5) { col = pCol; }
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let throatR = mix(1.75, 2.95, u_paramA());
    let shear = mix(0.25, 1.4, u_paramB());
    let transitW = mix(0.45, 1.35, u_paramC());

    let bParam = length(cross(ro, rd));
    let tClosest = -dot(ro, rd);
    let entersThroat = (tClosest > 0.0 && bParam < throatR);
    let rNorm = bParam / max(throatR, 0.1);

    var col = vec3<f32>(0.0);
    var gridGlow = 0.0;

    if (entersThroat) {
        let closest = ro + rd * tClosest;
        let radial = closest / max(throatR, 0.1);
        let warpAmt = 0.24 * pow(rNorm, 3.0);
        let exitDir = normalize(rd + radial * warpAmt);
        col = universeB(exitDir, t);

        // Razor-delicate chromatic refraction rim (no muddy thick purple donut!)
        let rimT = smoothstep(0.84, 1.0, rNorm);
        let swirl = fbm3Fast(radial * 4.2 + vec3<f32>(t * 0.28 * shear, -t * 0.22 * shear, 0.0));
        let edgeTint = mix(vec3<f32>(0.24, 0.82, 1.45), vec3<f32>(0.98, 0.36, 1.38), swirl);
        col = mix(col, col * 0.90 + edgeTint * (0.35 + 0.55 * swirl) * transitW, rimT * rimT * 0.82);
    } else {
        let bend = (throatR * throatR) / max(bParam * bParam, 0.12) * 1.42;
        let closest = ro + rd * max(tClosest, 0.0);
        let towardCenter = -normalize(closest + vec3<f32>(1e-6));
        let bentDir = normalize(rd + towardCenter * clamp(bend, 0.0, 2.4));
        col = deepSpaceSky(bentDir, u_seed() + 0.17) * 0.95;

        let ringCore = exp(-pow((rNorm - 1.0) * 46.0, 2.0));
        let ringSoft = exp(-pow((rNorm - 1.0) * 12.0, 2.0)) * 0.32;
        let halo = exp(-max(rNorm - 1.0, 0.0) * 6.5) * 0.14;
        let arcs = 0.5 + 0.5 * fbm3Fast(normalize(closest + vec3<f32>(1e-6)) * 4.5 + vec3<f32>(t * 0.22 * shear, 0.0, 0.0));
        let rimCol = mix(vec3<f32>(0.42, 0.38, 1.35), vec3<f32>(0.22, 1.05, 1.42), arcs);

        col += universeB(reflect(bentDir, towardCenter), t) * ringCore * 0.55;
        col += rimCol * (ringCore * 1.45 * (0.85 + 0.25 * u_audioHigh()) + ringSoft * arcs + halo * arcs) * transitW;
    }

    if (u_showGrid() > 0.01) {
        for (var i = 0; i < 42; i++) {
            let s = 0.5 + f32(i) * 0.55;
            let p = ro + rd * s;
            let r = length(p.xz);
            if (r < 14.0 && r > throatR * 0.92) {
                let neckY = -throatR * 1.4 * exp(-max(r - throatR, 0.0) * 0.45) - 0.8;
                let dG = abs(p.y - neckY);
                if (dG < 0.18) {
                    let gx = abs(fract(p.x * 0.6 + 0.5) - 0.5);
                    let gz = abs(fract(p.z * 0.6 + 0.5) - 0.5);
                    let l = smoothstep(0.045, 0.008, min(gx, gz));
                    gridGlow += l * smoothstep(0.18, 0.02, dG) * smoothstep(14.0, 5.0, r) * 0.32;
                }
            }
        }
        col += vec3<f32>(0.45, 0.72, 1.32) * gridGlow * u_showGrid();
    }

    return vec4<f32>(safeColor(col), 1.0);
}
