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

@group(1) @binding(0) var s_tex: sampler;
@group(1) @binding(1) var t_milkyway: texture_2d<f32>;
@group(1) @binding(2) var t_earth_day: texture_2d<f32>;
@group(1) @binding(3) var t_earth_clouds: texture_2d<f32>;
@group(1) @binding(4) var t_earth_night: texture_2d<f32>;
@group(1) @binding(5) var t_earth_norm_spec: texture_2d<f32>;
@group(1) @binding(6) var t_sun: texture_2d<f32>;
@group(1) @binding(7) var t_jupiter: texture_2d<f32>;
@group(1) @binding(8) var t_saturn: texture_2d<f32>;
@group(1) @binding(9) var t_saturn_ring: texture_2d<f32>;
@group(1) @binding(10) var t_moon: texture_2d<f32>;
@group(1) @binding(11) var t_mars: texture_2d<f32>;
@group(1) @binding(12) var t_outer_planets: texture_2d<f32>;

// quad: 0=Mercury(0,0), 1=Venus(1,0), 2=Uranus(0,1), 3=Neptune(1,1)
fn sampleOuterPlanet(uv: vec2<f32>, quad: i32) -> vec3<f32> {
    let qx = f32(quad & 1);
    let qy = f32((quad >> 1) & 1);
    let u = qx * 0.5 + clamp(fract(uv.x), 0.002, 0.998) * 0.5;
    let v = qy * 0.5 + clamp(uv.y, 0.002, 0.998) * 0.5;
    return textureSampleLevel(t_outer_planets, s_tex, vec2<f32>(u, v), 0.0).rgb;
}

fn equirectUV(d: vec3<f32>) -> vec2<f32> {
    let n = normalize(d + vec3<f32>(1e-6));
    // Right-handed sphere (+Y north, +Z camera): -atan2(z, x) keeps East on the right & West on the left!
    return vec2<f32>(0.5 - atan2(n.z, n.x) / TAU, 0.5 - asin(clamp(n.y, -1.0, 1.0)) / PI);
}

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

fn craterMoon(mn: vec3<f32>, sunDir: vec3<f32>, dayTint: vec3<f32>, nightTint: vec3<f32>, _scale: f32) -> vec3<f32> {
    let uv = equirectUV(mn);
    let texC = textureSampleLevel(t_moon, s_tex, uv, 0.0).rgb;
    let h0 = dot(texC, vec3<f32>(0.299, 0.587, 0.114));
    // 4K fine LRO crater rim derivative + regolith micro-relief
    let hx = dot(textureSampleLevel(t_moon, s_tex, uv + vec2<f32>(0.00055, 0.0), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
    let hy = dot(textureSampleLevel(t_moon, s_tex, uv + vec2<f32>(0.0, 0.00110), 0.0).rgb, vec3<f32>(0.299, 0.587, 0.114));
    let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), mn));
    let bitg = cross(mn, tang);
    let microReg = (noise3(mn * 115.0) - 0.5) * 0.08;
    let bumpN = normalize(mn - (tang * (hx - h0 + microReg) + bitg * (hy - h0 - microReg * 0.7)) * 2.45);

    let ndl = dot(mn, sunDir);
    let lit = smoothstep(-0.04, 0.20, ndl);
    let shade = clamp(max(dot(bumpN, sunDir), 0.0) * 1.24, 0.0, 1.42);
    let albedo = texC * mix(vec3<f32>(1.0), dayTint, 0.32);
    let earthshine = nightTint * (0.45 + 0.55 * h0);
    return mix(earthshine, albedo * shade, lit);
}

fn universeEarth(n: vec3<f32>, rn: vec3<f32>, cn: vec3<f32>, rd: vec3<f32>, sunDir: vec3<f32>, cloudAmt: f32, t: f32, atmoBoost: f32) -> vec3<f32> {
    let uv = equirectUV(rn);
    let cuv = equirectUV(cn);
    let dayTex = textureSampleLevel(t_earth_day, s_tex, uv, 0.0).rgb;
    let nightTex = textureSampleLevel(t_earth_night, s_tex, uv, 0.0).rgb;
    let ns = textureSampleLevel(t_earth_norm_spec, s_tex, uv, 0.0);
    let cloudRaw = textureSampleLevel(t_earth_clouds, s_tex, cuv, 0.0).r;

    let oceanMask = smoothstep(0.32, 0.68, ns.b);
    let isLand = 1.0 - oceanMask;

    // Gentle real topographic relief (no over-amplified 30 KB JPEG block noise!)
    let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.001), n));
    let bitg = cross(n, tang);
    let nXY = (ns.rg * 2.0 - 1.0) * mix(0.08, 1.35, isLand);
    let litN = normalize(n + tang * nXY.x - bitg * nXY.y);

    // Accurate NASA cloud layer + cloud shadow shifted cleanly in UV space (not unrotated world-space sunDir!)
    let cCov = smoothstep(mix(0.62, 0.22, cloudAmt), mix(0.95, 0.80, cloudAmt), cloudRaw);
    let sunEast = dot(sunDir, tang);
    let sunNorth = dot(sunDir, bitg);
    let cShUv = cuv + vec2<f32>(sunEast * -0.0038, sunNorth * -0.0076);
    let cShRaw = textureSampleLevel(t_earth_clouds, s_tex, cShUv, 0.0).r;
    let cShadow = 1.0 - 0.36 * smoothstep(mix(0.58, 0.20, cloudAmt), 0.90, cShRaw) * (0.65 + 0.35 * isLand);

    let ndl = dot(n, sunDir);
    let ndlBump = max(dot(litN, sunDir), 0.0);
    let ndv = clamp(dot(n, -rd), 0.0, 1.0);
    let day = smoothstep(-0.08, 0.14, ndl);

    // Authentic NASA Blue Marble deep sapphire-navy oceans & natural continents!
    let surfAlb = mix(dayTex * vec3<f32>(0.52, 0.68, 0.98), dayTex * 1.04, isLand);
    let waveBreak = 0.80 + 0.20 * noise2(uv * vec2<f32>(260.0, 130.0) + vec2<f32>(t * 0.015, 0.0));
    let glintRough = mix(0.20, 0.34, waveBreak);
    let oceanSpec = pbrDirect(n, -rd, sunDir, vec3<f32>(1.55, 1.44, 1.24), vec3<f32>(0.042), 0.0, glintRough) * oceanMask * (1.0 - cCov * 0.92) * day * cShadow * waveBreak;
    let landLit = surfAlb * (0.006 + ndlBump * 1.26) * cShadow;
    // Clean sunlit white clouds with just a whisper of warm ivory along the terminator
    let cTermX = (ndl - 0.04) * 8.0;
    let cTermWarm = mix(vec3<f32>(0.97, 0.98, 1.0), vec3<f32>(1.08, 0.90, 0.78), exp(-(cTermX * cTermX)) * 0.30);
    let cloudLit = cTermWarm * (0.010 + max(ndl + 0.04, 0.0) * 1.18) * (0.90 + 0.10 * cCov);
    let dayCol = mix(landLit, cloudLit, cCov * 0.86) + oceanSpec;

    // Night hemisphere: Black Marble golden city lights STRICTLY gated to dusk/night (no daylight bleed!)
    let nightMask = smoothstep(0.02, -0.18, ndl);
    let cityMask = (1.0 - cCov * 0.78) * nightMask;
    let nightCities = nightTex * vec3<f32>(1.75, 1.28, 0.74) * 1.45 * cityMask;
    let lat = abs(rn.y);
    let aurX = (lat - 0.91) * 20.0;
    let aurBand = exp(-(aurX * aurX));
    let aurWave = pow(max(0.5 + 0.5 * sin(atan2(rn.z, rn.x) * 7.0 + t * 0.45), 0.0), 2.5);
    let aurora = vec3<f32>(0.12, 1.08, 0.68) * aurBand * aurWave * nightMask * 0.58;
    let nightCol = surfAlb * 0.006 + nightCities + aurora;

    var col = mix(nightCol, dayCol, day);

    // Authentic thin sapphire-blue Rayleigh atmosphere rim (eliminates thick orange blush smudge!)
    let limb = pow(max(1.0 - ndv, 0.0), 4.2);
    let termX = (ndl + 0.01) * 9.0;
    let termBand = exp(-(termX * termX));
    let atmoBlue = vec3<f32>(0.20, 0.58, 1.48);
    let atmoSunset = vec3<f32>(1.15, 0.74, 0.46);
    let atmoCol = mix(atmoBlue, atmoSunset, termBand * 0.18);
    let hazeDay = vec3<f32>(0.14, 0.36, 0.85) * pow(max(1.0 - ndv, 0.0), 2.4) * smoothstep(-0.1, 0.5, ndl) * 0.14;
    col += (atmoCol * limb * (0.08 + 1.05 * smoothstep(-0.16, 0.35, ndl)) + hazeDay) * atmoBoost;
    return col;
}

fn solarPhotosphere(rn: vec3<f32>, t: f32, granBoost: f32) -> vec3<f32> {
    // Dual-layer counter-drifting real SDO solar photosphere map (no static freeze, no blurry noise!)
    let u1 = equirectUV(rn) + vec2<f32>(t * 0.014, 0.0);
    let u2 = equirectUV(normalize(vec3<f32>(rn.z, rn.y, -rn.x))) + vec2<f32>(-t * 0.009, sin(t * 0.04) * 0.02);
    let s1 = textureSampleLevel(t_sun, s_tex, u1, 0.0).rgb;
    let s2 = textureSampleLevel(t_sun, s_tex, u2, 0.0).rgb;
    let s = mix(s1, s2, 0.42 + 0.14 * sin(t * 0.25 + rn.y * 5.0));
    // Keep SDO granulation crisp & fiery amber-orange without clipping highlights to flat cream!
    return pow(max(s, vec3<f32>(0.0)), vec3<f32>(1.08, 1.26, 1.48)) * mix(0.95, 1.58, clamp(granBoost, 0.0, 1.5));
}

fn deepSpaceSky(dir: vec3<f32>, seedOffset: f32) -> vec3<f32> {
    let d = normalize(dir + vec3<f32>(1e-6));
    let s = seedOffset;
    var gDir = d;
    let ryz = rot2(0.42 + s * 0.25) * gDir.yz;
    gDir.y = ryz.x; gDir.z = ryz.y;
    let rxz = rot2(-0.55 + s * 0.4) * gDir.xz;
    gDir.x = rxz.x; gDir.z = rxz.y;

    // REAL 8K/4K Solar System Scope + Gaia/ESO Milky Way & starfield panorama (lod=0 keeps stars razor-sharp!)
    let mwRaw = textureSampleLevel(t_milkyway, s_tex, equirectUV(gDir), 0.0).rgb;
    var col = vec3<f32>(0.0008, 0.0014, 0.0036) + pow(max(mwRaw, vec3<f32>(0.0)), vec3<f32>(1.02, 1.00, 0.96)) * 3.45;

    // Crisp 4K HDR blackbody foreground stars + deep micro-star dust layer (Hubble/Webb long exposure!)
    let p = d * 168.0;
    let id = floor(p);
    let f = fract(p) - 0.5;
    let rnd = hash33(id + s * 11.1);
    if (rnd.x > 0.976) {
        let dist = length(f - (rnd - 0.5) * 0.65);
        let lum = pow(smoothstep(0.976, 1.0, rnd.x), 2.3) * 5.6;
        let sz = mix(0.020, 0.048, rnd.z);
        col += blackbody(mix(3100.0, 16500.0, rnd.y)) * (exp(-dist * dist / (sz * sz)) + exp(-dist * 15.0) * 0.12) * lum;
    }
    let pm = d * 320.0;
    let rm = hash33(floor(pm) + s * 29.7);
    if (rm.x > 0.968) {
        let dm = length((fract(pm) - 0.5) - (rm - 0.5) * 0.58);
        col += blackbody(mix(3600.0, 12800.0, rm.y)) * exp(-dm * dm * 160.0) * (0.35 + 1.15 * rm.z);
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
