// Shared WGSL Library for HORIZON // ZERO (Pure Rust / wgpu Edition)
// Matches the v18 PBR / AgX / 3-layer pinpoint starfield / craterMoon / Halton TAA pipeline.

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

struct Uniforms {
    res_time: vec4<f32>,         // x=w, y=h, z=time, w=worldTime
    cam_pos: vec4<f32>,          // xyz=camPos, w=fov
    cam_fwd: vec4<f32>,          // xyz=camFwd, w=seed
    cam_right: vec4<f32>,        // xyz=camRight, w=paramA
    cam_up: vec4<f32>,           // xyz=camUp, w=paramB
    misc: vec4<f32>,             // x=paramC, y=audioEnergy, z=audioBass, w=audioHigh
    extra: vec4<f32>,            // x=warp, y=showGrid, z=jitterX, w=jitterY
    flags: vec4<u32>,            // x=quality, y=frameIdx, z=worldIdx, w=reserved
};

@group(0) @binding(0) var<uniform> U: Uniforms;

fn u_res() -> vec2<f32> { return U.res_time.xy; }
fn u_time() -> f32 { return U.res_time.z; }
fn u_worldTime() -> f32 { return U.res_time.w; }
fn u_camPos() -> vec3<f32> { return U.cam_pos.xyz; }
fn u_fov() -> f32 { return U.cam_pos.w; }
fn u_camFwd() -> vec3<f32> { return U.cam_fwd.xyz; }
fn u_seed() -> f32 { return U.cam_fwd.w; }
fn u_camRight() -> vec3<f32> { return U.cam_right.xyz; }
fn u_paramA() -> f32 { return U.cam_right.w; }
fn u_camUp() -> vec3<f32> { return U.cam_up.xyz; }
fn u_paramB() -> f32 { return U.cam_up.w; }
fn u_paramC() -> f32 { return U.misc.x; }
fn u_audioEnergy() -> f32 { return U.misc.y; }
fn u_audioBass() -> f32 { return U.misc.z; }
fn u_audioHigh() -> f32 { return U.misc.w; }
fn u_warp() -> f32 { return U.extra.x; }
fn u_showGrid() -> f32 { return U.extra.y; }
fn u_jitter() -> vec2<f32> { return U.extra.zw; }
fn u_quality() -> i32 { return i32(U.flags.x); }
fn u_frameIdx() -> i32 { return i32(U.flags.y); }

fn is_bad(x: f32) -> bool {
    return !(x == x) || abs(x) > 1e15;
}

fn safeColor(c: vec3<f32>) -> vec3<f32> {
    if (is_bad(c.x) || is_bad(c.y) || is_bad(c.z)) {
        return vec3<f32>(0.0);
    }
    return clamp(c, vec3<f32>(0.0), vec3<f32>(18.0));
}

fn rot2(a: f32) -> mat2x2<f32> {
    let c = cos(a);
    let s = sin(a);
    // WGSL mat2x2 is column-major: col0=(c, s), col1=(-s, c) matches GLSL mat2(c, -s, s, c) transposed?
    // Wait: GLSL mat2(c, -s, s, c) has col0=(c,-s), col1=(s,c) -> multiplies (x,y) as (c*x+s*y, -s*x+c*y).
    return mat2x2<f32>(c, -s, s, c);
}

fn modf_pos(x: f32, y: f32) -> f32 {
    return x - y * floor(x / y);
}

fn mod2_pos(x: vec2<f32>, y: vec2<f32>) -> vec2<f32> {
    return x - y * floor(x / y);
}

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash12(p: vec2<f32>) -> f32 {
    var p3 = fract(vec3<f32>(p.x, p.y, p.x) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p_in: vec3<f32>) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p_in: vec3<f32>) -> vec3<f32> {
    var p3 = fract(p_in * vec3<f32>(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn noise2(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2<f32>(0.0, 0.0)), hash12(i + vec2<f32>(1.0, 0.0)), u.x),
        mix(hash12(i + vec2<f32>(0.0, 1.0)), hash12(i + vec2<f32>(1.0, 1.0)), u.x),
        u.y
    );
}

fn noise3(p: vec3<f32>) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3<f32>(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3<f32>(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3<f32>(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3<f32>(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3<f32>(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3<f32>(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3<f32>(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3<f32>(1.0, 1.0, 1.0));
    return mix(
        mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
        mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
        f.z
    );
}

fn fbm2(p_in: vec2<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 5; i++) {
        v += a * noise2(p);
        p = m * p * 2.03 + vec2<f32>(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm2HQ(p_in: vec2<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
    for (var i = 0; i < 6; i++) {
        v += a * noise2(p);
        p = m * p * 2.02 + vec2<f32>(13.7, 29.3);
        a *= 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i = 0; i < 4; i++) {
        v += a * noise3(p);
        p = p * 2.07 + vec3<f32>(13.3, 27.1, 7.9);
        a *= 0.5;
    }
    return v;
}

fn fbm3Fast(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.5 * noise3(p);
    p = p * 2.11 + vec3<f32>(11.7, 23.3, 5.1);
    v += 0.25 * noise3(p);
    p = p * 2.05 + vec3<f32>(4.2, 9.8, 17.4);
    v += 0.125 * noise3(p);
    return v / 0.875;
}

fn ridgedFbm3(p_in: vec3<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.55;
    for (var i = 0; i < 4; i++) {
        let n = 1.0 - abs(noise3(p) * 2.0 - 1.0);
        v += a * n * n;
        p = p * 2.08 + vec3<f32>(5.3, 19.1, 11.7);
        a *= 0.5;
    }
    return v;
}

fn blackbody(kelvin: f32) -> vec3<f32> {
    let t = clamp(kelvin, 1000.0, 22000.0) / 100.0;
    var c = vec3<f32>(0.0);
    if (t <= 66.0) {
        c.x = 1.0;
        c.y = clamp(0.39008157 * log(max(t, 1.0)) - 0.63184144, 0.0, 1.0);
    } else {
        c.x = clamp(1.29293618 * pow(max(t - 60.0, 0.001), -0.13320476), 0.0, 1.0);
        c.y = clamp(1.12989086 * pow(max(t - 60.0, 0.001), -0.07551485), 0.0, 1.0);
    }
    if (t >= 66.0) {
        c.z = 1.0;
    } else if (t <= 19.0) {
        c.z = 0.0;
    } else {
        c.z = clamp(0.54320678 * log(max(t - 10.0, 1.0)) - 1.19625408, 0.0, 1.0);
    }
    return pow(max(c, vec3<f32>(0.0)), vec3<f32>(1.15));
}

fn palette(t: f32, a: vec3<f32>, b: vec3<f32>, c: vec3<f32>, d: vec3<f32>) -> vec3<f32> {
    return a + b * cos(TAU * (c * t + d));
}

fn envReflection(dir: vec3<f32>, tintA: vec3<f32>, tintB: vec3<f32>) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    let sky = smoothstep(-0.2, 0.85, d.y);
    let base = mix(vec3<f32>(0.010, 0.013, 0.024), vec3<f32>(0.055, 0.088, 0.175), sky);
    let strip1 = smoothstep(0.84, 0.975, dot(d, normalize(vec3<f32>(0.72, 0.58, 0.35))));
    let strip2 = smoothstep(0.88, 0.985, dot(d, normalize(vec3<f32>(-0.78, 0.38, -0.45))));
    let rimSpot = smoothstep(0.95, 0.996, dot(d, normalize(vec3<f32>(0.0, 0.92, -0.38))));
    let horizonBand = exp(-abs(d.y - 0.03) * 20.0);
    return base + tintA * strip1 * 2.1 + tintB * strip2 * 1.55
        + vec3<f32>(1.1, 1.15, 1.25) * rimSpot * 1.25
        + mix(tintA, tintB, 0.5) * horizonBand * 0.34;
}

fn fresnelSchlick(cosT: f32, F0: vec3<f32>) -> vec3<f32> {
    let x = clamp(1.0 - cosT, 0.0, 1.0);
    let x2 = x * x;
    return F0 + (vec3<f32>(1.0) - F0) * (x2 * x2 * x);
}

fn fresnelSchlickRough(cosT: f32, F0: vec3<f32>, rough: f32) -> vec3<f32> {
    let x = clamp(1.0 - cosT, 0.0, 1.0);
    let x2 = x * x;
    return F0 + (max(vec3<f32>(1.0 - rough), F0) - F0) * (x2 * x2 * x);
}

fn distGGX(ndh: f32, rough: f32) -> f32 {
    let a = max(rough * rough, 0.0025);
    let a2 = a * a;
    let d = (ndh * ndh) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn geomSchlick(ndx: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    return ndx / max(ndx * (1.0 - k) + k, 1e-5);
}

fn pbrDirect(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, metallic: f32, rough: f32) -> vec3<f32> {
    let H = normalize(V + L + vec3<f32>(1e-6));
    let ndl = max(dot(N, L), 0.0);
    let ndv = max(dot(N, V), 1e-4);
    if (ndl <= 0.0) { return vec3<f32>(0.0); }
    let ndh = max(dot(N, H), 0.0);
    let hdv = max(dot(H, V), 0.0);
    let F0 = mix(vec3<f32>(0.04), albedo, metallic);
    let F = fresnelSchlick(hdv, F0);
    let D = distGGX(ndh, rough);
    let G = geomSchlick(ndv, rough) * geomSchlick(ndl, rough);
    let spec = (D * G * F) / max(4.0 * ndv * ndl, 1e-4);
    let kD = (vec3<f32>(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo / PI;
    return (diff + spec) * lightCol * ndl;
}

fn pbrIBL(N: vec3<f32>, V: vec3<f32>, albedo: vec3<f32>, metallic: f32, rough: f32, envSpec: vec3<f32>, envDiff: vec3<f32>, ao: f32) -> vec3<f32> {
    let ndv = max(dot(N, V), 1e-4);
    let F0 = mix(vec3<f32>(0.04), albedo, metallic);
    let F = fresnelSchlickRough(ndv, F0, rough);
    let kD = (vec3<f32>(1.0) - F) * (1.0 - metallic);
    let specAtten = mix(1.0, 0.22, rough * rough);
    return (kD * albedo * envDiff + F * envSpec * specAtten) * ao;
}

fn craterMoon(mn: vec3<f32>, sunDir: vec3<f32>, dayTint: vec3<f32>, nightTint: vec3<f32>, scale: f32) -> vec3<f32> {
    let base = fbm3Fast(mn * (scale * 0.65));
    let fine = fbm3Fast(mn * (scale * 2.4));
    let cp = mn * scale;
    let cid = floor(cp);
    let cf = fract(cp) - 0.5;
    var crater = 0.0;
    var rimLit = 0.0;
    let crnd = hash33(cid + 17.3);
    let cpos = (crnd - 0.5) * 0.42;
    let d = length(cf - cpos);
    let r = mix(0.14, 0.36, crnd.z);
    if (d < r * 1.35) {
        let u = d / max(r, 0.05);
        let bowl = smoothstep(0.0, 0.92, u);
        let rim = exp(-pow((u - 1.0) * 5.5, 2.0));
        crater = mix(-0.35, 0.0, bowl) + rim * 0.45;
        let rimVec = normalize(cf - cpos + vec3<f32>(1e-5));
        rimLit = rim * dot(rimVec, sunDir) * 0.55;
    }
    let maria = smoothstep(0.32, 0.68, base);
    let albedo = mix(dayTint * 0.46, dayTint, maria) * (0.78 + 0.36 * fine + crater * 0.38);
    let ndl = dot(mn, sunDir);
    let lit = smoothstep(-0.08, 0.24, ndl);
    let term = exp(-pow(ndl * 6.5, 2.0)) * 0.35;
    let shading = clamp(max(ndl, 0.0) * 1.15 + rimLit * lit + term * 0.15, 0.0, 1.45);
    return mix(nightTint + dayTint * term * 0.08, albedo * shading, lit);
}

fn deepSpaceSky(dir: vec3<f32>, seedOffset: f32) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    let s = seedOffset;
    var col = vec3<f32>(0.0018, 0.0028, 0.0068);

    var gDir = d;
    let ryz = rot2(0.42 + s * 0.25) * gDir.yz;
    gDir.y = ryz.x; gDir.z = ryz.y;
    let rxz = rot2(-0.55 + s * 0.4) * gDir.xz;
    gDir.x = rxz.x; gDir.z = rxz.y;

    let band = exp(-abs(gDir.y) * 5.8);
    let bandWide = exp(-abs(gDir.y) * 2.1);

    // Fast 5-noise3 Milky Way (down from 9 noise3 calls — ~45% cheaper background across all worlds!)
    let wp = gDir * 2.2 + vec3<f32>(s * 2.1, 0.8, 1.9);
    let warp = 0.65 * noise3(wp) + 0.35 * noise3(wp * 2.13 + vec3<f32>(7.1, 3.3, 5.9));
    let np = gDir * 3.8 + vec3<f32>(warp * 0.9, 1.2, 2.4);
    let n1 = 0.62 * noise3(np) + 0.38 * noise3(np * 2.09 + vec3<f32>(11.2, 5.7, 3.1));
    let n2 = noise3(gDir * 9.5 + vec3<f32>(2.1, s * 4.3, 4.9));
    let dustRift = smoothstep(0.40, 0.72, n2);

    let nebWarm = palette(0.08 + s * 0.37, vec3<f32>(0.32, 0.22, 0.20), vec3<f32>(0.34, 0.22, 0.18), vec3<f32>(1.0), vec3<f32>(0.0, 0.14, 0.30));
    let nebCool = palette(0.60 + s * 0.29, vec3<f32>(0.14, 0.26, 0.50), vec3<f32>(0.18, 0.22, 0.40), vec3<f32>(1.0), vec3<f32>(0.42, 0.55, 0.78));

    var mw = mix(nebCool, nebWarm, smoothstep(0.28, 0.78, n1));
    mw *= band * (0.28 + 0.95 * pow(n1, 1.4)) * (1.0 - 0.76 * dustRift);
    mw += nebCool * bandWide * 0.055 * n1;
    col += max(mw, vec3<f32>(0.0)) * 0.72;

    let bulge = exp(-dot(gDir.yz, gDir.yz) * 8.5) * smoothstep(-0.2, 0.95, gDir.x);
    col += nebWarm * bulge * 0.24 * (0.65 + 0.35 * n1);

    for (var layer = 0; layer < 3; layer++) {
        let scale = select(select(410.0, 235.0, layer == 1), 115.0, layer == 0);
        let p = d * scale;
        let id = floor(p);
        let f = fract(p) - 0.5;
        let rnd = hash33(id + f32(layer) * 41.3 + s * 11.1);
        let dist = length(f - (rnd - 0.5) * 0.68);
        let thresh = select(select(0.935, 0.952, layer == 1), 0.972, layer == 0);
        if (rnd.x > thresh) {
            let gain = select(select(0.95, 2.1, layer == 1), 5.2, layer == 0);
            let lum = pow(smoothstep(thresh, 1.0, rnd.x), 2.1) * gain;
            let temp = mix(2900.0, 15500.0, rnd.y);
            let maxSz = select(0.062, 0.088, layer == 0);
            let sz = mix(0.032, maxSz, rnd.z);
            let core = exp(-dist * dist / (sz * sz));
            let halo = select(0.0, exp(-dist * 10.5) * 0.18, layer == 0);
            col += blackbody(temp) * (core + halo) * lum;
        }
    }
    return col;
}

fn getCameraRay(ndc: vec2<f32>) -> vec3<f32> {
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let j = u_jitter() * (2.0 / max(u_res(), vec2<f32>(1.0)));
    let p = ndc + j;
    return normalize(u_camFwd() + u_camRight() * (p.x * aspect * tanHalf) + u_camUp() * (p.y * tanHalf));
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn sdBox(p: vec3<f32>, b: vec3<f32>) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3<f32>(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdTorus(p: vec3<f32>, t: vec2<f32>) -> f32 {
    let q = vec2<f32>(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

struct VsOut {
    @builtin(position) pos: vec4<f32>,
    @location(0) uv: vec2<f32>,
};

@vertex
fn vs_fullscreen(@builtin(vertex_index) vid: u32) -> VsOut {
    var out: VsOut;
    let x = f32((vid << 1u) & 2u);
    let y = f32(vid & 2u);
    out.uv = vec2<f32>(x, y);
    // Flip Y for top-down UV so uv=(0,0) is bottom-left in ray space (matches WebGL2 NDC y=+1 up!)
    out.pos = vec4<f32>(x * 2.0 - 1.0, y * 2.0 - 1.0, 0.0, 1.0);
    return out;
}
