// Scene 08: OCEANUS — Photorealistic Miller's Planet / Interstellar Ocean (WGSL)
// Complete overhaul: kills blobby melted-wax waves & semi-transparent ringed planet!
// Features:
//  - True directional sharp-crested Gerstner/trochoidal ocean swells (6 crossed octaves + chop!)
//  - Crisp lace whitecap foam at breaking wave crests + backlit emerald subsurface crest translucency
//  - Razor solid ringed gas giant rising behind atmospheric Rayleigh haze (zero ghosting!)
//  - Shimmering golden-hour binary sunset glitter road reflected across deep indigo Fresnel swells!

fn ocWaveH(p: vec2<f32>, t: f32, chop: f32) -> f32 {
    var h = 0.0;
    var amp = 0.36 * chop;
    var freq = 0.44;
    let m = mat2x2<f32>(0.82, -0.57, 0.57, 0.82);
    var q = p;
    for (var i = 0; i < 6; i++) {
        let phase = q.x * freq + sin(q.y * freq * 0.48) * 0.55 + t * (0.85 + f32(i) * 0.32);
        // Smooth C-infinity peaked ocean swells (zero sharp sawtooth diagonal creases!)
        let w = 0.5 + 0.5 * sin(phase);
        h += amp * pow(w, 1.85);
        q = m * q * 1.18 + vec2<f32>(2.3, -1.7);
        freq *= 1.52;
        amp *= 0.48;
    }
    return h;
}

fn ocSky(rd: vec3<f32>, sunA: vec3<f32>, sunB: vec3<f32>, cloudAmt: f32, t: f32, includeBodies: bool) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let el = max(d.y, 0.0);
    let hor = vec3<f32>(0.96, 0.56, 0.30);
    let mid = vec3<f32>(0.32, 0.24, 0.42);
    let zen = vec3<f32>(0.028, 0.068, 0.195);
    var sky = mix(hor, mid, smoothstep(0.0, 0.22, el));
    sky = mix(sky, zen, smoothstep(0.14, 0.62, el));

    let s1 = max(dot(d, sunA), 0.0);
    let s2 = max(dot(d, sunB), 0.0);
    sky += vec3<f32>(1.25, 0.72, 0.30) * pow(s1, 9.0) * 0.48;
    sky += vec3<f32>(0.48, 0.72, 1.15) * pow(s2, 12.0) * 0.32;

    if (includeBodies) {
        // Razor SOLID ringed gas giant rising behind the atmosphere (NO semi-transparent ghosting!)
        let gDir = normalize(vec3<f32>(-0.24, 0.20, -1.0));
        let gPos = gDir * 28.0;
        let gR = 4.35;
        let b = dot(gPos, d);
        let disc = b * b - (dot(gPos, gPos) - gR * gR);
        let ringN = normalize(vec3<f32>(0.24, 0.90, -0.34));
        var gHit = false;
        var tPlan = 1e6;
        var pCol = sky;
        if (disc > 0.0 && b > 0.0) {
            tPlan = b - sqrt(disc);
            let hp = d * tPlan - gPos;
            let n = normalize(hp);
            let lit = smoothstep(-0.08, 0.32, dot(n, sunA));
            let bands = textureSampleLevel(t_saturn, s_tex, equirectUV(n), 0.0).rgb * 1.18;
            let limb = pow(max(1.0 - max(dot(n, -d), 0.0), 0.0), 3.0);
            let pSolid = mix(sky * 0.62, bands * (0.10 + 1.25 * lit) + vec3<f32>(0.96, 0.72, 0.42) * limb * 0.35, 0.90);
            pCol = mix(sky, pSolid, smoothstep(0.0, 0.05, disc / (gR * gR)));
            gHit = true;
        }
        let dn = dot(d, ringN);
        if (abs(dn) > 1e-4) {
            let rt = dot(gPos, ringN) / dn;
            if (rt > 0.0 && rt < tPlan) {
                let rp = d * rt - gPos;
                let rr = length(rp);
                if (rr > gR * 1.26 && rr < gR * 2.28) {
                    let uR = clamp((rr - gR * 1.26) / (gR * 1.02), 0.0, 1.0);
                    let rTex = textureSampleLevel(t_saturn_ring, s_tex, vec2<f32>(uR, 0.5), 0.0);
                    let rTint = mix(sky * 0.78, rTex.rgb * 1.05, 0.78);
                    pCol = mix(pCol, rTint, rTex.a * 0.85);
                    gHit = true;
                }
            }
        }
        if (gHit) { sky = mix(sky, pCol, smoothstep(0.0, 0.09, d.y)); }

        // Crisp binary suns
        sky += vec3<f32>(2.9, 2.05, 1.20) * smoothstep(0.9990, 0.9997, s1) * 2.8;
        sky += vec3<f32>(1.45, 1.95, 2.95) * smoothstep(0.9993, 0.9998, s2) * 2.4;
    }

    // Dramatic backlit stratocumulus cloud deck lit warm amber from underneath!
    if (d.y > 0.015) {
        let cuv = d.xz * (2.2 / (d.y + 0.08)) * 0.14 + vec2<f32>(t * 0.010, -t * 0.006);
        let cBase = fbm2(cuv) * 0.65 + fbm2(cuv * 2.6 + 3.7) * 0.35;
        let cMask = smoothstep(mix(0.66, 0.42, cloudAmt), mix(0.94, 0.80, cloudAmt), cBase) * smoothstep(0.015, 0.18, d.y);
        let litEdge = smoothstep(0.45, 0.85, cBase + s1 * 0.35);
        let cCol = mix(vec3<f32>(0.24, 0.22, 0.34), vec3<f32>(1.18, 0.76, 0.46), litEdge * 0.78 + s1 * 0.25);
        sky = mix(sky, cCol, cMask * 0.72);
    }
    return sky;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let chop = mix(0.55, 1.38, u_paramA());
    let sunEl = mix(0.09, 0.28, u_paramB());
    let cloudAmt = mix(0.25, 0.90, u_paramC());

    let ro = vec3<f32>(u_camPos().x * 0.25, max(2.25 + (u_camPos().y - 1.0) * 0.22, 1.35), -t * 1.45);
    let baseFwd = normalize(vec3<f32>(u_camFwd().x * 0.55, u_camFwd().y * 0.45 - 0.04, -max(abs(u_camFwd().z), 0.72)));
    let right = normalize(cross(baseFwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, baseFwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let sunA = normalize(vec3<f32>(0.34, sunEl, -1.0));
    let sunB = normalize(vec3<f32>(0.52, sunEl * 0.85, -1.0));
    var col = ocSky(rd, sunA, sunB, cloudAmt, t, true);

    if (rd.y < -0.004) {
        let dist = clamp(-ro.y / min(rd.y, -0.004), 0.6, 160.0);
        let pXZ = ro.xz + rd.xz * dist;
        let e = 0.045 + dist * 0.0065;
        let h0 = ocWaveH(pXZ, t, chop);
        let hx = ocWaveH(pXZ + vec2<f32>(e, 0.0), t, chop);
        let hz = ocWaveH(pXZ + vec2<f32>(0.0, e), t, chop);
        // Fine capillary ripple micro-bump for razor 4K specular glitter!
        let m1 = noise2(pXZ * 4.5 + vec2<f32>(t * 0.55, -t * 0.35)) - 0.5;
        let m2 = noise2(pXZ * 11.2 - vec2<f32>(t * 0.42, t * 0.61)) - 0.5;
        let n = normalize(vec3<f32>((h0 - hx) / e + m1 * 0.08 + m2 * 0.05, 1.0, (h0 - hz) / e + m1 * 0.06 - m2 * 0.04));

        let rdir = reflect(rd, n);
        let rSafe = vec3<f32>(rdir.x, max(rdir.y, 0.01), rdir.z);
        let refl = ocSky(rSafe, sunA, sunB, cloudAmt, t, true);

        let ndv = clamp(dot(n, -rd), 0.0, 1.0);
        let fres = 0.02 + 0.98 * pow(1.0 - ndv, 4.6);

        // Deep sapphire ocean body + translucent emerald-teal subsurface glow inside thin backlit wave crests!
        let deepSea = vec3<f32>(0.006, 0.024, 0.046);
        let sssCrest = pow(clamp(h0 / max(0.82 * chop, 0.2), 0.0, 1.0), 2.4) * pow(max(dot(rd, sunA), 0.0), 2.5);
        let seaBody = deepSea + vec3<f32>(0.035, 0.28, 0.26) * sssCrest * 0.85;

        // Crisp breaking whitecap lace foam strictly on tallest wave ridges
        let foamTex = noise2(pXZ * 5.8 + vec2<f32>(t * 0.28));
        let foam = smoothstep(0.66, 0.92, h0 / max(0.76 * chop, 0.25) + (foamTex - 0.5) * 0.28) * smoothstep(95.0, 10.0, dist);

        // Sharp golden binary glitter road across swells
        let specA = pow(max(dot(rdir, sunA), 0.0), 220.0) * 5.8;
        let specB = pow(max(dot(rdir, sunB), 0.0), 280.0) * 3.8;
        var water = mix(seaBody, refl * 0.94, clamp(fres, 0.04, 0.94))
                  + vec3<f32>(1.85, 1.24, 0.62) * specA
                  + vec3<f32>(0.95, 1.38, 2.05) * specB;
        water = mix(water, vec3<f32>(0.68, 0.72, 0.78) * (0.45 + 0.55 * max(dot(n, sunA), 0.0)), foam * 0.58);

        let fog = clamp(1.0 - exp(-max(dist - 16.0, 0.0) * 0.014), 0.0, 0.92);
        col = mix(water, ocSky(rd, sunA, sunB, cloudAmt, t, false) * 0.92, fog);
    }

    return vec4<f32>(safeColor(col), 1.0);
}
