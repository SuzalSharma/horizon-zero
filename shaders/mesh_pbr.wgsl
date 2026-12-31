// Real-Time Cinema Cook-Torrance GGX PBR Mesh Shader (WGSL v3)
// Eliminates flat "Roblox plastic" lighting with:
//  - Dramatic single heroic key light + deep shadow side + razor grazing rim (NO 4-way washout!)
//  - Screen-space tri-planar procedural micro-bump normals (dpdx/dpdy):
//      * ASTRO (Endurance/JWST): brushed titanium plates, solar wafer grid & crinkled gold Kapton MLI foil!
//      * BIO (GFP/B-DNA/HEMO): ChimeraX / Nature-cover matte frosted subsurface ceramic + radial cavity AO!
//      * CHEM (ATP/C60/Caffeine/Dopamine): studio anodized glass & brushed titanium bond collars!

struct VsIn {
    @location(0) pos: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) color: vec3<f32>,
    @location(3) mat: vec3<f32>, // x=metallic, y=roughness, z=emissive
};

struct MeshOut {
    @builtin(position) clip_pos: vec4<f32>,
    @location(0) w_pos: vec3<f32>,
    @location(1) w_norm: vec3<f32>,
    @location(2) color: vec3<f32>,
    @location(3) mat: vec3<f32>,
    @location(4) l_pos: vec3<f32>,
};

@vertex
fn vs_mesh(in: VsIn) -> MeshOut {
    var out: MeshOut;

    let mode = U.flags.w; // 1 = Endurance Z-roll, 2 = Y-turntable (JWST, Bio, Chem)
    let spinRate = mix(0.0, 0.55, u_paramA());
    let ang = u_worldTime() * spinRate;
    let c = cos(ang);
    let s = sin(ang);

    var localP = in.pos;
    var localN = in.normal;
    if (mode == 1u) {
        localP = vec3<f32>(in.pos.x * c - in.pos.y * s, in.pos.x * s + in.pos.y * c, in.pos.z);
        localN = vec3<f32>(in.normal.x * c - in.normal.y * s, in.normal.x * s + in.normal.y * c, in.normal.z);
    } else {
        localP = vec3<f32>(in.pos.x * c + in.pos.z * s, in.pos.y, -in.pos.x * s + in.pos.z * c);
        localN = vec3<f32>(in.normal.x * c + in.normal.z * s, in.normal.y, -in.normal.x * s + in.normal.z * c);
    }

    let bob = vec3<f32>(0.0, sin(u_worldTime() * 0.55) * 0.14, 0.0);
    let wPos = localP + bob;
    let rel = wPos - u_camPos();

    let camX = dot(rel, u_camRight());
    let camY = dot(rel, u_camUp());
    let camZ = dot(rel, u_camFwd());

    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let near = 0.2;
    let far = 120.0;

    let j = u_jitter() * (2.0 / max(u_res(), vec2<f32>(1.0)));
    let nx = camX / (camZ * aspect * tanHalf) + j.x;
    let ny = camY / (camZ * tanHalf) + j.y;
    let ndcZ = (far * (camZ - near)) / (camZ * (far - near));

    out.clip_pos = vec4<f32>(nx * camZ, ny * camZ, ndcZ * camZ, camZ);
    out.w_pos = wPos;
    out.w_norm = normalize(localN + vec3<f32>(1e-6));
    out.color = in.color;
    out.mat = in.mat;
    out.l_pos = in.pos;
    return out;
}

fn triplanarNoise(p: vec3<f32>, n: vec3<f32>, scale: f32) -> f32 {
    let w = pow(abs(n), vec3<f32>(4.0));
    let ws = w / max(w.x + w.y + w.z, 1e-4);
    let q = p * scale;
    return noise2(q.yz) * ws.x + noise2(q.xz) * ws.y + noise2(q.xy) * ws.z;
}

fn perturbNormal(wPos: vec3<f32>, N: vec3<f32>, h: f32, strength: f32) -> vec3<f32> {
    let dpdx = dpdxFine(wPos);
    let dpdy = dpdyFine(wPos);
    let dhdx = dpdxFine(h);
    let dhdy = dpdyFine(h);
    let r1 = cross(dpdy, N);
    let r2 = cross(N, dpdx);
    let det = dot(dpdx, r1);
    let signDet = select(-1.0, 1.0, det >= 0.0);
    let surfGrad = signDet * (dhdx * r1 + dhdy * r2);
    return normalize(abs(det) * N - surfGrad * strength + vec3<f32>(1e-6));
}

@fragment
fn fs_mesh(in: MeshOut) -> @location(0) vec4<f32> {
    let N0 = normalize(in.w_norm + vec3<f32>(1e-6));
    let V = normalize(u_camPos() - in.w_pos + vec3<f32>(1e-6));
    let wIdx = U.flags.z;
    let isAstro = (wIdx == 24u || wIdx == 25u);
    let isBio = (wIdx >= 26u && wIdx <= 28u);
    let isChem = (wIdx >= 29u && wIdx <= 32u);

    var albedo = in.color;
    var metal = clamp(in.mat.x, 0.0, 1.0);
    var rough = clamp(in.mat.y, 0.14, 1.0);
    let emit = in.mat.z;
    var N = N0;
    var ao = 1.0;

    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.78, 0.42, sin(sunAng) * 0.46 + 0.58));
    let rimDir = normalize(vec3<f32>(-sunDir.x * 0.9, 0.55, -0.78));

    if (isAstro) {
        // Real NASA spacecraft micro-detail: hull weathering, radial Kapton tension wrinkles & flat mirrors!
        let p = in.l_pos;
        let seam1 = max(
            max(smoothstep(0.962, 0.996, abs(sin(p.x * 5.2))), smoothstep(0.962, 0.996, abs(sin(p.y * 5.2)))),
            smoothstep(0.962, 0.996, abs(sin(p.z * 5.2)))
        );
        let grime = triplanarNoise(p, N0, 2.8) * 0.65 + triplanarNoise(p, N0, 9.5) * 0.35;
        let foilRipple = triplanarNoise(p, N0, 4.2);

        // JWST gold mirrors: optically flat & razor-reflective (zero hammered glitter noise!)
        let isGoldMirror = step(0.45, in.color.r) * step(0.35, in.color.g) * step(in.color.b, 0.45) * step(0.65, metal);
        // JWST Kapton sunshield sheets: radial corner-tension crinkle wrinkles (NO checkerboard seam1!)
        let isKapton = select(0.0, step(0.72, abs(N0.y)) * step(0.50, in.color.b) * step(0.65, metal), wIdx == 25u);
        let cAng = atan2(p.z, p.x);
        let tensionWrinkle = sin(cAng * 22.0 + p.x * 3.8 + p.z * 3.1) * 0.35 + (triplanarNoise(p, N0, 11.5) - 0.5) * 0.65;
        let isSolar = step(in.color.r, 0.14) * step(0.16, in.color.b) * step(in.color.b, 0.42);

        let seamMask = seam1 * (1.0 - isGoldMirror) * (1.0 - isKapton) * (1.0 - isSolar);
        let bumpH = select(
            mix(grime * 0.35 - seamMask * 0.25, foilRipple * 0.12, step(0.8, 1.0 - isGoldMirror)),
            tensionWrinkle * 0.38,
            isKapton > 0.5
        );
        let bumpStr = select(select(select(0.011, 0.006, wIdx == 25u), 0.0018, isGoldMirror > 0.5), 0.016, isKapton > 0.5);
        N = perturbNormal(in.l_pos, N0, bumpH, bumpStr);

        // Thin-film iridescent lavender-gold sheen across JWST tensioned Kapton membranes
        if (isKapton > 0.5) {
            let ndvK = max(dot(N, V), 0.0);
            let irid = mix(vec3<f32>(0.92, 0.72, 0.96), vec3<f32>(1.0, 0.84, 0.62), smoothstep(0.15, 0.78, ndvK));
            albedo = mix(albedo, albedo * irid * 1.08, 0.48);
        }

        // Subtle weathering complementing real Blender bevels (no stamped fake grids!)
        albedo *= mix(0.88, 1.04, grime) * (1.0 - seamMask * select(0.09, 0.02, isGoldMirror > 0.5));
        rough = select(clamp(mix(rough, rough + 0.08, seamMask) + (grime - 0.5) * 0.10, 0.12, 0.86), 0.09, isGoldMirror > 0.5);
        rough = select(rough, 0.11, isSolar > 0.5);
        let innerHub = smoothstep(0.8, 3.6, length(p.xy));
        ao = mix(0.68, 1.0, select(1.0, innerHub, wIdx == 24u)) * (1.0 - seamMask * 0.07);
    } else if (isBio) {
        // David Goodsell / ChimeraX / Nature-cover matte frosted organic shading (ZERO toy plastic!)
        let p = in.l_pos;
        let grain = triplanarNoise(p, N0, 5.2) * 0.65 + triplanarNoise(p, N0, 15.0) * 0.35;
        N = perturbNormal(p, N0, grain, 0.024);

        // Deep cavity self-shadowing: buried interior chains darken cleanly so the silhouette reads 3D!
        let rCore = length(p);
        let maxR = select(select(5.6, 4.4, wIdx == 27u), 5.2, wIdx == 26u);
        ao = mix(0.26, 1.0, pow(clamp(rCore / maxR, 0.0, 1.0), 0.82));
        let lum = dot(albedo, vec3<f32>(0.2126, 0.7152, 0.0722));
        albedo = mix(vec3<f32>(lum), albedo, 0.90) * mix(0.76, 1.05, grain);
        metal = 0.04;
        rough = clamp(0.54 + (grain - 0.5) * 0.16, 0.42, 0.74);
    } else if (isChem) {
        // Crisp museum-grade macro studio chemistry look (clearcoat anodized ceramic + brushed titanium)
        let grain = triplanarNoise(in.l_pos, N0, 12.0);
        N = perturbNormal(in.l_pos, N0, grain, 0.014);
        rough = clamp(mix(0.16, 0.34, 1.0 - metal) + (grain - 0.5) * 0.06, 0.12, 0.52);
        ao = mix(0.42, 1.0, pow(clamp(length(in.l_pos) / 4.2, 0.0, 1.0), 0.75));
    }

    // Dramatic single-key cinematic lighting (deep obsidian shadows + razor rim — kills flat washout!)
    var keyCol = vec3<f32>(4.2, 3.65, 2.95);
    var bounceCol = vec3<f32>(0.18, 0.34, 0.62);
    var rimCol = vec3<f32>(0.82, 1.08, 1.55);
    var sssTint = albedo;

    if (wIdx == 26u) {
        // GFP (Pacific deep water): cool 488nm sunlight shaft from above + emerald bioluminescent bounce
        keyCol = vec3<f32>(1.85, 3.85, 4.10);
        bounceCol = vec3<f32>(0.08, 0.55, 0.28);
        rimCol = vec3<f32>(0.36, 2.35, 1.25);
        sssTint = vec3<f32>(0.18, 1.38, 0.68);
    } else if (wIdx == 27u) {
        // B-DNA (cell nucleus): dramatic overhead cryo-EM key + deep magenta-indigo shadow rim
        keyCol = vec3<f32>(3.35, 3.55, 4.15);
        bounceCol = vec3<f32>(0.30, 0.10, 0.28);
        rimCol = vec3<f32>(0.55, 1.45, 2.45);
        sssTint = mix(albedo, vec3<f32>(0.42, 0.98, 1.65), 0.45);
    } else if (wIdx == 28u) {
        // Hemoglobin (arterial lumen): crisp warm oxygenated key + deep ruby vessel bounce
        keyCol = vec3<f32>(4.25, 3.25, 2.75);
        bounceCol = vec3<f32>(0.52, 0.05, 0.04);
        rimCol = vec3<f32>(2.45, 0.48, 0.34);
        sssTint = mix(albedo, vec3<f32>(1.45, 0.18, 0.14), 0.52);
    } else if (wIdx == 29u) {
        // ATP (mitochondrial matrix): warm proton-gradient amber key + indigo shadow rim
        keyCol = vec3<f32>(4.45, 3.55, 2.55);
        bounceCol = vec3<f32>(0.42, 0.18, 0.06);
        rimCol = vec3<f32>(0.65, 1.15, 2.15);
    } else if (wIdx == 30u) {
        // C60 (cryo-TEM optics bench): razor cool xenon key + cyan laser rim
        keyCol = vec3<f32>(3.85, 4.15, 4.55);
        bounceCol = vec3<f32>(0.08, 0.22, 0.42);
        rimCol = vec3<f32>(0.38, 1.55, 2.35);
    } else if (wIdx == 31u) {
        // Caffeine (espresso-amber glass studio): warm tungsten macro key + mahogany bounce
        keyCol = vec3<f32>(4.55, 3.45, 2.40);
        bounceCol = vec3<f32>(0.36, 0.16, 0.06);
        rimCol = vec3<f32>(1.85, 1.18, 0.58);
    } else if (wIdx == 32u) {
        // Dopamine (synaptic cleft): crisp pearl-white key + violet-cyan synaptic rim
        keyCol = vec3<f32>(3.95, 3.75, 4.35);
        bounceCol = vec3<f32>(0.24, 0.10, 0.38);
        rimCol = vec3<f32>(1.65, 0.58, 1.85);
    }

    var col = pbrDirect(N, V, sunDir, keyCol, albedo, metal, rough) * ao;
    // Soft low-intensity backlight rim only (no front washout floodlight!)
    col += pbrDirect(N, V, rimDir, rimCol * 0.85, albedo, metal, max(rough, 0.28)) * (0.4 + 0.6 * ao);

    // Subtle wrapped subsurface scatter through bio tissues inside shadow terminator
    if (isBio) {
        let wrap = max((dot(N, sunDir) + 0.42) / 1.42, 0.0);
        let back = pow(max(dot(V, -sunDir), 0.0), 2.6) * 0.42;
        col += sssTint * albedo * (wrap * 0.24 + back) * ao;
    }

    // Real Milky Way & subtle Earthshine environment reflections ONLY on metallic spacecraft/chem
    let reflDir = reflect(-V, N);
    if (isAstro) {
        let mwRefl = textureSampleLevel(t_milkyway, s_tex, equirectUV(reflDir), 1.5).rgb * 2.1;
        let earthRefl = smoothstep(0.0, -0.78, reflDir.y) * vec3<f32>(0.24, 0.48, 0.86) * select(0.46, 0.30, wIdx == 25u);
        let warmBounce = smoothstep(0.15, -0.85, N.y) * vec3<f32>(0.10, 0.18, 0.32) * select(0.55, 0.22, wIdx == 25u);
        let envS = envReflection(reflDir, vec3<f32>(0.42, 0.68, 1.12), vec3<f32>(1.55, 1.14, 0.62)) * 0.65 + mwRefl + earthRefl;
        col += pbrIBL(N, V, albedo, metal, rough, envS * mix(0.32, 1.38, metal), bounceCol * 0.18 + warmBounce, ao);
    } else if (isBio) {
        col += albedo * bounceCol * (0.35 + 0.65 * max(N.y, 0.0)) * ao * 0.55;
    } else {
        let envS = envReflection(reflDir, rimCol * 0.48, keyCol * 0.32) * 0.62;
        col += pbrIBL(N, V, albedo, metal, rough, envS * mix(0.45, 1.28, metal), bounceCol * 0.18, ao);
        // Subtle museum-glass clearcoat highlight on anodized CPK atoms
        let ccSpec = pbrDirect(N, V, sunDir, keyCol * 0.55, vec3<f32>(0.98), 0.0, 0.09);
        col += ccSpec * (1.0 - metal * 0.65) * 0.26 * ao;
    }

    // Crisp grazing rim silhouette separation (controlled, zero seam highlight artifacts on Hemo!)
    let fres = pow(max(1.0 - max(dot(N, V), 0.0), 0.0), select(3.6, 3.4, isBio));
    col += rimCol * fres * select(0.14, select(0.18, 0.08, wIdx == 28u), isBio) * ao;

    if (emit > 0.05) {
        let glowGain = mix(0.45, 1.85, u_paramB());
        let pulse = 0.88 + 0.14 * sin(u_worldTime() * 3.8 + in.w_pos.z * 0.9 + in.w_pos.y * 0.6);
        col += in.color * emit * 0.52 * glowGain * pulse;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
