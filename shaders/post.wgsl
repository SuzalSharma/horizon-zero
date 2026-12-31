// Post-Processing WGSL v2 — Cinema Edition
// True AgX Log2 Punchy transform, warm optical film halation, dual-tint anamorphic lens flare,
// Dual-Kawase 5-mip HDR bloom, edge-aware FXAA-lite + mid-contrast CAS, & fine film grain.

struct PostUniforms {
    res_time: vec4<f32>,        // x=w, y=h, z=time, w=blend
    params0: vec4<f32>,         // x=exposure, y=bloomStrength, z=chroma, w=grain
    params1: vec4<f32>,         // x=warp, y=flareStrength, z=sharpness, w=flash
    params2: vec4<f32>,         // x=texelX, y=texelY, z=threshold, w=knee
};

@group(0) @binding(0) var<uniform> P: PostUniforms;
@group(0) @binding(1) var s_lin: sampler;
@group(0) @binding(2) var t_a: texture_2d<f32>;
@group(0) @binding(3) var t_b: texture_2d<f32>;

struct VsOut {
    @builtin(position) pos: vec4<f32>,
    @location(0) uv: vec2<f32>,
};

@vertex
fn vs_main(@builtin(vertex_index) vid: u32) -> VsOut {
    var out: VsOut;
    let x = f32((vid << 1u) & 2u);
    let y = f32(vid & 2u);
    out.uv = vec2<f32>(x, 1.0 - y);
    out.pos = vec4<f32>(x * 2.0 - 1.0, y * 2.0 - 1.0, 0.0, 1.0);
    return out;
}

fn bad3(c: vec3<f32>) -> bool {
    return !(c.x == c.x) || !(c.y == c.y) || !(c.z == c.z)
        || abs(c.x) > 1e15 || abs(c.y) > 1e15 || abs(c.z) > 1e15;
}

fn hash12c(p: vec2<f32>) -> f32 {
    var p3 = fract(vec3<f32>(p.x, p.y, p.x) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Authentic Blender 4.x AgX default contrast approximation + Punchy Cinema Look
fn agxDefaultContrastApprox(x: vec3<f32>) -> vec3<f32> {
    let x2 = x * x;
    let x4 = x2 * x2;
    return 15.5 * x4 * x2
        - 40.14 * x4 * x
        + 31.96 * x4
        - 6.868 * x2 * x
        + 0.4298 * x2
        + 0.1191 * x
        - 0.00232;
}

fn agxFilmPunchy(val_in: vec3<f32>) -> vec3<f32> {
    let agx_mat = mat3x3<f32>(
        vec3<f32>(0.842479062253094,  0.0423282422610123, 0.0423756549057051),
        vec3<f32>(0.0784335999999992, 0.878468636469772,  0.0784336),
        vec3<f32>(0.0792237451477643, 0.0791661274605434, 0.879142973793104)
    );
    let agx_mat_inv = mat3x3<f32>(
        vec3<f32>( 1.19687900512017,  -0.0528968517574562, -0.0529716355144438),
        vec3<f32>(-0.0980208811401368, 1.15190312990417,   -0.0980434501171241),
        vec3<f32>(-0.0990297440797205,-0.0989611768448433,  1.15107367264116)
    );
    let min_ev = -12.47393;
    let max_ev = 4.026069;

    var v = max(val_in, vec3<f32>(1e-10));
    v = agx_mat * v;
    v = clamp(log2(max(v, vec3<f32>(1e-10))), vec3<f32>(min_ev), vec3<f32>(max_ev));
    v = (v - min_ev) / (max_ev - min_ev);
    v = agxDefaultContrastApprox(clamp(v, vec3<f32>(0.0), vec3<f32>(1.0)));
    v = agx_mat_inv * v;
    v = max(v, vec3<f32>(0.0));

    // Punchy Cinema Look in AgX display-gamma (~2.2) space:
    // rich deep obsidian shadows, vivid mid-tones, silky non-clipped white-hot highlight roll-off!
    v = pow(max(v, vec3<f32>(0.0)), vec3<f32>(1.22));
    let luma = dot(v, vec3<f32>(0.2126, 0.7152, 0.0722));
    v = max(vec3<f32>(luma) + (v - vec3<f32>(luma)) * 1.28, vec3<f32>(0.0));
    // Subtle warm highlight kiss prevents sterile grey roll-off
    let hi = smoothstep(0.68, 1.0, max(v.x, max(v.y, v.z)));
    v = mix(v, v * vec3<f32>(1.025, 1.0, 0.965), hi * 0.28);
    return clamp(v, vec3<f32>(0.0), vec3<f32>(1.0));
}

fn sampleFXAACAS(uv: vec2<f32>, texel: vec2<f32>, sharp: f32, useFxaa: bool) -> vec3<f32> {
    let c  = textureSample(t_a, s_lin, uv).rgb;
    if (!useFxaa) {
        if (sharp <= 0.01) {
            return clamp(c, vec3<f32>(0.0), vec3<f32>(18.0));
        }
        let n = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>(0.0, -1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
        let s = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>(0.0,  1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
        let w = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>(-1.0, 0.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
        let e = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>( 1.0, 0.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
        let k = -0.14 * sharp;
        return clamp((c + (n + s + w + e) * k) / max(1.0 + 4.0 * k, 0.2), vec3<f32>(0.0), vec3<f32>(18.0));
    }
    let nw = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>(-1.0, -1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
    let ne = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>( 1.0, -1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
    let sw = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>(-1.0,  1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;
    let se = textureSample(t_a, s_lin, clamp(uv + texel * vec2<f32>( 1.0,  1.0), vec2<f32>(0.0), vec2<f32>(1.0))).rgb;

    let lW = vec3<f32>(0.299, 0.587, 0.114);
    let lC  = dot(c, lW);
    let lNW = dot(nw, lW);
    let lNE = dot(ne, lW);
    let lSW = dot(sw, lW);
    let lSE = dot(se, lW);
    let lMin = min(lC, min(min(lNW, lNE), min(lSW, lSE)));
    let lMax = max(lC, max(max(lNW, lNE), max(lSW, lSE)));
    let contrast = lMax - lMin;

    // Early-out flat cosmic pixels: skips FXAA + CAS neighbor fetches (~8 fewer taps on ~70% of screen!)
    if (contrast <= max(0.045, lMax * 0.11)) {
        return clamp(c, vec3<f32>(0.0), vec3<f32>(18.0));
    }

    var dir = vec2<f32>(
        -((lNW + lNE) - (lSW + lSE)),
         ((lNW + lSW) - (lNE + lSE))
    );
    let dirRed = max((lNW + lNE + lSW + lSE) * 0.03125, 0.0078125);
    let rcp = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirRed);
    dir = clamp(dir * rcp, vec2<f32>(-4.0), vec2<f32>(4.0)) * texel;
    let rgbA = 0.5 * (
        textureSample(t_a, s_lin, clamp(uv + dir * (1.0 / 3.0 - 0.5), vec2<f32>(0.0), vec2<f32>(1.0))).rgb +
        textureSample(t_a, s_lin, clamp(uv + dir * (2.0 / 3.0 - 0.5), vec2<f32>(0.0), vec2<f32>(1.0))).rgb
    );
    let rgbB = rgbA * 0.5 + 0.25 * (
        textureSample(t_a, s_lin, clamp(uv - dir * 0.5, vec2<f32>(0.0), vec2<f32>(1.0))).rgb +
        textureSample(t_a, s_lin, clamp(uv + dir * 0.5, vec2<f32>(0.0), vec2<f32>(1.0))).rgb
    );
    let lB = dot(rgbB, lW);
    let aa = select(rgbB, rgbA, lB < lMin || lB > lMax);

    // Lightweight CAS sharpening using already-fetched diagonals (zero extra texture taps!)
    let mn = min(aa, min(min(nw, ne), min(sw, se)));
    let mx = max(aa, max(max(nw, ne), max(sw, se)));
    let amp = sqrt(clamp(min(mn, vec3<f32>(1.0) - mx) / max(mx, vec3<f32>(1e-4)), vec3<f32>(0.0), vec3<f32>(1.0)));
    let wt = -amp * mix(0.0, 0.165, sharp) * (1.0 - smoothstep(0.35, 1.25, contrast));
    return clamp((aa + (nw + ne + sw + se) * wt) / max(vec3<f32>(1.0) + 4.0 * wt, vec3<f32>(0.1)), vec3<f32>(0.0), vec3<f32>(18.0));
}

@fragment
fn fs_accum(in: VsOut) -> @location(0) vec4<f32> {
    var c = textureSample(t_a, s_lin, in.uv).rgb;
    if (bad3(c)) { c = vec3<f32>(0.0); }
    c = clamp(c, vec3<f32>(0.0), vec3<f32>(18.0));
    let blend = P.res_time.w;
    if (blend >= 0.999) {
        return vec4<f32>(c, 1.0);
    }
    var p = textureSample(t_b, s_lin, in.uv).rgb;
    if (bad3(p)) { p = c; }
    p = clamp(p, vec3<f32>(0.0), vec3<f32>(18.0));
    return vec4<f32>(mix(p, c, blend), 1.0);
}

@fragment
fn fs_bright(in: VsOut) -> @location(0) vec4<f32> {
    var c = textureSample(t_a, s_lin, in.uv).rgb;
    if (bad3(c)) { c = vec3<f32>(0.0); }
    c = clamp(c, vec3<f32>(0.0), vec3<f32>(14.0));
    let threshold = P.params2.z;
    let knee = P.params2.w;
    let br = max(c.x, max(c.y, c.z));
    var soft = clamp(br - threshold + knee, 0.0, 2.0 * knee);
    soft = (soft * soft) / max(4.0 * knee, 1e-4);
    let contrib = max(soft, br - threshold) / max(br, 1e-4);
    var outC = c * max(contrib, 0.0);
    outC = outC / (vec3<f32>(1.0) + outC * 0.44);
    return vec4<f32>(outC, 1.0);
}

@fragment
fn fs_downsample(in: VsOut) -> @location(0) vec4<f32> {
    let t = P.params2.xy;
    var c = textureSample(t_a, s_lin, in.uv).rgb * 4.0;
    c += textureSample(t_a, s_lin, in.uv + t * vec2<f32>(-1.0, -1.0)).rgb;
    c += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 1.0, -1.0)).rgb;
    c += textureSample(t_a, s_lin, in.uv + t * vec2<f32>(-1.0,  1.0)).rgb;
    c += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 1.0,  1.0)).rgb;
    c /= 8.0;
    if (bad3(c)) { c = vec3<f32>(0.0); }
    return vec4<f32>(clamp(c, vec3<f32>(0.0), vec3<f32>(8.0)), 1.0);
}

@fragment
fn fs_upsample(in: VsOut) -> @location(0) vec4<f32> {
    let t = P.params2.xy;
    var sum = vec3<f32>(0.0);
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>(-2.0,  0.0)).rgb;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>(-1.0,  1.0)).rgb * 2.0;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 0.0,  2.0)).rgb;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 1.0,  1.0)).rgb * 2.0;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 2.0,  0.0)).rgb;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 1.0, -1.0)).rgb * 2.0;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>( 0.0, -2.0)).rgb;
    sum += textureSample(t_a, s_lin, in.uv + t * vec2<f32>(-1.0, -1.0)).rgb * 2.0;
    sum /= 12.0;
    if (bad3(sum)) { sum = vec3<f32>(0.0); }
    return vec4<f32>(clamp(sum * 0.36, vec3<f32>(0.0), vec3<f32>(6.0)), 1.0);
}

@fragment
fn fs_composite(in: VsOut) -> @location(0) vec4<f32> {
    let res = max(P.res_time.xy, vec2<f32>(1.0));
    let u_time = P.res_time.z;
    let exposure = P.params0.x;
    let bloomStrength = P.params0.y;
    let chroma = P.params0.z;
    let grain = P.params0.w;
    let warp = P.params1.x;
    let flareStrength = P.params1.y;
    let sharpness = clamp(P.params1.z, 0.0, 1.0);
    let flash = P.params1.w;
    let useFxaa = P.params2.z > 0.5;

    let texel = 1.0 / res;
    let centered = in.uv - 0.5;
    let r2 = dot(centered, centered);
    let r = sqrt(r2);

    let lensAmt = warp * 0.28;
    let uv = 0.5 + centered * (1.0 - lensAmt * r2);
    let ca = (chroma * 0.0016 + warp * 0.016) * (0.12 + r2 * 3.2);
    let dir = centered / max(r, 1e-4);

    var col = vec3<f32>(0.0);
    if (warp > 0.01) {
        var acc = vec3<f32>(0.0);
        for (var i = 0; i < 9; i++) {
            let t = f32(i) / 8.0;
            let s = t * warp * 0.085;
            let suv = clamp(uv - dir * s * r, vec2<f32>(0.0), vec2<f32>(1.0));
            let sr = textureSample(t_a, s_lin, clamp(suv + dir * ca * 1.4, vec2<f32>(0.0), vec2<f32>(1.0))).r;
            let sg = textureSample(t_a, s_lin, suv).g;
            let sb = textureSample(t_a, s_lin, clamp(suv - dir * ca * 1.4, vec2<f32>(0.0), vec2<f32>(1.0))).b;
            acc += vec3<f32>(sr, sg, sb) * (1.0 - 0.35 * t);
        }
        col = acc / 7.425;
    } else {
        let sharpCenter = sampleFXAACAS(clamp(uv, vec2<f32>(0.0), vec2<f32>(1.0)), texel, sharpness, useFxaa);
        if (chroma > 0.02 && r2 > 0.04) {
            col.x = textureSample(t_a, s_lin, clamp(uv + dir * ca, vec2<f32>(0.0), vec2<f32>(1.0))).r * 0.30 + sharpCenter.x * 0.70;
            col.y = sharpCenter.y;
            col.z = textureSample(t_a, s_lin, clamp(uv - dir * ca, vec2<f32>(0.0), vec2<f32>(1.0))).b * 0.30 + sharpCenter.z * 0.70;
        } else {
            col = sharpCenter;
        }
    }

    let bloom = textureSample(t_b, s_lin, clamp(uv, vec2<f32>(0.0), vec2<f32>(1.0))).rgb;

    // Smooth 7-tap cinema horizontal anamorphic streak + JWST 6-blade hexagonal diffraction starburst!
    var streak = vec3<f32>(0.0);
    var starSpike = vec3<f32>(0.0);
    if (flareStrength > 0.001) {
        let asp = res.x / max(res.y, 1.0);
        for (var i = -3; i <= 3; i++) {
            let fi = f32(i);
            let w = exp(-abs(fi) * 0.48);
            let fuv = vec2<f32>(clamp(uv.x + fi * 0.012, 0.0, 1.0), uv.y);
            let s0 = max(textureSample(t_b, s_lin, fuv).rgb - vec3<f32>(0.78), vec3<f32>(0.0));
            let s1 = max(textureSample(t_b, s_lin, vec2<f32>(clamp(uv.x + fi * 0.012 + 0.006, 0.0, 1.0), uv.y)).rgb - vec3<f32>(0.78), vec3<f32>(0.0));
            streak += (s0 + s1) * 0.5 * w;
        }
        streak = streak / 4.2 * vec3<f32>(0.45, 0.78, 1.45) * flareStrength * 0.34;

        // Subtle 6-point hexagonal aperture diffraction spikes around ultra-bright HDR suns/stars
        let d60a = vec2<f32>(0.5 / asp, 0.8660254);
        let d60b = vec2<f32>(-0.5 / asp, 0.8660254);
        for (var j = -2; j <= 2; j++) {
            if (j == 0) { continue; }
            let fj = f32(j) * 0.018;
            let w = exp(-abs(f32(j)) * 0.65);
            let sa = max(textureSample(t_b, s_lin, clamp(uv + d60a * fj, vec2<f32>(0.0), vec2<f32>(1.0))).rgb - vec3<f32>(1.05), vec3<f32>(0.0));
            let sb = max(textureSample(t_b, s_lin, clamp(uv + d60b * fj, vec2<f32>(0.0), vec2<f32>(1.0))).rgb - vec3<f32>(1.05), vec3<f32>(0.0));
            starSpike += (sa + sb) * w;
        }
        starSpike = starSpike * vec3<f32>(1.10, 0.96, 0.82) * flareStrength * 0.24;
    }

    // Rich 35mm Kodak Vision3 optical halation around bright specular peaks
    let halation = max(bloom - vec3<f32>(0.36), vec3<f32>(0.0)) * vec3<f32>(1.28, 0.40, 0.14) * 0.22 * bloomStrength;

    let ghostUv = clamp(vec2<f32>(1.0) - uv, vec2<f32>(0.0), vec2<f32>(1.0));
    let ghost = max(textureSample(t_b, s_lin, ghostUv).rgb - vec3<f32>(0.62), vec3<f32>(0.0)) * vec3<f32>(0.28, 0.58, 1.15) * 0.045 * flareStrength;

    if (warp > 0.02) {
        let ang = atan2(centered.y, centered.x);
        let rays = pow(max(sin(ang * 38.0 + u_time * 9.0) * 0.5 + 0.5, 0.0), 10.0);
        let rays2 = pow(max(sin(ang * 67.0 - u_time * 14.0 + 1.3) * 0.5 + 0.5, 0.0), 14.0);
        let radial = smoothstep(0.04, 0.55, r);
        let wCol = mix(vec3<f32>(0.45, 0.78, 1.35), vec3<f32>(1.15, 0.85, 0.55), rays);
        col += wCol * (rays * 0.9 + rays2 * 1.4) * radial * warp * 1.2;
    }

    let lensDirt = 0.70 + 0.30 * sin(uv.x * 22.0 + uv.y * 15.0) * sin(uv.x * 11.0 - uv.y * 27.0);
    col += bloom * bloomStrength * (0.48 + 0.08 * lensDirt * flareStrength) + streak + starSpike + halation + ghost;
    col += vec3<f32>(0.82, 0.90, 1.05) * flash * 0.42;

    if (bad3(col)) { col = vec3<f32>(0.0); }

    let vig = smoothstep(1.06, 0.30, r * 1.05);
    col *= mix(0.62, 1.0, vig);

    // True AgX Log2 Punchy Cinema Transform -> outputs gamma ~2.2 display-referred color directly!
    // (DO NOT apply another pow(1/2.2) afterward — that caused double-gamma washed-out lift!)
    col *= exposure * 1.18;
    col = agxFilmPunchy(col);

    // Subtle filmic teal-shadow / amber-highlight split grade in display space
    let luma = dot(col, vec3<f32>(0.2126, 0.7152, 0.0722));
    col *= mix(vec3<f32>(0.96, 0.985, 1.04), vec3<f32>(1.025, 1.005, 0.975), smoothstep(0.18, 0.80, luma));

    // Fine anti-banding 35mm film grain (already display-gamma encoded for non-sRGB swapchain!)
    let g = (hash12c(in.pos.xy + fract(u_time) * 971.0) - 0.5) * grain * 0.018;
    col = clamp(col + vec3<f32>(g), vec3<f32>(0.0), vec3<f32>(1.0));
    return vec4<f32>(col, 1.0);
}
