// Shared GLSL ES 3.00 Library — v10 Photorealism Edition
// Upgraded with 3-layer pinpoint starfield, Hubble-grade Milky Way dust rifts,
// analytical studio environment reflections, blackbody color, & NaN-safe HDR guards.

const float PI  = 3.14159265359;
const float TAU = 6.28318530718;

uniform vec2  u_res;
uniform float u_time;
uniform float u_worldTime;
uniform vec3  u_camPos;
uniform vec3  u_camFwd;
uniform vec3  u_camRight;
uniform vec3  u_camUp;
uniform float u_fov;
uniform float u_seed;
uniform float u_paramA;
uniform float u_paramB;
uniform float u_paramC;
uniform float u_audioEnergy;
uniform float u_audioBass;
uniform float u_audioHigh;
uniform float u_warp;
uniform int   u_quality;
uniform float u_showGrid;
uniform vec2  u_jitter;
uniform int   u_frameIdx;

vec3 safeColor(vec3 c) {
  if (any(isnan(c)) || any(isinf(c))) return vec3(0.0);
  return clamp(c, vec3(0.0), vec3(18.0));
}

mat2 rot2(float a) {
  float c = cos(a), s = sin(a);
  return mat2(c, -s, s, c);
}

float hash11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p3) {
  p3 = fract(p3 * 0.1031);
  p3 += dot(p3, p3.zyx + 31.32);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 hash33(vec3 p3) {
  p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

float noise2(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash12(i + vec2(0.0, 0.0)), hash12(i + vec2(1.0, 0.0)), u.x),
    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
    u.y
  );
}

float noise3(vec3 p) {
  vec3 i = floor(p);
  vec3 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float n000 = hash13(i + vec3(0.0, 0.0, 0.0));
  float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
  float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
  float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
  float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
  float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
  float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
  float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
  return mix(
    mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
    mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
    f.z
  );
}

float fbm2(vec2 p) {
  float v = 0.0, a = 0.5;
  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 5; i++) {
    v += a * noise2(p);
    p = m * p * 2.03 + vec2(17.1, 31.7);
    a *= 0.5;
  }
  return v;
}

float fbm2HQ(vec2 p) {
  float v = 0.0, a = 0.5;
  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 6; i++) {
    v += a * noise2(p);
    p = m * p * 2.02 + vec2(13.7, 29.3);
    a *= 0.5;
  }
  return v;
}

float fbm3(vec3 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise3(p);
    p = p * 2.07 + vec3(13.3, 27.1, 7.9);
    a *= 0.5;
  }
  return v;
}

float fbm3Fast(vec3 p) {
  float v = 0.5 * noise3(p);
  p = p * 2.11 + vec3(11.7, 23.3, 5.1);
  v += 0.25 * noise3(p);
  p = p * 2.05 + vec3(4.2, 9.8, 17.4);
  v += 0.125 * noise3(p);
  return v / 0.875;
}

float ridgedFbm3(vec3 p) {
  float v = 0.0, a = 0.55;
  for (int i = 0; i < 4; i++) {
    float n = 1.0 - abs(noise3(p) * 2.0 - 1.0);
    v += a * n * n;
    p = p * 2.08 + vec3(5.3, 19.1, 11.7);
    a *= 0.5;
  }
  return v;
}

vec3 blackbody(float kelvin) {
  float t = clamp(kelvin, 1000.0, 22000.0) / 100.0;
  vec3 c;
  if (t <= 66.0) {
    c.r = 1.0;
    c.g = clamp(0.39008157 * log(max(t, 1.0)) - 0.63184144, 0.0, 1.0);
  } else {
    c.r = clamp(1.29293618 * pow(max(t - 60.0, 0.001), -0.13320476), 0.0, 1.0);
    c.g = clamp(1.12989086 * pow(max(t - 60.0, 0.001), -0.07551485), 0.0, 1.0);
  }
  if (t >= 66.0) c.b = 1.0;
  else if (t <= 19.0) c.b = 0.0;
  else c.b = clamp(0.54320678 * log(max(t - 10.0, 1.0)) - 1.19625408, 0.0, 1.0);
  return pow(max(c, 0.0), vec3(1.15));
}

vec3 palette(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
  return a + b * cos(TAU * (c * t + d));
}

// Analytical studio reflection environment for photorealistic metals, glass, & gems
vec3 envReflection(vec3 dir, vec3 tintA, vec3 tintB) {
  vec3 d = normalize(dir + vec3(1e-6));
  float sky = smoothstep(-0.2, 0.85, d.y);
  vec3 base = mix(vec3(0.010, 0.013, 0.024), vec3(0.055, 0.088, 0.175), sky);
  // Crisp softbox key strip lights for razor metallic sheen!
  float strip1 = smoothstep(0.84, 0.975, dot(d, normalize(vec3(0.72, 0.58, 0.35))));
  float strip2 = smoothstep(0.88, 0.985, dot(d, normalize(vec3(-0.78, 0.38, -0.45))));
  float rimSpot = smoothstep(0.95, 0.996, dot(d, normalize(vec3(0.0, 0.92, -0.38))));
  float horizonBand = exp(-abs(d.y - 0.03) * 20.0);
  return base + tintA * strip1 * 2.1 + tintB * strip2 * 1.55 + vec3(1.1, 1.15, 1.25) * rimSpot * 1.25 + mix(tintA, tintB, 0.5) * horizonBand * 0.34;
}

// ===== v15 Shared Physically Based Rendering (Cook-Torrance GGX BRDF) =====
vec3 fresnelSchlick(float cosT, vec3 F0) {
  float x = clamp(1.0 - cosT, 0.0, 1.0);
  float x2 = x * x;
  return F0 + (1.0 - F0) * (x2 * x2 * x);
}

vec3 fresnelSchlickRough(float cosT, vec3 F0, float rough) {
  float x = clamp(1.0 - cosT, 0.0, 1.0);
  float x2 = x * x;
  return F0 + (max(vec3(1.0 - rough), F0) - F0) * (x2 * x2 * x);
}

float distGGX(float ndh, float rough) {
  float a = max(rough * rough, 0.0025);
  float a2 = a * a;
  float d = (ndh * ndh) * (a2 - 1.0) + 1.0;
  return a2 / max(PI * d * d, 1e-5);
}

float geomSchlick(float ndx, float rough) {
  float r = rough + 1.0;
  float k = (r * r) * 0.125;
  return ndx / max(ndx * (1.0 - k) + k, 1e-5);
}

// Energy-conserving direct PBR lighting (supports conductors & dielectrics cleanly!)
vec3 pbrDirect(vec3 N, vec3 V, vec3 L, vec3 lightCol, vec3 albedo, float metallic, float rough) {
  vec3 H = normalize(V + L + vec3(1e-6));
  float ndl = max(dot(N, L), 0.0);
  float ndv = max(dot(N, V), 1e-4);
  if (ndl <= 0.0) return vec3(0.0);
  float ndh = max(dot(N, H), 0.0);
  float hdv = max(dot(H, V), 0.0);

  vec3 F0 = mix(vec3(0.04), albedo, metallic);
  vec3 F = fresnelSchlick(hdv, F0);
  float D = distGGX(ndh, rough);
  float G = geomSchlick(ndv, rough) * geomSchlick(ndl, rough);
  vec3 spec = (D * G * F) / max(4.0 * ndv * ndl, 1e-4);

  vec3 kD = (vec3(1.0) - F) * (1.0 - metallic);
  vec3 diff = kD * albedo / PI;
  return (diff + spec) * lightCol * ndl;
}

// Image-based PBR split-sum approximation for realistic metals, marble, & glass
vec3 pbrIBL(vec3 N, vec3 V, vec3 albedo, float metallic, float rough, vec3 envSpec, vec3 envDiff, float ao) {
  float ndv = max(dot(N, V), 1e-4);
  vec3 F0 = mix(vec3(0.04), albedo, metallic);
  vec3 F = fresnelSchlickRough(ndv, F0, rough);
  vec3 kD = (vec3(1.0) - F) * (1.0 - metallic);
  float specAtten = mix(1.0, 0.22, rough * rough);
  return (kD * albedo * envDiff + F * envSpec * specAtten) * ao;
}

// Procedural cratered rocky moon albedo + micro-normal relief (Apollo/Dune realism!)
vec3 craterMoon(vec3 mn, vec3 sunDir, vec3 dayTint, vec3 nightTint, float scale) {
  float base = fbm3Fast(mn * (scale * 0.65));
  float fine = fbm3Fast(mn * (scale * 2.4));
  // Layered cellular bowl craters (bright rim, dark floor, real micro-lighting!)
  vec3 cp = mn * scale;
  vec3 cid = floor(cp);
  vec3 cf = fract(cp) - 0.5;
  float crater = 0.0;
  float rimLit = 0.0;
  vec3 crnd = hash33(cid + 17.3);
  vec3 cpos = (crnd - 0.5) * 0.42;
  float d = length(cf - cpos);
  float r = mix(0.14, 0.36, crnd.z);
  if (d < r * 1.35) {
    float u = d / max(r, 0.05);
    float bowl = smoothstep(0.0, 0.92, u);
    float rim = exp(-pow((u - 1.0) * 5.5, 2.0));
    crater = mix(-0.35, 0.0, bowl) + rim * 0.45;
    vec3 rimVec = normalize(cf - cpos + vec3(1e-5));
    rimLit = rim * dot(rimVec, sunDir) * 0.55;
  }
  float maria = smoothstep(0.32, 0.68, base);
  vec3 albedo = mix(dayTint * 0.46, dayTint, maria) * (0.78 + 0.36 * fine + crater * 0.38);
  float ndl = dot(mn, sunDir);
  float lit = smoothstep(-0.08, 0.24, ndl);
  float term = exp(-pow(ndl * 6.5, 2.0)) * 0.35;
  float shading = clamp(max(ndl, 0.0) * 1.15 + rimLit * lit + term * 0.15, 0.0, 1.45);
  return mix(nightTint + dayTint * term * 0.08, albedo * shading, lit);
}

// Hubble-grade deep-space starfield (3 crisp pinpoint layers + rich dark Milky Way dust rifts)
vec3 deepSpaceSky(vec3 dir, float seedOffset) {
  vec3 d = normalize(dir + vec3(1e-6));
  float s = seedOffset;
  vec3 col = vec3(0.0018, 0.0028, 0.0068);

  vec3 gDir = d;
  gDir.yz = rot2(0.42 + s * 0.25) * gDir.yz;
  gDir.xz = rot2(-0.55 + s * 0.4) * gDir.xz;
  float band = exp(-abs(gDir.y) * 5.8);
  float bandWide = exp(-abs(gDir.y) * 2.1);

  float warp = fbm3Fast(gDir * 2.2 + vec3(s * 2.1, 0.8, 1.9));
  float n1 = fbm3Fast(gDir * 3.8 + vec3(warp * 0.9, 1.2, 2.4));
  float n2 = fbm3Fast(gDir * 9.5 + vec3(2.1, s * 4.3, 4.9));
  float dustRift = smoothstep(0.40, 0.72, n2);

  vec3 nebWarm = palette(0.08 + s * 0.37, vec3(0.32, 0.22, 0.20), vec3(0.34, 0.22, 0.18), vec3(1.0), vec3(0.0, 0.14, 0.30));
  vec3 nebCool = palette(0.60 + s * 0.29, vec3(0.14, 0.26, 0.50), vec3(0.18, 0.22, 0.40), vec3(1.0), vec3(0.42, 0.55, 0.78));

  vec3 mw = mix(nebCool, nebWarm, smoothstep(0.28, 0.78, n1));
  mw *= band * (0.28 + 0.95 * pow(n1, 1.4)) * (1.0 - 0.76 * dustRift);
  mw += nebCool * bandWide * 0.055 * n1;
  col += max(mw, 0.0) * 0.72;

  float bulge = exp(-dot(gDir.yz, gDir.yz) * 8.5) * smoothstep(-0.2, 0.95, gDir.x);
  col += nebWarm * bulge * 0.24 * (0.65 + 0.35 * n1);

  // 3 ultra-crisp spherical-cell star layers (giant blue/gold heroes + dense pinpoint dust!)
  for (int layer = 0; layer < 3; layer++) {
    float scale = (layer == 0) ? 115.0 : (layer == 1) ? 235.0 : 410.0;
    vec3 p = d * scale;
    vec3 id = floor(p);
    vec3 f = fract(p) - 0.5;
    vec3 rnd = hash33(id + float(layer) * 41.3 + s * 11.1);
    float dist = length(f - (rnd - 0.5) * 0.68);
    float thresh = (layer == 0) ? 0.972 : (layer == 1) ? 0.952 : 0.935;
    if (rnd.x > thresh) {
      float lum = pow(smoothstep(thresh, 1.0, rnd.x), 2.1) * (layer == 0 ? 5.2 : layer == 1 ? 2.1 : 0.95);
      float temp = mix(2900.0, 15500.0, rnd.y);
      float sz = mix(0.032, layer == 0 ? 0.088 : 0.062, rnd.z);
      float core = exp(-dist * dist / (sz * sz));
      float halo = (layer == 0) ? exp(-dist * 10.5) * 0.18 : 0.0;
      col += blackbody(temp) * (core + halo) * lum;
    }
  }
  return col;
}

vec3 getCameraRay(vec2 ndc) {
  float aspect = u_res.x / max(u_res.y, 1.0);
  float tanHalf = tan(radians(u_fov) * 0.5);
  vec2 j = u_jitter * (2.0 / max(u_res, vec2(1.0)));
  vec2 p = ndc + j;
  return normalize(u_camFwd + u_camRight * (p.x * aspect * tanHalf) + u_camUp * (p.y * tanHalf));
}

float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

float sdBox(vec3 p, vec3 b) {
  vec3 q = abs(p) - b;
  return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);
}

float sdTorus(vec3 p, vec2 t) {
  vec2 q = vec2(length(p.xz) - t.x, p.y);
  return length(q) - t.y;
}
