// Scene 07: EINSTEIN-ROSEN — Traversable Morris-Thorne Wormhole & Dual Universe (WGSL)

fn universeB(dir: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    var col = vec3<f32>(0.010, 0.006, 0.026);
    let n1 = fbm3Fast(d * 2.6 + vec3<f32>(0.0, 0.0, t * 0.025) + vec3<f32>(u_seed() * 1.7));
    let n2 = fbm3Fast(d * 5.8 + vec3<f32>(n1 * 1.35));
    let nebA = vec3<f32>(0.08, 0.88, 0.78);
    let nebB = vec3<f32>(0.95, 0.22, 0.74);
    let nebC = vec3<f32>(1.05, 0.54, 0.18);
    col += mix(nebA, nebB, smoothstep(0.28, 0.76, n1)) * pow(n1, 1.85) * 0.68;
    col += nebC * pow(n2, 3.6) * 0.52;

    let sp = d * 190.0;
    let id = floor(sp);
    let f = fract(sp) - 0.5;
    let rnd = hash33(id + vec3<f32>(88.2));
    if (rnd.x > 0.942) {
        let dd = length(f - (rnd - 0.5) * 0.55);
        col += mix(nebA, vec3<f32>(1.2, 1.1, 0.95), rnd.y) * exp(-dd * dd * 130.0) * 2.4;
    }

    let pDir = normalize(vec3<f32>(-0.02, 0.02, -1.0));
    let pCenter = pDir * 13.5;
    let pR = 2.25;
    let b = dot(pCenter, d);
    let disc = b * b - (dot(pCenter, pCenter) - pR * pR);
    var pHitT = 1e6;
    var pCol = vec3<f32>(0.0);
    if (disc > 0.0 && b > 0.0) {
        pHitT = b - sqrt(disc);
        let hit = d * pHitT;
        let n = normalize(hit - pCenter);
        let band = 0.5 + 0.5 * sin(n.y * 16.0 + fbm3Fast(n * 4.2) * 2.8);
        let lDir = normalize(vec3<f32>(-0.72, 0.42, 0.55));
        let diff = max(dot(n, lDir), 0.0);
        let rim = pow(max(1.0 - max(dot(n, -d), 0.0), 0.0), 3.2);
        pCol = mix(vec3<f32>(0.88, 0.42, 0.18), vec3<f32>(0.18, 0.78, 0.92), band) * (0.06 + diff * 1.18);
        pCol += vec3<f32>(0.32, 0.92, 1.22) * rim * 0.85;
    }

    let rNorm = normalize(vec3<f32>(0.24, 0.93, 0.22));
    let denom = dot(d, rNorm);
    if (abs(denom) > 1e-4) {
        let rt = dot(pCenter, rNorm) / denom;
        if (rt > 0.0 && rt < pHitT) {
            let rp = d * rt - pCenter;
            let rr = length(rp);
            if (rr > 3.7 && rr < 6.8) {
                let bands = 0.5 + 0.5 * sin(rr * 13.0 + fbm3Fast(rp * 0.9) * 2.2);
                let gap = smoothstep(5.0, 5.15, rr) * (1.0 - smoothstep(5.45, 5.6, rr));
                let sunL = normalize(vec3<f32>(-0.72, 0.42, 0.55));
                let shadowDist = length(cross(rp, sunL));
                let inShadow = select(0.0, smoothstep(pR * 1.02, pR * 0.88, shadowDist), dot(rp, sunL) < 0.0);
                let rAlpha = smoothstep(3.7, 4.1, rr) * smoothstep(6.8, 6.2, rr) * (1.0 - 0.88 * gap) * (0.35 + 0.65 * bands);
                let rCol = mix(vec3<f32>(0.95, 0.72, 0.44), vec3<f32>(0.32, 0.82, 1.05), bands) * mix(1.05, 0.12, inShadow);
                col = mix(col, rCol, rAlpha * 0.86);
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
    let throatR = mix(1.65, 2.85, u_paramA());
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
        let exitDir = normalize(rd + radial * (0.48 * rNorm * rNorm));
        col = universeB(exitDir, t);

        let rimT = smoothstep(0.74, 1.0, rNorm);
        let swirl = fbm3Fast(radial * 3.8 + vec3<f32>(t * 0.32 * shear, -t * 0.24 * shear, 0.0));
        let throatTint = mix(vec3<f32>(0.32, 0.82, 1.32), vec3<f32>(0.88, 0.36, 1.28), swirl);
        col = mix(col, col * 0.88 + throatTint * (0.45 + 0.65 * swirl) * transitW, rimT * rimT);
    } else {
        let bend = (throatR * throatR) / max(bParam * bParam, 0.12) * 1.25;
        let closest = ro + rd * max(tClosest, 0.0);
        let towardCenter = -normalize(closest + vec3<f32>(1e-6));
        let bentDir = normalize(rd + towardCenter * clamp(bend, 0.0, 2.2));
        col = deepSpaceSky(bentDir, u_seed() + 0.17) * 0.92;

        let ringBand = exp(-pow((rNorm - 1.0) * 24.0, 2.0));
        let halo = exp(-max(rNorm - 1.0, 0.0) * 5.2);
        let arcs = 0.5 + 0.5 * fbm3Fast(normalize(closest + vec3<f32>(1e-6)) * 3.2 + vec3<f32>(t * 0.2 * shear, 0.0, 0.0));
        let rimCol = mix(vec3<f32>(0.45, 0.32, 1.25), vec3<f32>(0.22, 0.98, 1.32), arcs);

        col += universeB(reflect(bentDir, towardCenter), t) * ringBand * 0.42;
        col += rimCol * (ringBand * 1.28 * (0.8 + 0.3 * u_audioHigh()) + halo * 0.18 * arcs) * transitW;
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
