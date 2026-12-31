// Scene 07: EINSTEIN-ROSEN — Crystal-Clear Interstellar Spherical Wormhole (WGSL)
// Complete cleanup: kills muddy neon-purple bubble & off-center pasted Saturn!
// Features:
//  - Razor-sharp spherical Einstein gravitational-lensing aperture with sapphire-white micro-caustics
//  - Clean deep-space Universe-B Milky Way & centered majestic ringed Saturn (8K Cassini divisions + shadows)
//  - Subtle bent background star arcs hugging the outer spacetime metric boundary!

fn universeB(dir: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    // Rich dark deep-space Universe B with subtle sapphire/amber galactic dust lane (zero neon lava-lamp soup!)
    var col = textureSampleLevel(t_milkyway, s_tex, equirectUV(vec3<f32>(-d.z, d.y * 0.9 + 0.1, d.x)), 0.0).rgb * 0.46;
    let dB = (d.y * 0.85 - d.x * 0.35) * 4.5;
    let dustBand = exp(-(dB * dB));
    let w = fbm3Fast(d * 2.8 + vec3<f32>(0.0, 0.0, t * 0.008) + vec3<f32>(u_seed() * 1.2));
    col += mix(vec3<f32>(0.02, 0.08, 0.18), vec3<f32>(0.24, 0.14, 0.08), w) * dustBand * pow(w, 1.5) * 0.48;
    col += vec3<f32>(0.004, 0.006, 0.015);

    // Pinpoint crisp multi-temperature Universe-B stars
    let sp = d * 240.0;
    let id = floor(sp);
    let f = fract(sp) - 0.5;
    let rnd = hash33(id + vec3<f32>(88.2));
    if (rnd.x > 0.942) {
        let dd = length(f - (rnd - 0.5) * 0.55);
        col += blackbody(mix(3600.0, 14500.0, rnd.y)) * exp(-dd * dd * 260.0) * 3.4;
    }

    // Centered hero ringed Saturn framed symmetrically through the spherical Einstein portal!
    let pCenter = vec3<f32>(-4.2, -0.10, -21.5);
    let pR = 1.95;
    let b = dot(pCenter, d);
    let disc = b * b - (dot(pCenter, pCenter) - pR * pR);
    let sunL = normalize(vec3<f32>(-0.82, 0.34, 0.46));
    let rNorm = normalize(vec3<f32>(0.28, 0.90, 0.33));
    var pHitT = 1e6;
    var pCol = vec3<f32>(0.0);
    if (disc > 0.0 && b > 0.0) {
        pHitT = b - sqrt(disc);
        let hit = d * pHitT;
        let n = normalize(hit - pCenter);
        var rn = n;
        let rr = rot2(t * 0.022) * rn.xz;
        rn.x = rr.x; rn.z = rr.y;

        let alb = textureSampleLevel(t_saturn, s_tex, equirectUV(rn), 0.0).rgb * 1.15;
        let dRn = dot(sunL, rNorm);
        var ringShadow = 1.0;
        if (abs(dRn) > 1e-4) {
            let st = -dot(hit - pCenter, rNorm) / dRn;
            if (st > 0.0) {
                let sp2 = (hit - pCenter) + sunL * st;
                let sr = length(sp2);
                if (sr > 2.95 && sr < 6.45) {
                    let sU = clamp((sr - 2.95) / (6.45 - 2.95), 0.0, 1.0);
                    ringShadow = 1.0 - textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(sU, 0.5), 0.0).a * 0.88;
                }
            }
        }
        let ndl = dot(n, sunL);
        let lit = smoothstep(-0.08, 0.30, ndl) * ringShadow;
        let ndv = max(dot(n, -d), 0.0);
        let fres = pow(max(1.0 - ndv, 0.0), 4.0);
        pCol = alb * (0.012 + 1.28 * lit) + vec3<f32>(0.82, 0.72, 0.56) * fres * (0.08 + 0.58 * lit);
    }

    // Saturn ring plane with crisp Cassini/Encke divisions & planetary eclipse shadow
    let denom = dot(d, rNorm);
    if (abs(denom) > 1e-4) {
        let rt = dot(pCenter, rNorm) / denom;
        if (rt > 0.0 && rt < pHitT) {
            let rp = d * rt - pCenter;
            let rr = length(rp);
            if (rr > 2.95 && rr < 6.45) {
                let uRing = clamp((rr - 2.95) / (6.45 - 2.95), 0.0, 1.0);
                let ringTex = textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(uRing, 0.5), 0.0);
                let shadowDist = length(cross(rp, sunL));
                let inShadow = select(0.0, smoothstep(pR * 1.02, pR * 0.90, shadowDist), dot(rp, sunL) < 0.0);
                let rCol = ringTex.rgb * mix(1.18, 0.04, inShadow);
                col = mix(col, rCol, ringTex.a * 0.96);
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
    let throatR = mix(1.85, 3.05, u_paramA());
    let shear = mix(0.25, 1.35, u_paramB());
    let transitW = mix(0.45, 1.25, u_paramC());

    let bParam = length(cross(ro, rd));
    let tClosest = -dot(ro, rd);
    let entersThroat = (tClosest > 0.0 && bParam < throatR);
    let rNorm = bParam / max(throatR, 0.1);

    var col = vec3<f32>(0.0);
    var gridGlow = 0.0;

    if (entersThroat) {
        let closest = ro + rd * tClosest;
        let radial = closest / max(throatR, 0.1);
        // Smooth physical spherical lensing compression near the Morris-Thorne throat rim
        let bend = 0.16 * pow(rNorm, 2.2) + 0.42 * pow(rNorm, 8.0);
        let exitDir = normalize(rd + radial * bend);
        let eps = 0.008 * pow(rNorm, 3.0);
        let cR = universeB(normalize(exitDir + radial * eps), t).r;
        let cG = universeB(exitDir, t).g;
        let cB = universeB(normalize(exitDir - radial * eps), t).b;
        col = vec3<f32>(cR, cG, cB);

        // Ultra-thin crystal-glass refraction rim (no muddy thick violet haze!)
        let rm = (1.0 - rNorm) * 28.0;
        let rim = exp(-(rm * rm));
        let streak = 0.55 + 0.45 * noise3(radial * 8.0 + vec3<f32>(t * 0.18 * shear, -t * 0.14 * shear, 0.0));
        let glassTint = mix(vec3<f32>(0.62, 0.84, 1.25), vec3<f32>(1.15, 0.92, 0.68), streak);
        col += glassTint * rim * 0.85 * transitW;
    } else {
        // Real gravitational deflection bending Universe A's stars into delicate Einstein arcs around the sphere!
        let bend = (throatR * throatR) / max(bParam * bParam, 0.12) * 1.48;
        let closest = ro + rd * max(tClosest, 0.0);
        let towardCenter = -normalize(closest + vec3<f32>(1e-6));
        let bentDir = normalize(rd + towardCenter * clamp(bend, 0.0, 2.4));
        col = deepSpaceSky(bentDir, u_seed() + 0.17) * 0.96;

        // Sharp secondary reflected Einstein ring right outside the throat edge
        let rc = (rNorm - 1.0) * 62.0;
        let ringCore = exp(-(rc * rc));
        let ringHalo = exp(-max(rNorm - 1.0, 0.0) * 14.0) * 0.18;
        let fineArc = 0.58 + 0.42 * noise3(normalize(closest + vec3<f32>(1e-6)) * 9.0 + vec3<f32>(t * 0.14 * shear, 0.0, 0.0));
        let rimCol = mix(vec3<f32>(0.52, 0.78, 1.32), vec3<f32>(1.18, 0.94, 0.72), fineArc);

        col = mix(col, universeB(reflect(bentDir, towardCenter), t) * 0.95, ringCore * 0.65);
        col += rimCol * (ringCore * 1.35 * (0.9 + 0.16 * u_audioHigh()) + ringHalo * fineArc) * transitW;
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
                    gridGlow += l * smoothstep(0.18, 0.02, dG) * smoothstep(14.0, 5.0, r) * 0.30;
                }
            }
        }
        col += vec3<f32>(0.45, 0.72, 1.32) * gridGlow * u_showGrid();
    }

    return vec4<f32>(safeColor(col), 1.0);
}
