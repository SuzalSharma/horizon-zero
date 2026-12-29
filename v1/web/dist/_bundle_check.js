// HORIZON // ZERO — Generated standalone bundle (2026-12-28T13:59:39.880Z)
window.HZ_SHADERS = {
  "common": "// Shared GLSL ES 3.00 Library — v10 Photorealism Edition\n// Upgraded with 3-layer pinpoint starfield, Hubble-grade Milky Way dust rifts,\n// analytical studio environment reflections, blackbody color, & NaN-safe HDR guards.\n\nconst float PI  = 3.14159265359;\nconst float TAU = 6.28318530718;\n\nuniform vec2  u_res;\nuniform float u_time;\nuniform float u_worldTime;\nuniform vec3  u_camPos;\nuniform vec3  u_camFwd;\nuniform vec3  u_camRight;\nuniform vec3  u_camUp;\nuniform float u_fov;\nuniform float u_seed;\nuniform float u_paramA;\nuniform float u_paramB;\nuniform float u_paramC;\nuniform float u_audioEnergy;\nuniform float u_audioBass;\nuniform float u_audioHigh;\nuniform float u_warp;\nuniform int   u_quality;\nuniform float u_showGrid;\nuniform vec2  u_jitter;\nuniform int   u_frameIdx;\n\nvec3 safeColor(vec3 c) {\n  if (any(isnan(c)) || any(isinf(c))) return vec3(0.0);\n  return clamp(c, vec3(0.0), vec3(18.0));\n}\n\nmat2 rot2(float a) {\n  float c = cos(a), s = sin(a);\n  return mat2(c, -s, s, c);\n}\n\nfloat hash11(float p) {\n  p = fract(p * 0.1031);\n  p *= p + 33.33;\n  p *= p + p;\n  return fract(p);\n}\n\nfloat hash12(vec2 p) {\n  vec3 p3 = fract(vec3(p.xyx) * 0.1031);\n  p3 += dot(p3, p3.yzx + 33.33);\n  return fract((p3.x + p3.y) * p3.z);\n}\n\nfloat hash13(vec3 p3) {\n  p3 = fract(p3 * 0.1031);\n  p3 += dot(p3, p3.zyx + 31.32);\n  return fract((p3.x + p3.y) * p3.z);\n}\n\nvec3 hash33(vec3 p3) {\n  p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));\n  p3 += dot(p3, p3.yxz + 33.33);\n  return fract((p3.xxy + p3.yxx) * p3.zyx);\n}\n\nfloat noise2(vec2 p) {\n  vec2 i = floor(p);\n  vec2 f = fract(p);\n  vec2 u = f * f * (3.0 - 2.0 * f);\n  return mix(\n    mix(hash12(i + vec2(0.0, 0.0)), hash12(i + vec2(1.0, 0.0)), u.x),\n    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),\n    u.y\n  );\n}\n\nfloat noise3(vec3 p) {\n  vec3 i = floor(p);\n  vec3 f = fract(p);\n  f = f * f * (3.0 - 2.0 * f);\n  float n000 = hash13(i + vec3(0.0, 0.0, 0.0));\n  float n100 = hash13(i + vec3(1.0, 0.0, 0.0));\n  float n010 = hash13(i + vec3(0.0, 1.0, 0.0));\n  float n110 = hash13(i + vec3(1.0, 1.0, 0.0));\n  float n001 = hash13(i + vec3(0.0, 0.0, 1.0));\n  float n101 = hash13(i + vec3(1.0, 0.0, 1.0));\n  float n011 = hash13(i + vec3(0.0, 1.0, 1.0));\n  float n111 = hash13(i + vec3(1.0, 1.0, 1.0));\n  return mix(\n    mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),\n    mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),\n    f.z\n  );\n}\n\nfloat fbm2(vec2 p) {\n  float v = 0.0, a = 0.5;\n  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);\n  for (int i = 0; i < 5; i++) {\n    v += a * noise2(p);\n    p = m * p * 2.03 + vec2(17.1, 31.7);\n    a *= 0.5;\n  }\n  return v;\n}\n\nfloat fbm2HQ(vec2 p) {\n  float v = 0.0, a = 0.5;\n  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);\n  for (int i = 0; i < 6; i++) {\n    v += a * noise2(p);\n    p = m * p * 2.02 + vec2(13.7, 29.3);\n    a *= 0.5;\n  }\n  return v;\n}\n\nfloat fbm3(vec3 p) {\n  float v = 0.0, a = 0.5;\n  for (int i = 0; i < 4; i++) {\n    v += a * noise3(p);\n    p = p * 2.07 + vec3(13.3, 27.1, 7.9);\n    a *= 0.5;\n  }\n  return v;\n}\n\nfloat fbm3Fast(vec3 p) {\n  float v = 0.5 * noise3(p);\n  p = p * 2.11 + vec3(11.7, 23.3, 5.1);\n  v += 0.25 * noise3(p);\n  p = p * 2.05 + vec3(4.2, 9.8, 17.4);\n  v += 0.125 * noise3(p);\n  return v / 0.875;\n}\n\nfloat ridgedFbm3(vec3 p) {\n  float v = 0.0, a = 0.55;\n  for (int i = 0; i < 4; i++) {\n    float n = 1.0 - abs(noise3(p) * 2.0 - 1.0);\n    v += a * n * n;\n    p = p * 2.08 + vec3(5.3, 19.1, 11.7);\n    a *= 0.5;\n  }\n  return v;\n}\n\nvec3 blackbody(float kelvin) {\n  float t = clamp(kelvin, 1000.0, 22000.0) / 100.0;\n  vec3 c;\n  if (t <= 66.0) {\n    c.r = 1.0;\n    c.g = clamp(0.39008157 * log(max(t, 1.0)) - 0.63184144, 0.0, 1.0);\n  } else {\n    c.r = clamp(1.29293618 * pow(max(t - 60.0, 0.001), -0.13320476), 0.0, 1.0);\n    c.g = clamp(1.12989086 * pow(max(t - 60.0, 0.001), -0.07551485), 0.0, 1.0);\n  }\n  if (t >= 66.0) c.b = 1.0;\n  else if (t <= 19.0) c.b = 0.0;\n  else c.b = clamp(0.54320678 * log(max(t - 10.0, 1.0)) - 1.19625408, 0.0, 1.0);\n  return pow(max(c, 0.0), vec3(1.15));\n}\n\nvec3 palette(float t, vec3 a, vec3 b, vec3 c, vec3 d) {\n  return a + b * cos(TAU * (c * t + d));\n}\n\n// Analytical studio reflection environment for photorealistic metals, glass, & gems\nvec3 envReflection(vec3 dir, vec3 tintA, vec3 tintB) {\n  vec3 d = normalize(dir + vec3(1e-6));\n  float sky = smoothstep(-0.2, 0.85, d.y);\n  vec3 base = mix(vec3(0.010, 0.013, 0.024), vec3(0.055, 0.088, 0.175), sky);\n  // Crisp softbox key strip lights for razor metallic sheen!\n  float strip1 = smoothstep(0.84, 0.975, dot(d, normalize(vec3(0.72, 0.58, 0.35))));\n  float strip2 = smoothstep(0.88, 0.985, dot(d, normalize(vec3(-0.78, 0.38, -0.45))));\n  float rimSpot = smoothstep(0.95, 0.996, dot(d, normalize(vec3(0.0, 0.92, -0.38))));\n  float horizonBand = exp(-abs(d.y - 0.03) * 20.0);\n  return base + tintA * strip1 * 2.1 + tintB * strip2 * 1.55 + vec3(1.1, 1.15, 1.25) * rimSpot * 1.25 + mix(tintA, tintB, 0.5) * horizonBand * 0.34;\n}\n\n// ===== v15 Shared Physically Based Rendering (Cook-Torrance GGX BRDF) =====\nvec3 fresnelSchlick(float cosT, vec3 F0) {\n  float x = clamp(1.0 - cosT, 0.0, 1.0);\n  float x2 = x * x;\n  return F0 + (1.0 - F0) * (x2 * x2 * x);\n}\n\nvec3 fresnelSchlickRough(float cosT, vec3 F0, float rough) {\n  float x = clamp(1.0 - cosT, 0.0, 1.0);\n  float x2 = x * x;\n  return F0 + (max(vec3(1.0 - rough), F0) - F0) * (x2 * x2 * x);\n}\n\nfloat distGGX(float ndh, float rough) {\n  float a = max(rough * rough, 0.0025);\n  float a2 = a * a;\n  float d = (ndh * ndh) * (a2 - 1.0) + 1.0;\n  return a2 / max(PI * d * d, 1e-5);\n}\n\nfloat geomSchlick(float ndx, float rough) {\n  float r = rough + 1.0;\n  float k = (r * r) * 0.125;\n  return ndx / max(ndx * (1.0 - k) + k, 1e-5);\n}\n\n// Energy-conserving direct PBR lighting (supports conductors & dielectrics cleanly!)\nvec3 pbrDirect(vec3 N, vec3 V, vec3 L, vec3 lightCol, vec3 albedo, float metallic, float rough) {\n  vec3 H = normalize(V + L + vec3(1e-6));\n  float ndl = max(dot(N, L), 0.0);\n  float ndv = max(dot(N, V), 1e-4);\n  if (ndl <= 0.0) return vec3(0.0);\n  float ndh = max(dot(N, H), 0.0);\n  float hdv = max(dot(H, V), 0.0);\n\n  vec3 F0 = mix(vec3(0.04), albedo, metallic);\n  vec3 F = fresnelSchlick(hdv, F0);\n  float D = distGGX(ndh, rough);\n  float G = geomSchlick(ndv, rough) * geomSchlick(ndl, rough);\n  vec3 spec = (D * G * F) / max(4.0 * ndv * ndl, 1e-4);\n\n  vec3 kD = (vec3(1.0) - F) * (1.0 - metallic);\n  vec3 diff = kD * albedo / PI;\n  return (diff + spec) * lightCol * ndl;\n}\n\n// Image-based PBR split-sum approximation for realistic metals, marble, & glass\nvec3 pbrIBL(vec3 N, vec3 V, vec3 albedo, float metallic, float rough, vec3 envSpec, vec3 envDiff, float ao) {\n  float ndv = max(dot(N, V), 1e-4);\n  vec3 F0 = mix(vec3(0.04), albedo, metallic);\n  vec3 F = fresnelSchlickRough(ndv, F0, rough);\n  vec3 kD = (vec3(1.0) - F) * (1.0 - metallic);\n  float specAtten = mix(1.0, 0.22, rough * rough);\n  return (kD * albedo * envDiff + F * envSpec * specAtten) * ao;\n}\n\n// Procedural cratered rocky moon albedo + micro-normal relief (Apollo/Dune realism!)\nvec3 craterMoon(vec3 mn, vec3 sunDir, vec3 dayTint, vec3 nightTint, float scale) {\n  float base = fbm3Fast(mn * (scale * 0.65));\n  float fine = fbm3Fast(mn * (scale * 2.4));\n  // Layered cellular bowl craters (bright rim, dark floor, real micro-lighting!)\n  vec3 cp = mn * scale;\n  vec3 cid = floor(cp);\n  vec3 cf = fract(cp) - 0.5;\n  float crater = 0.0;\n  float rimLit = 0.0;\n  vec3 crnd = hash33(cid + 17.3);\n  vec3 cpos = (crnd - 0.5) * 0.42;\n  float d = length(cf - cpos);\n  float r = mix(0.14, 0.36, crnd.z);\n  if (d < r * 1.35) {\n    float u = d / max(r, 0.05);\n    float bowl = smoothstep(0.0, 0.92, u);\n    float rim = exp(-pow((u - 1.0) * 5.5, 2.0));\n    crater = mix(-0.35, 0.0, bowl) + rim * 0.45;\n    vec3 rimVec = normalize(cf - cpos + vec3(1e-5));\n    rimLit = rim * dot(rimVec, sunDir) * 0.55;\n  }\n  float maria = smoothstep(0.32, 0.68, base);\n  vec3 albedo = mix(dayTint * 0.46, dayTint, maria) * (0.78 + 0.36 * fine + crater * 0.38);\n  float ndl = dot(mn, sunDir);\n  float lit = smoothstep(-0.08, 0.24, ndl);\n  float term = exp(-pow(ndl * 6.5, 2.0)) * 0.35;\n  float shading = clamp(max(ndl, 0.0) * 1.15 + rimLit * lit + term * 0.15, 0.0, 1.45);\n  return mix(nightTint + dayTint * term * 0.08, albedo * shading, lit);\n}\n\n// Hubble-grade deep-space starfield (3 crisp pinpoint layers + rich dark Milky Way dust rifts)\nvec3 deepSpaceSky(vec3 dir, float seedOffset) {\n  vec3 d = normalize(dir + vec3(1e-6));\n  float s = seedOffset;\n  vec3 col = vec3(0.0018, 0.0028, 0.0068);\n\n  vec3 gDir = d;\n  gDir.yz = rot2(0.42 + s * 0.25) * gDir.yz;\n  gDir.xz = rot2(-0.55 + s * 0.4) * gDir.xz;\n  float band = exp(-abs(gDir.y) * 5.8);\n  float bandWide = exp(-abs(gDir.y) * 2.1);\n\n  float warp = fbm3Fast(gDir * 2.2 + vec3(s * 2.1, 0.8, 1.9));\n  float n1 = fbm3Fast(gDir * 3.8 + vec3(warp * 0.9, 1.2, 2.4));\n  float n2 = fbm3Fast(gDir * 9.5 + vec3(2.1, s * 4.3, 4.9));\n  float dustRift = smoothstep(0.40, 0.72, n2);\n\n  vec3 nebWarm = palette(0.08 + s * 0.37, vec3(0.32, 0.22, 0.20), vec3(0.34, 0.22, 0.18), vec3(1.0), vec3(0.0, 0.14, 0.30));\n  vec3 nebCool = palette(0.60 + s * 0.29, vec3(0.14, 0.26, 0.50), vec3(0.18, 0.22, 0.40), vec3(1.0), vec3(0.42, 0.55, 0.78));\n\n  vec3 mw = mix(nebCool, nebWarm, smoothstep(0.28, 0.78, n1));\n  mw *= band * (0.28 + 0.95 * pow(n1, 1.4)) * (1.0 - 0.76 * dustRift);\n  mw += nebCool * bandWide * 0.055 * n1;\n  col += max(mw, 0.0) * 0.72;\n\n  float bulge = exp(-dot(gDir.yz, gDir.yz) * 8.5) * smoothstep(-0.2, 0.95, gDir.x);\n  col += nebWarm * bulge * 0.24 * (0.65 + 0.35 * n1);\n\n  // 3 ultra-crisp spherical-cell star layers (giant blue/gold heroes + dense pinpoint dust!)\n  for (int layer = 0; layer < 3; layer++) {\n    float scale = (layer == 0) ? 115.0 : (layer == 1) ? 235.0 : 410.0;\n    vec3 p = d * scale;\n    vec3 id = floor(p);\n    vec3 f = fract(p) - 0.5;\n    vec3 rnd = hash33(id + float(layer) * 41.3 + s * 11.1);\n    float dist = length(f - (rnd - 0.5) * 0.68);\n    float thresh = (layer == 0) ? 0.972 : (layer == 1) ? 0.952 : 0.935;\n    if (rnd.x > thresh) {\n      float lum = pow(smoothstep(thresh, 1.0, rnd.x), 2.1) * (layer == 0 ? 5.2 : layer == 1 ? 2.1 : 0.95);\n      float temp = mix(2900.0, 15500.0, rnd.y);\n      float sz = mix(0.032, layer == 0 ? 0.088 : 0.062, rnd.z);\n      float core = exp(-dist * dist / (sz * sz));\n      float halo = (layer == 0) ? exp(-dist * 10.5) * 0.18 : 0.0;\n      col += blackbody(temp) * (core + halo) * lum;\n    }\n  }\n  return col;\n}\n\nvec3 getCameraRay(vec2 ndc) {\n  float aspect = u_res.x / max(u_res.y, 1.0);\n  float tanHalf = tan(radians(u_fov) * 0.5);\n  vec2 j = u_jitter * (2.0 / max(u_res, vec2(1.0)));\n  vec2 p = ndc + j;\n  return normalize(u_camFwd + u_camRight * (p.x * aspect * tanHalf) + u_camUp * (p.y * tanHalf));\n}\n\nfloat smin(float a, float b, float k) {\n  float h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);\n  return mix(b, a, h) - k * h * (1.0 - h);\n}\n\nfloat sdBox(vec3 p, vec3 b) {\n  vec3 q = abs(p) - b;\n  return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0);\n}\n\nfloat sdTorus(vec3 p, vec2 t) {\n  vec2 q = vec2(length(p.xz) - t.x, p.y);\n  return length(q) - t.y;\n}\n",
  "post": "// Post-Processing v10 — Dual-Kawase HDR Bloom + FidelityFX-Style Contrast Adaptive Sharpening (CAS)\n// + Anamorphic Streaks + Subtle Film Halation + Punchy ACES Filmic Color Grade!\n\n/*@PASS:fullscreen_vs*/\n#version 300 es\nprecision highp float;\nout vec2 v_uv;\nvoid main() {\n  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);\n  v_uv = pos;\n  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);\n}\n\n/*@PASS:accum_fs*/\n#version 300 es\nprecision highp float;\nin vec2 v_uv;\nout vec4 fragColor;\nuniform sampler2D u_curr;\nuniform sampler2D u_prev;\nuniform float u_blend;\n\nvoid main() {\n  vec3 c = texture(u_curr, v_uv).rgb;\n  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);\n  c = clamp(c, 0.0, 18.0);\n  if (u_blend >= 0.999) {\n    fragColor = vec4(c, 1.0);\n    return;\n  }\n  vec3 p = texture(u_prev, v_uv).rgb;\n  if (any(isnan(p)) || any(isinf(p))) p = c;\n  p = clamp(p, 0.0, 18.0);\n  fragColor = vec4(mix(p, c, u_blend), 1.0);\n}\n\n/*@PASS:bright_fs*/\n#version 300 es\nprecision highp float;\nin vec2 v_uv;\nout vec4 fragColor;\nuniform sampler2D u_tex;\nuniform float u_threshold;\nuniform float u_knee;\n\nvoid main() {\n  vec3 c = texture(u_tex, v_uv).rgb;\n  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);\n  c = clamp(c, 0.0, 12.0);\n  float br = max(c.r, max(c.g, c.b));\n  float soft = clamp(br - u_threshold + u_knee, 0.0, 2.0 * u_knee);\n  soft = (soft * soft) / max(4.0 * u_knee, 1e-4);\n  float contrib = max(soft, br - u_threshold) / max(br, 1e-4);\n  vec3 outC = c * max(contrib, 0.0);\n  outC = outC / (1.0 + outC * 0.52);\n  fragColor = vec4(outC, 1.0);\n}\n\n/*@PASS:downsample_fs*/\n#version 300 es\nprecision highp float;\nin vec2 v_uv;\nout vec4 fragColor;\nuniform sampler2D u_tex;\nuniform vec2 u_texel;\n\nvoid main() {\n  vec3 c = texture(u_tex, v_uv).rgb * 4.0;\n  c += texture(u_tex, v_uv + u_texel * vec2(-1.0, -1.0)).rgb;\n  c += texture(u_tex, v_uv + u_texel * vec2( 1.0, -1.0)).rgb;\n  c += texture(u_tex, v_uv + u_texel * vec2(-1.0,  1.0)).rgb;\n  c += texture(u_tex, v_uv + u_texel * vec2( 1.0,  1.0)).rgb;\n  c /= 8.0;\n  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);\n  fragColor = vec4(clamp(c, 0.0, 8.0), 1.0);\n}\n\n/*@PASS:upsample_fs*/\n#version 300 es\nprecision highp float;\nin vec2 v_uv;\nout vec4 fragColor;\nuniform sampler2D u_tex;\nuniform vec2 u_texel;\n\nvoid main() {\n  vec3 sum = vec3(0.0);\n  sum += texture(u_tex, v_uv + u_texel * vec2(-2.0,  0.0)).rgb;\n  sum += texture(u_tex, v_uv + u_texel * vec2(-1.0,  1.0)).rgb * 2.0;\n  sum += texture(u_tex, v_uv + u_texel * vec2( 0.0,  2.0)).rgb;\n  sum += texture(u_tex, v_uv + u_texel * vec2( 1.0,  1.0)).rgb * 2.0;\n  sum += texture(u_tex, v_uv + u_texel * vec2( 2.0,  0.0)).rgb;\n  sum += texture(u_tex, v_uv + u_texel * vec2( 1.0, -1.0)).rgb * 2.0;\n  sum += texture(u_tex, v_uv + u_texel * vec2( 0.0, -2.0)).rgb;\n  sum += texture(u_tex, v_uv + u_texel * vec2(-1.0, -1.0)).rgb * 2.0;\n  sum /= 12.0;\n  if (any(isnan(sum)) || any(isinf(sum))) sum = vec3(0.0);\n  fragColor = vec4(clamp(sum * 0.34, 0.0, 6.0), 1.0);\n}\n\n/*@PASS:composite_fs*/\n#version 300 es\nprecision highp float;\nin vec2 v_uv;\nout vec4 fragColor;\n\nuniform sampler2D u_scene;\nuniform sampler2D u_bloom;\nuniform vec2  u_res;\nuniform float u_time;\nuniform float u_exposure;\nuniform float u_bloomStrength;\nuniform float u_chroma;\nuniform float u_grain;\nuniform float u_warp;\nuniform float u_flareStrength;\nuniform float u_sharpness;\nuniform float u_flash;\n\nfloat hash12c(vec2 p) {\n  vec3 p3 = fract(vec3(p.xyx) * 0.1031);\n  p3 += dot(p3, p3.yzx + 33.33);\n  return fract((p3.x + p3.y) * p3.z);\n}\n\nvec3 acesFilm(vec3 x) {\n  const float a = 2.51;\n  const float b = 0.03;\n  const float c = 2.43;\n  const float d = 0.59;\n  const float e = 0.14;\n  return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);\n}\n\n// AgX-inspired cinema highlight roll-off (desaturates extreme peaks naturally to warm white, zero plastic neon!)\nvec3 agxFilm(vec3 x) {\n  x = max(x, vec3(0.0));\n  // True column-major Rec.709 inset/outset (neutral white stays pure 1.000!)\n  const mat3 inset = mat3(\n    0.84247906, 0.04232824, 0.04237565,\n    0.07843360, 0.87846864, 0.07843360,\n    0.07922375, 0.07916613, 0.87914297\n  );\n  const mat3 outset = mat3(\n    1.19687900, -0.05289685, -0.05297163,\n    -0.09802088, 1.15190313, -0.09804345,\n    -0.09902974, -0.09896118, 1.15107368\n  );\n  x = transpose(inset) * x;\n  // ACES curve blended with natural highlight desaturation\n  vec3 c = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);\n  float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));\n  c = mix(c, vec3(luma), smoothstep(0.68, 1.0, max(c.r, max(c.g, c.b))) * 0.42);\n  return clamp(transpose(outset) * c, 0.0, 1.0);\n}\n\n// Fast 5-tap FXAA-lite edge smoother + Contrast Adaptive Sharpening (razor-clean antialiasing!)\nvec3 sampleFXAACAS(sampler2D tex, vec2 uv, vec2 texel, float sharp) {\n  vec3 c  = texture(tex, uv).rgb;\n  vec3 nw = texture(tex, clamp(uv + texel * vec2(-1.0,  1.0), 0.0, 1.0)).rgb;\n  vec3 ne = texture(tex, clamp(uv + texel * vec2( 1.0,  1.0), 0.0, 1.0)).rgb;\n  vec3 sw = texture(tex, clamp(uv + texel * vec2(-1.0, -1.0), 0.0, 1.0)).rgb;\n  vec3 se = texture(tex, clamp(uv + texel * vec2( 1.0, -1.0), 0.0, 1.0)).rgb;\n\n  vec3 lW = vec3(0.299, 0.587, 0.114);\n  float lC  = dot(c, lW);\n  float lNW = dot(nw, lW);\n  float lNE = dot(ne, lW);\n  float lSW = dot(sw, lW);\n  float lSE = dot(se, lW);\n  float lMin = min(lC, min(min(lNW, lNE), min(lSW, lSE)));\n  float lMax = max(lC, max(max(lNW, lNE), max(lSW, lSE)));\n  float contrast = lMax - lMin;\n\n  vec3 aa = c;\n  if (contrast > max(0.045, lMax * 0.11)) {\n    vec2 dir;\n    dir.x = -((lNW + lNE) - (lSW + lSE));\n    dir.y =  ((lNW + lSW) - (lNE + lSE));\n    float dirRed = max((lNW + lNE + lSW + lSE) * 0.03125, 0.0078125);\n    float rcp = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirRed);\n    dir = clamp(dir * rcp, vec2(-4.0), vec2(4.0)) * texel;\n    vec3 rgbA = 0.5 * (\n      texture(tex, clamp(uv + dir * (1.0/3.0 - 0.5), 0.0, 1.0)).rgb +\n      texture(tex, clamp(uv + dir * (2.0/3.0 - 0.5), 0.0, 1.0)).rgb\n    );\n    vec3 rgbB = rgbA * 0.5 + 0.25 * (\n      texture(tex, clamp(uv - dir * 0.5, 0.0, 1.0)).rgb +\n      texture(tex, clamp(uv + dir * 0.5, 0.0, 1.0)).rgb\n    );\n    float lB = dot(rgbB, lW);\n    aa = (lB < lMin || lB > lMax) ? rgbA : rgbB;\n  }\n\n  // Gentle adaptive CAS micro-sharpening strictly on mid-contrast texture (never re-aliases hard edges!)\n  vec3 n = texture(tex, clamp(uv + vec2(0.0,  texel.y), 0.0, 1.0)).rgb;\n  vec3 s = texture(tex, clamp(uv + vec2(0.0, -texel.y), 0.0, 1.0)).rgb;\n  vec3 e = texture(tex, clamp(uv + vec2( texel.x, 0.0), 0.0, 1.0)).rgb;\n  vec3 w = texture(tex, clamp(uv + vec2(-texel.x, 0.0), 0.0, 1.0)).rgb;\n  vec3 mn = min(aa, min(min(n, s), min(e, w)));\n  vec3 mx = max(aa, max(max(n, s), max(e, w)));\n  vec3 amp = sqrt(clamp(min(mn, 1.0 - mx) / max(mx, vec3(1e-4)), 0.0, 1.0));\n  vec3 wt = -amp * mix(0.0, 0.145, sharp) * (1.0 - smoothstep(0.35, 1.15, contrast));\n  return clamp((aa + (n + s + e + w) * wt) / max(1.0 + 4.0 * wt, vec3(0.1)), 0.0, 16.0);\n}\n\nvoid main() {\n  vec2 texel = 1.0 / max(u_res, vec2(1.0));\n  vec2 centered = v_uv - 0.5;\n  float r2 = dot(centered, centered);\n  float r = sqrt(r2);\n\n  float lensAmt = u_warp * 0.28;\n  vec2 uv = 0.5 + centered * (1.0 - lensAmt * r2);\n\n  float ca = (u_chroma * 0.0018 + u_warp * 0.016) * (0.16 + r2 * 3.4);\n  vec2 dir = centered / max(r, 1e-4);\n\n  vec3 col;\n  if (u_warp > 0.01) {\n    vec3 acc = vec3(0.0);\n    for (int i = 0; i < 9; i++) {\n      float t = float(i) / 8.0;\n      float s = t * u_warp * 0.085;\n      vec2 suv = clamp(uv - dir * s * r, 0.0, 1.0);\n      vec3 samp;\n      samp.r = texture(u_scene, clamp(suv + dir * ca * 1.4, 0.0, 1.0)).r;\n      samp.g = texture(u_scene, suv).g;\n      samp.b = texture(u_scene, clamp(suv - dir * ca * 1.4, 0.0, 1.0)).b;\n      acc += samp * (1.0 - 0.35 * t);\n    }\n    col = acc / 7.425;\n  } else {\n    vec3 sharpCenter = sampleFXAACAS(u_scene, clamp(uv, 0.0, 1.0), texel, clamp(u_sharpness, 0.0, 1.0));\n    col.r = texture(u_scene, clamp(uv + dir * ca, 0.0, 1.0)).r * 0.35 + sharpCenter.r * 0.65;\n    col.g = sharpCenter.g;\n    col.b = texture(u_scene, clamp(uv - dir * ca, 0.0, 1.0)).b * 0.35 + sharpCenter.b * 0.65;\n  }\n\n  vec3 bloom = texture(u_bloom, clamp(uv, 0.0, 1.0)).rgb;\n\n  // Crisp subtle horizontal anamorphic cinema lens streak\n  vec3 streak = vec3(0.0);\n  if (u_flareStrength > 0.001) {\n    for (int i = -4; i <= 4; i++) {\n      float fi = float(i);\n      float w = exp(-abs(fi) * 0.42);\n      vec2 fuv = vec2(clamp(uv.x + fi * 0.022, 0.0, 1.0), uv.y);\n      vec3 s = max(texture(u_bloom, fuv).rgb - 0.38, 0.0);\n      streak += s * w;\n    }\n    streak = streak / 5.2 * vec3(0.58, 0.84, 1.32) * u_flareStrength * 0.36;\n  }\n\n  vec2 ghostUv = clamp(1.0 - uv, 0.0, 1.0);\n  vec3 ghost = max(texture(u_bloom, ghostUv).rgb - 0.55, 0.0) * vec3(0.32, 0.62, 1.05) * 0.05 * u_flareStrength;\n\n  if (u_warp > 0.02) {\n    float ang = atan(centered.y, centered.x);\n    float rays = pow(max(sin(ang * 38.0 + u_time * 9.0) * 0.5 + 0.5, 0.0), 10.0);\n    float rays2 = pow(max(sin(ang * 67.0 - u_time * 14.0 + 1.3) * 0.5 + 0.5, 0.0), 14.0);\n    float radial = smoothstep(0.04, 0.55, r);\n    vec3 wCol = mix(vec3(0.45, 0.78, 1.35), vec3(1.15, 0.85, 0.55), rays);\n    col += wCol * (rays * 0.9 + rays2 * 1.4) * radial * u_warp * 1.2;\n  }\n\n  // Subtle physical optical lens-dirt micro-veiling around intense bloom highlights\n  float lensDirt = 0.65 + 0.35 * sin(uv.x * 24.0 + uv.y * 17.0) * sin(uv.x * 13.0 - uv.y * 29.0);\n  col += bloom * u_bloomStrength * (0.40 + 0.06 * lensDirt * u_flareStrength) + streak + ghost;\n  col += vec3(0.82, 0.90, 1.05) * u_flash * 0.42;\n\n  if (any(isnan(col)) || any(isinf(col))) col = vec3(0.0);\n\n  // Clean subtle optical lens vignette preserving deep shadows\n  float vig = smoothstep(1.02, 0.28, r * 1.08);\n  col *= mix(0.64, 1.0, vig);\n\n  // Filmic AgX-inspired highlight roll-off + subtle cinema teal/amber split-tone\n  col *= u_exposure * 0.96;\n  col = agxFilm(col);\n  float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));\n  vec3 shadows = vec3(0.95, 0.985, 1.045);\n  vec3 highs = vec3(1.035, 1.008, 0.975);\n  col *= mix(shadows, highs, smoothstep(0.14, 0.84, luma));\n  // Natural cinema contrast curve + tasteful vibrance\n  col = pow(max(col, 0.0), vec3(1.06));\n  luma = dot(col, vec3(0.2126, 0.7152, 0.0722));\n  col = mix(vec3(luma), col, 1.18);\n  col = pow(max(col, 0.0), vec3(1.0 / 2.2));\n\n  // Fine anti-banding film grain\n  float g = (hash12c(gl_FragCoord.xy + fract(u_time) * 971.0) - 0.5) * u_grain * 0.024;\n  col = clamp(col + g, 0.0, 1.0);\n\n  fragColor = vec4(col, 1.0);\n}\n",
  "scene_gargantua": "// Scene 0: GARGANTUA — v10 Feature-Film Photorealism Edition\n// Exact Schwarzschild/Kerr photon geodesic bending with multi-scale MRI domain-warped\n// accretion plasma filaments, dark absorbing dust rifts, blazing Doppler blue-white ISCO,\n// & razor-crisp double photon sub-ring around an obsidian event horizon!\n\nout vec4 fragColor;\n\nfloat diskNoiseHQ(float r, float angle, float t) {\n  float kepler = 1.65 / pow(max(r, 1.0), 1.38);\n  float phi = angle + t * kepler * 0.44;\n  float logR = log(max(r, 0.45));\n  float twist = phi + 3.8 * logR;\n\n  // Silky organic turbulent MRI spiral plasma (NO repetitive vinyl-record sine stripes!)\n  vec2 uv1 = vec2(cos(twist), sin(twist)) * (r * 0.42);\n  vec2 uv2 = vec2(cos(phi * 1.0 + logR * 6.2), sin(phi * 1.0 + logR * 6.2)) * (r * 0.65);\n  float warp = fbm2(uv1 * 0.72 + vec2(r * 0.35, -t * 0.04));\n  float n1 = fbm2(uv2 + vec2(warp * 1.35, -warp * 0.85));\n  float wisps = noise2(uv1 * 2.2 + vec2(n1 * 2.8, t * 0.08));\n  float shear = 0.52 + 0.48 * sin(r * 4.4 + n1 * 5.2 - phi * 2.0);\n  // Dark dust lane modulation for cinema-grade depth & fiery incandescent edges\n  float dustLane = smoothstep(0.32, 0.78, noise2(uv2 * 1.45 + vec2(3.7, warp * 1.8)));\n  float filaments = smoothstep(0.16, 0.88, n1 * 0.58 + wisps * 0.46) * mix(0.38, 1.18, dustLane);\n  return max(filaments * mix(0.26, 1.38, shear), 0.0);\n}\n\nvec4 sampleDiskPlane(vec3 hit, vec3 vel, float rs, float rIn, float rOut, float spin, float t, float tempScale) {\n  float r = length(hit.xz);\n  if (r < rIn || r > rOut) return vec4(0.0);\n\n  float u = clamp((r - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0);\n  float innerFade = smoothstep(rIn, rIn + 0.14, r);\n  float outerFade = smoothstep(rOut, rOut - 2.35, r);\n  float mask = innerFade * outerFade;\n  if (mask < 0.002) return vec4(0.0);\n\n  float angle = atan(hit.z, hit.x);\n  float tex = diskNoiseHQ(r, angle, t * (0.65 + 0.85 * u_paramB));\n  float isco = exp(-(r - rIn) * 1.85) * 2.05;\n  // Solid optically-thick foreground disk stops back arch X-ray bleed completely!\n  float alpha = mask * clamp(0.58 + tex * 0.45 + isco * 0.35, 0.0, 1.0);\n\n  vec3 tang = normalize(vec3(-hit.z, 0.0, hit.x) + vec3(1e-6));\n  float beta = clamp(sqrt(0.5 * rs / max(r, rs * 0.72)) * (0.95 + 0.32 * spin), 0.0, 0.67);\n  float cosTheta = dot(-normalize(vel + vec3(1e-6)), tang);\n  float gravRed = sqrt(max(1.0 - rs / max(r, rs * 1.04), 0.12));\n  float gamma = inversesqrt(max(1.0 - beta * beta, 0.16));\n  float gFactor = clamp(gravRed / max(gamma * (1.0 - beta * cosTheta), 0.28), 0.32, 1.85);\n\n  // Molten amber-gold outer filaments fading into fiery orange, hot incandescent gold-white strictly at ISCO!\n  float baseT = mix(6400.0, 1450.0, pow(u, 0.54)) * tempScale;\n  float shiftedT = baseT * mix(0.50, 1.14, clamp((gFactor - 0.55) / 1.18, 0.0, 1.0));\n  vec3 col = blackbody(shiftedT);\n  col = pow(max(col, 0.0), vec3(0.95, 1.24, 1.62));\n\n  float beam = pow(gFactor, 1.44);\n  float emissive = (0.14 + tex * 1.02 + isco * 0.78) * beam * (0.92 + 0.18 * u_audioEnergy);\n  return vec4(col * emissive, alpha);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float rs = 1.0;\n  float spin = clamp(u_paramA, 0.0, 0.98);\n  float tempScale = mix(0.76, 1.34, u_paramC);\n  float rIn = mix(2.02, 1.58, spin * 0.72);\n  float rOut = 7.9;\n  float t = u_worldTime;\n\n  int maxSteps = (u_quality == 0) ? 84 : (u_quality == 1) ? 108 : (u_quality == 2) ? 128 : 156;\n\n  vec3 pos = ro;\n  vec3 vel = rd;\n  vec3 hVec = cross(pos, vel);\n  float h2 = dot(hVec, hVec);\n\n  vec3 accum = vec3(0.0);\n  float trans = 1.0;\n  bool absorbed = false;\n  float minR = 999.0;\n  float gridGlow = 0.0;\n  int crossings = 0;\n\n  for (int i = 0; i < 208; i++) {\n    if (i >= maxSteps) break;\n    float r = length(pos);\n    minR = min(minR, r);\n\n    float rHorizon = rs * (0.72 + 0.28 * sqrt(max(1.0 - spin * spin * 0.6, 0.16)));\n    if (r < rHorizon * 1.01) { absorbed = true; break; }\n    if (r > 38.0 && dot(pos, vel) > 0.0) break;\n\n    float dt = clamp(0.060 * max(r - rHorizon * 0.85, 0.20), 0.032, 1.32);\n    if (r < rOut * 1.3 && abs(pos.y) < 1.2) {\n      dt = min(dt, 0.082 + abs(pos.y) * 0.16);\n    }\n\n    float r2 = max(r * r, 0.06);\n    float invR5 = 1.0 / max(r2 * r2 * r, 0.003);\n    vec3 acc = -1.5 * rs * h2 * pos * invR5;\n    if (spin > 0.02) {\n      acc += cross(vec3(0.0, 1.0, 0.0), vel) * (spin * 0.30 * rs * rs / max(r2 * r, 0.08));\n    }\n\n    vec3 nextVel = normalize(vel + acc * dt);\n    vec3 nextPos = pos + (vel + nextVel) * (0.5 * dt);\n\n    // Thin volumetric warm plasma corona hugging midplane (gives real 3D slab thickness!)\n    float prNow = length(pos.xz);\n    float slabH = mix(0.14, 0.48, clamp((prNow - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0));\n    if (prNow > rIn && prNow < rOut && abs(pos.y) < slabH && trans > 0.04) {\n      float vFall = exp(-pow(pos.y / max(slabH * 0.52, 0.04), 2.0));\n      float rFade = smoothstep(rIn, rIn + 0.35, prNow) * smoothstep(rOut, rOut - 1.8, prNow);\n      float haze = vFall * rFade * dt * 0.14;\n      vec3 hCol = mix(vec3(1.15, 0.42, 0.08), vec3(1.35, 0.88, 0.44), exp(-(prNow - rIn) * 0.9));\n      accum += trans * hCol * haze;\n    }\n\n    if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {\n      float f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);\n      vec3 hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));\n      float hr = length(hit.xz);\n      if (hr > rIn && hr < rOut) {\n        crossings++;\n        vec4 dSample = sampleDiskPlane(hit, vel, rs, rIn, rOut, spin, t, tempScale);\n        float archBoost = (crossings == 1) ? 1.0 : (crossings == 2 ? 0.88 : 0.68);\n        // Prevent HDR back-arch bleed through optically thick foreground filaments!\n        vec3 contrib = (crossings == 1) ? dSample.rgb : min(dSample.rgb, vec3(2.8));\n        accum += trans * contrib * archBoost;\n        float opac = smoothstep(0.08, 0.72, dSample.a);\n        trans *= (1.0 - clamp(max(dSample.a * 0.96, opac * 0.992), 0.0, 0.996));\n      }\n    }\n\n    if (u_showGrid > 0.01 && r > 1.35 && r < 18.0) {\n      float wellY = -3.2 / pow(max(r - 0.55, 0.5), 0.78) - 0.35;\n      float nextR = length(nextPos);\n      float nextWellY = -3.2 / pow(max(nextR - 0.55, 0.5), 0.78) - 0.35;\n      float d0 = pos.y - wellY;\n      float d1 = nextPos.y - nextWellY;\n      if (d0 * d1 <= 0.0) {\n        float gf = abs(d0) / max(abs(d1 - d0), 1e-5);\n        vec3 gp = mix(pos, nextPos, clamp(gf, 0.0, 1.0));\n        float gr = length(gp.xz);\n        if (gr > 1.4 && gr < 18.0) {\n          float lx = abs(fract(gp.x * 0.55 + 0.5) - 0.5);\n          float lz = abs(fract(gp.z * 0.55 + 0.5) - 0.5);\n          float line = smoothstep(0.032, 0.008, min(lx, lz));\n          float fade = smoothstep(18.0, 8.5, gr) * smoothstep(1.4, 2.8, gr);\n          gridGlow += line * fade * 0.88;\n        }\n      }\n    }\n\n    if (trans < 0.018) break;\n    pos = nextPos;\n    vel = nextVel;\n  }\n\n  vec3 col = accum;\n  // Crisp n=1 primary + n=2 ultra-thin razor photon ring hugging the obsidian shadow!\n  float pr1 = exp(-abs(minR - 1.50 * rs) * 42.0);\n  float pr2 = exp(-abs(minR - 1.56 * rs) * 14.0) * 0.34;\n  float einsteinHalo = exp(-abs(minR - 1.72 * rs) * 5.2) * 0.14;\n  vec3 ringCol = mix(vec3(1.15, 0.74, 0.34), vec3(0.86, 0.94, 1.25), clamp(spin * 0.45, 0.0, 1.0));\n\n  if (!absorbed) {\n    col += trans * ringCol * (pr1 * 2.25 + pr2 + einsteinHalo) * (0.9 + 0.18 * u_audioBass);\n    // Boost crisp gravitationally lensed Einstein-ring background starfield around shadow!\n    float starBoost = 1.0 + 0.85 * exp(-max(minR - 1.55 * rs, 0.0) * 0.65);\n    col += trans * deepSpaceSky(vel, u_seed + 0.13) * starBoost;\n  } else {\n    col += trans * ringCol * pr1 * 0.48;\n  }\n\n  col += vec3(0.18, 0.82, 1.15) * gridGlow * u_showGrid * 0.65;\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_pulsar": "// Scene 1: PSR J0737 — Crisp Binary Neutron Star Inspiral, Distinct Twin Cores,\n// Tight Relativistic Synchrotron Jets, & Smooth Quadrupole Gravitational-Wave Fabric.\n\nout vec4 fragColor;\n\nfloat distToSegment(vec3 p, vec3 a, vec3 b, out float h) {\n  vec3 pa = p - a, ba = b - a;\n  h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);\n  return length(pa - ba * h);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float freq = mix(0.65, 2.85, u_paramA);\n  float jetGain = mix(0.45, 1.55, u_paramB);\n  float strain = mix(0.25, 1.35, u_paramC);\n\n  float phase = t * freq;\n  float orbitR = 2.35 - 0.35 * (0.5 + 0.5 * sin(t * 0.25));\n  vec3 s1 = vec3(cos(phase) * orbitR, 0.0, sin(phase) * orbitR);\n  vec3 s2 = -s1;\n\n  float spin1 = t * 4.8;\n  float spin2 = -t * 4.1 + 1.1;\n  vec3 j1 = normalize(vec3(sin(0.48) * cos(spin1), cos(0.48), sin(0.48) * sin(spin1)));\n  vec3 j2 = normalize(vec3(sin(0.44) * cos(spin2), cos(0.44), sin(0.44) * sin(spin2)));\n\n  vec3 c1 = mix(vec3(0.24, 0.78, 1.35), vec3(0.38, 0.92, 1.45), fract(u_seed * 0.31));\n  vec3 c2 = mix(vec3(0.95, 0.34, 1.25), vec3(1.22, 0.45, 0.82), fract(u_seed * 0.57));\n\n  vec3 col = deepSpaceSky(rd, u_seed + 0.41) * 0.85;\n  vec3 accum = vec3(0.0);\n\n  // Analytical crisp twin neutron stars\n  float tHit = 1e6;\n  vec3 starCol = vec3(0.0);\n  float starR = 0.50;\n  for (int k = 0; k < 2; k++) {\n    vec3 sc = (k == 0) ? s1 : s2;\n    vec3 jc = (k == 0) ? j1 : j2;\n    vec3 cc = (k == 0) ? c1 : c2;\n    vec3 oc = ro - sc;\n    float b = dot(oc, rd);\n    float disc = b * b - (dot(oc, oc) - starR * starR);\n    if (disc > 0.0) {\n      float th = -b - sqrt(disc);\n      if (th > 0.0 && th < tHit) {\n        tHit = th;\n        vec3 p = ro + rd * th;\n        vec3 n = normalize(p - sc);\n        float ndv = max(dot(n, -rd), 0.0);\n        float polar = pow(abs(dot(n, jc)), 4.5);\n        float tex = fbm3Fast(n * 8.0 + vec3(t * 0.6));\n        starCol = cc * (0.45 + 0.65 * tex + polar * 1.15) + vec3(0.95, 1.05, 1.25) * (polar * 0.85 + pow(1.0 - ndv, 2.8) * 0.72);\n      }\n    }\n  }\n\n  // Tight volumetric march (controlled emissive levels -> vivid cyan/magenta contrast!)\n  int steps = (u_quality == 0) ? 54 : (u_quality == 1) ? 72 : (u_quality == 2) ? 92 : 112;\n  float maxD = 28.0;\n  float dt = maxD / float(steps);\n  float jitter = hash12(gl_FragCoord.xy + fract(u_time) * 31.7);\n  float dist = dt * jitter;\n\n  for (int i = 0; i < 132; i++) {\n    if (i >= steps || dist >= tHit || dist > maxD) break;\n    vec3 p = ro + rd * dist;\n    float r = length(p);\n\n    for (int k = 0; k < 2; k++) {\n      vec3 sc = (k == 0) ? s1 : s2;\n      vec3 jc = (k == 0) ? j1 : j2;\n      vec3 cc = (k == 0) ? c1 : c2;\n      vec3 q = p - sc;\n      float d = length(q);\n      // Tight colored corona tightly hugging each star (does NOT wash out gap between stars!)\n      accum += cc * exp(-d * 3.4) * dt * 0.48;\n\n      // Narrow glowing lighthouse beams\n      float along = dot(q, jc);\n      float perp = length(q - jc * along);\n      float coneW = 0.045 + abs(along) * 0.042;\n      float jetMask = exp(-perp * perp / (coneW * coneW)) * exp(-abs(along) * 0.16) * smoothstep(0.38, 0.85, abs(along));\n      if (jetMask > 0.004) {\n        float pulse = 0.74 + 0.26 * sin(abs(along) * 4.2 - t * 12.0 + float(k) * 2.1);\n        accum += mix(cc, vec3(1.15, 1.25, 1.45), 0.28) * jetMask * pulse * jetGain * dt * 0.72;\n      }\n\n      // Crisp magnetic dipole field line rings\n      float axY = dot(q, jc);\n      float axR = length(q - jc * axY);\n      float shell = abs(length(vec2(axR - 1.12, axY * 0.74)) - 0.032);\n      if (shell < 0.18) {\n        float az = atan(q.z, q.x);\n        float ribs = pow(max(sin(az * 6.0 + t * 2.2 * (k == 0 ? 1.0 : -1.0)), 0.0), 8.0);\n        accum += cc * exp(-shell * 28.0) * (0.12 + 0.55 * ribs) * dt * 0.42;\n      }\n    }\n\n    // Thin swirling plasma bridge\n    float bh;\n    float dBridge = distToSegment(p, s1, s2, bh);\n    if (dBridge < 0.85) {\n      float bn = fbm3Fast(p * 2.0 - vec3(t * 1.4, 0.0, t * 0.9));\n      float bridge = exp(-dBridge * dBridge * 9.5) * (0.35 + 0.85 * bn);\n      accum += mix(c1, c2, bh) * bridge * dt * 0.55;\n    }\n\n    // Subtle spiral kilonova wave arcs (keeps dark space between arms!)\n    if (abs(p.y) < 0.52 && r > 1.8 && r < 11.0) {\n      float ang = atan(p.z, p.x);\n      float spiral = ang - phase - r * 1.38;\n      float wave = pow(max(cos(spiral * 2.0) * 0.5 + 0.5, 0.0), 6.0);\n      float turb = fbm3Fast(vec3(p.xz * 0.7, p.y * 2.2 - t * 0.18));\n      float disk = exp(-p.y * p.y * 14.0) * smoothstep(1.8, 3.0, r) * smoothstep(11.0, 4.5, r);\n      vec3 dCol = mix(c2, c1, 0.5 + 0.5 * sin(spiral));\n      accum += dCol * disk * wave * (0.35 + 0.75 * turb) * dt * 0.36;\n    }\n\n    // Smooth analytic quadrupole gravitational-wave ripple grid beneath binary\n    float gridVis = mix(0.55, 1.0, u_showGrid);\n    if (r < 17.0 && p.y < 0.1 && p.y > -4.6) {\n      float ang = atan(p.z, p.x);\n      float gwWave = cos(2.0 * ang - r * 2.05 + 2.0 * phase) * (1.25 / (1.0 + r * 0.25)) * strain;\n      float well = -2.1 / (1.0 + 0.32 * r * r);\n      float memY = -1.65 + well + gwWave * 0.42 * smoothstep(1.4, 3.5, r);\n      float dMem = abs(p.y - memY);\n      if (dMem < 0.12) {\n        float gx = abs(fract(p.x * 0.65 + 0.5) - 0.5);\n        float gz = abs(fract(p.z * 0.65 + 0.5) - 0.5);\n        float gridLine = smoothstep(0.042, 0.012, min(gx, gz));\n        float crest = smoothstep(-0.35, 0.9, gwWave);\n        vec3 gwCol = mix(vec3(0.08, 0.38, 0.88), vec3(0.28, 0.92, 1.25), crest);\n        gwCol = mix(gwCol, vec3(1.05, 0.36, 1.18), crest * 0.42 * strain);\n        float fade = smoothstep(17.0, 6.5, r) * smoothstep(0.4, 1.4, r);\n        accum += gwCol * gridLine * smoothstep(0.12, 0.02, dMem) * fade * gridVis * dt * 0.72;\n      }\n    }\n\n    dist += dt * (0.9 + r * 0.02);\n  }\n\n  vec3 outCol = (tHit < 1e5) ? starCol : col;\n  outCol += accum;\n  fragColor = vec4(safeColor(outCol), 1.0);\n}\n",
  "scene_hyperion": "// Scene 2: HYPERION — Moody Blade-Runner Neon Megacity Canyon Flythrough\n// Deep obsidian night sky, dark architectural skyscrapers with slender illuminated floor ribbons,\n// crisp glowing overhead Dyson Ring arch, wet mirrored street reflections, & vivid flying traffic!\n\nout vec4 fragColor;\n\nfloat hashCity(vec2 p) {\n  return hash12(p + vec2(u_seed * 13.7, 7.1));\n}\n\nfloat mapCity(vec3 p, out vec2 cellId, out float bHeight) {\n  float z = p.z;\n  float canyonHalf = 5.6 + sin(z * 0.07) * 1.25;\n  float floorY = -3.8;\n  float dFloor = p.y - floorY;\n\n  float cellZ = 4.8;\n  float cellX = 5.4;\n  float iz = floor(z / cellZ);\n  float side = (p.x < 0.0) ? -1.0 : 1.0;\n  float ax = abs(p.x) - canyonHalf;\n  float ix = floor(max(ax, 0.0) / cellX);\n  cellId = vec2(side * (ix + 1.0), iz);\n\n  float hSeed = hashCity(cellId);\n  float wSeed = hashCity(cellId + 31.4);\n  bHeight = mix(5.0, 23.0, pow(hSeed, 0.85)) + ix * 3.8;\n\n  vec3 q = p;\n  q.z = (fract(z / cellZ) - 0.5) * cellZ;\n  q.x = (ax >= 0.0) ? ((fract(ax / cellX) - 0.5) * cellX) : ax - 1.6;\n\n  float bw = mix(1.38, 2.08, wSeed);\n  float bd = mix(1.30, 1.98, fract(hSeed * 7.3));\n  float dBox = sdBox(q - vec3(0.0, floorY + bHeight * 0.5, 0.0), vec3(bw, bHeight * 0.5, bd)) - 0.05;\n  float tierH = bHeight + 2.8 + hSeed * 3.6;\n  float dTier = sdBox(q - vec3(0.0, floorY + tierH * 0.5, 0.0), vec3(bw * 0.54, tierH * 0.5, bd * 0.54));\n  float dTower = min(dBox, dTier);\n\n  float bridgeZ = mod(z + 18.0, 32.0) - 16.0;\n  float bH = 6.2 + sin(floor((z + 18.0) / 32.0) * 3.1) * 1.4;\n  float dBridge = sdBox(vec3(p.x, p.y - bH, bridgeZ), vec3(canyonHalf + 2.2, 0.24, 0.42));\n\n  return min(min(dFloor, dTower), dBridge);\n}\n\nvec3 shadeCity(vec3 p, vec3 rd, vec2 cellId, float bHeight, float t) {\n  float hSeed = hashCity(cellId);\n  vec2 id2; float bh2;\n  float eps = 0.03;\n  float d0 = mapCity(p, id2, bh2);\n  vec3 n = normalize(vec3(\n    mapCity(p + vec3(eps, 0.0, 0.0), id2, bh2) - d0,\n    mapCity(p + vec3(0.0, eps, 0.0), id2, bh2) - d0,\n    mapCity(p + vec3(0.0, 0.0, eps), id2, bh2) - d0\n  ) + vec3(1e-6));\n\n  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));\n  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));\n  vec3 tint = (hSeed > 0.48) ? neonMag : neonCyan;\n\n  bool isFloor = (n.y > 0.82 && p.y < -3.65);\n  // Deep wet obsidian asphalt / architectural titanium\n  vec3 col = vec3(0.008, 0.011, 0.022);\n\n  if (isFloor) {\n    float wet = fbm2(p.xz * 0.52);\n    float fineAsp = noise2(p.xz * 6.5);\n    float lane = smoothstep(0.055, 0.012, abs(fract(p.x * 0.36) - 0.5));\n    float dashes = smoothstep(0.65, 0.88, sin(p.z * 2.2 + t * 1.8));\n    // Real PBR wet asphalt puddles reflecting vivid neon sky & canyon signs!\n    float puddle = smoothstep(0.38, 0.72, wet);\n    float rough = mix(0.62 + 0.16 * fineAsp, 0.06, puddle);\n    vec3 aspAlb = mix(vec3(0.016, 0.019, 0.030), vec3(0.005, 0.007, 0.014), puddle);\n    col = aspAlb + vec3(0.95, 0.82, 0.55) * lane * dashes * 0.36;\n    vec3 reflDir = reflect(rd, normalize(n + vec3((fineAsp - 0.5) * 0.04 * (1.0 - puddle), 0.0, 0.0)));\n    vec3 skyBounce = envReflection(reflDir, neonCyan * 0.95, neonMag * 0.95);\n    float edgeGlow = exp(-abs(abs(p.x) - 5.2) * 0.45);\n    col += pbrIBL(n, -rd, aspAlb, 0.04, rough, skyBounce * mix(0.35, 1.35, puddle), vec3(0.012, 0.018, 0.035), 1.0);\n    col += mix(neonMag, neonCyan, 0.5 + 0.5 * sin(p.z * 0.25)) * edgeGlow * puddle * 0.42;\n  } else {\n    // Recessed glass curtain-wall bays with PBR metallic mullions & specular neon reflections!\n    vec2 wuv = (abs(n.x) > abs(n.z)) ? p.zy : p.xy;\n    vec2 gScale = vec2(3.6, 4.8);\n    vec2 g = floor(wuv * gScale);\n    vec2 f = fract(wuv * gScale);\n    float win = smoothstep(0.14, 0.20, f.x) * smoothstep(0.86, 0.80, f.x) * smoothstep(0.32, 0.38, f.y) * smoothstep(0.70, 0.64, f.y);\n    float rnd = hash12(g + cellId * 17.3);\n    float litFloor = step(0.32, fract(g.y * 0.17 + hSeed));\n    float lit = step(0.70, rnd) * win * litFloor;\n    // Slight interior warm-room depth variation inside lit windows\n    float shade = 0.55 + 0.45 * noise2(wuv * 11.0);\n    vec3 wCol = mix(vec3(1.12, 0.72, 0.32), tint * 1.18, smoothstep(0.78, 0.96, rnd));\n    vec3 facadeAlb = mix(vec3(0.016, 0.020, 0.034), vec3(0.008, 0.014, 0.028), win);\n    float facadeRough = mix(0.54, 0.14, win);\n    vec3 envS = envReflection(reflect(rd, n), neonCyan * 0.62, neonMag * 0.62);\n    col = pbrIBL(n, -rd, facadeAlb, mix(0.35, 0.85, win), facadeRough, envS * 0.55, vec3(0.01, 0.016, 0.032), 1.0);\n    col += wCol * lit * shade * (0.55 + 0.85 * rnd);\n\n    // Sleek neon vertical edge & horizontal holo-billboard accent strips\n    float band = smoothstep(0.955, 0.985, sin(p.y * 0.68 + hSeed * 12.0));\n    float scan = 0.72 + 0.28 * sin(p.y * 55.0 - t * 9.0);\n    col += tint * band * scan * 1.15 * step(0.38, hSeed);\n\n    if (p.y > -3.8 + bHeight - 0.14 && n.y > 0.65) {\n      col += vec3(1.15, 0.16, 0.24) * (0.45 + 0.55 * sin(t * 4.2 + hSeed * 10.0)) * 0.55;\n    }\n    col += vec3(0.025, 0.055, 0.11) * max(n.y * 0.5 + 0.5, 0.0);\n  }\n  return col;\n}\n\nvec3 citySky(vec3 rd, float t) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));\n  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));\n  // Rich deep midnight indigo-blue sky (eliminates dusty mauve haze!)\n  vec3 col = mix(vec3(0.008, 0.010, 0.036), vec3(0.001, 0.002, 0.010), smoothstep(-0.04, 0.62, d.y));\n  col += mix(neonMag, neonCyan, 0.5 + 0.5 * d.x) * exp(-abs(d.y) * 9.5) * 0.11;\n\n  // Crisp glowing Dyson Cylinder ring arch overhead\n  float archCoord = d.y * 0.82 - abs(d.x) * 0.34;\n  float ringBand = exp(-pow((archCoord - 0.44) * 20.0, 2.0));\n  float ringLines = 0.5 + 0.5 * sin(d.x * 65.0 + t * 0.35);\n  col += mix(neonCyan, vec3(0.95, 0.82, 0.68), 0.35) * ringBand * ringLines * 0.58 * smoothstep(-0.05, 0.18, d.y);\n\n  // Subtle distant ruby/cyan moon glow\n  vec3 sunDir = normalize(vec3(0.08, 0.24, -1.0));\n  float sd = max(dot(d, sunDir), 0.0);\n  col += mix(neonMag, vec3(1.2, 0.72, 0.55), 0.45) * (pow(sd, 120.0) * 1.15 + pow(sd, 10.0) * 0.16);\n  col += deepSpaceSky(d, u_seed + 0.7) * smoothstep(0.12, 0.78, d.y) * 0.55;\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float speed = mix(2.2, 11.5, u_paramA);\n  float traffic = mix(0.35, 1.45, u_paramB);\n  float hazeAmt = mix(0.012, 0.036, u_paramC);\n\n  vec3 ro = vec3(\n    sin(t * 0.30) * 1.15 + u_camPos.x * 0.16,\n    clamp(0.6 + (u_camPos.y - 1.0) * 0.25 + cos(t * 0.25) * 0.35, -2.0, 5.8),\n    -t * speed\n  );\n  vec3 baseFwd = normalize(vec3(u_camFwd.x * 0.72, u_camFwd.y * 0.72, -max(abs(u_camFwd.z), 0.52)));\n  vec3 right = normalize(cross(baseFwd, vec3(0.0, 1.0, 0.0)));\n  vec3 up = cross(right, baseFwd);\n  float aspect = u_res.x / max(u_res.y, 1.0);\n  float tanHalf = tan(radians(u_fov) * 0.5);\n  vec3 rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));\n\n  int maxSteps = (u_quality == 0) ? 56 : (u_quality == 1) ? 74 : (u_quality == 2) ? 94 : 114;\n  float dist = 0.0;\n  float maxD = 66.0;\n  bool hit = false;\n  vec2 cellId = vec2(0.0);\n  float bHeight = 8.0;\n  vec3 p = ro;\n\n  for (int i = 0; i < 138; i++) {\n    if (i >= maxSteps) break;\n    p = ro + rd * dist;\n    float d = mapCity(p, cellId, bHeight);\n    if (d < 0.012 * (1.0 + dist * 0.04)) { hit = true; break; }\n    dist += max(d * 0.72, 0.045);\n    if (dist > maxD) break;\n  }\n\n  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));\n  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));\n  vec3 col = citySky(rd, t);\n\n  if (hit) {\n    vec3 sc = shadeCity(p, rd, cellId, bHeight, t);\n    float fog = 1.0 - exp(-dist * hazeAmt);\n    vec3 fogCol = mix(neonMag, neonCyan, 0.5 + 0.5 * smoothstep(-2.0, 9.0, p.y)) * 0.038 + vec3(0.006, 0.005, 0.018);\n    col = mix(sc, fogCol, fog);\n  }\n\n  // Vivid crimson & cyan flying spinner traffic trails down the canyon\n  vec3 glowAcc = vec3(0.0);\n  float hitCap = hit ? dist : maxD;\n  for (int lane = 0; lane < 4; lane++) {\n    float lf = float(lane);\n    float ly = -1.7 + lf * 1.85 + sin(lf * 2.1) * 0.38;\n    float lx = (lane % 2 == 0 ? -1.0 : 1.0) * (1.45 + floor(lf * 0.5) * 1.65);\n    float denom = max(dot(rd.xy, rd.xy), 1e-4);\n    float s = dot(vec2(lx, ly) - ro.xy, rd.xy) / denom;\n    if (s > 0.25 && s < hitCap) {\n      vec3 cp = ro + rd * s;\n      float dLine = length(cp.xy - vec2(lx, ly));\n      if (dLine < 0.55) {\n        float dir = (lane % 2 == 0) ? 1.0 : -1.0;\n        float streak = fract(cp.z * 0.12 + t * (1.35 + lf * 0.32) * dir + lf * 0.37);\n        float head = pow(smoothstep(0.68, 0.995, streak), 1.4);\n        vec3 tCol = (lane % 2 == 0) ? vec3(1.45, 0.18, 0.42) : vec3(0.18, 1.25, 1.55);\n        float atten = exp(-s * hazeAmt * 0.9) * exp(-dLine * 16.0);\n        glowAcc += tCol * head * atten * traffic * 1.35 * (0.9 + 0.3 * u_audioHigh);\n      }\n    }\n  }\n  col += glowAcc;\n\n  // Sweeping Blade Runner 2049 volumetric cyan/magenta searchlight shafts slicing through the rain!\n  for (int bIdx = 0; bIdx < 2; bIdx++) {\n    float fb = float(bIdx);\n    vec3 bOrig = vec3((bIdx == 0 ? -4.2 : 4.2), -3.5, ro.z - (20.0 + fb * 14.0));\n    float sway = sin(t * (0.42 + fb * 0.16) + fb * 2.4) * 0.36;\n    vec3 bDir = normalize(vec3((bIdx == 0 ? 0.32 : -0.32) + sway, 0.94, 0.12));\n    vec3 w0 = ro - bOrig;\n    float bDot = dot(rd, bDir);\n    float denom = max(1.0 - bDot * bDot, 1e-4);\n    float sRay = (bDot * dot(bDir, w0) - dot(rd, w0)) / denom;\n    float sBeam = (dot(bDir, w0) - bDot * dot(rd, w0)) / denom;\n    if (sRay > 0.5 && sRay < hitCap && sBeam > 0.0) {\n      float dBeam = length((ro + rd * sRay) - (bOrig + bDir * sBeam));\n      float coneW = 0.25 + sBeam * 0.085;\n      float beam = exp(-dBeam * dBeam / (coneW * coneW)) * exp(-sBeam * 0.075) * exp(-sRay * 0.025);\n      col += (bIdx == 0 ? neonCyan : neonMag) * beam * 0.34;\n    }\n  }\n\n  // Fine slanted neon rain streaks\n  float rx = gl_FragCoord.x + gl_FragCoord.y * 0.08;\n  float rainCol = floor(rx * 0.28);\n  float rainSpd = 0.8 + hash11(rainCol) * 1.4;\n  float rain = pow(max(sin(gl_FragCoord.y * 0.052 + t * 22.0 * rainSpd + rainCol * 13.7), 0.0), 44.0);\n  col += neonCyan * rain * 0.09 * step(0.66, hash11(rainCol + 5.1));\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_europa": "// Scene 3: EUROPA ABYSS — Optimized Deep Indigo Glacial Trench, Delicate Bioluminescent Jellyfish,\n// Smooth Translucent Tissue Veins, Caustic Shafts, & Crisp Marine Snow (fast 80+ FPS!).\n\nout vec4 fragColor;\n\nfloat causticPattern(vec2 p, float t) {\n  vec2 i = p;\n  float c = 0.0;\n  float inten = 0.06;\n  for (int n = 0; n < 2; n++) {\n    float tn = t * (0.6 - 0.22 * float(n));\n    i = p + vec2(cos(tn - i.x) + sin(tn + i.y), sin(tn - i.y) + cos(tn + i.x));\n    c += 1.0 / max(length(vec2(p.x / (sin(i.x + tn) / inten + 1e-4), p.y / (cos(i.y + tn) / inten + 1e-4))), 0.06);\n  }\n  return clamp(pow(c * 0.018, 1.45), 0.0, 1.4);\n}\n\n// Solid convex dome bell with gentle fluted rim (fixes hollow ghost clipping artifact!)\nfloat sdJellyfish(vec3 p, vec3 center, float scale, float t, float phase) {\n  vec3 q = (p - center) / scale;\n  float pulse = 1.0 + 0.14 * sin(t * 2.1 + phase);\n  q.xz *= vec2(pulse, pulse);\n  q.y -= 0.07 * sin(t * 2.1 + phase);\n\n  // Sculpted dome bell with slight radial scalloped skirt\n  float ang = atan(q.z, q.x);\n  float scallop = 0.055 * sin(ang * 8.0) * smoothstep(0.3, -0.25, q.y);\n  float bell = length(vec3(q.x, max(q.y, 0.0) * 1.25 + min(q.y, 0.0) * 0.6, q.z)) - (0.82 + scallop);\n  bell = max(bell, -(q.y + 0.22 + 0.12 * exp(-dot(q.xz, q.xz) * 1.8)));\n\n  // Delicate undulating ribbon tentacles\n  float rXZ = length(q.xz);\n  float d = bell;\n  if (q.y < 0.02 && q.y > -2.65) {\n    float wave = sin(q.y * 3.4 + t * 2.8 + ang * 2.0 + phase) * 0.12 * clamp(-q.y * 0.48, 0.0, 1.15);\n    float ribbon = abs(sin(ang * 4.0)) * 0.36;\n    float tDist = length(vec2(rXZ - 0.36 - wave, ribbon * 0.45)) - mix(0.058, 0.022, clamp(-q.y * 0.38, 0.0, 1.0));\n    d = smin(d, tDist, 0.08);\n  }\n  return d * scale;\n}\n\nfloat mapEuropa(vec3 p, float t, out int matId) {\n  matId = 0;\n  float ceilNoise = noise2(p.xz * 0.18 + vec2(1.3, 2.7)) * 2.8;\n  float ceilD = (5.8 - p.y) - ceilNoise * 0.65;\n  float floorD = (p.y + 5.4) - noise2(p.xz * 0.22) * 1.6;\n  float wall = 11.2 - abs(p.x + sin(p.z * 0.14) * 2.5) - noise2(p.zy * 0.16) * 2.2;\n  float dEnv = min(min(ceilD, floorD), wall);\n\n  float j0 = sdJellyfish(p, vec3(sin(t * 0.32) * 1.8, 0.9 + sin(t * 0.48) * 0.45, -1.4), 1.32, t, 0.0);\n  float j1 = sdJellyfish(p, vec3(-3.6 + cos(t * 0.26) * 0.9, 1.9 + cos(t * 0.4) * 0.35, -5.6), 0.90, t * 1.06, 2.1);\n  float j2 = sdJellyfish(p, vec3(3.6 + sin(t * 0.24) * 0.9, -0.7 + sin(t * 0.44) * 0.35, -6.2), 0.80, t * 0.95, 4.3);\n  float dJ = min(min(j0, j1), j2);\n\n  if (dJ < dEnv) { matId = 1; return dJ; }\n  return dEnv;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = vec3(u_camPos.x * 0.32, clamp(u_camPos.y * 0.20 + 0.35, -2.2, 3.0), clamp(u_camPos.z * 0.55, 3.2, 11.5));\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float shaftAmt = mix(0.25, 1.15, u_paramA);\n  float bioAmt = mix(0.45, 1.45, u_paramB);\n  float drift = mix(0.2, 1.3, u_paramC);\n\n  // Deep rich abyssal sapphire-indigo background for striking bioluminescent contrast!\n  vec3 abyssCol = mix(vec3(0.004, 0.022, 0.062), vec3(0.008, 0.052, 0.115), smoothstep(-0.35, 0.72, rd.y));\n  vec3 bioA = mix(vec3(0.08, 0.98, 0.92), vec3(0.18, 0.78, 1.25), fract(u_seed * 0.39));\n  vec3 bioB = mix(vec3(0.88, 0.22, 1.15), vec3(0.20, 1.25, 0.72), fract(u_seed * 0.61));\n\n  int steps = (u_quality == 0) ? 48 : (u_quality == 1) ? 64 : (u_quality == 2) ? 80 : 96;\n  float dist = 0.0;\n  float maxD = 32.0;\n  bool hit = false;\n  int matId = 0;\n  vec3 p = ro;\n  vec3 glow = vec3(0.0);\n\n  vec3 j0p = vec3(sin(t * 0.32 * drift) * 1.8, 0.9 + sin(t * 0.48 * drift) * 0.45, -1.4);\n  vec3 j1p = vec3(-3.6 + cos(t * 0.26 * drift) * 0.9, 1.9 + cos(t * 0.4 * drift) * 0.35, -5.6);\n  vec3 j2p = vec3(3.6 + sin(t * 0.24 * drift) * 0.9, -0.7 + sin(t * 0.44 * drift) * 0.35, -6.2);\n\n  for (int i = 0; i < 118; i++) {\n    if (i >= steps) break;\n    p = ro + rd * dist;\n    float d = mapEuropa(p, t * drift, matId);\n\n    // Evaluate caustics every 4th step (2.5x faster AND silkier shafts!)\n    if ((i & 3) == 0 && p.y > -3.2 && dist < 22.0) {\n      float caust = causticPattern(p.xz * 0.24 + vec2(p.y * 0.14, 0.0), t * 0.5 * drift);\n      float topFade = smoothstep(-3.2, 4.6, p.y);\n      float distFade = exp(-dist * 0.11);\n      glow += vec3(0.12, 0.56, 0.92) * caust * topFade * distFade * shaftAmt * 0.048;\n    }\n\n    // Soft colored bioluminescent auras tightly hugging each leviathan\n    float g0 = exp(-length(p - j0p) * 1.65);\n    float g1 = exp(-length(p - j1p) * 1.95);\n    float g2 = exp(-length(p - j2p) * 2.05);\n    glow += (bioA * g0 + bioB * (g1 + g2) * 0.72) * bioAmt * 0.018 * (0.9 + 0.25 * u_audioEnergy);\n\n    if (d < 0.018) { hit = true; break; }\n    dist += clamp(d * 0.58, 0.075, 0.9);\n    if (dist > maxD) break;\n  }\n\n  vec3 col = abyssCol;\n  if (hit) {\n    int tmp;\n    float e = 0.025;\n    float d0 = mapEuropa(p, t * drift, tmp);\n    vec3 n = normalize(vec3(\n      mapEuropa(p + vec3(e, 0.0, 0.0), t * drift, tmp) - d0,\n      mapEuropa(p + vec3(0.0, e, 0.0), t * drift, tmp) - d0,\n      mapEuropa(p + vec3(0.0, 0.0, e), t * drift, tmp) - d0\n    ) + vec3(1e-6));\n\n    if (matId == 1) {\n      // Rich translucent jellyfish bell: deep sapphire core, glowing radial meridian veins, crisp Fresnel rim!\n      float ndv = max(dot(n, -rd), 0.0);\n      float fres = pow(1.0 - ndv, 2.4);\n      float ribs = pow(max(sin(atan(p.z, p.x) * 8.0 + p.y * 2.5 - t * 2.4), 0.0), 4.0);\n      vec3 tissue = mix(vec3(0.05, 0.28, 0.48), bioA, 0.35 + 0.45 * fres);\n      tissue = mix(tissue, bioB, 0.48 * ribs * smoothstep(2.4, -1.8, p.y));\n      col = tissue * (0.42 + 1.15 * fres + 0.55 * ribs) * bioAmt;\n    } else {\n      float caust = causticPattern(p.xz * 0.4, t * 0.6 * drift);\n      float upL = max(n.y * 0.6 + 0.4, 0.0);\n      vec3 baseIce = (p.y > 0.0) ? vec3(0.04, 0.22, 0.38) : vec3(0.015, 0.065, 0.12);\n      col = baseIce * (0.45 + 0.85 * upL) + vec3(0.16, 0.72, 1.05) * caust * upL * shaftAmt * 0.52;\n    }\n    col = mix(col, abyssCol, 1.0 - exp(-dist * 0.082));\n  }\n\n  // Drifting delicate marine snow\n  for (int l = 0; l < 2; l++) {\n    vec3 sp = rd * (l == 0 ? 18.0 : 32.0) + vec3(t * 0.10, -t * 0.22, t * 0.07);\n    vec3 id = floor(sp);\n    vec3 f = fract(sp) - 0.5;\n    vec3 rnd = hash33(id + float(l) * 19.7);\n    if (rnd.x > 0.93) {\n      float dd = length(f - (rnd - 0.5) * 0.5);\n      float speck = exp(-dd * dd * 125.0) * (0.45 + 0.55 * sin(t * 2.8 + rnd.y * 20.0));\n      col += mix(bioA, bioB, rnd.z) * speck * 0.85;\n    }\n  }\n\n  col += glow;\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_quantum": "// Scene 4: MANDELBOX IV — v10 Mirror-Gold & Brushed-Obsidian Architectural Sanctuary\n// Real studio envReflection metallic sheen on chamfered Menger pillars & molten gold gimbal rings,\n// glowing sapphire heart crystal, & crisp raymarched crevice ambient occlusion!\n\nout vec4 fragColor;\n\nfloat mapSanctuary(vec3 p, float morph, float twistT, out vec2 matAndCrev) {\n  vec3 q = p;\n  q.xz = rot2(twistT * 0.12) * q.xz;\n\n  float d = sdBox(q, vec3(1.85)) - 0.04;\n  float s = 1.0, crev = 0.0;\n  float gapScale = mix(0.28, 0.38, morph);\n\n  for (int i = 0; i < 3; i++) {\n    vec3 a = mod(q * s + 1.0, 2.0) - 1.0;\n    s *= 3.0;\n    vec3 r = abs(1.0 - 3.0 * abs(a));\n    float c = (min(max(r.x, r.y), min(max(r.y, r.z), max(r.z, r.x))) - (1.0 + gapScale * 0.45)) / s;\n    d = max(d, c);\n    crev += smoothstep(0.065, 0.0, abs(c)) * (0.48 / float(i + 1));\n  }\n\n  float dCore = length(p) - 0.64;\n  float dR1 = sdTorus(p, vec2(2.68, 0.095));\n  vec3 p2 = p; p2.xy = rot2(0.82 + twistT * 0.24) * p2.xy;\n  float dR2 = sdTorus(p2, vec2(3.15, 0.072));\n  vec3 p3 = p; p3.yz = rot2(-0.62 - twistT * 0.18) * p3.yz;\n  float dR3 = sdTorus(p3, vec2(3.55, 0.048));\n\n  float dRings = min(min(dR1, dR2), dR3);\n  if (dCore < d && dCore < dRings) { matAndCrev = vec2(2.0, crev); return dCore; }\n  if (dRings < d) { matAndCrev = vec2(1.0, crev); return dRings; }\n  matAndCrev = vec2(0.0, clamp(crev, 0.0, 1.0));\n  return d;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n  float morph = clamp(u_paramA, 0.0, 1.0);\n  float glowAmt = mix(0.45, 1.5, u_paramB);\n  float specAmt = mix(0.6, 1.55, u_paramC);\n\n  vec3 bg = mix(vec3(0.0012, 0.0018, 0.0042), vec3(0.0045, 0.0048, 0.0115), smoothstep(-0.5, 0.7, rd.y));\n  bg += deepSpaceSky(rd, u_seed + 0.9) * 0.36;\n\n  int maxSteps = (u_quality == 0) ? 54 : (u_quality == 1) ? 74 : 98;\n  float dist = 0.0;\n  bool hit = false;\n  vec2 mc = vec2(0.0);\n  vec3 p = ro;\n  int iter = 0;\n\n  for (int i = 0; i < 102; i++) {\n    if (i >= maxSteps) break;\n    p = ro + rd * dist;\n    float d = mapSanctuary(p, morph, t, mc);\n    if (d < 0.0035 * (1.0 + dist * 0.05)) { hit = true; iter = i; break; }\n    dist += max(d * 0.88, 0.009);\n    if (dist > 20.0) break;\n  }\n\n  vec3 gold = vec3(1.22, 0.76, 0.20);\n  vec3 cyan = vec3(0.14, 0.88, 1.38);\n\n  vec3 col = bg;\n  if (hit) {\n    vec2 dum; float e = 0.005;\n    float d0 = mapSanctuary(p, morph, t, dum);\n    vec3 n = normalize(vec3(\n      mapSanctuary(p + vec3(e,0.0,0.0), morph, t, dum) - d0,\n      mapSanctuary(p + vec3(0.0,e,0.0), morph, t, dum) - d0,\n      mapSanctuary(p + vec3(0.0,0.0,e), morph, t, dum) - d0\n    ) + vec3(1e-6));\n\n    // 4-tap hemispheric AO gives monumental architectural weight inside hollowed chambers!\n    vec2 dumAO;\n    float ao = 0.0, wAO = 1.0;\n    for (int j = 1; j <= 4; j++) {\n      float h = 0.075 * float(j);\n      ao += (h - mapSanctuary(p + n * h, morph, t, dumAO)) * wAO;\n      wAO *= 0.6;\n    }\n    ao = clamp(1.0 - ao * 1.85, 0.10, 1.0);\n\n    vec3 lCore = normalize(-p + vec3(1e-6));\n    float d2 = max(dot(p, p), 0.75);\n    vec3 lKey = normalize(vec3(0.66, 0.72, 0.42));\n    float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);\n    vec3 env = envReflection(reflect(rd, n), gold, cyan);\n\n    if (mc.x > 1.5) {\n      col = mix(cyan, vec3(1.25, 1.18, 1.05), 0.35 + 0.3 * sin(t * 2.2)) * (0.72 + 1.25 * fres) * glowAmt;\n    } else if (mc.x > 0.5) {\n      // Gleaming PBR brushed molten-gold orbital gimbal rings!\n      float brush = 0.85 + 0.15 * noise2(vec2(atan(p.z, p.x) * 28.0, p.y * 12.0));\n      float rG = mix(0.14, 0.28, brush);\n      col = pbrDirect(n, -rd, lCore, cyan * (4.0 / d2) * glowAmt, gold * brush, 0.98, rG) * ao;\n      col += pbrDirect(n, -rd, lKey, vec3(1.5, 1.35, 1.15), gold * brush, 0.98, rG) * ao;\n      col += pbrIBL(n, -rd, gold * brush, 0.98, rG, env * (0.95 * specAmt), vec3(0.02), ao);\n    } else {\n      // Honed dark obsidian basalt stone with micro-grain, PBR sheen & subtle seam glow\n      float seamAA = smoothstep(0.045 + dist * 0.008, 0.12 + dist * 0.016, 1.0 - mc.y);\n      float micro = noise3(p * 14.0);\n      vec3 obsidian = mix(vec3(0.022, 0.026, 0.038), vec3(0.010, 0.012, 0.020), micro);\n      float rObs = mix(0.26, 0.52, micro);\n      col = pbrDirect(n, -rd, lCore, mix(cyan, vec3(1.0, 0.82, 0.48), 0.22) * (5.2 / d2) * glowAmt, obsidian, 0.15, rObs) * ao;\n      col += pbrDirect(n, -rd, lKey, vec3(0.75, 0.88, 1.18), obsidian, 0.15, rObs) * ao;\n      col += pbrIBL(n, -rd, obsidian, 0.22, rObs, env * (0.68 * specAmt), vec3(0.015, 0.020, 0.036), ao);\n      col += mix(gold, cyan, 0.35) * pow(max(1.0 - seamAA, 0.0), 2.2) * (0.18 * glowAmt) * smoothstep(14.0, 4.0, dist);\n    }\n    col = mix(col, bg, 1.0 - exp(-dist * 0.055));\n  } else {\n    float b = length(cross(ro, rd));\n    col += cyan * exp(-b * 1.45) * 0.22 * glowAmt;\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_corona": "// Scene 5: SOLARIS PRIME — v10 NASA SDO 4K Extreme-UV Photorealism Edition\n// Sharp cellular convection granules, fibrous umbra/penumbra sunspots, deep crimson chromosphere limb,\n// & multi-strand twisting magnetic coronal plasma flux loops against deep black space!\n\nout vec4 fragColor;\n\nfloat solarGranulationHQ(vec3 n, float t) {\n  vec3 p = n * 4.8;\n  float w1 = fbm3Fast(p * 1.15 + vec3(t * 0.08, -t * 0.06, t * 0.07));\n  float w2 = fbm3Fast(p * 2.35 + vec3(w1 * 1.45 + t * 0.07));\n  // Sharp convective plasma cell boundaries + ultra-fine chromospheric fibril texture\n  float cells = ridgedFbm3(p * 4.8 + vec3(w2 * 1.05, -t * 0.05, 0.0));\n  float micro = fbm3Fast(p * 13.5 + vec3(t * 0.09, w1 * 1.6, 0.0));\n  float fibrils = 0.5 + 0.5 * sin(micro * 16.0 + w2 * 8.0);\n  return clamp(cells * 0.56 + w2 * 0.22 + micro * 0.18 + fibrils * 0.08, 0.0, 1.45);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float flareAmt = mix(0.45, 1.55, u_paramA);\n  float granDetail = mix(0.65, 1.5, u_paramB);\n  float coronaAmt = mix(0.45, 1.45, u_paramC);\n\n  float starR = 2.40;\n  vec3 col = deepSpaceSky(rd, u_seed + 0.67);\n\n  float b = dot(ro, rd);\n  float c = dot(ro, ro) - starR * starR;\n  float disc = b * b - c;\n  float tHit = 1e6;\n  bool hit = false;\n\n  if (disc > 0.0) {\n    float th = -b - sqrt(disc);\n    if (th > 0.0) {\n      hit = true;\n      tHit = th;\n      vec3 p = ro + rd * th;\n      vec3 n = normalize(p);\n      float ndv = max(dot(n, -rd), 0.0);\n\n      vec3 rn = n;\n      rn.xz = rot2(t * 0.055) * rn.xz;\n\n      float gran = solarGranulationHQ(rn, t * 0.85) * granDetail;\n      // High-contrast magnetic sunspot umbrae & radiant fibrous penumbra flares\n      float spotField = fbm3Fast(rn * 2.5 + vec3(u_seed, t * 0.02, 0.0));\n      float umbra = smoothstep(0.65, 0.77, spotField);\n      float faculae = smoothstep(0.54, 0.62, spotField) * (1.0 - smoothstep(0.62, 0.70, spotField)) * flareAmt;\n\n      // Rich burnt crimson -> blazing orange -> vivid molten amber-gold (NASA SDO 4K look!)\n      float heat = clamp(smoothstep(0.24, 1.02, gran), 0.0, 1.0) * (1.0 - 0.94 * umbra);\n      float limb = pow(ndv, 0.82);\n      vec3 darkRed = vec3(0.14, 0.010, 0.002);\n      vec3 magma = vec3(0.88, 0.19, 0.015);\n      vec3 gold = vec3(1.48, 0.66, 0.09);\n      vec3 whiteHot = vec3(1.88, 1.24, 0.44);\n      vec3 surf = mix(darkRed, magma, smoothstep(0.0, 0.46, heat));\n      surf = mix(surf, gold, smoothstep(0.42, 0.86, heat));\n      surf = mix(surf, whiteHot, smoothstep(0.84, 1.0, heat) * 0.55);\n      surf *= mix(0.24, 1.12, limb);\n      surf += vec3(1.55, 0.68, 0.12) * faculae * 0.65;\n\n      // Crisp incandescent crimson-orange chromosphere limb glow\n      float rim = pow(max(1.0 - ndv, 0.0), 3.8);\n      surf += vec3(1.65, 0.26, 0.03) * rim * 1.28 * (0.9 + 0.18 * u_audioBass);\n      col = surf;\n    }\n  }\n\n  // Smooth zero-stipple coronal halo & silky plasma flux arches tightly bounded to corona shell!\n  float cR = starR + 2.15;\n  float discC = b * b - (dot(ro, ro) - cR * cR);\n  vec3 accum = vec3(0.0);\n  if (discC > 0.0) {\n    float sqC = sqrt(discC);\n    float t0 = max(0.0, -b - sqC);\n    float t1 = min(hit ? tHit : 1e6, -b + sqC);\n    if (t1 > t0) {\n      int steps = (u_quality == 0) ? 28 : (u_quality == 1) ? 38 : 48;\n      float dt = (t1 - t0) / float(steps);\n      for (int i = 0; i < 48; i++) {\n        if (i >= steps) break;\n        float dRay = t0 + (float(i) + 0.5) * dt;\n        vec3 p = ro + rd * dRay;\n        float r = length(p);\n        float h = max(r - starR, 0.0);\n        vec3 n = p / max(r, 0.01);\n        n.xz = rot2(t * 0.05) * n.xz;\n        float cn = fbm3Fast(n * 3.8 + vec3(t * 0.14, -t * 0.10, r * 0.7));\n        float rayBurst = exp(-h * 2.25) * (0.14 + 0.92 * cn * cn);\n        vec3 cCol = mix(vec3(1.32, 0.22, 0.03), vec3(1.42, 0.64, 0.14), exp(-h * 2.4));\n        accum += cCol * rayBurst * coronaAmt * dt * 0.20;\n\n        if (h < 1.85) {\n          float ang = atan(p.z, p.x) - t * 0.06;\n          for (int k = 0; k < 5; k++) {\n            float fk = float(k);\n            float baseAng = fk * 1.256 + 0.35 + sin(fk * 2.3 + u_seed) * 0.32;\n            float dAng = atan(sin(ang - baseAng), cos(ang - baseAng));\n            float archH = max(0.0, 1.44 * (1.0 - pow(dAng / 0.48, 2.0)));\n            float lat = p.y - sin(fk * 1.9 + u_seed) * 0.78;\n            if (archH > 0.02) {\n              float tube = length(vec2(h - archH, lat));\n              if (tube < 0.28) {\n                float flow = 0.62 + 0.38 * sin(dAng * 12.0 - t * 4.5 + fk * 1.7);\n                float lum = exp(-tube * tube * 34.0) * flow * flareAmt;\n                accum += vec3(1.68, 0.56, 0.10) * lum * dt * 0.92;\n              }\n            }\n          }\n        }\n      }\n    }\n  }\n\n  fragColor = vec4(safeColor(col + accum), 1.0);\n}\n",
  "scene_wormhole": "// Scene 6: EINSTEIN-ROSEN — Crystal-Clear Traversable Morris-Thorne Wormhole\n// Zero center pinwheel artifact! Peer directly through the spherical throat into an emerald-magenta\n// alien galaxy featuring a sharp colossal ringed gas giant, framed by a razor Einstein ring.\n\nout vec4 fragColor;\n\nvec3 universeB(vec3 dir, float t) {\n  vec3 d = normalize(dir + vec3(1e-6));\n  vec3 col = vec3(0.010, 0.006, 0.026);\n  float n1 = fbm3Fast(d * 2.6 + vec3(0.0, 0.0, t * 0.025) + u_seed * 1.7);\n  float n2 = fbm3Fast(d * 5.8 + vec3(n1 * 1.35));\n  vec3 nebA = vec3(0.08, 0.88, 0.78);\n  vec3 nebB = vec3(0.95, 0.22, 0.74);\n  vec3 nebC = vec3(1.05, 0.54, 0.18);\n  col += mix(nebA, nebB, smoothstep(0.28, 0.76, n1)) * pow(n1, 1.85) * 0.68;\n  col += nebC * pow(n2, 3.6) * 0.52;\n\n  // Alien bright starfield\n  vec3 sp = d * 190.0;\n  vec3 id = floor(sp);\n  vec3 f = fract(sp) - 0.5;\n  vec3 rnd = hash33(id + 88.2);\n  if (rnd.x > 0.942) {\n    float dd = length(f - (rnd - 0.5) * 0.55);\n    col += mix(nebA, vec3(1.2, 1.1, 0.95), rnd.y) * exp(-dd * dd * 130.0) * 2.4;\n  }\n\n  // Sharp ringed exoplanet cleanly framed inside the wormhole aperture!\n  vec3 pDir = normalize(vec3(-0.02, 0.02, -1.0));\n  vec3 pCenter = pDir * 13.5;\n  float pR = 2.25;\n  float b = dot(pCenter, d);\n  float disc = b * b - (dot(pCenter, pCenter) - pR * pR);\n  float pHitT = 1e6;\n  vec3 pCol = vec3(0.0);\n  if (disc > 0.0 && b > 0.0) {\n    pHitT = b - sqrt(disc);\n    vec3 hit = d * pHitT;\n    vec3 n = normalize(hit - pCenter);\n    float band = 0.5 + 0.5 * sin(n.y * 16.0 + fbm3Fast(n * 4.2) * 2.8);\n    vec3 lDir = normalize(vec3(-0.72, 0.42, 0.55));\n    float diff = max(dot(n, lDir), 0.0);\n    float rim = pow(max(1.0 - max(dot(n, -d), 0.0), 0.0), 3.2);\n    pCol = mix(vec3(0.88, 0.42, 0.18), vec3(0.18, 0.78, 0.92), band) * (0.06 + diff * 1.18);\n    pCol += vec3(0.32, 0.92, 1.22) * rim * 0.85;\n  }\n\n  vec3 rNorm = normalize(vec3(0.24, 0.93, 0.22));\n  float denom = dot(d, rNorm);\n  if (abs(denom) > 1e-4) {\n    float rt = dot(pCenter, rNorm) / denom;\n    if (rt > 0.0 && rt < pHitT) {\n      vec3 rp = d * rt - pCenter;\n      float rr = length(rp);\n      if (rr > 3.7 && rr < 6.8) {\n        float bands = 0.5 + 0.5 * sin(rr * 13.0 + fbm3Fast(rp * 0.9) * 2.2);\n        float gap = smoothstep(5.0, 5.15, rr) * (1.0 - smoothstep(5.45, 5.6, rr));\n        // Real Saturn-style planet shadow cast across the back half of the rings!\n        vec3 sunL = normalize(vec3(-0.72, 0.42, 0.55));\n        float shadowDist = length(cross(d * rt - pCenter, sunL));\n        float inShadow = (dot(d * rt - pCenter, sunL) < 0.0) ? smoothstep(pR * 1.02, pR * 0.88, shadowDist) : 0.0;\n        float rAlpha = smoothstep(3.7, 4.1, rr) * smoothstep(6.8, 6.2, rr) * (1.0 - 0.88 * gap) * (0.35 + 0.65 * bands);\n        vec3 rCol = mix(vec3(0.95, 0.72, 0.44), vec3(0.32, 0.82, 1.05), bands) * mix(1.05, 0.12, inShadow);\n        col = mix(col, rCol, rAlpha * 0.86);\n      }\n    }\n  }\n  if (pHitT < 1e5) col = pCol;\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float throatR = mix(1.65, 2.85, u_paramA);\n  float shear = mix(0.25, 1.4, u_paramB);\n  float transitW = mix(0.45, 1.35, u_paramC);\n\n  float bParam = length(cross(ro, rd));\n  float tClosest = -dot(ro, rd);\n  bool entersThroat = (tClosest > 0.0 && bParam < throatR);\n  float rNorm = bParam / max(throatR, 0.1);\n\n  vec3 col = vec3(0.0);\n  float gridGlow = 0.0;\n\n  if (entersThroat) {\n    // Smooth spherical fisheye window distortion into Universe B (ZERO center singularity!)\n    vec3 closest = ro + rd * tClosest;\n    vec3 radial = closest / max(throatR, 0.1);\n    vec3 exitDir = normalize(rd + radial * (0.48 * rNorm * rNorm));\n\n    col = universeB(exitDir, t);\n\n    // Subtle iridescent lensing shimmer strictly hugging the inner throat rim (rNorm > 0.74)!\n    float rimT = smoothstep(0.74, 1.0, rNorm);\n    float swirl = fbm3Fast(radial * 3.8 + vec3(t * 0.32 * shear, -t * 0.24 * shear, 0.0));\n    vec3 throatTint = mix(vec3(0.32, 0.82, 1.32), vec3(0.88, 0.36, 1.28), swirl);\n    col = mix(col, col * 0.88 + throatTint * (0.45 + 0.65 * swirl) * transitW, rimT * rimT);\n  } else {\n    float bend = (throatR * throatR) / max(bParam * bParam, 0.12) * 1.25;\n    vec3 closest = ro + rd * max(tClosest, 0.0);\n    vec3 towardCenter = -normalize(closest + vec3(1e-6));\n    vec3 bentDir = normalize(rd + towardCenter * clamp(bend, 0.0, 2.2));\n\n    col = deepSpaceSky(bentDir, u_seed + 0.17) * 0.92;\n\n    // Razor-sharp shimmering Einstein ring separating both universes!\n    float ringBand = exp(-pow((rNorm - 1.0) * 24.0, 2.0));\n    float halo = exp(-max(rNorm - 1.0, 0.0) * 5.2);\n    float arcs = 0.5 + 0.5 * fbm3Fast(normalize(closest + vec3(1e-6)) * 3.2 + vec3(t * 0.2 * shear, 0.0, 0.0));\n    vec3 rimCol = mix(vec3(0.45, 0.32, 1.25), vec3(0.22, 0.98, 1.32), arcs);\n\n    col += universeB(reflect(bentDir, towardCenter), t) * ringBand * 0.42;\n    col += rimCol * (ringBand * 1.28 * (0.8 + 0.3 * u_audioHigh) + halo * 0.18 * arcs) * transitW;\n  }\n\n  if (u_showGrid > 0.01) {\n    for (int i = 0; i < 42; i++) {\n      float s = 0.5 + float(i) * 0.55;\n      vec3 p = ro + rd * s;\n      float r = length(p.xz);\n      if (r < 14.0 && r > throatR * 0.92) {\n        float neckY = -throatR * 1.4 * exp(-max(r - throatR, 0.0) * 0.45) - 0.8;\n        float dG = abs(p.y - neckY);\n        if (dG < 0.18) {\n          float gx = abs(fract(p.x * 0.6 + 0.5) - 0.5);\n          float gz = abs(fract(p.z * 0.6 + 0.5) - 0.5);\n          float l = smoothstep(0.045, 0.008, min(gx, gz));\n          gridGlow += l * smoothstep(0.18, 0.02, dG) * smoothstep(14.0, 5.0, r) * 0.32;\n        }\n      }\n    }\n    col += vec3(0.45, 0.72, 1.32) * gridGlow * u_showGrid;\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_oceanus": "// Scene 7: OCEANUS — Deep Twilight Alien Ocean, Sunlit Sculptural Cumulus Clouds,\n// Crisp Twin Suns, & Unmistakable Colossal Ringed Gas Giant Rising Over the Sea.\n\nout vec4 fragColor;\n\n// True Seascape-style sharp-crested Gerstner/Trochoidal ocean waves (wide troughs, razor crests!)\nfloat seaOctave(vec2 uv, float choppy) {\n  uv += noise2(uv) * 2.0 - 1.0;\n  vec2 wv = 1.0 - abs(sin(uv));\n  vec2 swv = abs(cos(uv));\n  wv = mix(wv, swv, wv);\n  return pow(max(1.0 - pow(max(wv.x * wv.y, 0.0), 0.65), 0.0), choppy);\n}\n\n// Fast 2-octave Gerstner march height (4× faster — ZERO D3D11 TDR on Adreno!)\nfloat waveHeightRay(vec2 p, float t, float energy) {\n  float freq = 0.22;\n  float amp = 0.58 * energy;\n  float choppy = 2.4;\n  vec2 uv = p * vec2(0.85, 1.0);\n  float h = 0.0;\n  mat2 octM = mat2(1.6, 1.2, -1.2, 1.6);\n  for (int i = 0; i < 2; i++) {\n    h += seaOctave((uv + t * 0.40) * freq, choppy) * amp * 1.85;\n    uv = octM * uv;\n    freq *= 1.88;\n    amp *= 0.28;\n  }\n  return h * 0.72;\n}\n\n// High-detail 4-octave sharp-crested Gerstner height (evaluated ONLY at final surface hit!)\nfloat waveHeight(vec2 p, float t, float energy) {\n  float freq = 0.22;\n  float amp = 0.58 * energy;\n  float choppy = 2.65;\n  vec2 uv = p * vec2(0.85, 1.0);\n  float h = 0.0;\n  mat2 octM = mat2(1.6, 1.2, -1.2, 1.6);\n  for (int i = 0; i < 4; i++) {\n    float d = seaOctave((uv + t * 0.42) * freq, choppy)\n            + seaOctave((uv - t * 0.34) * freq, choppy);\n    h += d * amp;\n    uv = octM * uv;\n    freq *= 1.88;\n    amp *= 0.28;\n    choppy = mix(choppy, 1.0, 0.22);\n  }\n  return h * 0.72;\n}\n\nvec3 oceanSky(vec3 rd, vec3 sunDir, float t, float cloudDens) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  float elev = max(d.y, 0.0);\n  // Rich deep twilight sapphire zenith -> glowing amber-rose horizon (ZERO whiteout!)\n  vec3 zenith = mix(vec3(0.018, 0.048, 0.145), vec3(0.032, 0.024, 0.115), fract(u_seed * 0.29));\n  vec3 midSky = vec3(0.14, 0.16, 0.34);\n  vec3 horizon = mix(vec3(0.76, 0.32, 0.16), vec3(0.28, 0.48, 0.72), smoothstep(0.06, 0.52, sunDir.y));\n  vec3 sky = mix(horizon, midSky, smoothstep(0.0, 0.22, elev));\n  sky = mix(sky, zenith, smoothstep(0.16, 0.72, elev));\n\n  // Crisp primary golden sun & cool blue companion star\n  float sDot = max(dot(d, sunDir), 0.0);\n  sky += vec3(1.15, 0.62, 0.24) * pow(sDot, 14.0) * 0.28;\n  sky += vec3(2.4, 1.75, 1.15) * smoothstep(0.9978, 0.9994, sDot) * 1.65;\n\n  vec3 sun2 = normalize(vec3(0.56, 0.13, -1.0));\n  float s2 = max(dot(d, sun2), 0.0);\n  sky += vec3(0.42, 0.78, 1.35) * (pow(s2, 32.0) * 0.22 + smoothstep(0.9986, 0.9996, s2) * 1.35);\n\n  // Ringed gas giant cleanly framed between top-left badge and top-right buttons!\n  vec3 gDir = normalize(vec3(-0.08, 0.145, -1.0));\n  vec3 gPos = gDir * 12.0;\n  float gR = 1.48;\n  float b = dot(gPos, d);\n  float disc = b * b - (dot(gPos, gPos) - gR * gR);\n  float hitG = 1e6;\n  if (disc > 0.0 && b > 0.0 && d.y > -0.02) {\n    hitG = b - sqrt(disc);\n    vec3 gp = d * hitG;\n    vec3 gn = normalize(gp - gPos);\n    float band = 0.5 + 0.5 * sin(gn.y * 18.0 + fbm3Fast(gn * 3.4) * 2.4);\n    float lit = max(dot(gn, sunDir), 0.0);\n    float rim = pow(max(1.0 - max(dot(gn, -d), 0.0), 0.0), 3.4);\n    vec3 pCol = mix(vec3(0.28, 0.22, 0.40), vec3(0.78, 0.52, 0.32), band) * (0.05 + lit * 0.92);\n    pCol += vec3(0.95, 0.64, 0.42) * rim * lit * 0.55;\n    float edgeAA = smoothstep(0.0, 0.08, disc / (gR * gR));\n    sky = mix(sky, pCol, smoothstep(-0.02, 0.05, d.y) * 0.94 * edgeAA);\n  }\n  vec3 rn = normalize(vec3(0.24, 0.94, 0.22));\n  float dn = dot(d, rn);\n  if (abs(dn) > 1e-4 && d.y > 0.01) {\n    float rt = dot(gPos, rn) / dn;\n    if (rt > 0.0 && rt < hitG) {\n      vec3 rRel = d * rt - gPos;\n      float rr = length(rRel);\n      if (rr > 1.95 && rr < 3.45) {\n        float rb = 0.5 + 0.5 * sin(rr * 22.0);\n        float cassini = 1.0 - 0.86 * smoothstep(2.68, 2.75, rr) * (1.0 - smoothstep(2.86, 2.94, rr));\n        // Real planet shadow cast across back half of the rings!\n        float sDist = length(cross(rRel, sunDir));\n        float inShadow = (dot(rRel, sunDir) < 0.0) ? smoothstep(gR * 1.03, gR * 0.88, sDist) : 0.0;\n        float a = smoothstep(1.95, 2.15, rr) * smoothstep(3.45, 3.15, rr) * (0.28 + 0.58 * rb) * cassini;\n        vec3 rCol = mix(horizon, vec3(0.95, 0.78, 0.62), 0.45) * mix(1.0, 0.14, inShadow);\n        sky = mix(sky, rCol, a * 0.62 * smoothstep(0.01, 0.09, d.y));\n      }\n    }\n  }\n\n  // Dramatic sunlit cumulus clouds (dark slate undersides + glowing golden-peach rims!)\n  if (d.y > 0.02) {\n    float planeT = 2.6 / d.y;\n    vec2 cuv = d.xz * planeT * 0.20 + vec2(t * 0.032, -t * 0.016);\n    float c1 = fbm2(cuv);\n    float c2 = fbm2(cuv * 2.5 + vec2(1.7, -t * 0.02));\n    float cov = smoothstep(mix(0.70, 0.32, cloudDens), 0.92, c1 * 0.72 + c2 * 0.40);\n    float rimLit = smoothstep(0.25, 0.95, sDot) * 0.8 + 0.2;\n    vec3 cDark = vec3(0.055, 0.068, 0.145);\n    vec3 cBright = mix(vec3(0.92, 0.48, 0.24), vec3(0.88, 0.74, 0.62), clamp(sunDir.y * 2.0, 0.0, 1.0));\n    vec3 cCol = mix(cDark, cBright, smoothstep(0.25, 0.88, c2 * rimLit + 0.2 * sDot));\n    float fade = smoothstep(0.02, 0.18, d.y) * exp(-planeT * 0.048);\n    sky = mix(sky, cCol, cov * fade * 0.86);\n  }\n  return sky;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float energy = mix(0.35, 1.5, u_paramA);\n  float sunElev = mix(0.065, 0.38, u_paramB);\n  float cloudDens = clamp(u_paramC, 0.15, 0.92);\n\n  vec3 ro = vec3(u_camPos.x * 0.3, max(1.6 + u_camPos.y * 0.32, 1.15), u_camPos.z * 0.3 - t * 0.45);\n  vec3 rd = getCameraRay(ndc);\n  vec3 sunDir = normalize(vec3(0.36, sunElev, -1.0));\n\n  vec3 col = oceanSky(rd, sunDir, t, cloudDens);\n\n  if (rd.y < 0.04) {\n    int steps = (u_quality == 0) ? 34 : (u_quality == 1) ? 44 : 56;\n    float dist = 0.0;\n    bool hit = false;\n    vec3 p = ro;\n    for (int i = 0; i < 58; i++) {\n      if (i >= steps) break;\n      p = ro + rd * dist;\n      float h = waveHeightRay(p.xz, t, energy);\n      float diff = p.y - h;\n      if (diff < 0.03 * (1.0 + dist * 0.06)) { hit = true; break; }\n      dist += max(diff * 0.62, 0.11 + dist * 0.032);\n      if (dist > 82.0) break;\n    }\n\n    if (hit) {\n      float e = 0.06 + dist * 0.008;\n      float h0 = waveHeight(p.xz, t, energy);\n      float hx = waveHeight(p.xz + vec2(e, 0.0), t, energy);\n      float hz = waveHeight(p.xz + vec2(0.0, e), t, energy);\n      vec3 n = normalize(vec3(h0 - hx, e * 1.45, h0 - hz));\n      // Fine capillary micro-ripples so sunlight sparkles crisply across wave facets!\n      float cap1 = noise2(p.xz * 4.8 + vec2(t * 0.9, -t * 0.5)) - 0.5;\n      float cap2 = noise2(p.xz * 9.2 - vec2(t * 0.6, t * 0.8)) - 0.5;\n      n = normalize(n + vec3((cap1 * 0.08 + cap2 * 0.04) * exp(-dist * 0.03), 0.0, (cap2 * 0.08 - cap1 * 0.04) * exp(-dist * 0.03)));\n\n      float ndv = clamp(dot(n, -rd), 0.0, 1.0);\n      float fres = 0.02 + 0.98 * pow(max(1.0 - ndv, 0.0), 4.6);\n      vec3 refl = reflect(rd, n);\n      refl.y = abs(refl.y) + 0.015; // true wave reflection (fixes vertical barcode smear!)\n      vec3 skyRefl = oceanSky(refl, sunDir, t, cloudDens);\n\n      // Beer-Lambert deep indigo water + backlit turquoise subsurface scatter + crest seafoam!\n      vec3 deepSea = vec3(0.003, 0.016, 0.046);\n      float crest = smoothstep(0.24 * energy, 0.66 * energy, h0);\n      vec3 sss = vec3(0.018, 0.28, 0.38) * pow(max(dot(n, sunDir), 0.0), 2.0) * crest * (0.45 + 0.55 * pow(max(dot(rd, sunDir), 0.0), 2.0));\n      vec3 water = mix(deepSea + sss, skyRefl * 0.82, fres);\n      float foam = smoothstep(0.56 * energy, 0.84 * energy, h0) * smoothstep(0.35, 0.85, noise2(p.xz * 5.2 + t * 0.3));\n      water = mix(water, vec3(0.76, 0.82, 0.88) * (0.35 + 0.65 * max(dot(n, sunDir), 0.0)), foam * 0.55);\n\n      // Crisp Cook-Torrance GGX sun glitter with restrained wave trough sheen\n      water += pbrDirect(n, -rd, sunDir, vec3(2.1, 1.32, 0.70), vec3(0.04), 0.0, 0.14) * 1.15;\n\n      float fog = 1.0 - exp(-dist * 0.024);\n      col = mix(water, oceanSky(vec3(rd.x, 0.02, rd.z), sunDir, t, cloudDens), fog);\n    }\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_carina": "// Scene 8: CARINA PILLARS — Volumetric Emission Nebula & Protostar Nursery\n// Sculpted volumetric dust pillars with ionization rims, internal newborn O-stars,\n// bipolar Herbig-Haro protostellar jets, and multi-layered backlit scattering.\n\nout vec4 fragColor;\n\nfloat pillarDensity(vec3 p, float t, float densScale) {\n  // Three towering sculpted Pillars of Creation columns rising from below\n  float h = p.y;\n  float col0 = length(p.xz - vec2(sin(h * 0.35) * 0.9, cos(h * 0.28) * 0.4)) - mix(2.35, 0.72, smoothstep(-5.5, 3.8, h));\n  float col1 = length(p.xz - vec2(-3.8 + cos(h * 0.3) * 0.7, -1.6 + sin(h * 0.25) * 0.5)) - mix(1.95, 0.58, smoothstep(-5.5, 2.4, h));\n  float col2 = length(p.xz - vec2(3.6 + sin(h * 0.4) * 0.6, -2.1 - cos(h * 0.2) * 0.6)) - mix(2.05, 0.65, smoothstep(-5.5, 2.9, h));\n\n  float base = min(min(col0, col1), col2);\n  // Billowing turbulent erosion noise\n  vec3 q = p * 0.62 + vec3(0.0, -t * 0.035, u_seed * 0.5);\n  float warp = fbm3Fast(q * 0.85);\n  float eroded = fbm3Fast(q * 1.45 + vec3(warp * 1.65));\n  float dens = smoothstep(0.95, -1.15, base + (eroded - 0.48) * 2.85);\n  // Taper cleanly near tops\n  dens *= smoothstep(4.6, 2.8, h) * smoothstep(-7.5, -4.5, h);\n  return max(dens * densScale, 0.0);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float densScale = mix(0.65, 1.85, u_paramA);\n  float starPower = mix(0.55, 1.65, u_paramB);\n  float ionGlow = mix(0.4, 1.5, u_paramC);\n\n  vec3 ionCyan = mix(vec3(0.24, 0.88, 1.25), vec3(0.32, 1.15, 0.92), fract(u_seed * 0.41));\n  vec3 hAlpha  = mix(vec3(1.22, 0.44, 0.26), vec3(1.18, 0.36, 0.72), fract(u_seed * 0.67));\n  vec3 oStar   = vec3(0.92, 1.08, 1.55);\n\n  vec3 bg = deepSpaceSky(rd, u_seed + 0.83) * 1.15;\n  // Distant glowing O-star cluster illuminating pillars from above-right\n  vec3 lightDir = normalize(vec3(0.42, 0.68, -0.58));\n  float sunD = max(dot(rd, lightDir), 0.0);\n  bg += ionCyan * pow(sunD, 5.0) * 0.42 + oStar * pow(sunD, 64.0) * 1.8;\n\n  // Embedded newborn protostars glowing inside pillar tips\n  vec3 sA = vec3(sin(3.0 * 0.35) * 0.9, 3.1, cos(3.0 * 0.28) * 0.4);\n  vec3 sB = vec3(-3.8 + cos(1.9 * 0.3) * 0.7, 1.9, -1.6 + sin(1.9 * 0.25) * 0.5);\n  vec3 sC = vec3(3.6 + sin(2.4 * 0.4) * 0.6, 2.35, -2.1);\n\n  int steps = (u_quality == 0) ? 36 : (u_quality == 1) ? 48 : (u_quality == 2) ? 62 : 84;\n  float maxD = 26.0;\n  float dt = maxD / float(steps);\n  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.65; // static fine dither eliminates dancing grain!\n  float dist = 1.2 + dt * (0.5 + jitter);\n\n  vec3 accum = vec3(0.0);\n  float trans = 1.0;\n\n  for (int i = 0; i < 100; i++) {\n    if (i >= steps || trans < 0.025) break;\n    vec3 p = ro + rd * dist;\n\n    float d = pillarDensity(p, t, densScale);\n    if (d > 0.008) {\n      // Single directional shadow tap toward illuminating star cluster for dramatic silver-lined ridges!\n      float dLight = pillarDensity(p + lightDir * 1.05, t, densScale);\n      float selfShadow = exp(-dLight * 2.25);\n      float rim = smoothstep(0.55, 0.06, d) * selfShadow;\n\n      // Deep brooding mahogany/indigo dust cores with crisp golden-amber & ionized cyan silver-linings!\n      vec3 coreCol = mix(vec3(0.09, 0.035, 0.032), hAlpha * 0.22, smoothstep(0.95, 0.15, d));\n      vec3 litCol = coreCol + mix(hAlpha * 0.62, ionCyan * 0.72, smoothstep(-1.5, 3.2, p.y)) * selfShadow;\n      litCol += vec3(1.25, 0.78, 0.36) * rim * ionGlow * 0.92;\n\n      float lA = exp(-length(p - sA) * 1.15);\n      float lB = exp(-length(p - sB) * 1.35);\n      float lC = exp(-length(p - sC) * 1.30);\n      litCol += (oStar * lA + vec3(1.25, 0.58, 0.22) * lB + ionCyan * lC) * starPower * 0.85;\n\n      float sigma = d * 1.25;\n      accum += trans * litCol * sigma * dt;\n      trans *= exp(-sigma * dt * 1.45);\n    }\n\n    // Luminous halo & bipolar Herbig-Haro jet erupting from top pillar tip (tightly calibrated!)\n    float gA = exp(-length(p - sA) * 2.6);\n    float gB = exp(-length(p - sB) * 3.0);\n    float gC = exp(-length(p - sC) * 2.9);\n    accum += trans * (oStar * gA + hAlpha * gB + ionCyan * gC) * starPower * dt * 0.24 * (0.85 + 0.25 * u_audioHigh);\n\n    vec3 jetQ = p - sA;\n    float jetAxis = dot(jetQ, normalize(vec3(0.32, 0.92, -0.22)));\n    float jetPerp = length(jetQ - normalize(vec3(0.32, 0.92, -0.22)) * jetAxis);\n    float jetMask = exp(-jetPerp * jetPerp / pow(0.05 + abs(jetAxis) * 0.038, 2.0)) * exp(-abs(jetAxis) * 0.36);\n    accum += trans * mix(ionCyan, vec3(1.2, 1.1, 1.45), 0.4) * jetMask * dt * 0.38 * starPower;\n\n    dist += dt;\n  }\n\n  vec3 col = accum + trans * bg;\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_orrery": "// Scene 9: CHRONOS ORRERY — v10 Raytraced Museum-Grade Horology Edition\n// Real analytical environment-map metallic reflections on antique gold/brass gears & brushed obsidian steel,\n// jewel-like specular ruby/sapphire/emerald worlds, & blazing crystalline sun core!\n\nout vec4 fragColor;\n\nfloat sdGearRing(vec3 p, float R, float thickness, float width, float teeth, float rotAngle) {\n  float ang = atan(p.z, p.x) + rotAngle;\n  float tooth = 0.062 * smoothstep(-0.42, 0.42, sin(ang * teeth));\n  float rad = length(p.xz) - R;\n  vec2 q = vec2(abs(rad) - width * 0.5 - tooth * 0.5, abs(p.y) - thickness * 0.5);\n  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.024;\n}\n\nvec2 mapOrrery(vec3 p, float t, float speed, float tilt) {\n  vec2 res = vec2(length(p) - 0.68 - 0.03 * sin(t * 4.0), 2.0);\n\n  vec3 p1 = p; p1.xy = rot2(tilt * 0.7 + t * 0.22 * speed) * p1.xy; p1.yz = rot2(0.32) * p1.yz;\n  float r1 = sdGearRing(p1, 2.2, 0.14, 0.18, 24.0, t * 0.35 * speed);\n  if (r1 < res.x) res = vec2(r1, 0.0);\n\n  vec3 p2 = p; p2.yz = rot2(-0.58 + t * 0.18 * speed) * p2.yz; p2.xz = rot2(t * 0.28 * speed) * p2.xz;\n  float r2 = sdGearRing(p2, 3.05, 0.16, 0.22, 36.0, -t * 0.24 * speed);\n  if (r2 < res.x) res = vec2(r2, 0.0);\n\n  vec3 p3 = p; p3.xy = rot2(0.45 - t * 0.10 * speed) * p3.xy;\n  float r3 = sdGearRing(p3, 4.15, 0.18, 0.26, 48.0, t * 0.15 * speed);\n  if (r3 < res.x) res = vec2(r3, 1.0);\n\n  vec3 p4 = p; p4.yz = rot2(1.18) * p4.yz;\n  float r4 = sdTorus(p4, vec2(4.75, 0.095));\n  if (r4 < res.x) res = vec2(r4, 0.0);\n\n  float dAxle = max(length(p.xz) - 0.075, abs(p.y) - 4.78);\n  if (dAxle < res.x) res = vec2(dAxle, 1.0);\n\n  vec3 w1 = vec3(cos(t * 1.15 * speed) * 1.55, sin(t * 1.15 * speed) * 0.22, sin(t * 1.15 * speed) * 1.55);\n  float dw1 = length(p - w1) - 0.24;\n  if (dw1 < res.x) res = vec2(dw1, 3.0);\n\n  vec3 w2 = vec3(cos(-t * 0.72 * speed + 1.8) * 2.62, sin(t * 0.5) * 0.45, sin(-t * 0.72 * speed + 1.8) * 2.62);\n  float dw2 = length(p - w2) - 0.34;\n  if (dw2 < res.x) res = vec2(dw2, 4.0);\n\n  vec3 w3 = vec3(cos(t * 0.44 * speed + 4.1) * 3.62, -0.35 + cos(t * 0.35) * 0.25, sin(t * 0.44 * speed + 4.1) * 3.62);\n  float dw3 = length(p - w3) - 0.30;\n  float dw3Ring = max(abs(length((p - w3).xz) - 0.56) - 0.048, abs((p - w3).y) - 0.02);\n  if (dw3 < res.x) res = vec2(dw3, 5.0);\n  if (dw3Ring < res.x) res = vec2(dw3Ring, 0.0);\n\n  float dTracks = min(min(sdTorus(p, vec2(1.55, 0.024)), sdTorus(p, vec2(2.62, 0.026))), sdTorus(p, vec2(3.62, 0.028)));\n  if (dTracks < res.x) res = vec2(dTracks, 0.0);\n  return res;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n  float speed = mix(0.25, 1.85, u_paramA);\n  float brassHeat = mix(0.75, 1.35, u_paramB);\n  float tilt = mix(0.0, 1.2, u_paramC);\n\n  vec3 bg = mix(vec3(0.002, 0.003, 0.008), vec3(0.010, 0.008, 0.020), smoothstep(-0.6, 0.7, rd.y));\n  bg += deepSpaceSky(rd, u_seed + 0.51) * 0.45;\n  // Soft warm golden central corona behind the crystalline sun core\n  float bC = length(cross(ro, rd));\n  bg += vec3(1.15, 0.68, 0.22) * exp(-bC * 1.15) * 0.22;\n\n  int maxSteps = (u_quality == 0) ? 54 : (u_quality == 1) ? 74 : 96;\n  float dist = 0.0, matId = 0.0;\n  bool hit = false;\n  vec3 p = ro, glow = vec3(0.0);\n\n  for (int i = 0; i < 100; i++) {\n    if (i >= maxSteps) break;\n    p = ro + rd * dist;\n    vec2 m = mapOrrery(p, t, speed, tilt);\n    glow += vec3(1.45, 0.84, 0.28) * exp(-length(p) * 2.2) * 0.014 * (0.9 + 0.2 * u_audioBass);\n    if (m.x < 0.004 * (1.0 + dist * 0.045)) { hit = true; matId = m.y; break; }\n    dist += max(m.x * 0.86, 0.012);\n    if (dist > 26.0) break;\n  }\n\n  vec3 col = bg;\n  if (hit) {\n    float e = 0.006;\n    float d0 = mapOrrery(p, t, speed, tilt).x;\n    vec3 n = normalize(vec3(\n      mapOrrery(p + vec3(e,0.0,0.0), t, speed, tilt).x - d0,\n      mapOrrery(p + vec3(0.0,e,0.0), t, speed, tilt).x - d0,\n      mapOrrery(p + vec3(0.0,0.0,e), t, speed, tilt).x - d0\n    ) + vec3(1e-6));\n\n    // 4-tap AO carves crisp recessed shadow into brass gear teeth & gimbal joints\n    float ao = 0.0, wAO = 1.0;\n    for (int j = 1; j <= 4; j++) {\n      float h = 0.065 * float(j);\n      ao += (h - mapOrrery(p + n * h, t, speed, tilt).x) * wAO;\n      wAO *= 0.62;\n    }\n    ao = clamp(1.0 - ao * 2.1, 0.16, 1.0);\n\n    vec3 lSun = normalize(-p + vec3(1e-6));\n    float d2 = max(dot(p, p), 0.75);\n    vec3 sunCol = vec3(4.8, 2.9, 1.25) / d2;\n    vec3 lKey = normalize(vec3(0.62, 0.74, 0.42));\n    float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);\n    vec3 env = envReflection(reflect(rd, n), vec3(1.55, 1.08, 0.50), vec3(0.38, 0.76, 1.35));\n\n    if (matId == 2.0) {\n      float pulse = 0.80 + 0.20 * ridgedFbm3(n * 5.6 + vec3(t * 0.9));\n      col = vec3(2.25, 1.28, 0.38) * pulse + vec3(1.5, 0.48, 0.12) * fres * 1.4;\n    } else if (matId == 0.0) {\n      // Tourbillon PBR brushed antique gold/brass!\n      float engrave = 0.78 + 0.22 * sin(atan(p.z, p.x) * 72.0 + p.y * 18.0);\n      vec3 brass = vec3(0.94, 0.66, 0.26) * brassHeat * engrave;\n      float rough = mix(0.18, 0.34, noise2(vec2(atan(p.z, p.x) * 18.0, p.y * 20.0)));\n      col = pbrDirect(n, -rd, lSun, sunCol * 2.1, brass, 0.96, rough) * ao;\n      col += pbrDirect(n, -rd, lKey, vec3(1.2, 1.3, 1.5), brass, 0.96, rough) * ao;\n      col += pbrIBL(n, -rd, brass, 0.96, rough, env * 0.86, vec3(0.03), ao);\n    } else if (matId == 1.0) {\n      // Brushed blued gunmetal steel outer frame\n      vec3 steel = vec3(0.26, 0.32, 0.44);\n      float rough = 0.28;\n      col = pbrDirect(n, -rd, lSun, sunCol * 1.8, steel, 0.92, rough) * ao;\n      col += pbrDirect(n, -rd, lKey, vec3(1.1, 1.25, 1.5), steel, 0.92, rough) * ao;\n      col += pbrIBL(n, -rd, steel, 0.92, rough, env * 0.78, vec3(0.02), ao);\n    } else {\n      // Textured miniature marble/banded gemstone worlds (NOT flat plastic spheres!)\n      float swirl = fbm3Fast(p * 4.5 + vec3(matId * 3.1));\n      vec3 gem = (matId == 3.0) ? mix(vec3(0.06, 0.32, 0.95), vec3(0.32, 0.78, 1.35), swirl)\n               : (matId == 4.0) ? mix(vec3(0.82, 0.16, 0.24), vec3(1.25, 0.58, 0.32), swirl)\n               : mix(vec3(0.06, 0.58, 0.42), vec3(0.32, 1.15, 0.78), swirl);\n      col = pbrDirect(n, -rd, lSun, sunCol * 2.2, gem, 0.08, 0.14) * ao;\n      col += pbrIBL(n, -rd, gem, 0.12, 0.12, env * 0.68, gem * 0.10, ao);\n    }\n    col = mix(col, bg, 1.0 - exp(-dist * 0.022));\n  }\n\n  fragColor = vec4(safeColor(col + glow), 1.0);\n}\n",
  "scene_ringworld": "// Scene 10: EVENT RING — Colossal Halo-Style Curved Orbital Ringworld\n// Fly above a monumental curved megastructure rising all the way up and arching overhead:\n// continents, azure oceans, swirling clouds, mountain ridges, day-night terminator, & central hub star!\n\nout vec4 fragColor;\n\nvec3 ringSurfaceColor(vec2 uv, float t, float cloudAmt, float seedOff) {\n  // uv.x = around ring circumference [0..TAU], uv.y = across ring width [-1..1]\n  float edge = abs(uv.y);\n  if (edge > 1.0) return vec3(0.0);\n\n  vec2 p = vec2(uv.x * 4.5, uv.y * 3.8 + seedOff * 2.1);\n  float cont = fbm2(p);\n  float detail = fbm2(p * 3.4 + vec2(4.2, 1.7));\n  float elev = cont * 0.72 + detail * 0.34;\n\n  // Deep turquoise ocean -> sandy coast -> emerald forest -> alpine peaks\n  vec3 ocean = mix(vec3(0.015, 0.085, 0.24), vec3(0.03, 0.24, 0.44), smoothstep(0.2, 0.52, elev));\n  vec3 land = mix(vec3(0.08, 0.30, 0.14), vec3(0.32, 0.36, 0.20), smoothstep(0.55, 0.74, elev));\n  land = mix(land, vec3(0.68, 0.66, 0.64), smoothstep(0.76, 0.90, elev));\n  vec3 col = mix(ocean, land, smoothstep(0.49, 0.53, elev));\n\n  // Subtle glittering twilight megacity clusters along coasts\n  float coast = smoothstep(0.47, 0.52, elev) * (1.0 - smoothstep(0.52, 0.58, elev));\n  float city = pow(max(noise2(p * 26.0), 0.0), 5.0) * coast;\n  col += vec3(1.15, 0.78, 0.34) * city * 0.95;\n\n  // Swirling atmospheric cloud ribbons\n  float cloud = smoothstep(mix(0.72, 0.38, cloudAmt), 0.90, fbm2(p * 1.45 + vec2(t * 0.08, 0.0)));\n  col = mix(col, vec3(0.86, 0.90, 0.96), cloud * 0.72);\n\n  // Gleaming metallic rim retaining walls bordering the atmosphere\n  float rim = smoothstep(0.88, 0.97, edge);\n  col = mix(col, vec3(0.58, 0.66, 0.78), rim);\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float ringSpin = mix(0.04, 0.38, u_paramA);\n  float cloudAmt = clamp(u_paramB, 0.1, 0.95);\n  float sunPhase = mix(0.0, TAU, u_paramC) + t * 0.08;\n\n  // Smooth orbit camera nested inside the colossal curved ringworld!\n  float R = 8.2;\n  float W = 1.65;\n  vec3 ro = vec3(u_camPos.x * 0.42, clamp(u_camPos.y * 0.35 - 1.8, -5.8, 3.5), u_camPos.z * 0.42);\n  vec3 rd = getCameraRay(ndc);\n\n  vec3 col = deepSpaceSky(rd, u_seed + 0.29) * 0.95;\n\n  // Radiant hub star hovering near center of the ringworld\n  vec3 sunPos = vec3(cos(sunPhase) * 2.1, 0.55 + sin(sunPhase * 0.5) * 0.4, sin(sunPhase) * 2.1);\n  vec3 toSun = normalize(sunPos - ro);\n  float sDot = max(dot(rd, toSun), 0.0);\n  col += vec3(1.15, 0.88, 0.54) * pow(sDot, 16.0) * 0.35;\n  col += vec3(2.2, 1.85, 1.35) * smoothstep(0.996, 0.999, sDot) * 1.9;\n\n  // Analytical ray-cylinder intersection (axis along Z, radius R, half-width W)\n  float a = rd.x * rd.x + rd.y * rd.y;\n  float b = 2.0 * (ro.x * rd.x + ro.y * rd.y);\n  float c = ro.x * ro.x + ro.y * ro.y - R * R;\n  float disc = b * b - 4.0 * a * c;\n\n  float tBest = 1e6;\n  bool hitInner = false;\n  bool hitOuter = false;\n  vec3 hitP = vec3(0.0);\n\n  if (disc >= 0.0 && a > 1e-5) {\n    float sq = sqrt(disc);\n    for (int k = 0; k < 2; k++) {\n      float th = (k == 0) ? (-b - sq) / (2.0 * a) : (-b + sq) / (2.0 * a);\n      if (th > 0.08 && th < tBest) {\n        vec3 p = ro + rd * th;\n        if (abs(p.z) <= W) {\n          tBest = th;\n          hitP = p;\n          hitInner = (dot(rd, normalize(vec3(p.x, p.y, 0.0))) > 0.0);\n          hitOuter = !hitInner;\n        }\n      }\n    }\n  }\n\n  // Thin atmospheric halo around outer ring edge\n  if (!hitInner && !hitOuter) {\n    // Check slightly larger radius for crisp turquoise sky-band glow along arch silhouette!\n    float cAtm = ro.x * ro.x + ro.y * ro.y - (R + 0.32) * (R + 0.32);\n    float dAtm = b * b - 4.0 * a * cAtm;\n    if (dAtm > 0.0 && a > 1e-5) {\n      float ta = (-b + sqrt(dAtm)) / (2.0 * a);\n      if (ta > 0.08) {\n        vec3 ap = ro + rd * ta;\n        if (abs(ap.z) < W * 1.12) {\n          col += vec3(0.24, 0.68, 1.15) * 0.16;\n        }\n      }\n    }\n  }\n\n  if (hitInner || hitOuter) {\n    vec3 n = normalize(vec3(hitP.x, hitP.y, 0.0));\n    if (hitInner) n = -n;\n    vec3 lDir = normalize(sunPos - hitP);\n    float ndl = max(dot(n, lDir), 0.0);\n    float ang = atan(hitP.y, hitP.x) + t * ringSpin;\n    float v = hitP.z / W;\n\n    if (hitInner) {\n      vec3 surf = ringSurfaceColor(vec2(ang, v), t, cloudAmt, u_seed);\n      // Warm atmospheric Fresnel sky glow wrapping the curving world upward!\n      float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 2.8);\n      // Night-side city illumination + vivid sunlit oceans\n      float day = smoothstep(-0.08, 0.25, dot(n, lDir));\n      vec3 nightGlow = vec3(0.06, 0.12, 0.22) * 0.28 + surf * 0.09;\n      col = mix(nightGlow, surf * (0.14 + ndl * 1.18), day);\n      col += vec3(0.28, 0.72, 1.18) * fres * (0.25 + 0.65 * day);\n      // Specular glint on ringworld oceans\n      vec3 halfV = normalize(lDir - rd);\n      float spec = pow(max(dot(n, halfV), 0.0), 48.0) * day;\n      col += vec3(1.15, 0.92, 0.65) * spec * 0.42;\n    } else {\n      // Exterior ribbed megastructure titanium hull armor with glowing docking strips!\n      float rib = 0.55 + 0.45 * sin(ang * 48.0);\n      float panel = step(0.84, fract(v * 9.0));\n      float litWin = step(0.76, hash12(floor(vec2(ang * 55.0, v * 28.0))));\n      col = vec3(0.11, 0.14, 0.20) * rib * (0.16 + ndl * 0.95);\n      col += vec3(0.32, 0.85, 1.25) * (panel * 0.35 + litWin * 0.55);\n    }\n\n    // Crisp illuminated twin metallic shadow-square structural struts flanking hub star\n    float fog = 1.0 - exp(-tBest * 0.018);\n    col = mix(col, vec3(0.04, 0.10, 0.22), fog * 0.35);\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_tesseract": "// Scene 11: TESSERACT — True 4D Rotating Hypercube & Infinite Interstellar Golden Memory Atrium\n// Projects all 16 vertices & 32 edges of a 4D hypercube (XW/YW/ZW plane rotations) directly in 3D,\n// suspended inside a towering volumetric amber-lit infinite dimensional lattice!\n\nout vec4 fragColor;\n\nfloat sdSeg(vec3 p, vec3 a, vec3 b) {\n  vec3 pa = p - a, ba = b - a;\n  float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);\n  return length(pa - ba * h);\n}\n\nvec3 project4D(vec4 v, float aXW, float aYW, float aZW) {\n  // Rotate in XW plane\n  float c = cos(aXW), s = sin(aXW);\n  v.xw = mat2(c, -s, s, c) * v.xw;\n  // Rotate in YW plane\n  c = cos(aYW); s = sin(aYW);\n  v.yw = mat2(c, -s, s, c) * v.yw;\n  // Rotate in ZW plane\n  c = cos(aZW); s = sin(aZW);\n  v.zw = mat2(c, -s, s, c) * v.zw;\n\n  // Perspective projection from 4D -> 3D (eye at w = 3.2)\n  float wDist = 3.1;\n  float scale = 2.65 / max(wDist - v.w, 0.45);\n  return v.xyz * scale;\n}\n\nfloat evalAtrium(vec3 p, float t, float dens) {\n  // Infinite repeating golden Interstellar bookcase/memory-thread lattice surrounding the hypercube!\n  vec3 q = p;\n  float cell = 4.6;\n  vec3 g = mod(q + cell * 0.5, cell) - cell * 0.5;\n  // Keep central viewing chamber hollow so the 4D hypercube commands the frame!\n  float coreCut = length(p) - 4.3;\n  float px = max(abs(g.y) - 0.045, abs(g.z) - 0.045);\n  float py = max(abs(g.x) - 0.045, abs(g.z) - 0.045);\n  float pz = max(abs(g.x) - 0.045, abs(g.y) - 0.045);\n  float lat = min(min(px, py), pz);\n  return max(lat, -coreCut * dens);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float rotSpd = mix(0.18, 1.15, u_paramA);\n  float beamAmt = mix(0.35, 1.45, u_paramB);\n  float latticeOn = mix(0.55, 1.0, u_paramC);\n\n  float aXW = t * 0.45 * rotSpd;\n  float aYW = t * 0.31 * rotSpd + 0.6;\n  float aZW = t * 0.23 * rotSpd + 1.2;\n\n  // Precompute all 16 projected hypercube vertices once per pixel\n  vec3 vtx[16];\n  for (int i = 0; i < 16; i++) {\n    vec4 v4 = vec4(\n      (i & 1) != 0 ? 1.0 : -1.0,\n      (i & 2) != 0 ? 1.0 : -1.0,\n      (i & 4) != 0 ? 1.0 : -1.0,\n      (i & 8) != 0 ? 1.0 : -1.0\n    );\n    vtx[i] = project4D(v4, aXW, aYW, aZW);\n  }\n\n  vec3 gold = mix(vec3(1.25, 0.80, 0.28), vec3(0.45, 0.92, 1.32), fract(u_seed * 0.37));\n  vec3 cyan = mix(vec3(0.24, 0.88, 1.32), vec3(1.18, 0.42, 0.86), fract(u_seed * 0.63));\n  vec3 bg = vec3(0.012, 0.008, 0.006);\n\n  // Subtle volumetric amber background gradient (warm cathedral bulk space!)\n  bg += gold * exp(-abs(rd.y) * 4.5) * 0.08 * beamAmt;\n  bg += deepSpaceSky(rd, u_seed + 0.57) * 0.16;\n\n  vec3 col = bg;\n\n  // Analytical distance accumulation over ALL 32 exact 4D edges (razor sharp, zero aliasing!)\n  vec3 glow = vec3(0.0);\n  int steps = (u_quality == 0) ? 44 : (u_quality == 1) ? 58 : (u_quality == 2) ? 74 : 96;\n  float maxD = 22.0;\n  float dt = maxD / float(steps);\n  float dist = 0.4;\n  bool hitLat = false;\n  vec3 latP = ro;\n\n  // Check ray-to-edge closest approach directly (analytic 32 edges — blazing fast!)\n  for (int i = 0; i < 16; i++) {\n    for (int bit = 0; bit < 4; bit++) {\n      int j = i | (1 << bit);\n      if (j <= i) continue;\n      vec3 A = vtx[i];\n      vec3 B = vtx[j];\n      vec3 AB = B - A;\n      float lenAB = length(AB);\n      vec3 uAB = AB / max(lenAB, 1e-4);\n      vec3 w0 = ro - A;\n      float b = dot(rd, uAB);\n      float denom = max(1.0 - b * b, 1e-4);\n      float d = dot(rd, w0);\n      float e = dot(uAB, w0);\n      float s = max((b * e - d) / denom, 0.0);\n      float u = clamp((e - b * d) / denom, 0.0, lenAB);\n      vec3 pR = ro + rd * s;\n      vec3 pE = A + uAB * u;\n      float dEdge = length(pR - pE);\n      if (dEdge < 0.42) {\n        float core = exp(-dEdge * dEdge * 135.0);\n        float halo = exp(-dEdge * 16.0) * 0.20;\n        // Inner W-edges glow brilliant cyan; outer XYZ-edges gleam molten gold!\n        vec3 eCol = (bit == 3) ? cyan : gold;\n        glow += eCol * (core * 1.15 + halo * beamAmt) * exp(-s * 0.045);\n      }\n    }\n  }\n\n  // Soft glowing 16-vertex crystal nodes\n  for (int i = 0; i < 16; i++) {\n    vec3 oc = vtx[i] - ro;\n    float s = dot(oc, rd);\n    if (s > 0.0) {\n      float dn = length(oc - rd * s);\n      if (dn < 0.5) {\n        glow += mix(gold, vec3(1.4, 1.3, 1.1), 0.45) * (exp(-dn * dn * 72.0) * 1.2 + exp(-dn * 11.0) * 0.16);\n      }\n    }\n  }\n\n  // Infinite golden dimensional bookcase / memory lattice enveloping the Tesseract!\n  for (int i = 0; i < 96; i++) {\n    if (i >= steps) break;\n    latP = ro + rd * dist;\n    float d = evalAtrium(latP, t, latticeOn);\n    if (d < 0.015) { hitLat = true; break; }\n    dist += max(d * 0.85, 0.08);\n    if (dist > maxD) break;\n  }\n\n  if (hitLat) {\n    float fog = exp(-dist * 0.11);\n    float pulse = 0.55 + 0.45 * sin(latP.y * 1.8 - t * 2.4 + latP.x * 0.7);\n    col = mix(bg, mix(gold * 0.85, vec3(1.0, 0.62, 0.22), pulse) * (0.45 + 0.65 * pulse), fog);\n  }\n\n  // Delicate center quantum seed aura\n  float bc = length(cross(ro, rd));\n  glow += mix(gold, cyan, 0.5 + 0.5 * sin(t * 0.9)) * exp(-bc * 1.9) * 0.18 * (0.85 + 0.3 * u_audioBass);\n\n  col += glow;\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_kilonova": "// Scene 12: KILONOVA — Crisp Crab-Nebula Rayleigh-Taylor Supernova Remnant\n// Deep dark void between fiery crimson/magenta/cyan filaments, vivid outer forward shock rim,\n// & pulsing sapphire millisecond magnetar gleaming cleanly at the center!\n\nout vec4 fragColor;\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float expansion = mix(0.68, 1.32, u_paramA);\n  float filament = mix(0.55, 1.55, u_paramB);\n  float shockGlow = mix(0.42, 1.35, u_paramC);\n\n  float shellR = (2.85 + 0.65 * sin(t * 0.28)) * expansion;\n  vec3 coreC = vec3(0.28, 0.78, 1.45);\n  vec3 filA  = mix(vec3(1.25, 0.22, 0.18), vec3(1.18, 0.18, 0.72), fract(u_seed * 0.43));\n  vec3 filB  = mix(vec3(0.18, 0.88, 1.15), vec3(1.22, 0.68, 0.18), fract(u_seed * 0.71));\n\n  vec3 col = deepSpaceSky(rd, u_seed + 0.91) * 0.92;\n\n  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : (u_quality == 2) ? 78 : 98;\n  float maxD = 22.0;\n  float dt = maxD / float(steps);\n  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.5;\n  float dist = 1.6 + dt * (0.5 + jitter);\n\n  vec3 accum = vec3(0.0);\n  float trans = 1.0;\n\n  for (int i = 0; i < 100; i++) {\n    if (i >= steps || trans < 0.04) break;\n    vec3 p = ro + rd * dist;\n    float r = length(p);\n\n    if (r < shellR + 2.4) {\n      vec3 n = p / max(r, 0.05);\n      float wob = fbm3Fast(n * 2.6 + vec3(t * 0.08, -t * 0.05, u_seed));\n      float rLocal = shellR * (0.84 + 0.28 * wob);\n      float dShell = abs(r - rLocal);\n\n      if (dShell < 1.15) {\n        // High-contrast razor Rayleigh-Taylor lace webs (dark windows show central magnetar!)\n        float ridge = ridgedFbm3(p * 1.65 - vec3(t * 0.12));\n        float shellEnv = exp(-dShell * dShell * 4.2);\n        float web = smoothstep(0.58, 0.92, ridge) * filament;\n        vec3 sCol = mix(filA, filB, smoothstep(0.28, 0.80, wob));\n        float outerRim = exp(-pow((r - (rLocal + 0.36)) * 6.5, 2.0));\n        vec3 emit = (sCol * web * 0.42 + coreC * outerRim * 0.14 * shockGlow) * shellEnv;\n        float sigma = (web * 0.65 + outerRim * 0.12) * shellEnv;\n        accum += trans * emit * dt * 0.72;\n        trans *= exp(-sigma * dt * 0.95);\n      }\n\n      // Faint inner synchrotron pulsar wind nebula wisps\n      if (r < shellR * 0.72) {\n        float pwn = fbm3Fast(p * 1.3 + vec3(0.0, t * 0.18, 0.0));\n        float glowW = exp(-r * 1.15) * pow(pwn, 2.8) * shockGlow;\n        accum += trans * coreC * glowW * dt * 0.22;\n      }\n    }\n\n    // Crisp pulsing central millisecond magnetar beacon\n    float coreDot = exp(-r * r * 26.0) * (1.2 + 0.4 * sin(t * 6.0));\n    accum += trans * vec3(1.1, 1.35, 1.75) * coreDot * dt * 0.85;\n\n    // Equatorial relativistic debris ring\n    if (abs(p.y) < 0.28 && r > 1.8 && r < shellR * 1.55) {\n      float rn = fbm3Fast(vec3(p.xz * 1.0, t * 0.10));\n      float ring = exp(-p.y * p.y * 28.0) * exp(-abs(r - shellR * 1.12) * 2.2) * smoothstep(0.35, 0.85, rn);\n      accum += trans * mix(filB, vec3(1.15, 0.76, 0.28), 0.45) * ring * dt * 0.36 * shockGlow;\n    }\n\n    dist += dt;\n  }\n\n  col = accum + trans * col;\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_crystal": "// Scene 13: CRYSTALLINE — v11 Bulletproof Translucent Amethyst & Sapphire Geode\n// Zero NaN, zero TDR! Fast polar-folded twin rings of faceted quartz spires, glowing core\n// octahedron prism, & wet obsidian mirror cavern floor reflecting ambient crystal light.\n\nout vec4 fragColor;\n\nfloat sdHexSpire(vec3 p, float h, float r) {\n  float lenXZ = length(p.xz);\n  float ang = (lenXZ > 1e-4) ? atan(p.z, p.x) : 0.0;\n  float sector = TAU / 6.0;\n  float hex = cos(floor(0.5 + ang / sector) * sector - ang) * lenXZ;\n  float taper = clamp((h - p.y) / max(h * 0.34, 0.12), 0.0, 1.0);\n  return max(hex - r * mix(0.02, 1.0, taper), max(-p.y, p.y - h)) - 0.018;\n}\n\nvec2 mapGeode(vec3 p, float t, float spireScale) {\n  vec2 res = vec2(p.y + 2.55, 0.0);\n\n  // Floating rotating core octahedron prism\n  vec3 coreC = vec3(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);\n  vec3 q = p - coreC;\n  q.xz = rot2(t * 0.48) * q.xz;\n  q.xy = rot2(t * 0.28 + 0.35) * q.xy;\n  vec3 aq = abs(q);\n  float dOcta = (aq.x + aq.y + aq.z - 1.08) * 0.577;\n  if (dOcta < res.x) res = vec2(dOcta, 2.0);\n\n  // Primary polar-folded ring of 6 tall inward-tilted quartz spires\n  float rXZ = length(p.xz);\n  float ang = (rXZ > 1e-4) ? atan(p.z, p.x) : 0.0;\n  float sec6 = TAU / 6.0;\n  float id6 = floor(ang / sec6 + 0.5);\n  float a6 = ang - id6 * sec6;\n  vec3 sp1 = vec3(cos(a6) * rXZ - 2.95, p.y + 2.55, sin(a6) * rXZ);\n  sp1.xy = rot2(-0.26) * sp1.xy;\n  float h1 = (3.85 + 0.85 * sin(id6 * 2.1 + u_seed)) * spireScale;\n  float d1 = sdHexSpire(sp1, h1, 0.58);\n  if (d1 < res.x) res = vec2(d1, 1.0 + 0.5 * step(0.5, fract(abs(id6) * 0.5)));\n\n  // Secondary lower outer crown of 6 smaller rose/sapphire crystal shards (offset 30 deg)\n  float ang2 = ang + sec6 * 0.5;\n  float id2 = floor(ang2 / sec6 + 0.5);\n  float a2 = ang2 - id2 * sec6;\n  vec3 sp2 = vec3(cos(a2) * rXZ - 4.35, p.y + 2.55, sin(a2) * rXZ);\n  sp2.xy = rot2(-0.38) * sp2.xy;\n  float h2 = (2.35 + 0.65 * cos(id2 * 1.9 + u_seed * 0.7)) * spireScale;\n  float d2 = sdHexSpire(sp2, h2, 0.44);\n  if (d2 < res.x) res = vec2(d2, 1.5 - 0.5 * step(0.5, fract(abs(id2) * 0.5)));\n\n  return res;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n  float spireScale = mix(0.76, 1.24, u_paramA);\n  float glowAmt = mix(0.58, 1.52, u_paramB);\n  float irid = mix(0.25, 1.25, u_paramC);\n\n  vec3 cAmethyst = mix(vec3(0.76, 0.24, 1.42), vec3(0.24, 0.94, 1.28), fract(u_seed * 0.41));\n  vec3 cSapphire = mix(vec3(0.16, 0.72, 1.48), vec3(1.24, 0.30, 0.78), fract(u_seed * 0.63));\n  vec3 corePos = vec3(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);\n\n  vec3 bg = mix(vec3(0.014, 0.008, 0.032), vec3(0.003, 0.005, 0.016), smoothstep(-0.2, 0.7, rd.y));\n  bg += deepSpaceSky(rd, u_seed + 0.33) * 0.48;\n\n  int maxSteps = (u_quality == 0) ? 44 : (u_quality == 1) ? 58 : 72;\n  float dist = 0.0;\n  float matId = 0.0;\n  bool hit = false;\n  vec3 p = ro;\n  vec3 glow = vec3(0.0);\n\n  for (int i = 0; i < 72; i++) {\n    if (i >= maxSteps) break;\n    p = ro + rd * dist;\n    vec2 m = mapGeode(p, t, spireScale);\n    float dCore = length(p - corePos);\n    glow += mix(cAmethyst, cSapphire, 0.5 + 0.5 * sin(t * 0.9)) * exp(-dCore * 1.55) * 0.026 * glowAmt;\n    if (m.x < 0.014 * (1.0 + dist * 0.04)) {\n      hit = true;\n      matId = m.y;\n      break;\n    }\n    dist += max(m.x * 0.78, 0.035);\n    if (dist > 28.0) break;\n  }\n\n  vec3 col = bg;\n  if (hit) {\n    float e = 0.018;\n    float d0 = mapGeode(p, t, spireScale).x;\n    vec3 n = normalize(vec3(\n      mapGeode(p + vec3(e, 0.0, 0.0), t, spireScale).x - d0,\n      mapGeode(p + vec3(0.0, e, 0.0), t, spireScale).x - d0,\n      mapGeode(p + vec3(0.0, 0.0, e), t, spireScale).x - d0\n    ) + vec3(1e-6));\n\n    // 4-tap hemispheric ambient occlusion grounds crystal bases realistically!\n    float ao = 0.0, wAO = 1.0;\n    for (int j = 1; j <= 4; j++) {\n      float h = 0.10 * float(j);\n      ao += (h - mapGeode(p + n * h, t, spireScale).x) * wAO;\n      wAO *= 0.62;\n    }\n    ao = clamp(1.0 - ao * 1.45, 0.18, 1.0);\n\n    vec3 toCore = corePos - p;\n    float d2Core = max(dot(toCore, toCore), 0.5);\n    vec3 lCore = normalize(toCore + vec3(1e-6));\n    vec3 lKey = normalize(vec3(0.65, 0.72, 0.38));\n    float ndv = clamp(dot(n, -rd), 0.0, 1.0);\n    float fres = pow(max(1.0 - ndv, 0.0), 3.0);\n    vec3 reflDir = reflect(rd, n);\n    vec3 env = envReflection(reflDir, cAmethyst, cSapphire);\n\n    if (matId > 1.8) {\n      vec3 irCol = palette(fres * 1.3 + t * 0.25, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.65, 0.35, 0.08));\n      col = mix(cSapphire, vec3(1.42, 1.32, 1.58), 0.35 + fres * 0.55) * (0.52 + 1.18 * fres) * glowAmt;\n      col += pbrDirect(n, -rd, lKey, vec3(2.8, 2.6, 3.0), cSapphire, 0.2, 0.06) + env * 0.55 + irCol * fres * irid * 0.42;\n    } else if (matId > 0.5) {\n      // Razor-clear faceted jewel quartz (deep saturated amethyst/sapphire, zero blotchy mottling!)\n      vec3 baseC = (matId < 1.25) ? cAmethyst * 0.72 : cSapphire * 0.72;\n      float growth = 0.82 + 0.18 * sin(p.y * 18.0 + dot(p.xz, vec2(1.4, -0.9)));\n      float inner = pow(clamp(1.0 - smoothstep(-2.4, 2.2, p.y) * 0.68, 0.0, 1.0), 1.6);\n      float edgeGlow = pow(max(1.0 - ndv, 0.0), 4.0);\n      col = pbrDirect(n, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (9.5 / d2Core) * glowAmt, baseC * growth, 0.14, 0.045) * ao;\n      col += pbrDirect(n, -rd, lKey, vec3(2.2, 2.1, 2.5), baseC, 0.14, 0.045) * ao;\n      col += pbrIBL(n, -rd, baseC, 0.22, 0.04, env * 1.15, baseC * 0.16 * inner, ao);\n      col += baseC * (edgeGlow * 1.25 + inner * 0.26) * glowAmt * ao;\n    } else {\n      // REAL 1-bounce raymarched obsidian mirror pool reflecting the actual crystal spires & core!\n      float rr = length(p.xz);\n      float micro = noise2(p.xz * 7.5);\n      vec3 fn = normalize(n + vec3((micro - 0.5) * 0.014, 0.0, (micro - 0.5) * 0.014));\n      vec3 rDir = reflect(rd, fn);\n      vec3 rCol = envReflection(rDir, cAmethyst, cSapphire) * 0.35;\n      float rDist = 0.06;\n      for (int k = 0; k < 24; k++) {\n        vec3 rp = p + fn * 0.04 + rDir * rDist;\n        vec2 rm = mapGeode(rp, t, spireScale);\n        if (rm.x < 0.025) {\n          vec3 rc = (rm.y > 1.8) ? vec3(1.38, 1.25, 1.55) * 1.4\n                  : (rm.y < 1.25) ? cAmethyst * 0.92 : cSapphire * 0.92;\n          rCol = rc * exp(-rDist * 0.14);\n          break;\n        }\n        rDist += max(rm.x * 0.85, 0.07);\n        if (rDist > 12.0) break;\n      }\n      float halo = exp(-rr * 0.48) * 0.48;\n      vec3 basalt = vec3(0.008, 0.008, 0.016);\n      float poolF = 0.22 + 0.72 * pow(max(1.0 - ndv, 0.0), 2.4);\n      col = pbrDirect(fn, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (6.2 / d2Core) * glowAmt, basalt, 0.08, 0.075) * ao;\n      col += mix(basalt, rCol, poolF * ao) + mix(cAmethyst, cSapphire, 0.5) * halo * glowAmt * 0.22 * ao;\n    }\n    col = mix(col, bg, 1.0 - exp(-dist * 0.042));\n  }\n\n  fragColor = vec4(safeColor(col + glow), 1.0);\n}\n",
  "scene_exoterrain": "// Scene 14: EXOTERRAIN — Alien Sunset Canyon Flyover & Towering Crescent Moon\n// Multi-octave ridged desert mesas (Dune meets Mars!), golden Rayleigh/Mie atmospheric haze,\n// distant sculpted alien obelisks, & colossal cratered crescent moon rising above the valley!\n\nout vec4 fragColor;\n\nfloat terrainH(vec2 p, float rugged) {\n  float valley = smoothstep(2.2, 13.5, abs(p.x - sin(p.y * 0.085) * 3.6));\n  float ridge = 0.0;\n  float amp = 2.45 * rugged;\n  float freq = 0.135;\n  vec2 q = p;\n  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);\n  for (int i = 0; i < 4; i++) {\n    float n = 1.0 - abs(noise2(q * freq) * 2.0 - 1.0);\n    ridge += amp * n * n;\n    q = m * q * 1.92;\n    amp *= 0.36;\n  }\n  // Gentle sedimentary sandstone stratification (zero steep overhang slicing!)\n  float strata = sin(ridge * 4.2) * 0.045;\n  return ((ridge + strata) * (0.28 + 0.86 * valley)) - 2.6;\n}\n\n// Fast 8-tap directional soft sun shadow across canyon ridges\nfloat terrainShadow(vec3 p, vec3 sunDir, float rugged) {\n  float sh = 1.0;\n  float t = 0.35;\n  for (int i = 0; i < 8; i++) {\n    vec3 sp = p + sunDir * t;\n    float h = sp.y - terrainH(sp.xz, rugged);\n    if (h < 0.0) return 0.14;\n    sh = min(sh, 3.8 * h / max(t, 0.25));\n    t += 0.55 + t * 0.26;\n  }\n  return clamp(sh, 0.14, 1.0);\n}\n\nvec3 exoSky(vec3 rd, vec3 sunDir) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  float elev = max(d.y, 0.0);\n  vec3 zenith = mix(vec3(0.028, 0.042, 0.125), vec3(0.055, 0.025, 0.095), fract(u_seed * 0.37));\n  vec3 mid = vec3(0.32, 0.15, 0.16);\n  vec3 hor = mix(vec3(0.95, 0.42, 0.18), vec3(0.88, 0.56, 0.24), fract(u_seed * 0.61));\n  vec3 sky = mix(hor, mid, smoothstep(0.0, 0.22, elev));\n  sky = mix(sky, zenith, smoothstep(0.18, 0.68, elev));\n\n  float sd = max(dot(d, sunDir), 0.0);\n  sky += vec3(1.15, 0.62, 0.24) * pow(sd, 14.0) * 0.28;\n  sky += vec3(2.2, 1.55, 0.95) * smoothstep(0.9988, 0.9996, sd) * 1.4;\n\n  // Sculpted crescent moon clearly framed to the right of the HUD brand badge!\n  vec3 mDir = normalize(vec3(-0.20, 0.19, -1.0));\n  vec3 mPos = mDir * 14.0;\n  float mR = 1.92;\n  float b = dot(mPos, d);\n  float disc = b * b - (dot(mPos, mPos) - mR * mR);\n  if (disc > 0.0 && b > 0.0 && d.y > 0.02) {\n    float mh = b - sqrt(disc);\n    vec3 mn = normalize(d * mh - mPos);\n    vec3 moonC = craterMoon(mn, normalize(vec3(0.92, 0.16, 0.28)), vec3(1.16, 0.92, 0.70), vec3(0.032, 0.028, 0.062), 6.2);\n    // Subtle sunlit atmospheric halo around moon crescent edge\n    float edgeSoft = smoothstep(0.0, 0.12, disc / (mR * mR));\n    sky = mix(sky, moonC, smoothstep(0.02, 0.09, d.y) * 0.96 * edgeSoft);\n  }\n\n  // Subtle high-altitude dust cirrus streaks\n  if (d.y > 0.04) {\n    vec2 cuv = d.xz * (2.2 / d.y) * 0.22 + vec2(u_worldTime * 0.015, 0.0);\n    float cirrus = smoothstep(0.54, 0.88, fbm2(cuv));\n    sky = mix(sky, mix(hor, vec3(1.0, 0.78, 0.55), 0.35), cirrus * 0.32 * smoothstep(0.04, 0.25, d.y));\n  }\n  return sky;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float rugged = mix(0.62, 1.38, u_paramA);\n  float sunElev = mix(0.08, 0.34, u_paramB);\n  float fogAmt = mix(0.014, 0.042, u_paramC);\n\n  // Smooth gliding canyon flight path\n  vec3 ro = vec3(sin(t * 0.22) * 2.2 + u_camPos.x * 0.18, max(2.2 + u_camPos.y * 0.25, 0.8), -t * 2.8);\n  vec3 baseFwd = normalize(vec3(u_camFwd.x * 0.65, u_camFwd.y * 0.55 - 0.04, -max(abs(u_camFwd.z), 0.55)));\n  vec3 right = normalize(cross(baseFwd, vec3(0.0, 1.0, 0.0)));\n  vec3 up = cross(right, baseFwd);\n  float aspect = u_res.x / max(u_res.y, 1.0);\n  float tanHalf = tan(radians(u_fov) * 0.5);\n  vec3 rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));\n\n  vec3 sunDir = normalize(vec3(0.26, sunElev, -1.0));\n  vec3 sky = exoSky(rd, sunDir);\n  vec3 col = sky;\n\n  int steps = (u_quality == 0) ? 50 : (u_quality == 1) ? 68 : (u_quality == 2) ? 86 : 104;\n  float dist = 0.4;\n  float maxD = 62.0;\n  bool hit = false;\n  vec3 p = ro;\n  float prevD = 0.4;\n\n  for (int i = 0; i < 128; i++) {\n    if (i >= steps) break;\n    p = ro + rd * dist;\n    float h = terrainH(p.xz, rugged);\n    float diff = p.y - h;\n    if (diff < 0.012 * (1.0 + dist * 0.02)) { hit = true; break; }\n    prevD = dist;\n    dist += max(diff * 0.24, 0.05 + dist * 0.012);\n    if (dist > maxD) break;\n  }\n\n  // Binary-search root refinement eliminates EVERY floating horizon ridge speck!\n  if (hit) {\n    float lo = prevD, hi = dist;\n    for (int j = 0; j < 5; j++) {\n      float mid = 0.5 * (lo + hi);\n      vec3 mp = ro + rd * mid;\n      if (mp.y - terrainH(mp.xz, rugged) > 0.0) lo = mid;\n      else hi = mid;\n    }\n    dist = 0.5 * (lo + hi);\n    p = ro + rd * dist;\n  }\n\n  if (hit) {\n    float e = 0.10 + dist * 0.008;\n    float h0 = terrainH(p.xz, rugged);\n    float hx = terrainH(p.xz + vec2(e, 0.0), rugged);\n    float hz = terrainH(p.xz + vec2(0.0, e), rugged);\n    vec3 n = normalize(vec3(h0 - hx, e * 1.15, h0 - hz));\n    // Subtle sandstone micro-grain normal relief\n    float grain = (noise2(p.xz * 6.5) - 0.5) * 0.08;\n    n = normalize(n + vec3(grain, 0.0, -grain));\n\n    float sunSh = terrainShadow(p + n * 0.12, sunDir, rugged);\n    float strata = 0.5 + 0.5 * sin(p.y * 5.6 + fbm2(p.xz * 0.45) * 3.0);\n    vec3 rockDark = vec3(0.11, 0.038, 0.026);\n    vec3 rockWarm = vec3(0.56, 0.21, 0.095);\n    vec3 sand = vec3(0.84, 0.49, 0.22);\n    vec3 albedo = mix(rockDark, mix(rockWarm, sand, smoothstep(0.62, 0.92, n.y)), strata * 0.68 + 0.32);\n\n    // Real GGX PBR desert sandstone lit by low golden sun + cool violet twilight sky bounce!\n    vec3 direct = pbrDirect(n, -rd, sunDir, vec3(1.85, 0.94, 0.46) * sunSh, albedo, 0.0, 0.86);\n    vec3 skyAmb = albedo * vec3(0.10, 0.12, 0.28) * (0.45 + 0.55 * max(n.y, 0.0));\n    float rim = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6) * pow(max(dot(rd, sunDir), 0.0), 2.8) * sunSh;\n    vec3 lit = direct + skyAmb + vec3(1.35, 0.62, 0.20) * rim * 0.42;\n\n    float fog = clamp(max(1.0 - exp(-dist * fogAmt), smoothstep(maxD * 0.62, maxD, dist)), 0.0, 1.0);\n    float mie = pow(max(dot(rd, sunDir), 0.0), 6.0);\n    vec3 hazeCol = mix(vec3(0.58, 0.24, 0.14), vec3(1.05, 0.58, 0.24), mie) * 0.56;\n    col = mix(lit, mix(hazeCol, sky, 0.48), fog);\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_dyson": "// Scene 15: DYSON SPHERE — v11 Dark-Titanium Kardashev Type-II Megastructure\n// Eliminates chunky voxel blocks & pastel washout! Sleek dark-titanium spherical geodesic\n// trusswork & armor bands, sharp electric cyan conduits, deep molten orange star inside,\n// & smooth anti-aliased segmented orbital energy-harvester ring.\n\nout vec4 fragColor;\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float openGap = mix(0.32, 0.62, u_paramA);\n  float starHeat = mix(0.85, 1.38, u_paramB);\n  float conduitGlow = mix(0.55, 1.55, u_paramC);\n\n  vec3 col = deepSpaceSky(rd, u_seed + 0.49) * 0.85;\n  vec3 coreCol = vec3(1.55, 0.56, 0.12) * starHeat;\n  vec3 techCol = mix(vec3(0.10, 0.86, 1.48), vec3(0.24, 1.25, 0.92), fract(u_seed * 0.41));\n\n  // Deep molten orange internal Dyson star\n  float starR = 1.62;\n  float bS = dot(ro, rd);\n  float discS = bS * bS - (dot(ro, ro) - starR * starR);\n  float tHit = 1e6;\n  bool hitStar = false;\n  if (discS > 0.0) {\n    float th = -bS - sqrt(discS);\n    if (th > 0.0) {\n      tHit = th; hitStar = true;\n      vec3 sp = ro + rd * th;\n      vec3 sn = normalize(sp);\n      float ndv = clamp(dot(sn, -rd), 0.0, 1.0);\n      float gran = ridgedFbm3(sn * 7.2 + vec3(t * 0.20, -t * 0.14, 0.0));\n      col = mix(vec3(0.95, 0.16, 0.02), vec3(1.78, 0.88, 0.18), gran) * (0.45 + 0.92 * pow(ndv, 0.62)) * starHeat;\n      col += vec3(1.55, 0.30, 0.04) * pow(max(1.0 - ndv, 0.0), 3.0) * 1.15;\n    }\n  }\n\n  // Sleek dark-titanium spherical lattice shell (zero voxel square blobs!)\n  float shellR = 3.15;\n  float bD = dot(ro, rd);\n  float discD = bD * bD - (dot(ro, ro) - shellR * shellR);\n  bool hitFrontShell = false;\n  if (discD > 0.0) {\n    float sq = sqrt(discD);\n    for (int side = 1; side >= 0; side--) {\n      float th = (side == 0) ? (-bD - sq) : (-bD + sq);\n      if (th <= 0.05 || (side == 0 && th > tHit)) continue;\n      if (side == 1 && hitStar && th > tHit) continue;\n      vec3 p = ro + rd * th;\n      vec3 n = normalize(p);\n      vec3 rn = n;\n      rn.xz = rot2(t * 0.08) * rn.xz;\n      rn.xy = rot2(0.18) * rn.xy;\n\n      float lat = asin(clamp(rn.y, -1.0, 1.0));\n      float lon = atan(rn.z, rn.x);\n      float eqSlot = smoothstep(0.05, 0.12, abs(lat));\n      float latTruss = smoothstep(0.91, 0.96, abs(cos(lat * 6.0)));\n      float lonFreq = mix(6.0, 12.0, smoothstep(0.95, 0.25, abs(rn.y)));\n      float lonTruss = smoothstep(0.90, 0.95, abs(cos(lon * lonFreq)));\n      float diagTruss = smoothstep(0.94, 0.985, abs(cos(lon * 6.0 + lat * 6.0))) * eqSlot;\n      // Clean shuttered solar-collector armor panels aligned to spherical grid!\n      vec2 tileId = floor(vec2(lon / TAU * 12.0, lat / PI * 6.0));\n      float plateOn = step(openGap, hash12(tileId + 7.3)) * eqSlot;\n      float solid = max(max(latTruss, lonTruss * eqSlot), max(diagTruss * 0.85, plateOn));\n      if (solid < 0.38) continue;\n\n      vec3 surfN = (side == 0) ? n : -n;\n      vec3 V = -rd;\n      float ndv = clamp(dot(surfN, V), 0.0, 1.0);\n      float fres = pow(max(1.0 - ndv, 0.0), 3.2);\n      vec3 reflDir = reflect(rd, surfN);\n      vec3 envSpec = envReflection(reflDir, vec3(0.32, 0.72, 1.18), vec3(0.08, 0.14, 0.28));\n\n      // Micro-panel greeble seams & brushed titanium roughness variation (NO blocky voxels!)\n      float panelSeam = smoothstep(0.92, 0.985, abs(sin(lat * 30.0))) + smoothstep(0.95, 0.99, abs(sin(lon * 36.0)));\n      float brushed = noise2(vec2(lon * 28.0, lat * 90.0));\n      float rough = mix(0.24, 0.46, brushed) + clamp(panelSeam * 0.25, 0.0, 0.3);\n      vec3 albedo = mix(vec3(0.048, 0.058, 0.082), vec3(0.018, 0.024, 0.036), clamp(panelSeam, 0.0, 1.0));\n\n      // Real Cook-Torrance GGX PBR lighting: cool key light + blazing molten underside glow!\n      vec3 keyL = normalize(vec3(0.72, 0.56, 0.42));\n      vec3 panelCol = pbrDirect(surfN, V, keyL, vec3(0.95, 1.12, 1.38) * 1.45, albedo, 0.88, rough);\n      panelCol += pbrIBL(surfN, V, albedo, 0.88, rough, envSpec * 0.58, vec3(0.02, 0.03, 0.055), 1.0 - clamp(panelSeam * 0.35, 0.0, 0.45));\n\n      // Incandescent chamfered cut edges glowing orange where internal starlight escapes vents!\n      float ventEdge = smoothstep(0.14, 0.04, abs(abs(lat) - 0.11));\n      float conduit = smoothstep(0.972, 0.994, max(abs(cos(lat * 6.0)), abs(cos(lon * 6.0)))) * conduitGlow;\n      float innerBounce = (side == 1) ? 0.26 : 0.003;\n      panelCol += coreCol * (innerBounce * 0.26 + ventEdge * 0.28 * (side == 1 ? 1.0 : 0.08) + fres * (side == 1 ? 0.36 : 0.06));\n      panelCol += techCol * conduit * 0.82;\n      col = panelCol;\n      if (side == 0) { tHit = th; hitFrontShell = true; }\n    }\n  }\n\n  // Smooth beveled gunmetal orbital harvester ring (r = 4.42)\n  vec3 rNorm = normalize(vec3(0.16, 0.97, 0.16));\n  float dn = dot(rd, rNorm);\n  if (abs(dn) > 1e-4) {\n    float rt = -dot(ro, rNorm) / dn;\n    if (rt > 0.1 && rt < tHit) {\n      vec3 rp = ro + rd * rt;\n      float rr = length(rp);\n      if (rr > 4.08 && rr < 4.76) {\n        float ang = atan(rp.z, rp.x) - t * 0.18;\n        float fSeg = fract(ang / TAU * 18.0);\n        float seg = smoothstep(0.08, 0.14, fSeg) * smoothstep(0.92, 0.86, fSeg);\n        if (seg > 0.12) {\n          float innerGlow = exp(-(rr - 4.08) * 7.5);\n          float outerRim = smoothstep(4.64, 4.75, rr);\n          vec3 envR = envReflection(reflect(rd, rNorm), vec3(0.28, 0.72, 1.18), vec3(0.06, 0.12, 0.28));\n          vec3 rc = vec3(0.008, 0.012, 0.022) + envR * 0.32 + techCol * outerRim * 1.12 * conduitGlow + coreCol * innerGlow * 0.55;\n          col = mix(col, rc, seg * 0.96);\n        }\n      }\n    }\n  }\n\n  // Inner star corona halo (occluded cleanly behind solid front titanium plates!)\n  if (!hitFrontShell) {\n    float b = length(cross(ro, rd));\n    col += coreCol * exp(-max(b - starR, 0.0) * 1.45) * smoothstep(0.0, 1.5, -dot(ro, rd)) * 0.24;\n  }\n  for (int i = 0; i < 20; i++) {\n    float s = 0.8 + float(i) * 0.72;\n    vec3 p = ro + rd * s;\n    float dAxis = length(p.xz);\n    if (abs(p.y) > 3.1 && dAxis < 0.72) {\n      float pulse = 0.6 + 0.4 * sin(abs(p.y) * 3.8 - t * 10.5);\n      col += techCol * exp(-dAxis * dAxis * 26.0) * exp(-abs(p.y) * 0.11) * pulse * conduitGlow * 0.34;\n    }\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_aurora": "// Scene 16: AURORA BOREALIS — Arctic Fjord & Volumetric Dancing Northern Lights\n// Mirror-still glacial lake reflecting multi-layered emerald-magenta-cyan aurora curtains,\n// snow-capped alpine mountains, starry polar zenith, & gentle drifting frost!\n\nout vec4 fragColor;\n\nfloat mountainH(vec2 p) {\n  float ridge = abs(p.x) * 0.24 - 1.2;\n  float n = fbm2(p * 0.11) * 4.8 + fbm2(p * 0.28) * 1.6;\n  return max(-0.2, ridge + n * smoothstep(3.5, 16.0, abs(p.x)) * 0.92 + smoothstep(22.0, 62.0, -p.y) * n * 0.75);\n}\n\nvec3 evalAurora(vec3 ro, vec3 rd, float t, float intensity, float curtainSpeed) {\n  if (rd.y < 0.015) return vec3(0.0);\n  vec3 acc = vec3(0.0);\n  vec3 cGreen = mix(vec3(0.08, 1.18, 0.56), vec3(0.18, 1.05, 0.98), fract(u_seed * 0.37));\n  vec3 cViolet = mix(vec3(0.78, 0.18, 1.12), vec3(1.12, 0.28, 0.62), fract(u_seed * 0.61));\n\n  // 14 volumetric ribbon slices floating high across the polar sky\n  for (int i = 0; i < 14; i++) {\n    float fi = float(i) / 13.0;\n    float planeH = mix(3.2, 11.5, fi);\n    float s = planeH / max(rd.y, 0.04);\n    if (s > 95.0) continue;\n    vec3 p = ro + rd * s;\n\n    // Sweeping sinuous curtain ribbon equations\n    float wave1 = sin(p.x * 0.14 + t * 0.35 * curtainSpeed + fi * 0.55) * 3.8 + sin(p.z * 0.08 - t * 0.22 * curtainSpeed) * 2.4;\n    float ribbonDist1 = abs(p.z + 24.0 - wave1);\n    float ribbonDist2 = abs(p.z + 42.0 + sin(p.x * 0.11 - t * 0.28 * curtainSpeed) * 6.5);\n\n    float ray = 0.45 + 0.55 * noise2(vec2(p.x * 0.52 + t * 0.18 * curtainSpeed, fi * 1.6));\n    float d1 = exp(-ribbonDist1 * 0.38) * ray;\n    float d2 = exp(-ribbonDist2 * 0.32) * (0.55 + 0.45 * noise2(vec2(p.x * 0.4 - t * 0.15, fi * 2.2)));\n\n    // Lower curtain rim glows vivid emerald green; upper altitudes transition into magenta/violet!\n    vec3 col = mix(cGreen, cViolet, smoothstep(0.18, 0.88, fi));\n    float vFade = smoothstep(0.0, 0.18, fi) * smoothstep(1.0, 0.32, fi);\n    acc += col * (d1 + d2 * 0.72) * vFade * smoothstep(0.015, 0.18, rd.y) * exp(-s * 0.012) * 0.19 * intensity;\n  }\n  return acc;\n}\n\nvec3 polarSky(vec3 ro, vec3 rd, float t, float intensity, float speed) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  vec3 zenith = vec3(0.006, 0.012, 0.032);\n  vec3 hor = vec3(0.018, 0.042, 0.068);\n  vec3 col = mix(hor, zenith, pow(max(d.y, 0.0), 0.55));\n  col += deepSpaceSky(d, u_seed + 0.73) * smoothstep(0.04, 0.45, d.y) * 0.65;\n  col += evalAurora(ro, d, t, intensity, speed);\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float intensity = mix(0.55, 1.65, u_paramA);\n  float speed = mix(0.35, 1.6, u_paramB);\n  float ripple = mix(0.0, 0.028, u_paramC);\n\n  vec3 ro = vec3(u_camPos.x * 0.32, max(1.45 + u_camPos.y * 0.25, 0.65), 2.5 + u_camPos.z * 0.25);\n  vec3 rd = getCameraRay(ndc);\n  vec3 col = polarSky(ro, rd, t, intensity, speed);\n\n  // Mirror-still glacial lake plane at y = 0 reflecting sky, mountains, & aurora curtains!\n  if (rd.y < -0.002) {\n    float wt = -ro.y / rd.y;\n    vec3 wp = ro + rd * wt;\n    float rip = (noise2(wp.xz * 1.4 + vec2(t * 0.32, -t * 0.18)) - 0.5) * ripple;\n    float rip2 = (noise2(wp.xz * 2.8 - vec2(t * 0.2, t * 0.24)) - 0.5) * ripple * 0.55;\n    vec3 wn = normalize(vec3(rip, 1.0, rip2));\n    vec3 reflRd = reflect(rd, wn);\n    reflRd.y = max(reflRd.y, 0.005);\n    float fres = 0.22 + 0.78 * pow(1.0 - max(dot(wn, -rd), 0.0), 3.6);\n    vec3 refl = polarSky(wp, reflRd, t, intensity, speed);\n    // Check silhouette of reflected alpine peaks\n    float mHit = 0.0;\n    for (int i = 0; i < 16; i++) {\n      float s = 4.0 + float(i) * 3.8;\n      vec3 mp = wp + reflRd * s;\n      if (mp.y < mountainH(mp.xz)) { mHit = 1.0; break; }\n    }\n    vec3 darkWater = vec3(0.004, 0.012, 0.024);\n    col = mix(darkWater, mix(refl, vec3(0.01, 0.022, 0.036), mHit * 0.85), fres);\n    // Subtle shimmering icy shore mist\n    col = mix(col, vec3(0.025, 0.068, 0.088), (1.0 - exp(-wt * 0.016)) * 0.55);\n  } else {\n    // Raymarch jagged snow-capped alpine fjord peaks framing the glowing aurora!\n    int steps = (u_quality == 0) ? 28 : 42;\n    float s = 4.0;\n    bool hit = false;\n    vec3 p = ro;\n    for (int i = 0; i < 44; i++) {\n      if (i >= steps) break;\n      p = ro + rd * s;\n      float h = mountainH(p.xz);\n      if (p.y < h) { hit = true; break; }\n      s += max((p.y - h) * 0.65, 0.85 + s * 0.04);\n      if (s > 78.0) break;\n    }\n    if (hit) {\n      float e = 0.45;\n      float h0 = mountainH(p.xz);\n      vec3 n = normalize(vec3(h0 - mountainH(p.xz + vec2(e, 0.0)), e * 1.4, h0 - mountainH(p.xz + vec2(0.0, e))));\n      float snow = smoothstep(0.55, 0.82, n.y) * smoothstep(0.8, 3.2, p.y);\n      // Mountains softly lit from above by glowing emerald aurora!\n      vec3 rock = mix(vec3(0.022, 0.030, 0.048), vec3(0.18, 0.34, 0.32), snow * 0.72);\n      col = rock * (0.35 + max(n.y, 0.0) * 0.95) * intensity;\n      col = mix(col, vec3(0.02, 0.055, 0.075), 1.0 - exp(-s * 0.018));\n    }\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_binary_bh": "// Scene 17: BINARY HORIZON — v10 Photorealism Edition\n// Smooth high-contrast filamentary amber/sapphire dual accretion streams, zero rim aliasing,\n// glowing twisted tidal bridge, & razor cross-lensed Einstein silhouettes!\n\nout vec4 fragColor;\n\nfloat binDiskTexHQ(vec3 p, vec3 c, float t, float phiOff) {\n  vec3 q = p - c;\n  float r = length(q.xz);\n  float a = atan(q.z, q.x) + phiOff + t * (1.3 / pow(max(r, 0.8), 1.25));\n  float logR = log(max(r, 0.4));\n  vec2 uv = vec2(cos(a + logR * 2.8), sin(a + logR * 2.8)) * r * 0.62;\n  // Multi-scale turbulent MRI spiral plasma with dark absorbing lanes\n  float warp = fbm2(uv * 0.78 + vec2(r * 0.25, -t * 0.03));\n  float n1 = fbm2(uv + vec2(warp * 1.15, -warp * 0.65));\n  float wisps = noise2(uv * 2.4 + vec2(n1 * 2.2, t * 0.06));\n  float rings = 0.40 + 0.60 * pow(max(0.5 + 0.5 * sin(r * 8.5 + n1 * 4.4), 0.0), 1.9);\n  return max(smoothstep(0.18, 0.88, n1 * 0.62 + wisps * 0.44) * rings, 0.0);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float orbitSpd = mix(0.25, 1.3, u_paramA);\n  float sep = mix(2.45, 3.65, u_paramB);\n  float plasma = mix(0.58, 1.45, u_paramC);\n\n  float ph = t * orbitSpd;\n  vec3 bh1 = vec3(cos(ph) * sep, 0.0, sin(ph) * sep);\n  vec3 bh2 = -bh1;\n  float rs1 = 0.90, rs2 = 0.78;\n  int maxSteps = (u_quality == 0) ? 72 : (u_quality == 1) ? 96 : 118;\n\n  vec3 pos = ro, vel = rd, accum = vec3(0.0);\n  float trans = 1.0, minD1 = 999.0, minD2 = 999.0;\n  bool absorbed = false;\n  int crossings = 0;\n\n  for (int i = 0; i < 142; i++) {\n    if (i >= maxSteps) break;\n    vec3 q1 = pos - bh1, q2 = pos - bh2;\n    float r1 = length(q1), r2 = length(q2);\n    minD1 = min(minD1, r1); minD2 = min(minD2, r2);\n    if (r1 < rs1 * 0.98 || r2 < rs2 * 0.98) { absorbed = true; break; }\n    float rMin = min(r1, r2);\n    if (length(pos) > 36.0 && dot(pos, vel) > 0.0) break;\n\n    float dt = clamp(0.068 * max(rMin - 0.65, 0.22), 0.036, 1.25);\n    if (rMin < 6.5 && abs(pos.y) < 1.0) dt = min(dt, 0.095 + abs(pos.y) * 0.16);\n\n    vec3 h1 = cross(q1, vel), h2 = cross(q2, vel);\n    float r1_2 = max(r1 * r1, 0.10), r2_2 = max(r2 * r2, 0.10);\n    vec3 acc = -1.5 * rs1 * dot(h1, h1) * q1 / max(r1_2 * r1_2 * r1, 0.008)\n               -1.5 * rs2 * dot(h2, h2) * q2 / max(r2_2 * r2_2 * r2, 0.008);\n\n    vec3 nextVel = normalize(vel + acc * dt);\n    vec3 nextPos = pos + (vel + nextVel) * (0.5 * dt);\n\n    if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {\n      float f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);\n      vec3 hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));\n      float d1 = length(hit.xz - bh1.xz), d2 = length(hit.xz - bh2.xz);\n      float hitR = length(hit.xz);\n      float w1 = smoothstep(3.85, 1.55, d1) * smoothstep(rs1 * 1.48, rs1 * 1.95, d1);\n      float w2 = smoothstep(3.45, 1.35, d2) * smoothstep(rs2 * 1.48, rs2 * 1.85, d2);\n      float br = exp(-pow(hitR / max(sep * 1.05, 1.0), 2.4)) * exp(-pow(abs(d1 - d2) * 0.85, 2.0)) * 0.42;\n      float mask = clamp(w1 * 0.96 + w2 * 0.96 + br * 0.65, 0.0, 1.0);\n      if (mask > 0.02) {\n        crossings++;\n        float tex = max(binDiskTexHQ(hit, bh1, t, 0.0) * w1, binDiskTexHQ(hit, bh2, -t, 2.1) * w2);\n        float blend = smoothstep(0.05, 0.95, w2 / max(w1 + w2, 0.01));\n        vec3 c1 = mix(vec3(0.95, 0.34, 0.06), vec3(1.52, 1.06, 0.56), clamp(tex * 1.15, 0.0, 1.0));\n        vec3 c2 = mix(vec3(0.08, 0.48, 1.32), vec3(0.76, 0.88, 1.55), clamp(tex * 1.15, 0.0, 1.0));\n        vec3 dCol = mix(c1, c2, blend);\n        float edgeSoft = smoothstep(0.02, 0.35, mask);\n        float brTex = br * (0.25 + 0.75 * tex);\n        vec3 emit = dCol * (0.08 + tex * 1.12 + brTex * 0.45) * plasma * edgeSoft * (crossings == 1 ? 1.0 : 0.76);\n        accum += trans * ((crossings == 1) ? emit : min(emit, vec3(2.4)));\n        float opac = smoothstep(0.08, 0.72, mask);\n        trans *= (1.0 - clamp(max(mask * 0.94, opac * 0.985), 0.0, 0.992));\n      }\n    }\n\n    if (trans < 0.02) break;\n    pos = nextPos; vel = nextVel;\n  }\n\n  vec3 col = accum;\n  float pr1 = exp(-abs(minD1 - rs1 * 1.48) * 38.0);\n  float pr2 = exp(-abs(minD2 - rs2 * 1.48) * 38.0);\n  vec3 ring = vec3(1.25, 0.76, 0.28) * pr1 + vec3(0.38, 0.88, 1.45) * pr2;\n  col += absorbed ? (trans * ring * 0.52) : (trans * (ring * 1.65 + deepSpaceSky(vel, u_seed + 0.21)));\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_hypertunnel": "// Scene 18: HYPER TUNNEL — v11 Smooth Lipschitz-Continuous Rounded-Hex Warp Corridor\n// Eliminates the inner-left orange cutout tearing artifact permanently! Glossy dark indigo\n// walls with envReflection sheen, electric cyan/magenta neon ribs, & hypnotic vanishing portal.\n\nout vec4 fragColor;\n\nvec2 tunnelCenter(float z, float twist) {\n  return vec2(sin(z * 0.13) * 1.65 * twist, cos(z * 0.10) * 1.10 * twist);\n}\n\nfloat sdTunnel(vec3 p, float twist, float tubeR) {\n  vec2 ctr = tunnelCenter(p.z, twist);\n  vec2 rel = p.xy - ctr;\n  float r = length(rel);\n  float ang = (r > 1e-4) ? atan(rel.y, rel.x) + p.z * 0.08 : 0.0;\n  // Smooth rounded-hex radial profile — 100% Lipschitz-safe, zero grazing-wall overshoot tears!\n  float wallR = tubeR * (1.0 - 0.085 * cos(ang * 6.0));\n  return wallR - r;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;\n  float t = u_worldTime;\n  float speed = mix(3.2, 14.0, u_paramA);\n  float twist = mix(0.22, 1.15, u_paramB);\n  float neonAmt = mix(0.55, 1.55, u_paramC);\n\n  float z0 = -t * speed;\n  vec2 c0 = tunnelCenter(z0, twist);\n  vec3 ro = vec3(c0.x + u_camPos.x * 0.06, c0.y + u_camPos.y * 0.06, z0);\n\n  vec2 cAhead = tunnelCenter(z0 - 4.2, twist);\n  vec3 fwd = normalize(vec3((cAhead.x - c0.x) * 0.75 + u_camFwd.x * 0.38, (cAhead.y - c0.y) * 0.75 + u_camFwd.y * 0.38, -1.0));\n  vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));\n  vec3 up = cross(right, fwd);\n  float aspect = u_res.x / max(u_res.y, 1.0);\n  float tanHalf = tan(radians(u_fov) * 0.5);\n  vec3 rd = normalize(fwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));\n\n  int maxSteps = (u_quality == 0) ? 56 : (u_quality == 1) ? 76 : 96;\n  float dist = 0.0;\n  float maxD = 56.0;\n  bool hit = false;\n  vec3 p = ro;\n  float tubeR = 2.75;\n\n  for (int i = 0; i < 96; i++) {\n    if (i >= maxSteps) break;\n    p = ro + rd * dist;\n    float d = sdTunnel(p, twist, tubeR);\n    if (d < 0.022) { hit = true; break; }\n    dist += max(d * 0.65, 0.075);\n    if (dist > maxD) break;\n  }\n\n  vec3 cA = mix(vec3(0.06, 0.88, 1.42), vec3(1.25, 0.16, 0.72), fract(u_seed * 0.37));\n  vec3 cB = mix(vec3(1.22, 0.18, 0.74), vec3(0.38, 0.44, 1.45), fract(u_seed * 0.63));\n  vec3 portalCore = vec3(0.008, 0.012, 0.035) + mix(cA, cB, 0.5 + 0.5 * sin(t * 1.1)) * 0.08;\n  vec3 col = portalCore;\n\n  if (hit) {\n    vec2 ctr = tunnelCenter(p.z, twist);\n    vec2 rel = p.xy - ctr;\n    float ang = (length(rel) > 1e-4) ? atan(rel.y, rel.x) + p.z * 0.08 : 0.0;\n    vec3 n = normalize(vec3(-rel.x, -rel.y, 0.0) + vec3(1e-6));\n\n    // Distance-aware anti-aliased glowing gates & longitudinal energy rails\n    float aaZ = 0.015 + dist * 0.002;\n    float ringZ = abs(fract(p.z * 0.28) - 0.5);\n    float gate = smoothstep(0.042 + aaZ, 0.008, ringZ);\n    float rail = pow(max(0.5 + 0.5 * cos(ang * 6.0), 0.0), 28.0);\n    float pulse = pow(max(0.5 + 0.5 * sin(p.z * 0.52 + t * 6.8), 0.0), 4.0);\n    float checker = 0.45 + 0.55 * step(0.5, fract(floor(p.z * 0.65) * 0.5 + floor((ang + 10.0) * 0.955) * 0.5));\n\n    vec3 neon = mix(cA, cB, 0.5 + 0.5 * sin(p.z * 0.16 + ang * 0.5));\n    vec3 env = envReflection(reflect(rd, n), cA * 0.35, cB * 0.35);\n    vec3 wall = vec3(0.003, 0.004, 0.012) * checker + env * 0.16;\n    wall += neon * (gate * (0.48 + 1.45 * pulse) + rail * 0.65) * neonAmt * (0.9 + 0.22 * u_audioBass);\n\n    float fog = 1.0 - exp(-dist * 0.050);\n    col = mix(wall, portalCore, fog);\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_glass_refract": "// Scene 19: PRISM MONOLITH — v10 Photorealism Edition\n// True studio-lit RGB dispersion glass torus + core floating over a dark obsidian mirror floor\n// reflecting both sky softboxes AND glowing rainbow caustic rings!\n\nout vec4 fragColor;\n\nfloat mapPrismScene(vec3 p, float t, out float matId) {\n  float dFloor = p.y + 2.4;\n  vec3 q = p - vec3(0.0, 0.35 + sin(t * 0.65) * 0.22, 0.0);\n  q.xz = rot2(t * 0.32) * q.xz;\n  q.xy = rot2(t * 0.20 + 0.45) * q.xy;\n  float dTorus = sdTorus(q, vec2(1.95, 0.46));\n  float dCore = length(q) - 0.86;\n  float dGlass = smin(dTorus, dCore, 0.14);\n  if (dGlass < dFloor) { matId = 1.0; return dGlass; }\n  matId = 0.0;\n  return dFloor;\n}\n\nvec3 prismEnv(vec3 rd, float t) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  // Moody obsidian luxury studio backdrop with razor-sharp linear softboxes (Octane/Redshift look!)\n  vec3 col = mix(vec3(0.008, 0.011, 0.026), vec3(0.002, 0.003, 0.009), smoothstep(-0.1, 0.8, d.y));\n  col += envReflection(d, vec3(1.55, 0.72, 0.32), vec3(0.24, 0.88, 1.48)) * 0.48;\n  float strip = smoothstep(0.96, 0.992, sin(d.x * 5.2 + d.y * 4.0 + t * 0.22));\n  col += vec3(0.85, 0.38, 1.25) * strip * smoothstep(0.05, 0.65, d.y) * 0.26;\n  col += deepSpaceSky(d, u_seed + 0.39) * 0.42;\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n  float disp = mix(0.025, 0.14, u_paramA);\n  float glow = mix(0.55, 1.55, u_paramB);\n\n  vec3 col = prismEnv(rd, t);\n  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 78;\n  float dist = 0.0, matId = 0.0;\n  bool hit = false;\n  vec3 p = ro;\n  for (int i = 0; i < 82; i++) {\n    if (i >= steps) break;\n    p = ro + rd * dist;\n    float d = mapPrismScene(p, t, matId);\n    if (d < 0.004 * (1.0 + dist * 0.04)) { hit = true; break; }\n    dist += max(d * 0.86, 0.018);\n    if (dist > 32.0) break;\n  }\n\n  if (hit) {\n    float dum, e = 0.009;\n    float d0 = mapPrismScene(p, t, dum);\n    vec3 n = normalize(vec3(\n      mapPrismScene(p + vec3(e,0.0,0.0), t, dum) - d0,\n      mapPrismScene(p + vec3(0.0,e,0.0), t, dum) - d0,\n      mapPrismScene(p + vec3(0.0,0.0,e), t, dum) - d0\n    ) + vec3(1e-6));\n\n    float ndv = max(dot(n, -rd), 0.0);\n    float fres = 0.06 + 0.94 * pow(1.0 - ndv, 3.6);\n\n    if (matId > 0.5) {\n      vec3 refl = prismEnv(reflect(rd, n), t);\n      vec3 rr = prismEnv(refract(rd, n, 0.65 - disp), t);\n      vec3 rg = prismEnv(refract(rd, n, 0.65), t);\n      vec3 rb = prismEnv(refract(rd, n, 0.65 + disp), t);\n      // Beer-Lambert optical glass absorption (richer thick aquamarine body, crystal-clear thin rims!)\n      vec3 absorb = exp(-vec3(0.18, 0.05, 0.02) * (1.2 + 2.2 * ndv));\n      vec3 refr = vec3(rr.r, rg.g, rb.b) * absorb;\n      // Physical dielectric Schlick Fresnel (F0 = 0.04 glass!)\n      float glassF = 0.04 + 0.96 * pow(max(1.0 - ndv, 0.0), 5.0);\n      vec3 irid = palette(fres * 1.55 + p.y * 0.28 + t * 0.08, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));\n      vec3 specKey = pbrDirect(n, -rd, normalize(vec3(0.72, 0.62, 0.35)), vec3(3.4, 3.1, 2.8), vec3(0.04), 0.0, 0.055);\n      vec3 specFill = pbrDirect(n, -rd, normalize(vec3(-0.75, 0.42, -0.45)), vec3(0.9, 1.5, 2.4), vec3(0.04), 0.0, 0.09);\n      col = mix(refr, refl * 1.18, clamp(glassF * 1.35, 0.0, 1.0)) + irid * pow(max(1.0 - ndv, 0.0), 3.6) * 0.42 * glow + specKey + specFill;\n    } else {\n      // Lit honed Nero Marquina black-and-gold veined marble mirror floor!\n      float warp = fbm2(p.xz * 0.55);\n      float vein = pow(max(1.0 - abs(sin((p.x * 0.85 + p.z * 0.55) * 2.0 + warp * 5.2)), 0.0), 10.0);\n      float fineVein = pow(max(1.0 - abs(sin((p.x * -1.1 + p.z * 1.4) * 3.4 + warp * 6.5)), 0.0), 16.0);\n      float goldVein = clamp(vein + fineVein * 0.55, 0.0, 1.0);\n      float grain = noise2(p.xz * 6.2);\n      vec3 marble = mix(vec3(0.012, 0.014, 0.022), vec3(0.88, 0.68, 0.36), goldVein * 0.85);\n      vec3 rDir = reflect(rd, normalize(n + vec3((grain - 0.5) * 0.008, 0.0, (grain - 0.5) * 0.008)));\n      vec3 refl = prismEnv(rDir, t);\n      // Real 1-bounce raymarched reflection of the floating chromatic glass torus in the marble floor!\n      float rDist = 0.08;\n      for (int k = 0; k < 22; k++) {\n        float dm;\n        vec3 rp = p + n * 0.05 + rDir * rDist;\n        float rdHit = mapPrismScene(rp, t, dm);\n        if (dm > 0.5 && rdHit < 0.03) {\n          vec3 irR = palette(rp.y * 0.4 + rDist * 0.12 + t * 0.08, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));\n          refl = mix(refl, irR * 1.15 + vec3(0.28, 0.42, 0.58), 0.78);\n          break;\n        }\n        rDist += max(rdHit * 0.88, 0.08);\n        if (rDist > 10.0) break;\n      }\n      float rr = length(p.xz);\n      float rip = 0.5 + 0.5 * sin(rr * 6.5 - t * 2.2 + warp * 3.5);\n      float caust = exp(-pow(abs(rr - 2.15), 1.55) * 0.95) * (0.35 + 0.65 * rip);\n      float innerC = exp(-rr * 1.15) * (0.28 + 0.38 * rip);\n      vec3 cCol = palette(rr * 0.28 - t * 0.12 + warp * 0.15, vec3(0.6), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));\n      // Soft contact shadow directly under floating monolith\n      float sh = smoothstep(0.35, 2.35, rr);\n      vec3 keyL = normalize(vec3(0.65, 0.68, 0.35));\n      col = pbrDirect(n, -rd, keyL, vec3(1.85, 1.65, 1.38) * mix(0.28, 1.0, sh), marble, mix(0.04, 0.65, goldVein), mix(0.10, 0.34, goldVein));\n      col += pbrIBL(n, -rd, marble * mix(0.30, 1.0, sh), mix(0.06, 0.6, goldVein), mix(0.09, 0.28, goldVein), refl * 0.78, vec3(0.09, 0.10, 0.14), mix(0.42, 1.0, sh));\n      col += cCol * (caust + innerC) * 0.58 * glow;\n    }\n    col = mix(col, prismEnv(rd, t), 1.0 - exp(-dist * 0.028));\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_cyber_planet": "// Scene 20: TERRA EXODUS — v10 8K-Detail Low-Orbit Exoplanet Edition\n// Crisp fractal coastlines, mountain shadows, turquoise continental shelves,\n// fibrous swirling hurricane cloud bands, pinpoint golden city-light networks & razor Rayleigh limb!\n\nout vec4 fragColor;\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n\n  float rotSpd = mix(0.035, 0.24, u_paramA);\n  float cloudAmt = clamp(u_paramB, 0.1, 0.95);\n  float sunAng = mix(-0.75, 1.35, u_paramC) + t * 0.035;\n  vec3 sunDir = normalize(vec3(cos(sunAng), 0.20, sin(sunAng)));\n\n  float pR = 3.1;\n  vec3 col = deepSpaceSky(rd, u_seed + 0.19);\n  float sDot = max(dot(rd, sunDir), 0.0);\n  col += vec3(1.25, 0.92, 0.58) * pow(sDot, 64.0) * 1.15;\n\n  float b = dot(ro, rd);\n  float c = dot(ro, ro) - pR * pR;\n  float disc = b * b - c;\n\n  if (disc > 0.0) {\n    float th = -b - sqrt(disc);\n    if (th > 0.0) {\n      vec3 p = ro + rd * th;\n      vec3 n = normalize(p);\n      vec3 rn = n;\n      rn.xz = rot2(t * rotSpd) * rn.xz;\n\n      // 8K-detail NASA Blue Marble domain-warped continents + latitude desert/jungle/tundra biomes!\n      float warp = fbm3Fast(rn * 2.0 + vec3(u_seed * 0.4));\n      float cont = fbm3(rn * 2.75 + vec3(warp * 0.88));\n      float ridge = ridgedFbm3(rn * 8.4 + vec3(warp * 0.45));\n      float micro = fbm3(rn * 19.0);\n      float elev = cont * 0.68 + ridge * 0.18 + micro * 0.18;\n      float lat = abs(rn.y);\n\n      vec3 deepSea = vec3(0.004, 0.022, 0.095);\n      vec3 midSea = vec3(0.008, 0.068, 0.21);\n      vec3 reef = vec3(0.018, 0.34, 0.46);\n      vec3 ocean = mix(deepSea, midSea, smoothstep(0.28, 0.46, elev));\n      ocean = mix(ocean, reef, smoothstep(0.45, 0.502, elev));\n\n      // Latitude-accurate climate belts (equatorial rainforest -> Sahara deserts -> temperate -> alpine)\n      float arid = smoothstep(0.14, 0.32, lat) * (1.0 - smoothstep(0.46, 0.62, lat));\n      float humidity = clamp(fbm3Fast(rn * 5.2 + 3.4) - arid * 0.45, 0.0, 1.0);\n      vec3 jungle = vec3(0.022, 0.115, 0.042);\n      vec3 tempForest = vec3(0.055, 0.165, 0.065);\n      vec3 sahara = vec3(0.56, 0.40, 0.22);\n      vec3 rock = vec3(0.32, 0.28, 0.24);\n      vec3 snow = vec3(0.86, 0.90, 0.95);\n      vec3 land = mix(sahara, mix(tempForest, jungle, smoothstep(0.0, 0.25, 0.35 - lat)), smoothstep(0.28, 0.58, humidity));\n      land = mix(land, rock, smoothstep(0.64, 0.78, elev));\n      land = mix(land, snow, smoothstep(0.76, 0.88, elev + ridge * 0.10));\n\n      float isLand = smoothstep(0.496, 0.508, elev);\n      vec3 surf = mix(ocean, land, isLand);\n      float ice = smoothstep(0.79, 0.89, lat + micro * 0.11);\n      surf = mix(surf, snow, ice);\n\n      // Real tangent-basis mountain relief normal for dramatic sunlit terminator shadows!\n      vec3 tang = normalize(cross(vec3(0.0, 1.0, 0.01), n));\n      vec3 bitg = cross(n, tang);\n      float mDx = fbm3Fast((rn + vec3(0.06, 0.0, 0.0)) * 8.5) - fbm3Fast((rn - vec3(0.06, 0.0, 0.0)) * 8.5);\n      float mDz = fbm3Fast((rn + vec3(0.0, 0.0, 0.06)) * 8.5) - fbm3Fast((rn - vec3(0.0, 0.0, 0.06)) * 8.5);\n      vec3 litN = normalize(n - (tang * mDx + bitg * mDz) * mix(0.10, 1.85, isLand));\n\n      // Crisp wispy cyclonic cloud spirals + projected cloud shadows cast onto surface below!\n      vec3 cn = n;\n      cn.xz = rot2(t * rotSpd * 1.25 + 0.5) * cn.xz;\n      float cw = fbm3Fast(cn * 2.5);\n      float cTex = fbm3(cn * 5.4 + vec3(cw * 1.4, -cw * 0.85, 0.0));\n      float clouds = smoothstep(mix(0.68, 0.40, cloudAmt), 0.90, cTex);\n      // Sample clouds shifted slightly toward sun to cast real soft shadows on continents & ocean!\n      vec3 cShN = normalize(cn + sunDir * 0.048);\n      float cShTex = fbm3Fast(cShN * 5.4 + vec3(cw * 1.4, -cw * 0.85, 0.0));\n      float cloudShadow = 1.0 - 0.58 * smoothstep(mix(0.66, 0.38, cloudAmt), 0.92, cShTex);\n\n      float ndl = dot(n, sunDir);\n      float day = smoothstep(-0.08, 0.24, ndl);\n      float ndv = clamp(dot(n, -rd), 0.0, 1.0);\n\n      // Physical GGX ocean sun glint + warm terminator Mie scatter\n      float oceanRough = mix(0.11, 0.28, micro);\n      vec3 oceanSpec = pbrDirect(n, -rd, sunDir, vec3(2.2, 1.65, 1.15), vec3(0.04), 0.0, oceanRough) * (1.0 - isLand) * (1.0 - clouds) * day * cloudShadow;\n      float dayLit = (0.02 + max(dot(litN, sunDir), 0.0) * 1.22) * cloudShadow;\n      vec3 dayCol = mix(surf * dayLit, vec3(0.94, 0.95, 0.99) * (0.06 + max(ndl, 0.0) * 1.06), clouds * 0.84) + oceanSpec;\n\n      // Ultra-crisp pinpoint golden metropolis spark clusters (zero blobby melted gold!)\n      float region = smoothstep(0.46, 0.76, fbm3Fast(rn * 6.8));\n      float sparks = pow(max(noise3(rn * 88.0), 0.0), 10.5);\n      float hubs = pow(max(noise3(rn * 48.0 + 3.1), 0.0), 9.0);\n      float coast = smoothstep(0.485, 0.515, elev) * (1.0 - smoothstep(0.53, 0.64, elev));\n      vec3 cityLights = vec3(1.55, 0.88, 0.28) * (sparks * 2.4 + hubs * 2.2) * region * (coast * 2.2 + isLand * 0.65) * (1.0 - ice) * (1.0 - clouds * 0.82);\n\n      // Delicate emerald-cyan polar aurora ribbons crowning the night-side poles\n      float aurBand = exp(-pow((lat - 0.82) * 16.0, 2.0));\n      float aurWave = pow(max(0.5 + 0.5 * sin(atan(rn.z, rn.x) * 6.0 + t * 0.85 + warp * 4.0), 0.0), 3.0);\n      vec3 aurora = vec3(0.14, 1.15, 0.78) * aurBand * aurWave * (1.0 - day * 0.85) * 0.75;\n\n      col = mix(cityLights + aurora + surf * 0.008, dayCol + aurora * 0.2, day);\n\n      // Thin electric sapphire Rayleigh halo with warm amber sunset terminator glow!\n      float limb = pow(1.0 - ndv, 4.2);\n      vec3 atmo = mix(vec3(0.14, 0.58, 1.38), vec3(1.35, 0.44, 0.14), smoothstep(0.10, -0.06, ndl) * smoothstep(-0.28, -0.04, ndl));\n      col += atmo * limb * (0.24 + 1.05 * max(ndl + 0.20, 0.0));\n    }\n  } else {\n    float hAtmo = max(length(cross(ro, rd)) - pR, 0.0);\n    if (hAtmo < 0.65) {\n      col += vec3(0.18, 0.64, 1.42) * exp(-hAtmo * 9.5) * 0.78;\n    }\n  }\n\n  fragColor = vec4(safeColor(col), 1.0);\n}\n",
  "scene_quantum_atom": "// Scene 21: QUANTUM ORBITAL — Volumetric 3D Hydrogen Wavefunction |ψ(n,l,m)|²\n// Morphs smoothly between real analytic spherical harmonics (2p_z, 3d_z2, 3d_xz, 4f_xyz)\n// glowing in volumetric sapphire/amber/magenta electron probability clouds!\n\nout vec4 fragColor;\n\nfloat orbitalDensity(vec3 p, float mode, float t) {\n  float r = max(length(p), 0.05);\n  vec3 n = p / r;\n  float cosT = n.y;\n  float sinT = sqrt(max(1.0 - cosT * cosT, 0.0));\n  float phi = atan(n.z, n.x) + t * 0.25;\n\n  // Real spherical harmonic angular lobes\n  float y2p = abs(cosT);\n  float y3dz2 = abs(3.0 * cosT * cosT - 1.0) * 0.52;\n  float y3dxz = abs(sinT * cosT * cos(phi)) * 2.1;\n  float y4f = abs(sinT * sinT * cosT * sin(2.0 * phi)) * 3.1;\n\n  float radial = pow(r, 1.35) * exp(-r * 1.04) * 1.95;\n  float psi;\n  if (mode < 0.33) psi = mix(y2p, y3dz2, mode / 0.33);\n  else if (mode < 0.66) psi = mix(y3dz2, y3dxz, (mode - 0.33) / 0.33);\n  else psi = mix(y3dxz, y4f, (mode - 0.66) / 0.34);\n\n  // Crisp nodal shell contour bands\n  float node = abs(cos(r * 1.05 - 0.45));\n  return pow(max(psi * radial * (0.35 + 0.65 * node), 0.0), 2.55);\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  float t = u_worldTime;\n  float mode = fract(u_paramA + t * 0.035);\n  float gain = mix(0.55, 1.75, u_paramB);\n  float phaseCol = u_paramC;\n\n  vec3 bg = mix(vec3(0.002, 0.004, 0.010), vec3(0.006, 0.005, 0.016), smoothstep(-0.5, 0.6, rd.y));\n  bg += deepSpaceSky(rd, u_seed + 0.14) * 0.42;\n\n  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 78;\n  float maxD = 24.0;\n  float dt = maxD / float(steps);\n  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.5;\n  float dist = 3.2 + dt * (0.5 + jitter);\n  vec3 accum = vec3(0.0);\n\n  vec3 cPos = mix(vec3(0.12, 0.88, 1.42), vec3(0.28, 1.25, 0.82), phaseCol);\n  vec3 cNeg = mix(vec3(1.32, 0.28, 0.68), vec3(1.28, 0.78, 0.22), phaseCol);\n\n  for (int i = 0; i < 80; i++) {\n    if (i >= steps) break;\n    vec3 p = ro + rd * dist;\n    float r = length(p);\n    if (r < 6.4) {\n      float dens = orbitalDensity(p, mode, t);\n      if (dens > 0.008) {\n        // Subtle crisp quantum probability spark grains inside lobes!\n        float grain = 0.65 + 0.65 * pow(max(noise3(p * 12.0 + vec3(t * 0.8)), 0.0), 3.0);\n        vec3 lobCol = (p.y >= 0.0) ? cPos : cNeg;\n        accum += lobCol * dens * grain * dt * 1.12 * gain * (0.9 + 0.22 * u_audioHigh);\n      }\n      // Crisp atomic nucleus beacon\n      accum += vec3(1.45, 1.35, 1.15) * exp(-r * r * 38.0) * dt * 1.4;\n    }\n    dist += dt;\n  }\n\n  fragColor = vec4(safeColor(bg + accum), 1.0);\n}\n",
  "scene_biolum_forest": "// Scene 22: SPORE GROVE — v11 Bulletproof Avatar-Pandora Bioluminescent Mushroom Sanctuary\n// Zero NaN, blazing fast (zero fbm2 inside mushroom loop)! Polar-folded glowing canopies,\n// luminous fluted gill undersides, curved organic stems, misty twilight god-rays, floating\n// golden spores, & towering crescent alien moon hanging overhead!\n\nout vec4 fragColor;\n\nfloat floorHeight(vec2 xz) {\n  return -2.2 + 0.34 * sin(xz.x * 0.42) * cos(xz.y * 0.38) + 0.16 * sin(length(xz) * 0.65);\n}\n\nfloat mapSingleMushroom(vec3 q, float h, float capR, out float isCap) {\n  vec3 sq = q;\n  sq.x -= sin(sq.y * 1.25) * 0.14;\n  float stemR = mix(0.14, 0.068, clamp(sq.y / max(h, 0.2), 0.0, 1.0));\n  float stem = max(length(sq.xz) - stemR, max(-sq.y, sq.y - h));\n\n  vec3 cq = q - vec3(sin(h * 1.25) * 0.14, h, 0.0);\n  float cap = length(cq * vec3(1.0, 2.15, 1.0)) - capR;\n  cap = max(cap, -(cq.y + 0.12));\n  if (cap < stem) { isCap = 1.0; return cap; }\n  isCap = 0.0;\n  return stem;\n}\n\nvec2 mapGrove(vec3 p, float t) {\n  float fy = floorHeight(p.xz);\n  vec2 res = vec2(p.y - fy, 0.0);\n\n  // Hero central giant bioluminescent mushroom tree\n  float isCap;\n  float dHero = mapSingleMushroom(p - vec3(0.0, floorHeight(vec2(0.0)), 0.0), 2.55, 1.38, isCap);\n  if (dHero < res.x) res = vec2(dHero, isCap > 0.5 ? 1.0 : 3.0);\n\n  // Polar-folded ring of 6 DISTINCT round bioluminescent mushrooms (fixed sector bisector!)\n  float rXZ = length(p.xz);\n  float ang = (rXZ > 1e-4) ? atan(p.z, p.x) : 0.0;\n  float sec = TAU / 6.0;\n  float id = floor(ang / sec + 0.5);\n  float a = ang - id * sec;\n  float rad = 3.25;\n  vec3 fp = vec3(cos(a) * rXZ, p.y, sin(a) * rXZ);\n  vec3 mp = vec3(rad, floorHeight(vec2(cos(id * sec) * rad, sin(id * sec) * rad)), 0.0);\n  float mh = 1.68 + 0.36 * cos(id * 1.7 + u_seed * 0.6);\n  float mcr = 0.86 + 0.14 * sin(id * 2.9);\n  float dRing = mapSingleMushroom(fp - mp, mh, mcr, isCap);\n  if (dRing < res.x) {\n    float capMat = (mod(abs(id), 2.0) < 0.5) ? 2.0 : 1.0;\n    res = vec2(dRing, isCap > 0.5 ? capMat : 3.0);\n  }\n  return res;\n}\n\nvec3 groveSky(vec3 rd, float t) {\n  vec3 d = normalize(rd + vec3(1e-6));\n  vec3 zenith = vec3(0.006, 0.014, 0.042);\n  vec3 hor = vec3(0.018, 0.072, 0.135);\n  vec3 col = mix(hor, zenith, smoothstep(-0.08, 0.62, d.y));\n  col += deepSpaceSky(d, u_seed + 0.63) * smoothstep(0.04, 0.52, d.y) * 0.58;\n\n  // Apollo-grade cratered moon centered cleanly below top HUD bar in open sky!\n  vec3 mDir = normalize(vec3(-0.34, 0.06, -1.0));\n  vec3 mPos = mDir * 14.0;\n  float mR = 1.42;\n  float b = dot(mPos, d);\n  float disc = b * b - (dot(mPos, mPos) - mR * mR);\n  if (disc > 0.0 && b > 0.0 && d.y > 0.05) {\n    float th = b - sqrt(disc);\n    vec3 mn = normalize(d * th - mPos);\n    vec3 mCol = craterMoon(mn, normalize(vec3(-0.78, 0.35, 0.35)), vec3(0.86, 0.96, 1.08), vec3(0.012, 0.028, 0.062), 6.0);\n    float edgeAA = smoothstep(0.0, 0.10, disc / (mR * mR));\n    col = mix(col, mCol, smoothstep(0.05, 0.14, d.y) * 0.94 * edgeAA);\n  }\n  return col;\n}\n\nvoid main() {\n  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n  float t = u_worldTime;\n  float bio = mix(0.62, 1.48, u_paramA);\n  float mist = mix(0.025, 0.082, u_paramB);\n\n  vec3 bg = groveSky(rd, t);\n  vec3 cCyan = vec3(0.10, 1.18, 0.98);\n  vec3 cViolet = vec3(1.08, 0.28, 1.24);\n  vec3 cAmber = vec3(1.25, 0.82, 0.32);\n\n  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 76;\n  float dist = 0.0;\n  float mat = 0.0;\n  bool hit = false;\n  vec3 p = ro;\n  vec3 glow = vec3(0.0);\n\n  for (int i = 0; i < 76; i++) {\n    if (i >= steps) break;\n    p = ro + rd * dist;\n    vec2 m = mapGrove(p, t);\n    // Soft bioluminescent aura wrapping hero canopy & ring\n    float dHeroGlow = length(p - vec3(0.0, 0.4, 0.0));\n    glow += cCyan * exp(-dHeroGlow * 0.95) * 0.012 * bio;\n    if (m.x < 0.018 * (1.0 + dist * 0.04)) {\n      hit = true;\n      mat = m.y;\n      break;\n    }\n    dist += max(m.x * 0.78, 0.045);\n    if (dist > 34.0) break;\n  }\n\n  vec3 col = bg;\n  if (hit) {\n    float e = 0.024;\n    float d0 = mapGrove(p, t).x;\n    vec3 n = normalize(vec3(\n      mapGrove(p + vec3(e, 0.0, 0.0), t).x - d0,\n      mapGrove(p + vec3(0.0, e, 0.0), t).x - d0,\n      mapGrove(p + vec3(0.0, 0.0, e), t).x - d0\n    ) + vec3(1e-6));\n    float ndv = clamp(dot(n, -rd), 0.0, 1.0);\n    float fres = pow(max(1.0 - ndv, 0.0), 2.5);\n    // 4-tap hemispheric AO casts realistic soft shadows under every mushroom cap!\n    float ao = 0.0, wAO = 1.0;\n    for (int j = 1; j <= 4; j++) {\n      float h = 0.16 * float(j);\n      ao += (h - mapGrove(p + n * h, t).x) * wAO;\n      wAO *= 0.62;\n    }\n    ao = clamp(1.0 - ao * 1.15, 0.22, 1.0);\n    vec3 lMoon = normalize(vec3(0.22, 0.38, -1.0));\n    vec3 env = envReflection(reflect(rd, n), cCyan * 0.45, cViolet * 0.45);\n\n    if (mat > 0.5 && mat < 2.5) {\n      // Silky translucent Avatar umbrella dome with crisp radial bioluminescent ribs & tiny pin-light spores\n      vec3 gCol = (mat < 1.5) ? cCyan : cViolet;\n      float radAng = atan(p.z, p.x + 1e-5);\n      float ribs = 0.45 + 0.55 * pow(max(0.5 + 0.5 * sin(radAng * 32.0), 0.0), 2.5);\n      float pin = pow(max(noise3(p * 34.0 + vec3(0.0, t * 0.04, 0.0)), 0.0), 9.0) * 3.8;\n      float gill = smoothstep(0.18, -0.45, n.y) * (0.45 + 0.55 * sin(radAng * 36.0));\n      vec3 capBase = gCol * (0.08 + 0.16 * ribs);\n      col = pbrDirect(n, -rd, lMoon, vec3(0.55, 0.78, 1.05), capBase, 0.0, 0.22) * ao;\n      col += pbrIBL(n, -rd, capBase, 0.04, 0.20, env * 0.48, capBase * 0.28, ao);\n      col += gCol * (0.72 * fres + 0.34 * ribs * (0.25 + 0.75 * fres) + 0.65 * pin + 0.96 * gill) * bio * ao;\n    } else if (mat > 2.5) {\n      // Fibrous translucent pale teal stem with subtle vertical ridges\n      float fiber = 0.72 + 0.28 * sin(atan(p.z, p.x + 1e-5) * 18.0 + p.y * 4.0);\n      vec3 stemC = vec3(0.06, 0.14, 0.20) * fiber;\n      col = pbrDirect(n, -rd, lMoon, vec3(0.45, 0.68, 0.92), stemC, 0.0, 0.68) * ao;\n      col += mix(cCyan, cViolet, 0.32) * (0.18 + 0.48 * fres) * bio * 0.52 * ao;\n    } else {\n      // Velvety moss hill + glistening twilight rain puddles reflecting glowing caps!\n      float moss = noise2(p.xz * 2.2) * 0.62 + noise2(p.xz * 5.8) * 0.38;\n      float puddle = smoothstep(0.58, 0.80, noise2(p.xz * 0.85 + 2.4));\n      vec3 fn = normalize(n + vec3((moss - 0.5) * 0.18 * (1.0 - puddle), 0.0, (moss - 0.5) * 0.18 * (1.0 - puddle)));\n      float underHero = exp(-length(p.xz) * 0.68);\n      float underRing = exp(-abs(length(p.xz) - 3.25) * 1.15);\n      vec3 mAlb = mix(vec3(0.010, 0.032, 0.042), vec3(0.022, 0.048, 0.038), moss);\n      // Real 1-bounce puddle reflection of glowing mushroom caps above!\n      vec3 poolEnv = env;\n      if (puddle > 0.12) {\n        vec3 rDir = reflect(rd, fn);\n        float rDist = 0.1;\n        for (int k = 0; k < 16; k++) {\n          vec3 rp = p + fn * 0.06 + rDir * rDist;\n          vec2 rm = mapGrove(rp, t);\n          if (rm.x < 0.04) {\n            poolEnv = (rm.y > 0.5 && rm.y < 1.5) ? cCyan * 1.15 : (rm.y > 1.5 && rm.y < 2.5) ? cViolet * 1.15 : poolEnv * 0.3;\n            break;\n          }\n          rDist += max(rm.x * 0.85, 0.12);\n          if (rDist > 9.0) break;\n        }\n      }\n      col = pbrDirect(fn, -rd, lMoon, vec3(0.42, 0.65, 0.95), mAlb, 0.0, mix(0.84, 0.05, puddle)) * ao;\n      col += pbrIBL(fn, -rd, mAlb, 0.04, mix(0.80, 0.05, puddle), poolEnv * (0.18 + 0.95 * puddle), mAlb * 0.4, ao);\n      col += mix(cCyan, cViolet, moss) * (underHero * 0.46 + underRing * 0.34) * bio * ao;\n    }\n    col = mix(col, bg + cCyan * 0.05, 1.0 - exp(-dist * mist));\n  }\n\n  // Drifting golden firefly spores\n  for (int l = 0; l < 2; l++) {\n    vec3 sp = rd * (l == 0 ? 16.0 : 28.0) + vec3(sin(t * 0.22) * 0.8, -t * 0.28, cos(t * 0.18) * 0.6);\n    vec3 id = floor(sp);\n    vec3 f = fract(sp) - 0.5;\n    vec3 rnd = hash33(id + float(l) * 23.1);\n    if (rnd.x > 0.94) {\n      float dd = length(f - (rnd - 0.5) * 0.55);\n      float tw = 0.5 + 0.5 * sin(t * 3.4 + rnd.y * 18.0);\n      col += mix(cAmber, cCyan, rnd.z) * exp(-dd * dd * 115.0) * tw * 0.95;\n    }\n  }\n\n  fragColor = vec4(safeColor(col + glow), 1.0);\n}\n",
  "scene_cycles_pt": "// Scene 23: CYCLES CORE — Real-Time Progressive Monte Carlo Global-Illumination Path Tracer!\n// True 4-bounce indirect GI, real crimson/sapphire wall color bleeding, analytical soft area-light\n// shadows, mirror gold/chrome, & dielectric optical glass (IOR 1.52) with real internal refraction!\n// Accumulates live frame-by-frame via the engine's RGBA16F ping-pong Halton buffer (SPP counter).\n\nout vec4 fragColor;\n\nuint rngState;\nuint pcgHash() {\n  rngState = rngState * 747796405u + 2891336453u;\n  uint w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;\n  return (w >> 22u) ^ w;\n}\nfloat rand01() {\n  return float(pcgHash()) * (1.0 / 4294967296.0);\n}\n\nvec3 sampleCosineHemisphere(vec3 n) {\n  float r1 = rand01();\n  float r2 = rand01();\n  float phi = TAU * r1;\n  float sq = sqrt(r2);\n  vec3 t = normalize(cross((abs(n.y) < 0.99) ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), n));\n  vec3 b = cross(n, t);\n  return normalize(t * (cos(phi) * sq) + b * (sin(phi) * sq) + n * sqrt(max(1.0 - r2, 0.0)));\n}\n\nstruct HitInfo {\n  float t;\n  vec3 p;\n  vec3 n;\n  vec3 albedo;\n  vec3 emit;\n  float matType; // 0=diffuse, 1=metal, 2=glass, 3=light\n  float rough;\n  bool frontFace;\n};\n\nvoid hitSphere(vec3 ro, vec3 rd, vec3 center, float radius, vec3 albedo, vec3 emit, float matType, float rough, inout HitInfo best) {\n  vec3 oc = ro - center;\n  float b = dot(oc, rd);\n  float c = dot(oc, oc) - radius * radius;\n  float disc = b * b - c;\n  if (disc <= 0.0) return;\n  float sq = sqrt(disc);\n  float t = -b - sq;\n  if (t < 0.002) t = -b + sq;\n  if (t < 0.002 || t >= best.t) return;\n  vec3 p = ro + rd * t;\n  vec3 outN = (p - center) / radius;\n  bool ff = dot(rd, outN) < 0.0;\n  best.t = t;\n  best.p = p;\n  best.n = ff ? outN : -outN;\n  best.albedo = albedo;\n  best.emit = emit;\n  best.matType = matType;\n  best.rough = rough;\n  best.frontFace = ff;\n}\n\nvoid hitPlaneAxis(vec3 ro, vec3 rd, int axis, float val, float uMin, float uMax, float vMin, float vMax, vec3 outN, vec3 albedo, vec3 emit, float matType, float rough, inout HitInfo best) {\n  float rdo = (axis == 0) ? rd.x : (axis == 1) ? rd.y : rd.z;\n  if (abs(rdo) < 1e-5) return;\n  float roo = (axis == 0) ? ro.x : (axis == 1) ? ro.y : ro.z;\n  float t = (val - roo) / rdo;\n  if (t < 0.002 || t >= best.t) return;\n  vec3 p = ro + rd * t;\n  float u = (axis == 0) ? p.y : (axis == 1) ? p.x : p.x;\n  float v = (axis == 0) ? p.z : (axis == 1) ? p.z : p.y;\n  if (u < uMin || u > uMax || v < vMin || v > vMax) return;\n  best.t = t;\n  best.p = p;\n  best.n = (dot(rd, outN) < 0.0) ? outN : -outN;\n  best.albedo = albedo;\n  best.emit = emit;\n  best.matType = matType;\n  best.rough = rough;\n  best.frontFace = true;\n}\n\nHitInfo traceScene(vec3 ro, vec3 rd) {\n  HitInfo h;\n  h.t = 1e6;\n  h.p = vec3(0.0);\n  h.n = vec3(0.0, 1.0, 0.0);\n  h.albedo = vec3(0.0);\n  h.emit = vec3(0.0);\n  h.matType = 0.0;\n  h.rough = 1.0;\n  h.frontFace = true;\n\n  float lightWarm = mix(0.65, 1.35, u_paramA);\n  float metalRough = mix(0.01, 0.28, u_paramB);\n  float accentOn = u_paramC;\n\n  // Matte architectural Cornell studio enclosure (room: x[-3.4,3.4], y[-2.0,3.2], z[-3.6,6.5])\n  hitPlaneAxis(ro, rd, 1, -2.0, -3.4, 3.4, -3.6, 6.5, vec3(0.0, 1.0, 0.0), vec3(0.76, 0.74, 0.71), vec3(0.0), 0.0, 0.9, h);\n  hitPlaneAxis(ro, rd, 1,  3.2, -3.4, 3.4, -3.6, 6.5, vec3(0.0, -1.0, 0.0), vec3(0.76, 0.75, 0.73), vec3(0.0), 0.0, 1.0, h);\n  hitPlaneAxis(ro, rd, 2, -3.6, -3.4, 3.4, -2.0, 3.2, vec3(0.0, 0.0, 1.0), vec3(0.78, 0.76, 0.74), vec3(0.0), 0.0, 1.0, h);\n  // Rich ruby-crimson left wall & deep sapphire-cobalt right wall (bleeds real colored GI!)\n  hitPlaneAxis(ro, rd, 0, -3.4, -2.0, 3.2, -3.6, 6.5, vec3(1.0, 0.0, 0.0), vec3(0.72, 0.11, 0.12), vec3(0.0), 0.0, 1.0, h);\n  hitPlaneAxis(ro, rd, 0,  3.4, -2.0, 3.2, -3.6, 6.5, vec3(-1.0, 0.0, 0.0), vec3(0.09, 0.28, 0.68), vec3(0.0), 0.0, 1.0, h);\n\n  // Larger recessed soft overhead rectangular area light (illuminates refracting glass beautifully!)\n  vec3 lightCol = mix(vec3(0.95, 1.05, 1.35), vec3(1.38, 0.98, 0.65), clamp(lightWarm - 0.5, 0.0, 1.0)) * 8.2;\n  hitPlaneAxis(ro, rd, 1, 3.185, -1.65, 1.65, -1.75, 1.15, vec3(0.0, -1.0, 0.0), vec3(1.0), lightCol, 3.0, 0.0, h);\n\n  // Hero 1: Large mirror brushed-gold sphere (rear left)\n  hitSphere(ro, rd, vec3(-1.25, -0.78, -1.15), 1.22, vec3(0.98, 0.76, 0.36), vec3(0.0), 1.0, metalRough, h);\n  // Hero 2: Optical dielectric glass/crystal sphere (front right — real Snell refraction & internal reflections!)\n  hitSphere(ro, rd, vec3(1.18, -0.96, -0.15), 1.04, vec3(0.96, 0.99, 1.0), vec3(0.0), 2.0, 0.0, h);\n  // Hero 3: Mirror silver chrome orb (rear right)\n  hitSphere(ro, rd, vec3(1.35, -1.15, -2.25), 0.85, vec3(0.92, 0.94, 0.97), vec3(0.0), 1.0, 0.025, h);\n  // Hero 4: Warm matte terracotta ceramic sphere (foreground left)\n  hitSphere(ro, rd, vec3(-0.32, -1.48, 0.92), 0.52, vec3(0.84, 0.42, 0.24), vec3(0.0), 0.0, 1.0, h);\n  // Hero 5: Floating glowing porcelain-gold filament orb (accent bounced GI!)\n  if (accentOn > 0.1) {\n    hitSphere(ro, rd, vec3(-2.15, 0.72, -1.95), 0.36, vec3(1.0), vec3(1.6, 0.68, 0.22) * (5.5 * accentOn), 3.0, 0.0, h);\n    hitSphere(ro, rd, vec3(2.25, 0.85, -2.10), 0.28, vec3(1.0), vec3(0.22, 0.85, 1.65) * (5.2 * accentOn), 3.0, 0.0, h);\n  }\n  return h;\n}\n\nvoid main() {\n  uint px = uint(gl_FragCoord.x);\n  uint py = uint(gl_FragCoord.y);\n  rngState = (px * 1973u + py * 9277u + uint(u_frameIdx + 1) * 26699u) | 1u;\n\n  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;\n  vec3 ro = u_camPos;\n  vec3 rd = getCameraRay(ndc);\n\n  vec3 throughput = vec3(1.0);\n  vec3 radiance = vec3(0.0);\n\n  // Subtle floor matte variation on first bounce\n  for (int bounce = 0; bounce < 6; bounce++) {\n    HitInfo h = traceScene(ro, rd);\n    if (h.t > 1e5) {\n      radiance += throughput * mix(vec3(0.02, 0.03, 0.06), vec3(0.06, 0.08, 0.14), clamp(rd.y * 0.5 + 0.5, 0.0, 1.0));\n      break;\n    }\n\n    // Subtle stone variation on matte white room floor\n    vec3 albedo = h.albedo;\n    if (h.matType < 0.5 && h.p.y < -1.99) {\n      float m = fbm2(h.p.xz * 1.15);\n      albedo *= mix(0.86, 1.08, m);\n    }\n\n    if (h.matType > 2.5) {\n      radiance += throughput * h.emit;\n      break;\n    }\n\n    if (h.matType < 0.5) {\n      // Lambertian diffuse global illumination bounce (cosine-weighted hemisphere!)\n      throughput *= albedo;\n      ro = h.p + h.n * 0.0025;\n      rd = sampleCosineHemisphere(h.n);\n    } else if (h.matType < 1.5) {\n      // Specular metallic conductor with micro-roughness scatter\n      vec3 refl = reflect(rd, h.n);\n      vec3 fuzz = sampleCosineHemisphere(h.n) * h.rough;\n      throughput *= albedo;\n      ro = h.p + h.n * 0.0025;\n      rd = normalize(refl + fuzz);\n      if (dot(rd, h.n) <= 0.0) break;\n    } else {\n      // Physical dielectric optical glass (Snell refraction + Schlick Fresnel + internal reflection!)\n      float ior = 1.52;\n      float eta = h.frontFace ? (1.0 / ior) : ior;\n      float cosT = min(dot(-rd, h.n), 1.0);\n      float sinT2 = eta * eta * max(1.0 - cosT * cosT, 0.0);\n      float r0 = (1.0 - eta) / (1.0 + eta);\n      r0 = r0 * r0;\n      float schlick = r0 + (1.0 - r0) * pow(1.0 - cosT, 5.0);\n      vec3 nextDir;\n      if (sinT2 > 1.0 || schlick > rand01()) {\n        nextDir = reflect(rd, h.n);\n        ro = h.p + h.n * 0.0025;\n      } else {\n        nextDir = refract(rd, h.n, eta);\n        ro = h.p - h.n * 0.0025;\n      }\n      if (!h.frontFace) {\n        // Subtle aquamarine glass absorption across interior traversal\n        throughput *= exp(-vec3(0.06, 0.015, 0.008) * h.t);\n      }\n      throughput *= albedo;\n      rd = normalize(nextDir + vec3(1e-6));\n    }\n\n    // Clamp extreme fireflies gracefully after bounce 1\n    if (bounce >= 2) {\n      float p = clamp(max(throughput.r, max(throughput.g, throughput.b)), 0.08, 0.95);\n      if (rand01() > p) break;\n      throughput /= p;\n    }\n  }\n\n  // Soft per-sample firefly clamp preserves silky highlights without sparkling white dots!\n  vec3 outC = min(safeColor(radiance), vec3(12.0));\n  fragColor = vec4(outC, 1.0);\n}\n"
};

/* ===== core/worlds.js ===== */
// World Registry — Metadata, color accents, parameter labels, camera presets, & Director's Cut chapters.
window.HZ_WORLDS = [
  {
    id: 'gargantua',
    index: '01',
    name: 'GARGANTUA',
    shortName: 'SINGULARITY',
    tagline: 'Kerr Black Hole · Relativistic Geodesic Raytracer',
    shader: 'scene_gargantua',
    accent: '#ff9d4a',
    accent2: '#58b8ff',
    glow: 'rgba(255, 157, 74, 0.36)',
    cam: { dist: 14.5, yaw: -0.52, pitch: 0.088, fov: 46, target: [0, 0.05, 0] },
    params: { a: 0.62, b: 0.58, c: 0.54 },
    paramLabels: ['Kerr Spin (a*)', 'Disk Shear Velocity', 'Plasma Temperature'],
    scienceNote: 'Photons integrate d²x/dλ² = −3/2·rₛ·h²·x/r⁵ producing exact lensed arcs & photon sphere at 1.5 rₛ.',
    supportsProbes: true,
    supportsGrid: true,
    audioMood: 'gargantua',
    directorPath: [
      { dist: 21.0, yaw: -1.1, pitch: 0.22, fov: 46, target: [0, 0.2, 0] },
      { dist: 12.2, yaw: -0.35, pitch: 0.085, fov: 54, target: [0, 0.05, 0] },
      { dist: 8.6,  yaw: 0.72, pitch: 0.28, fov: 58, target: [0, 0.0, 0] },
    ],
  },
  {
    id: 'pulsar',
    index: '02',
    name: 'PSR J0737',
    shortName: 'PULSARS',
    tagline: 'Binary Neutron Star Inspiral · Gravitational Waves',
    shader: 'scene_pulsar',
    accent: '#4cd8ff',
    accent2: '#b678ff',
    glow: 'rgba(76, 216, 255, 0.36)',
    cam: { dist: 13.5, yaw: 0.45, pitch: 0.42, fov: 50, target: [0, 0, 0] },
    params: { a: 0.55, b: 0.72, c: 0.60 },
    paramLabels: ['Inspiral Frequency', 'Jet Luminosity', 'Spacetime Strain (h)'],
    scienceNote: 'Twin 1.4 M☉ neutron stars emit quadrupole gravitational-wave ripples as they spiral toward kilonova.',
    supportsProbes: true,
    supportsGrid: true,
    audioMood: 'pulsar',
    directorPath: [
      { dist: 16.5, yaw: 0.1, pitch: 0.56, fov: 48, target: [0, 0, 0] },
      { dist: 10.5, yaw: 1.45, pitch: 0.24, fov: 56, target: [0, 0.2, 0] },
      { dist: 12.8, yaw: 2.55, pitch: 0.48, fov: 50, target: [0, 0, 0] },
    ],
  },
  {
    id: 'hyperion',
    index: '03',
    name: 'HYPERION',
    shortName: 'MEGACITY',
    tagline: 'Dyson Cylinder Arcology · Volumetric Neon Canyon',
    shader: 'scene_hyperion',
    accent: '#ff4f9e',
    accent2: '#3be8ff',
    glow: 'rgba(255, 79, 158, 0.35)',
    cam: { dist: 9.0, yaw: 0.0, pitch: 0.06, fov: 62, target: [0, 0.8, 0] },
    params: { a: 0.58, b: 0.62, c: 0.52 },
    paramLabels: ['Cruise Velocity', 'Traffic Density', 'Haze / Atmosphere'],
    scienceNote: 'Procedural SDF megacity canyon with layered volumetric fog, reflective rainglass, & light-stream traffic.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'hyperion',
    directorPath: [
      { dist: 9.5, yaw: -0.18, pitch: 0.05, fov: 64, target: [0, 1.0, 0] },
      { dist: 6.5, yaw: 0.22, pitch: 0.14, fov: 68, target: [0, 1.6, 0] },
      { dist: 10.2, yaw: 0.0, pitch: -0.04, fov: 58, target: [0, 0.8, 0] },
    ],
  },
  {
    id: 'europa',
    index: '04',
    name: 'EUROPA ABYSS',
    shortName: 'EUROPA',
    tagline: 'Sub-Glacial Ocean · Bioluminescent Leviathans',
    shader: 'scene_europa',
    accent: '#30ffd4',
    accent2: '#4898ff',
    glow: 'rgba(48, 255, 212, 0.34)',
    cam: { dist: 10.8, yaw: 0.18, pitch: 0.06, fov: 58, target: [0, 0.3, 0] },
    params: { a: 0.55, b: 0.65, c: 0.58 },
    paramLabels: ['Caustic Shafts', 'Bioluminescence', 'Current Drift'],
    scienceNote: 'Raymarched ice-arch caverns beneath Europa’s crust with volumetric god-rays & procedural undulating jellyfish.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'europa',
    directorPath: [
      { dist: 11.5, yaw: -0.32, pitch: 0.12, fov: 56, target: [0, 0.4, 0] },
      { dist: 8.0, yaw: 0.26, pitch: -0.05, fov: 64, target: [0, 0.8, 0] },
      { dist: 10.5, yaw: 0.7, pitch: 0.18, fov: 55, target: [0, 0.2, 0] },
    ],
  },
  {
    id: 'quantum',
    index: '05',
    name: 'MANDELBOX IV',
    shortName: 'FRACTAL',
    tagline: '4D Orbit-Trap Cathedral · Iridescent Subsurface',
    shader: 'scene_quantum',
    accent: '#ffcf5c',
    accent2: '#a875ff',
    glow: 'rgba(255, 207, 92, 0.36)',
    cam: { dist: 7.8, yaw: 0.62, pitch: 0.28, fov: 54, target: [0, 0, 0] },
    params: { a: 0.46, b: 0.55, c: 0.62 },
    paramLabels: ['Fold Morph Factor', 'Orbit-Trap Glow', 'Metallic Specular'],
    scienceNote: 'Continuous box-fold & sphere-inversion fractal cathedral lit by volumetric shafts & golden orbit-trap veins.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 7.4, yaw: -0.2, pitch: 0.22, fov: 52, target: [0, 0, 0] },
      { dist: 4.8, yaw: 1.05, pitch: 0.12, fov: 60, target: [0, 0, 0] },
      { dist: 6.8, yaw: 2.1, pitch: 0.36, fov: 54, target: [0, 0, 0] },
    ],
  },
  {
    id: 'corona',
    index: '06',
    name: 'SOLARIS PRIME',
    shortName: 'SOLAR',
    tagline: 'Active Photosphere · Magnetic Coronal Loops',
    shader: 'scene_corona',
    accent: '#ff7034',
    accent2: '#ffdd66',
    glow: 'rgba(255, 112, 52, 0.40)',
    cam: { dist: 7.2, yaw: -0.4, pitch: 0.22, fov: 50, target: [0, 0, 0] },
    params: { a: 0.66, b: 0.68, c: 0.55 },
    paramLabels: ['Flare Activity', 'Granulation Detail', 'Coronal Plasma'],
    scienceNote: 'Convective granulation cells & arching volumetric magnetic flux loops radiating high-dynamic-range plasma.',
    supportsProbes: true,
    supportsGrid: false,
    audioMood: 'corona',
    directorPath: [
      { dist: 8.6, yaw: -0.8, pitch: 0.28, fov: 46, target: [0, 0, 0] },
      { dist: 5.2, yaw: 0.35, pitch: 0.12, fov: 56, target: [0, 0.15, 0] },
      { dist: 7.6, yaw: 1.45, pitch: 0.34, fov: 50, target: [0, 0, 0] },
    ],
  },
  {
    id: 'wormhole',
    index: '07',
    name: 'EINSTEIN-ROSEN',
    shortName: 'WORMHOLE',
    tagline: 'Traversable Morris-Thorne Bridge · Dual Universe',
    shader: 'scene_wormhole',
    accent: '#9b7dff',
    accent2: '#3cf0ff',
    glow: 'rgba(155, 125, 255, 0.38)',
    cam: { dist: 9.2, yaw: 0.28, pitch: 0.08, fov: 58, target: [0, 0, 0] },
    params: { a: 0.52, b: 0.58, c: 0.62 },
    paramLabels: ['Throat Radius', 'Portal Shear Drift', 'Transit Depth'],
    scienceNote: 'Rays passing through the spherical Morris-Thorne throat emerge smoothly inside a second galactic universe.',
    supportsProbes: true,
    supportsGrid: true,
    audioMood: 'wormhole',
    directorPath: [
      { dist: 10.6, yaw: -0.35, pitch: 0.14, fov: 54, target: [0, 0, 0] },
      { dist: 5.4, yaw: 0.22, pitch: 0.02, fov: 66, target: [0, 0, 0] },
      { dist: 9.8, yaw: 0.95, pitch: 0.24, fov: 56, target: [0, 0, 0] },
    ],
  },
  {
    id: 'oceanus',
    index: '08',
    name: 'OCEANUS',
    shortName: 'HORIZON',
    tagline: 'Volumetric Clouds · Alien Twin-Sun Ocean',
    shader: 'scene_oceanus',
    accent: '#ffb86c',
    accent2: '#5cb4ff',
    glow: 'rgba(255, 184, 108, 0.36)',
    cam: { dist: 10.6, yaw: 0.0, pitch: 0.095, fov: 56, target: [0, 0.65, 0] },
    params: { a: 0.56, b: 0.38, c: 0.62 },
    paramLabels: ['Wave Energy', 'Sun Elevation', 'Cloud Density'],
    scienceNote: 'Raymarched multi-octave ocean waves, Fresnel sky reflections, ringed gas giant, & sunlit cumulus clouds.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'oceanus',
    directorPath: [
      { dist: 12.0, yaw: -0.25, pitch: 0.12, fov: 54, target: [0, 0.5, 0] },
      { dist: 8.5, yaw: 0.18, pitch: 0.04, fov: 62, target: [0, 0.2, 0] },
      { dist: 11.0, yaw: 0.52, pitch: 0.18, fov: 52, target: [0, 0.8, 0] },
    ],
  },
  {
    id: 'carina',
    index: '09',
    name: 'CARINA PILLARS',
    shortName: 'NEBULA',
    tagline: 'Volumetric Dust Towers · Newborn Protostars',
    shader: 'scene_carina',
    accent: '#42d8ff',
    accent2: '#ff7a52',
    glow: 'rgba(66, 216, 255, 0.36)',
    cam: { dist: 13.8, yaw: -0.22, pitch: 0.06, fov: 52, target: [0, 0.6, -1.0] },
    params: { a: 0.58, b: 0.55, c: 0.62 },
    paramLabels: ['Dust Density', 'Protostar Power', 'Ionization Rim'],
    scienceNote: 'Volumetric emission-nebula towers eroded by UV winds from embedded O-type stars & bipolar jets.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'wormhole',
    directorPath: [
      { dist: 15.2, yaw: -0.5, pitch: 0.08, fov: 50, target: [0, 0.8, -1.0] },
      { dist: 10.6, yaw: 0.25, pitch: 0.14, fov: 58, target: [0, 1.2, -1.0] },
      { dist: 13.8, yaw: 0.65, pitch: 0.02, fov: 52, target: [0, 0.4, -1.0] },
    ],
  },
  {
    id: 'orrery',
    index: '10',
    name: 'CHRONOS ORRERY',
    shortName: 'ORRERY',
    tagline: 'Clockwork Brass Astrolabe · Gemstone Worlds',
    shader: 'scene_orrery',
    accent: '#ffd068',
    accent2: '#6ab4ff',
    glow: 'rgba(255, 208, 104, 0.36)',
    cam: { dist: 12.6, yaw: 0.52, pitch: 0.30, fov: 48, target: [0, 0, 0] },
    params: { a: 0.52, b: 0.62, c: 0.48 },
    paramLabels: ['Gear Speed', 'Brass Warmth', 'Gimbal Tilt'],
    scienceNote: 'Procedural SDF horology astrolabe with counter-rotating toothed gear rings & gemstone planets.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 11.2, yaw: -0.2, pitch: 0.42, fov: 46, target: [0, 0, 0] },
      { dist: 7.4, yaw: 1.05, pitch: 0.18, fov: 54, target: [0, 0, 0] },
      { dist: 10.2, yaw: 2.1, pitch: 0.36, fov: 48, target: [0, 0, 0] },
    ],
  },
  {
    id: 'ringworld',
    index: '11',
    name: 'EVENT RING',
    shortName: 'RINGWORLD',
    tagline: 'Spinning Orbital Megastructure · Continents & Hub Star',
    shader: 'scene_ringworld',
    accent: '#4ae0c8',
    accent2: '#ffbe6b',
    glow: 'rgba(74, 224, 200, 0.36)',
    cam: { dist: 15.8, yaw: 0.04, pitch: 0.22, fov: 62, target: [0, 0.2, 0] },
    params: { a: 0.32, b: 0.58, c: 0.22 },
    paramLabels: ['Ring Rotation', 'Cloud Cover', 'Solar Terminator'],
    scienceNote: 'Analytical cylindrical megastructure featuring continents, twilight coast cities, oceans, & hub star.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'oceanus',
    directorPath: [
      { dist: 15.8, yaw: -0.9, pitch: 0.26, fov: 56, target: [0, 0.2, 0] },
      { dist: 11.2, yaw: 0.42, pitch: 0.14, fov: 64, target: [0, 0.0, 0] },
      { dist: 14.2, yaw: 1.65, pitch: 0.32, fov: 58, target: [0, 0.4, 0] },
    ],
  },
  {
    id: 'tesseract',
    index: '12',
    name: 'TESSERACT',
    shortName: '4D BULK',
    tagline: 'Rotating 4D Hypercube · Infinite Golden Atrium',
    shader: 'scene_tesseract',
    accent: '#ffba52',
    accent2: '#3ee8ff',
    glow: 'rgba(255, 186, 82, 0.38)',
    cam: { dist: 9.2, yaw: 0.58, pitch: 0.28, fov: 56, target: [0, 0, 0] },
    params: { a: 0.52, b: 0.62, c: 0.72 },
    paramLabels: ['4D Rotation Rate', 'Golden Shafts', 'Atrium Lattice'],
    scienceNote: 'All 16 vertices & 32 edges undergo XW/YW/ZW 4D rotations before perspective projection into 3D.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 10.6, yaw: -0.35, pitch: 0.32, fov: 54, target: [0, 0, 0] },
      { dist: 7.2, yaw: 0.92, pitch: 0.14, fov: 64, target: [0, 0, 0] },
      { dist: 9.8, yaw: 2.15, pitch: 0.38, fov: 56, target: [0, 0, 0] },
    ],
  },
  {
    id: 'kilonova',
    index: '13',
    name: 'KILONOVA',
    shortName: 'SUPERNOVA',
    tagline: 'Rayleigh-Taylor Shock Shell · Pulsar Wind Nebula',
    shader: 'scene_kilonova',
    accent: '#ff6454',
    accent2: '#4cd8ff',
    glow: 'rgba(255, 100, 84, 0.38)',
    cam: { dist: 9.8, yaw: -0.35, pitch: 0.18, fov: 52, target: [0, 0, 0] },
    params: { a: 0.56, b: 0.68, c: 0.66 },
    paramLabels: ['Shell Expansion', 'Filament Web', 'Shockwave Glow'],
    scienceNote: 'Volumetric supernova blast shell sculpted by ridged turbulence around a pulsing millisecond magnetar.',
    supportsProbes: true,
    supportsGrid: false,
    audioMood: 'pulsar',
    directorPath: [
      { dist: 11.4, yaw: -0.8, pitch: 0.24, fov: 50, target: [0, 0, 0] },
      { dist: 7.6, yaw: 0.45, pitch: 0.10, fov: 58, target: [0, 0, 0] },
      { dist: 10.2, yaw: 1.55, pitch: 0.30, fov: 52, target: [0, 0, 0] },
    ],
  },
  {
    id: 'crystal',
    index: '14',
    name: 'CRYSTALLINE',
    shortName: 'GEODE',
    tagline: 'Faceted Amethyst & Sapphire Cavern · Prism Core',
    shader: 'scene_crystal',
    accent: '#c074ff',
    accent2: '#42d8ff',
    glow: 'rgba(192, 116, 255, 0.36)',
    cam: { dist: 10.2, yaw: 0.42, pitch: 0.22, fov: 52, target: [0, 0.3, 0] },
    params: { a: 0.58, b: 0.64, c: 0.52 },
    paramLabels: ['Spire Height', 'Core Luminosity', 'Iridescence'],
    scienceNote: 'Hexagonal faceted crystal spires lit by subsurface scattering & an orbiting harmonic octahedron prism.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 11.6, yaw: -0.25, pitch: 0.26, fov: 50, target: [0, 0.4, 0] },
      { dist: 7.8, yaw: 0.92, pitch: 0.14, fov: 58, target: [0, 0.5, 0] },
      { dist: 10.8, yaw: 1.85, pitch: 0.30, fov: 52, target: [0, 0.2, 0] },
    ],
  },
  {
    id: 'exoterrain',
    index: '15',
    name: 'EXOTERRAIN',
    shortName: 'CANYON',
    tagline: 'Martian Sunset Mesas · Crescent Moon Flyover',
    shader: 'scene_exoterrain',
    accent: '#ff8a4c',
    accent2: '#ffd485',
    glow: 'rgba(255, 138, 76, 0.36)',
    cam: { dist: 10.0, yaw: 0.0, pitch: 0.06, fov: 60, target: [0, 0.4, 0] },
    params: { a: 0.58, b: 0.44, c: 0.52 },
    paramLabels: ['Terrain Relief', 'Sun Elevation', 'Dust Haze'],
    scienceNote: 'Multi-octave ridged desert canyons with stepped sedimentary strata & a cratered crescent moon.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'oceanus',
    directorPath: [
      { dist: 11.0, yaw: -0.22, pitch: 0.08, fov: 60, target: [0, 0.5, 0] },
      { dist: 9.0, yaw: 0.20, pitch: 0.04, fov: 64, target: [0, 0.2, 0] },
      { dist: 10.5, yaw: 0.0, pitch: 0.14, fov: 58, target: [0, 0.8, 0] },
    ],
  },
  {
    id: 'dyson',
    index: '16',
    name: 'DYSON SPHERE',
    shortName: 'DYSON',
    tagline: 'Kardashev Type-II Geodesic Shell · Polar Beams',
    shader: 'scene_dyson',
    accent: '#40d8ff',
    accent2: '#ffaa44',
    glow: 'rgba(64, 216, 255, 0.36)',
    cam: { dist: 10.6, yaw: 0.48, pitch: 0.28, fov: 48, target: [0, 0, 0] },
    params: { a: 0.45, b: 0.62, c: 0.62 },
    paramLabels: ['Shell Aperture', 'Star Luminosity', 'Conduit Glow'],
    scienceNote: 'Rotating nested geodesic solar-collector shell harvesting stellar power through polar extraction beams.',
    supportsProbes: true,
    supportsGrid: false,
    audioMood: 'hyperion',
    directorPath: [
      { dist: 12.2, yaw: -0.35, pitch: 0.34, fov: 46, target: [0, 0, 0] },
      { dist: 8.4, yaw: 0.95, pitch: 0.16, fov: 54, target: [0, 0, 0] },
      { dist: 11.0, yaw: 2.0, pitch: 0.32, fov: 48, target: [0, 0, 0] },
    ],
  },
  {
    id: 'aurora',
    index: '17',
    name: 'AURORA FJORD',
    shortName: 'AURORA',
    tagline: 'Arctic Glacial Lake · Volumetric Northern Lights',
    shader: 'scene_aurora',
    accent: '#30f0a8',
    accent2: '#c068ff',
    glow: 'rgba(48, 240, 168, 0.36)',
    cam: { dist: 10.2, yaw: 0.0, pitch: 0.12, fov: 58, target: [0, 1.2, -10] },
    params: { a: 0.62, b: 0.55, c: 0.42 },
    paramLabels: ['Aurora Intensity', 'Solar Wind Speed', 'Lake Ripple'],
    scienceNote: '14-slice volumetric aurora curtains reflected across a mirror-still arctic fjord beneath alpine peaks.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'europa',
    directorPath: [
      { dist: 11.0, yaw: -0.22, pitch: 0.15, fov: 56, target: [0, 1.4, -10] },
      { dist: 9.0, yaw: 0.18, pitch: 0.10, fov: 62, target: [0, 1.0, -10] },
      { dist: 10.5, yaw: 0.0, pitch: 0.18, fov: 58, target: [0, 1.6, -10] },
    ],
  },
  {
    id: 'binary_bh',
    index: '18',
    name: 'BINARY HORIZON',
    shortName: 'DUAL BH',
    tagline: 'Twin Inspiraling Black Holes · Merged Einstein Ring',
    shader: 'scene_binary_bh',
    accent: '#ff9642',
    accent2: '#48b8ff',
    glow: 'rgba(255, 150, 66, 0.38)',
    cam: { dist: 15.2, yaw: -0.28, pitch: 0.24, fov: 50, target: [0, 0, 0] },
    params: { a: 0.45, b: 0.52, c: 0.65 },
    paramLabels: ['Orbit Speed', 'Separation', 'Plasma Bridge'],
    scienceNote: 'Superposed twin Schwarzschild geodesic accelerations bending amber & sapphire accretion streams.',
    supportsProbes: true,
    supportsGrid: false,
    audioMood: 'gargantua',
    directorPath: [
      { dist: 16.5, yaw: -0.8, pitch: 0.28, fov: 48, target: [0, 0, 0] },
      { dist: 12.2, yaw: 0.45, pitch: 0.16, fov: 56, target: [0, 0, 0] },
      { dist: 15.0, yaw: 1.75, pitch: 0.32, fov: 50, target: [0, 0, 0] },
    ],
  },
  {
    id: 'hypertunnel',
    index: '19',
    name: 'HYPER TUNNEL',
    shortName: 'TUNNEL',
    tagline: 'Twisted Hex-Lattice Portal Corridor · Warp Flight',
    shader: 'scene_hypertunnel',
    accent: '#ff4da8',
    accent2: '#3cf0ff',
    glow: 'rgba(255, 77, 168, 0.38)',
    cam: { dist: 8.0, yaw: 0.0, pitch: 0.0, fov: 66, target: [0, 0, 0] },
    params: { a: 0.52, b: 0.62, c: 0.64 },
    paramLabels: ['Warp Speed', 'Tunnel Curvature', 'Neon Ribs'],
    scienceNote: 'Infinite spline-twisted hexagonal corridor racing toward a glowing non-Euclidean vanishing portal.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'hyperion',
    directorPath: [
      { dist: 8.0, yaw: -0.18, pitch: 0.06, fov: 68, target: [0, 0, 0] },
      { dist: 7.0, yaw: 0.18, pitch: -0.06, fov: 74, target: [0, 0, 0] },
      { dist: 8.0, yaw: 0.0, pitch: 0.0, fov: 66, target: [0, 0, 0] },
    ],
  },
  {
    id: 'prism',
    index: '20',
    name: 'PRISM MONOLITH',
    shortName: 'PRISM',
    tagline: 'Chromatic Glass Dispersion · Mirror Floor',
    shader: 'scene_glass_refract',
    accent: '#82d8ff',
    accent2: '#e87aff',
    glow: 'rgba(130, 216, 255, 0.36)',
    cam: { dist: 7.4, yaw: 0.42, pitch: 0.24, fov: 50, target: [0, 0.2, 0] },
    params: { a: 0.58, b: 0.65, c: 0.5 },
    paramLabels: ['Dispersion (IOR)', 'Caustic Glow', 'Reserve'],
    scienceNote: "Snell's-law RGB chromatic wavelength refraction through a sculpted glass torus & core over mirror obsidian.",
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 8.8, yaw: -0.35, pitch: 0.28, fov: 48, target: [0, 0.2, 0] },
      { dist: 6.2, yaw: 0.92, pitch: 0.14, fov: 56, target: [0, 0.3, 0] },
      { dist: 7.8, yaw: 1.95, pitch: 0.26, fov: 50, target: [0, 0.2, 0] },
    ],
  },
  {
    id: 'terra',
    index: '21',
    name: 'TERRA EXODUS',
    shortName: 'EXOPLANET',
    tagline: 'Low-Orbit Exoplanet · City Lights & Rayleigh Limb',
    shader: 'scene_cyber_planet',
    accent: '#48b8ff',
    accent2: '#ffbe68',
    glow: 'rgba(72, 184, 255, 0.38)',
    cam: { dist: 9.2, yaw: 0.45, pitch: 0.16, fov: 48, target: [0, 0, 0] },
    params: { a: 0.42, b: 0.54, c: 0.22 },
    paramLabels: ['Planet Spin', 'Cloud Cover', 'Sun Terminator'],
    scienceNote: 'Rotating continents, specular oceans, storm clouds, golden night-side city lights & Rayleigh halo.',
    supportsProbes: true,
    supportsGrid: false,
    audioMood: 'oceanus',
    directorPath: [
      { dist: 10.6, yaw: -0.4, pitch: 0.22, fov: 46, target: [0, 0, 0] },
      { dist: 7.6, yaw: 0.95, pitch: 0.12, fov: 54, target: [0, 0, 0] },
      { dist: 9.8, yaw: 2.15, pitch: 0.26, fov: 48, target: [0, 0, 0] },
    ],
  },
  {
    id: 'orbital',
    index: '22',
    name: 'HYDROGEN |ψ|²',
    shortName: 'ORBITAL',
    tagline: '3D Atomic Wavefunctions · Spherical Harmonics',
    shader: 'scene_quantum_atom',
    accent: '#30e8ff',
    accent2: '#ff6496',
    glow: 'rgba(48, 232, 255, 0.36)',
    cam: { dist: 13.8, yaw: 0.42, pitch: 0.22, fov: 48, target: [0, 0, 0] },
    params: { a: 0.42, b: 0.72, c: 0.2 },
    paramLabels: ['Harmonic Morph', 'Cloud Gain', 'Phase Palette'],
    scienceNote: 'Volumetric 3D probability density |ψ(n,l,m)|² morphing across 2p_z, 3d_z², 3d_xz, & 4f_xyz orbitals.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 10.8, yaw: -0.25, pitch: 0.28, fov: 48, target: [0, 0, 0] },
      { dist: 7.8, yaw: 0.95, pitch: 0.16, fov: 56, target: [0, 0, 0] },
      { dist: 10.2, yaw: 2.05, pitch: 0.32, fov: 50, target: [0, 0, 0] },
    ],
  },
  {
    id: 'grove',
    index: '23',
    name: 'SPORE GROVE',
    shortName: 'FOREST',
    tagline: 'Bioluminescent Alien Fungi · Twilight Mist',
    shader: 'scene_biolum_forest',
    accent: '#28ffd0',
    accent2: '#e85cff',
    glow: 'rgba(40, 255, 208, 0.36)',
    cam: { dist: 9.2, yaw: 0.25, pitch: 0.14, fov: 54, target: [0, -0.2, 0] },
    params: { a: 0.65, b: 0.55, c: 0.5 },
    paramLabels: ['Bioluminescence', 'Twilight Mist', 'Reserve'],
    scienceNote: 'Raymarched translucent cyan & violet alien mushroom caps illuminating a misty mossy hill.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'europa',
    directorPath: [
      { dist: 9.8, yaw: -0.28, pitch: 0.18, fov: 54, target: [0, -0.3, 0] },
      { dist: 6.8, yaw: 0.85, pitch: 0.10, fov: 62, target: [0, -0.2, 0] },
      { dist: 9.0, yaw: 1.95, pitch: 0.22, fov: 56, target: [0, -0.4, 0] },
    ],
  },
  {
    id: 'cycles',
    index: '24',
    name: 'CYCLES CORE',
    shortName: 'PATH TRACE',
    tagline: 'Progressive Monte Carlo Global Illumination · 5-Bounce GI',
    shader: 'scene_cycles_pt',
    accent: '#ffcf6b',
    accent2: '#4cd8ff',
    glow: 'rgba(255, 207, 107, 0.36)',
    cam: { dist: 6.0, yaw: 0.0, pitch: 0.04, fov: 44, target: [0, -0.35, -0.4] },
    params: { a: 0.68, b: 0.22, c: 0.72 },
    paramLabels: ['Key Light Warmth', 'Gold Roughness', 'Accent Orbs'],
    scienceNote: 'Real 5-bounce Monte Carlo path tracer: cosine GI color bleeding, soft area-light penumbrae, chrome & Snell glass.',
    supportsProbes: false,
    supportsGrid: false,
    audioMood: 'quantum',
    directorPath: [
      { dist: 6.2, yaw: -0.18, pitch: 0.06, fov: 44, target: [0, -0.35, -0.4] },
      { dist: 5.4, yaw: 0.22, pitch: 0.02, fov: 46, target: [0, -0.45, -0.4] },
      { dist: 6.4, yaw: 0.0, pitch: 0.10, fov: 42, target: [0, -0.3, -0.4] },
    ],
  },
];

window.HZ_PRESETS = [
  {
    name: "Interstellar — Miller's Rim",
    desc: 'Golden Kerr black hole near the photon sphere with anamorphic flare.',
    world: 'gargantua',
    params: { a: 0.72, b: 0.65, c: 0.48 },
    post: { exposure: 1.08, bloom: 0.52, chroma: 0.42, flare: 0.72 },
    cam: { dist: 12.6, yaw: -0.42, pitch: 0.075, fov: 54 },
  },
  {
    name: 'M87 Event Horizon',
    desc: 'Extreme Doppler beaming, deep molten plasma, dramatic low inclination.',
    world: 'gargantua',
    params: { a: 0.94, b: 0.82, c: 0.26 },
    post: { exposure: 1.18, bloom: 0.68, chroma: 0.35, flare: 0.55 },
    cam: { dist: 16.5, yaw: -0.82, pitch: 0.22, fov: 44 },
  },
  {
    name: 'LIGO Merger Alert',
    desc: 'High-strain binary pulsar inspiral with curvature membrane lit.',
    world: 'pulsar',
    params: { a: 0.88, b: 0.92, c: 0.95 },
    post: { exposure: 1.05, bloom: 0.62, chroma: 0.48, flare: 0.68 },
    cam: { dist: 12.2, yaw: 0.62, pitch: 0.38, fov: 52 },
    grid: true,
  },
  {
    name: 'Neon Rain Arcology',
    desc: 'Fast canyon dive through dense Hyperion spire traffic.',
    world: 'hyperion',
    params: { a: 0.86, b: 0.92, c: 0.74 },
    post: { exposure: 1.10, bloom: 0.66, chroma: 0.55, flare: 0.85 },
    cam: { dist: 7.4, yaw: 0.08, pitch: 0.04, fov: 68 },
  },
  {
    name: 'Golden Sovereign Fractal',
    desc: 'High-specular sacred geometry Mandelbox bathed in warm rays.',
    world: 'quantum',
    params: { a: 0.32, b: 0.78, c: 0.92 },
    post: { exposure: 1.12, bloom: 0.48, chroma: 0.25, flare: 0.45 },
    cam: { dist: 5.5, yaw: 0.75, pitch: 0.22, fov: 56 },
  },
  {
    name: 'Two-Universe Transit',
    desc: 'Peer directly through the Morris-Thorne throat into deep violet space.',
    world: 'wormhole',
    params: { a: 0.64, b: 0.66, c: 0.72 },
    post: { exposure: 1.14, bloom: 0.60, chroma: 0.52, flare: 0.80 },
    cam: { dist: 5.8, yaw: 0.14, pitch: 0.02, fov: 64 },
  },
  {
    name: 'Ringworld Sunset',
    desc: 'Low-altitude skim across alien twilight swells beneath the gas giant.',
    world: 'oceanus',
    params: { a: 0.68, b: 0.32, c: 0.72 },
    post: { exposure: 1.06, bloom: 0.45, chroma: 0.22, flare: 0.70 },
    cam: { dist: 9.0, yaw: -0.15, pitch: 0.035, fov: 60 },
  },
];


/* ===== core/state.js ===== */
// Shared Reactive State + LocalStorage persistence + URL Hash Seed sharing
(function () {
  const STORAGE_KEY = 'horizon_zero_state_v4';

  const defaults = {
    worldId: 'gargantua',
    seed: 1.0,
    timeScale: 1.0,
    paused: false,
    exposure: 0.96,
    bloom: 0.42,
    chroma: 0.24,
    flare: 0.42,
    sharpness: 0.46,
    grain: 0.30,
    quality: 2, // default HIGH native 1.0× CSS + CAS sharpening (smooth 35–60+ FPS!)
    autoRes: true,
    useTAA: true,
    showGrid: false,
    showParticles: true,
    showProbes: true,
    hudHidden: false,
    cinemaBars: false,
    directorMode: false,
    pilotMode: false,
    audioEnabled: false,
    audioKey: 'dmin',
    volume: 0.58,
    panelOpen: false,
    panelTab: 'controls',
    paramA: 0.62,
    paramB: 0.58,
    paramC: 0.54,
  };

  let saved = {};
  try {
    saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}') || {};
  } catch {
    saved = {};
  }

  // Optional URL hash override: #world=wormhole&seed=4.2
  const hash = {};
  try {
    const raw = (location.hash || '').replace(/^#/, '');
    if (raw) {
      for (const pair of raw.split('&')) {
        const [k, v] = pair.split('=');
        if (k && v !== undefined) hash[decodeURIComponent(k)] = decodeURIComponent(v);
      }
    }
  } catch {}

  const state = Object.assign({}, defaults, saved);
  if (hash.world && window.HZ_WORLDS.some((w) => w.id === hash.world)) {
    state.worldId = hash.world;
  }
  if (hash.seed && Number.isFinite(parseFloat(hash.seed))) {
    state.seed = parseFloat(hash.seed);
  }
  // Audio must start off until user gesture (browser autoplay policy)
  state.audioEnabled = false;
  state.directorMode = false;

  const listeners = new Set();

  function getWorld(id = state.worldId) {
    return window.HZ_WORLDS.find((w) => w.id === id) || window.HZ_WORLDS[0];
  }

  function applyWorldAccent(w) {
    const r = document.documentElement.style;
    r.setProperty('--accent', w.accent);
    r.setProperty('--accent-2', w.accent2);
    r.setProperty('--accent-glow', w.glow);
  }

  function save() {
    try {
      const toSave = {
        worldId: state.worldId,
        seed: state.seed,
        exposure: state.exposure,
        bloom: state.bloom,
        chroma: state.chroma,
        flare: state.flare,
        sharpness: state.sharpness,
        grain: state.grain,
        quality: state.quality,
        autoRes: state.autoRes,
        useTAA: state.useTAA,
        showParticles: state.showParticles,
        volume: state.volume,
      };
      localStorage.setItem(STORAGE_KEY, JSON.stringify(toSave));
    } catch {}
  }

  function notify(key) {
    listeners.forEach((fn) => {
      try { fn(key, state); } catch (e) { console.error(e); }
    });
  }

  function set(patch, silent = false) {
    Object.assign(state, patch);
    save();
    if (!silent) notify(Object.keys(patch).join(','));
  }

  applyWorldAccent(getWorld());

  window.HZ_STATE = {
    state,
    defaults,
    getWorld,
    applyWorldAccent,
    set,
    save,
    on(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
    syncHash() {
      try {
        history.replaceState(null, '', `#world=${encodeURIComponent(state.worldId)}&seed=${state.seed.toFixed(2)}`);
      } catch {}
    },
  };
})();


/* ===== core/camera.js ===== */
// Orbital + Free-Fly 6-DOF + Autopilot Cinema Spline Camera Controller
window.HZ_Camera = (function () {
  function create() {
    const cam = {
      dist: 15.8,
      yaw: -0.52,
      pitch: 0.145,
      fov: 48,
      target: [0, 0.1, 0],

      // Smoothed targets
      tDist: 15.8,
      tYaw: -0.52,
      tPitch: 0.145,
      tFov: 48,
      tTarget: [0, 0.1, 0],

      // Computed world basis
      pos: [0, 2, 15],
      fwd: [0, 0, -1],
      right: [1, 0, 0],
      up: [0, 1, 0],

      // Orbit drag & momentum
      dragging: false,
      lastX: 0,
      lastY: 0,
      velYaw: 0,
      velPitch: 0,
      autoOrbit: true,
      keys: new Set(),

      // Director spline state
      directorT: 0,
      manualOverrideTimer: 0,
    };

    function snapToWorld(world) {
      const c = world.cam;
      cam.dist = cam.tDist = c.dist;
      cam.yaw = cam.tYaw = c.yaw;
      cam.pitch = cam.tPitch = c.pitch;
      cam.fov = cam.tFov = c.fov;
      cam.target = c.target.slice();
      cam.tTarget = c.target.slice();
      cam.velYaw = 0;
      cam.velPitch = 0;
      cam.directorT = 0;
      recomputeBasis();
    }

    function setTarget(patch) {
      if (patch.dist !== undefined) cam.tDist = patch.dist;
      if (patch.yaw !== undefined) cam.tYaw = patch.yaw;
      if (patch.pitch !== undefined) cam.tPitch = patch.pitch;
      if (patch.fov !== undefined) cam.tFov = patch.fov;
      if (patch.target) cam.tTarget = patch.target.slice();
    }

    function recomputeBasis() {
      const cp = Math.cos(cam.pitch);
      const sp = Math.sin(cam.pitch);
      const cy = Math.cos(cam.yaw);
      const sy = Math.sin(cam.yaw);

      const ox = cam.dist * cp * sy;
      const oy = cam.dist * sp;
      const oz = cam.dist * cp * cy;

      cam.pos = [cam.target[0] + ox, cam.target[1] + oy, cam.target[2] + oz];

      let fx = cam.target[0] - cam.pos[0];
      let fy = cam.target[1] - cam.pos[1];
      let fz = cam.target[2] - cam.pos[2];
      const fl = Math.hypot(fx, fy, fz) || 1;
      fx /= fl; fy /= fl; fz /= fl;
      cam.fwd = [fx, fy, fz];

      // right = normalize(cross(fwd, worldUp))
      let rx = -fz;
      let ry = 0;
      let rz = fx;
      const rl = Math.hypot(rx, ry, rz) || 1;
      rx /= rl; ry /= rl; rz /= rl;
      cam.right = [rx, ry, rz];

      // up = cross(right, fwd)
      cam.up = [
        ry * fz - rz * fy,
        rz * fx - rx * fz,
        rx * fy - ry * fx,
      ];
    }

    function update(dt, world, directorMode, paused) {
      const clampedDt = Math.min(dt, 0.05);

      if (cam.manualOverrideTimer > 0) {
        cam.manualOverrideTimer = Math.max(0, cam.manualOverrideTimer - clampedDt);
      }

      // Keyboard free-orbit / zoom control
      const speed = (cam.keys.has('ShiftLeft') || cam.keys.has('ShiftRight')) ? 2.4 : 1.0;
      if (cam.keys.has('KeyA') || cam.keys.has('ArrowLeft')) { cam.tYaw -= clampedDt * 1.1 * speed; cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyD') || cam.keys.has('ArrowRight')) { cam.tYaw += clampedDt * 1.1 * speed; cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyW') || cam.keys.has('ArrowUp')) { cam.tDist = Math.max(2.6, cam.tDist - clampedDt * 5.2 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyS') || cam.keys.has('ArrowDown')) { cam.tDist = Math.min(34.0, cam.tDist + clampedDt * 5.2 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyQ')) { cam.tPitch = Math.max(-1.35, cam.tPitch - clampedDt * 0.8 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyE')) { cam.tPitch = Math.min(1.35, cam.tPitch + clampedDt * 0.8 * speed); cam.manualOverrideTimer = 6; }

      if (directorMode && world.directorPath && world.directorPath.length >= 2) {
        cam.directorT += clampedDt * 0.068;
        const pts = world.directorPath;
        const n = pts.length;
        const u = (cam.directorT % n);
        const i0 = Math.floor(u);
        const i1 = (i0 + 1) % n;
        const f = u - i0;
        const ease = f * f * (3 - 2 * f);
        const a = pts[i0], b = pts[i1];
        cam.tDist = a.dist + (b.dist - a.dist) * ease;
        cam.tYaw = a.yaw + (b.yaw - a.yaw) * ease;
        cam.tPitch = a.pitch + (b.pitch - a.pitch) * ease;
        cam.tFov = a.fov + (b.fov - a.fov) * ease;
        cam.tTarget = [
          a.target[0] + (b.target[0] - a.target[0]) * ease,
          a.target[1] + (b.target[1] - a.target[1]) * ease,
          a.target[2] + (b.target[2] - a.target[2]) * ease,
        ];
      } else if (!cam.dragging && cam.autoOrbit && !paused && cam.manualOverrideTimer <= 0) {
        const rate = (world.id === 'hyperion' || world.id === 'cycles') ? 0.0 : world.id === 'oceanus' ? 0.025 : 0.055;
        cam.tYaw += clampedDt * rate;
        if (world.id === 'gargantua') {
          cam.tPitch = cam.tPitch * 0.996 + (0.145 + Math.sin(performance.now() * 0.00018) * 0.05) * 0.004;
        }
      }

      if (!cam.dragging) {
        cam.tYaw += cam.velYaw * clampedDt;
        cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch + cam.velPitch * clampedDt));
        cam.velYaw *= Math.pow(0.06, clampedDt);
        cam.velPitch *= Math.pow(0.06, clampedDt);
      }

      if (!directorMode && !(cam.keys.has('ShiftLeft') || cam.keys.has('ShiftRight')) && world && world.cam) {
        cam.tFov += (world.cam.fov - cam.tFov) * Math.min(1, clampedDt * 2.2);
      }

      cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch));
      cam.tDist = Math.max(2.6, Math.min(34.0, cam.tDist));
      cam.tFov = Math.max(28, Math.min(86, cam.tFov));

      const k = 1.0 - Math.exp(-clampedDt * 6.5);
      cam.dist += (cam.tDist - cam.dist) * k;
      cam.yaw += (cam.tYaw - cam.yaw) * k;
      cam.pitch += (cam.tPitch - cam.pitch) * k;
      cam.fov += (cam.tFov - cam.fov) * k;
      for (let i = 0; i < 3; i++) cam.target[i] += (cam.tTarget[i] - cam.target[i]) * k;

      recomputeBasis();
    }

    function bindCanvas(canvas) {
      canvas.addEventListener('pointerdown', (e) => {
        if (e.button !== 0) return;
        cam.dragging = true;
        cam.lastX = e.clientX;
        cam.lastY = e.clientY;
        cam.velYaw = 0;
        cam.velPitch = 0;
        cam.manualOverrideTimer = 10;
        canvas.setPointerCapture(e.pointerId);
      });
      canvas.addEventListener('pointermove', (e) => {
        if (!cam.dragging) return;
        const dx = e.clientX - cam.lastX;
        const dy = e.clientY - cam.lastY;
        cam.lastX = e.clientX;
        cam.lastY = e.clientY;
        cam.tYaw -= dx * 0.0055;
        cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch + dy * 0.0048));
        cam.velYaw = -dx * 0.16;
        cam.velPitch = dy * 0.13;
      });
      const endDrag = () => { cam.dragging = false; };
      canvas.addEventListener('pointerup', endDrag);
      canvas.addEventListener('pointercancel', endDrag);
      canvas.addEventListener('wheel', (e) => {
        e.preventDefault();
        cam.tDist = Math.max(2.6, Math.min(34.0, cam.tDist * (1 + Math.sign(e.deltaY) * 0.09)));
        cam.manualOverrideTimer = 10;
      }, { passive: false });

      window.addEventListener('keydown', (e) => {
        if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
        cam.keys.add(e.code);
      });
      window.addEventListener('keyup', (e) => cam.keys.delete(e.code));
    }

    // Project 3D world point -> screen pixel [x, y, depth, visible]
    function project(wx, wy, wz, width, height) {
      const rx = wx - cam.pos[0];
      const ry = wy - cam.pos[1];
      const rz = wz - cam.pos[2];
      const z = rx * cam.fwd[0] + ry * cam.fwd[1] + rz * cam.fwd[2];
      if (z <= 0.15) return [0, 0, z, false];
      const x = rx * cam.right[0] + ry * cam.right[1] + rz * cam.right[2];
      const y = rx * cam.up[0] + ry * cam.up[1] + rz * cam.up[2];
      const tanHalf = Math.tan(cam.fov * Math.PI / 360);
      const aspect = width / Math.max(height, 1);
      const ndcX = x / (z * tanHalf * aspect);
      const ndcY = y / (z * tanHalf);
      return [
        (ndcX * 0.5 + 0.5) * width,
        (0.5 - ndcY * 0.5) * height,
        z,
        Math.abs(ndcX) < 1.35 && Math.abs(ndcY) < 1.35,
      ];
    }

    return { cam, snapToWorld, setTarget, update, bindCanvas, project };
  }

  return { create };
})();


/* ===== core/gpu_particles.js ===== */
// Subtle Pure-GPU Micro-Stardust & Orbital Ember Field (WebGL2 Point-Sprites)
// Tastefully calibrated whisper-light cosmic motes — enhances depth without ever cluttering art!
window.HZ_GPUParticles = (function () {
  const VS = `#version 300 es
precision highp float;

layout(location = 0) in vec4 a_orb;   // x=radius, y=angle0, z=yOffset, w=speed
layout(location = 1) in vec3 a_meta;  // x=size, y=hueSeed, z=eccentricity

uniform vec3  u_camPos;
uniform vec3  u_camFwd;
uniform vec3  u_camRight;
uniform vec3  u_camUp;
uniform float u_fov;
uniform float u_aspect;
uniform float u_resY;
uniform float u_time;
uniform float u_audioBass;
uniform float u_warp;
uniform int   u_mode; // 0=sparse disk embers, 1=soft nebula dust, 3=rising marine snow

out vec3 v_col;
out float v_alpha;

void main() {
  float r = a_orb.x;
  float ang = a_orb.y + u_time * a_orb.w * (1.0 + u_audioBass * 0.22);
  vec3 wp;

  if (u_mode == 0) {
    float e = 1.0 + a_meta.z * 0.14 * sin(ang * 2.0);
    wp = vec3(cos(ang) * r * e, a_orb.z * 0.65 + sin(ang * 3.0 + u_time * 0.35) * 0.12, sin(ang) * r * e);
    vec3 tang = normalize(vec3(-sin(ang), 0.0, cos(ang)));
    float doppler = dot(tang, normalize(u_camPos - wp + vec3(1e-5)));
    v_col = mix(vec3(1.0, 0.58, 0.24), vec3(0.45, 0.80, 1.15), smoothstep(-0.6, 0.8, doppler) * 0.6);
  } else if (u_mode == 1) {
    float elev = a_orb.z * 0.26;
    wp = vec3(cos(ang) * cos(elev), sin(elev), sin(ang) * cos(elev)) * (r * 0.92 + 2.5);
    v_col = mix(vec3(0.42, 0.86, 1.15), vec3(1.0, 0.62, 0.72), a_meta.y);
  } else {
    float y = mod(a_orb.z + u_time * (0.35 + a_meta.z * 0.45) + 6.0, 12.0) - 6.0;
    wp = vec3(cos(ang * 0.35) * r * 0.85, y, sin(ang * 0.35) * r * 0.85);
    v_col = mix(vec3(0.22, 0.92, 0.85), vec3(0.42, 0.75, 1.15), a_meta.y);
  }

  vec3 rel = wp - u_camPos;
  float z = dot(rel, u_camFwd);
  if (z < 1.2) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    gl_PointSize = 0.0;
    v_alpha = 0.0;
    return;
  }

  // Occlude particles behind central black hole / star / wormhole core
  if (u_mode == 0 && z > length(u_camPos)) {
    float b = length(cross(u_camPos, normalize(rel)));
    if (b < 2.65) {
      gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
      gl_PointSize = 0.0;
      v_alpha = 0.0;
      return;
    }
  }

  float tanHalf = tan(radians(u_fov) * 0.5);
  float x = dot(rel, u_camRight) / (z * tanHalf * u_aspect);
  float y = dot(rel, u_camUp) / (z * tanHalf);

  gl_Position = vec4(x, y, 0.0, 1.0);
  float px = (a_meta.x * u_resY * 0.0068) / max(z * 0.42, 0.75);
  gl_PointSize = clamp(px, 1.0, 3.6);
  // Whisper-light alpha so hero raymarched art stays razor-sharp!
  v_alpha = clamp((0.08 + 0.24 * a_meta.y) * smoothstep(32.0, 7.0, z) * smoothstep(1.2, 4.5, z), 0.0, 0.30);
}
`;

  const FS = `#version 300 es
precision highp float;
in vec3 v_col;
in float v_alpha;
out vec4 fragColor;

void main() {
  vec2 c = gl_PointCoord - 0.5;
  float d2 = dot(c, c);
  if (d2 > 0.25) discard;
  float core = exp(-d2 * 22.0);
  fragColor = vec4(v_col * core * v_alpha, core * v_alpha);
}
`;

  function compile(gl, type, src) {
    const s = gl.createShader(type);
    gl.shaderSource(s, src);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
      console.error('[GPU Particles]', gl.getShaderInfoLog(s));
      return null;
    }
    return s;
  }

  function create(gl, count = 8400) {
    const vs = compile(gl, gl.VERTEX_SHADER, VS);
    const fs = compile(gl, gl.FRAGMENT_SHADER, FS);
    if (!vs || !fs) return null;
    const prog = gl.createProgram();
    gl.attachShader(prog, vs);
    gl.attachShader(prog, fs);
    gl.linkProgram(prog);
    gl.deleteShader(vs);
    gl.deleteShader(fs);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      console.error('[GPU Particles link]', gl.getProgramInfoLog(prog));
      return null;
    }

    const orbData = new Float32Array(count * 4);
    const metaData = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) {
      const rPow = Math.pow(Math.random(), 0.72);
      const r = 3.2 + rPow * 14.5;
      const ang0 = Math.random() * Math.PI * 2;
      const yOff = (Math.random() - 0.5) * (0.35 + rPow * 4.2);
      const spd = (0.72 / Math.pow(r, 1.15)) * (0.85 + Math.random() * 0.35);
      orbData[i * 4 + 0] = r;
      orbData[i * 4 + 1] = ang0;
      orbData[i * 4 + 2] = yOff;
      orbData[i * 4 + 3] = spd;
      metaData[i * 3 + 0] = 0.65 + Math.pow(Math.random(), 2.4) * 2.1;
      metaData[i * 3 + 1] = Math.random();
      metaData[i * 3 + 2] = Math.random();
    }

    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);

    const bOrb = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, bOrb);
    gl.bufferData(gl.ARRAY_BUFFER, orbData, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 0, 0);

    const bMeta = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, bMeta);
    gl.bufferData(gl.ARRAY_BUFFER, metaData, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(1);
    gl.vertexAttribPointer(1, 3, gl.FLOAT, false, 0, 0);

    gl.bindVertexArray(null);

    const loc = {};
    ['u_camPos','u_camFwd','u_camRight','u_camUp','u_fov','u_aspect','u_resY','u_time','u_audioBass','u_warp','u_mode'].forEach((k) => {
      loc[k] = gl.getUniformLocation(prog, k);
    });

    function draw(cam, w, h, time, bass, warp, worldId, isSoftware) {
      // Only add micro-dust where it genuinely enhances atmosphere (zero clutter on Megacity/Fractal/Orrery/Oceanus!)
      const mode = (worldId === 'europa') ? 3
                 : (worldId === 'carina') ? 1
                 : (worldId === 'gargantua' || worldId === 'pulsar' || worldId === 'corona') ? 0
                 : -1;
      if (mode < 0) return;

      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, w, h);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE, gl.ONE);
      gl.useProgram(prog);
      gl.bindVertexArray(vao);

      gl.uniform3f(loc.u_camPos, cam.pos[0], cam.pos[1], cam.pos[2]);
      gl.uniform3f(loc.u_camFwd, cam.fwd[0], cam.fwd[1], cam.fwd[2]);
      gl.uniform3f(loc.u_camRight, cam.right[0], cam.right[1], cam.right[2]);
      gl.uniform3f(loc.u_camUp, cam.up[0], cam.up[1], cam.up[2]);
      gl.uniform1f(loc.u_fov, cam.fov);
      gl.uniform1f(loc.u_aspect, w / Math.max(h, 1));
      gl.uniform1f(loc.u_resY, h);
      gl.uniform1f(loc.u_time, time);
      gl.uniform1f(loc.u_audioBass, bass);
      gl.uniform1f(loc.u_warp, warp);
      gl.uniform1i(loc.u_mode, mode);

      const drawCount = (worldId === 'gargantua' || worldId === 'corona') ? Math.min(count, 2600) : (isSoftware ? Math.min(count, 3200) : count);
      gl.drawArrays(gl.POINTS, 0, drawCount);
      gl.disable(gl.BLEND);
      gl.bindVertexArray(null);
    }

    return { draw, count };
  }

  return { create };
})();


/* ===== physics/geodesic.js ===== */
// Actual 4th-Order Runge-Kutta (RK4) Relativistic Geodesic Probe Simulator
// Integrates d²x/dt² = -GM/r³·x - 1.5·rs·h²/r⁵·x (Newtonian + GR perihelion/light-bending term!)
window.HZ_Geodesic = (function () {
  function create() {
    const probes = [];
    const maxProbes = 96;
    const trailLen = 46;
    const stats = { captured: 0, escaped: 0, peakSpeed: 0 };

    function clear() {
      probes.length = 0;
    }

    function resetStats() {
      stats.captured = 0;
      stats.escaped = 0;
      stats.peakSpeed = 0;
    }

    function spawnProbe(pos, vel, color, massType = 1) {
      if (probes.length >= maxProbes) probes.shift();
      probes.push({
        x: pos[0], y: pos[1], z: pos[2],
        vx: vel[0], vy: vel[1], vz: vel[2],
        color,
        type: massType, // 1=massive probe, 0=photon
        alive: true,
        age: 0,
        captured: false,
        escaped: false,
        trail: [[pos[0], pos[1], pos[2]]],
      });
    }

    function launchVolley(cam, worldId, mode = 'ring') {
      const rs = worldId === 'corona' ? 2.45 : worldId === 'wormhole' ? 1.85 : 1.0;
      const dist = Math.max(8.5, Math.min(13.5, cam.dist * 0.85));

      if (mode === 'single') {
        // Launch tangent grazing probe aimed near critical impact parameter b ~ 2.7*rs
        const b = rs * (2.35 + Math.random() * 1.15);
        const side = Math.random() > 0.5 ? 1 : -1;
        const px = cam.pos[0] * 0.82 + cam.right[0] * side * b * 0.9;
        const py = cam.pos[1] * 0.82 + (Math.random() - 0.5) * 1.2;
        const pz = cam.pos[2] * 0.82 + cam.right[2] * side * b * 0.9;
        const sp = 0.72 + Math.random() * 0.16;
        spawnProbe([px, py, pz], [cam.fwd[0] * sp * 2.4, cam.fwd[1] * sp * 2.4, cam.fwd[2] * sp * 2.4], '#58e8ff', 1);
      } else if (mode === 'ring') {
        const count = 24;
        for (let i = 0; i < count; i++) {
          const a = (i / count) * Math.PI * 2;
          const r = dist * 0.78;
          const x = Math.cos(a) * r;
          const z = Math.sin(a) * r;
          const y = (Math.sin(a * 3) * 0.75);
          // Mix of capture, unstable orbit, & slingshot velocities
          const speed = (1.35 + (i % 4) * 0.16) * (worldId === 'corona' ? 1.35 : 1.0);
          const vx = -Math.sin(a) * speed - Math.cos(a) * 0.34;
          const vz = Math.cos(a) * speed - Math.sin(a) * 0.34;
          const vy = Math.cos(a * 2) * 0.22;
          const hue = i % 3 === 0 ? '#ffcf5c' : i % 3 === 1 ? '#58e8ff' : '#ff6fa8';
          spawnProbe([x, y, z], [vx, vy, vz], hue, 1);
        }
      } else if (mode === 'stream') {
        // Tidal disruption arc plunging inward
        for (let i = 0; i < 14; i++) {
          const spread = (i - 6.5) * 0.38;
          const x = 10.5 + i * 0.18;
          const y = Math.sin(i * 0.45) * 0.65;
          const z = -2.2 + spread * 0.85;
          spawnProbe([x, y, z], [-2.15, 0.08 * Math.cos(i), 0.72 + spread * 0.06], i % 2 ? '#ff9d4a' : '#ffdd77', 1);
        }
      }
    }

    function accel(x, y, z, vx, vy, vz, rs, worldId) {
      const r2 = x * x + y * y + z * z;
      const r = Math.sqrt(Math.max(r2, 0.09));
      const invR3 = 1.0 / (r2 * r);
      const invR5 = invR3 / Math.max(r2, 0.09);
      const hx = y * vz - z * vy;
      const hy = z * vx - x * vz;
      const hz = x * vy - y * vx;
      const h2 = hx * hx + hy * hy + hz * hz;

      const gm = worldId === 'corona' ? 6.5 : worldId === 'pulsar' ? 4.8 : worldId === 'wormhole' ? 2.6 : 3.2;
      // GR effective potential acceleration term (-3/2 * rs * h^2 / r^5)
      const k = -gm * invR3 - 1.5 * rs * h2 * invR5;
      return [k * x, k * y, k * z];
    }

    function step(dt, worldId) {
      const rs = worldId === 'corona' ? 2.45 : worldId === 'wormhole' ? 1.85 : 1.0;
      const sub = 3;
      const h = Math.min(dt, 0.05) / sub;

      for (let i = probes.length - 1; i >= 0; i--) {
        const p = probes[i];
        p.age += dt;
        if (!p.alive) {
          if (p.age > 14.0) probes.splice(i, 1);
          continue;
        }

        for (let s = 0; s < sub; s++) {
          const k1a = accel(p.x, p.y, p.z, p.vx, p.vy, p.vz, rs, worldId);
          const x2 = p.x + 0.5 * h * p.vx, y2 = p.y + 0.5 * h * p.vy, z2 = p.z + 0.5 * h * p.vz;
          const vx2 = p.vx + 0.5 * h * k1a[0], vy2 = p.vy + 0.5 * h * k1a[1], vz2 = p.vz + 0.5 * h * k1a[2];
          const k2a = accel(x2, y2, z2, vx2, vy2, vz2, rs, worldId);

          const x3 = p.x + 0.5 * h * vx2, y3 = p.y + 0.5 * h * vy2, z3 = p.z + 0.5 * h * vz2;
          const vx3 = p.vx + 0.5 * h * k2a[0], vy3 = p.vy + 0.5 * h * k2a[1], vz3 = p.vz + 0.5 * h * k2a[2];
          const k3a = accel(x3, y3, z3, vx3, vy3, vz3, rs, worldId);

          const x4 = p.x + h * vx3, y4 = p.y + h * vy3, z4 = p.z + h * vz3;
          const vx4 = p.vx + h * k3a[0], vy4 = p.vy + h * k3a[1], vz4 = p.vz + h * k3a[2];
          const k4a = accel(x4, y4, z4, vx4, vy4, vz4, rs, worldId);

          p.x += (h / 6) * (p.vx + 2 * vx2 + 2 * vx3 + vx4);
          p.y += (h / 6) * (p.vy + 2 * vy2 + 2 * vy3 + vy4);
          p.z += (h / 6) * (p.vz + 2 * vz2 + 2 * vz3 + vz4);
          p.vx += (h / 6) * (k1a[0] + 2 * k2a[0] + 2 * k3a[0] + k4a[0]);
          p.vy += (h / 6) * (k1a[1] + 2 * k2a[1] + 2 * k3a[1] + k4a[1]);
          p.vz += (h / 6) * (k1a[2] + 2 * k2a[2] + 2 * k3a[2] + k4a[2]);

          const r = Math.hypot(p.x, p.y, p.z);
          const spd = Math.hypot(p.vx, p.vy, p.vz);
          if (spd > stats.peakSpeed) stats.peakSpeed = spd;
          if (r < rs * (worldId === 'corona' ? 1.02 : 1.05)) {
            p.alive = false;
            p.captured = true;
            stats.captured++;
            break;
          }
          if (r > 36.0) {
            p.alive = false;
            p.escaped = true;
            stats.escaped++;
            break;
          }
        }

        p.trail.push([p.x, p.y, p.z]);
        if (p.trail.length > trailLen) p.trail.shift();
        if (p.age > 24.0) probes.splice(i, 1);
      }
    }

    function isOccludedByCore(wx, wy, wz, camPos, coreR) {
      const rx = wx - camPos[0], ry = wy - camPos[1], rz = wz - camPos[2];
      const len = Math.hypot(rx, ry, rz) || 1;
      const dx = rx / len, dy = ry / len, dz = rz / len;
      const b = camPos[0] * dx + camPos[1] * dy + camPos[2] * dz;
      if (b >= 0) return false;
      const hitT = -b;
      if (hitT >= len) return false;
      const px = camPos[0] + dx * hitT, py = camPos[1] + dy * hitT, pz = camPos[2] + dz * hitT;
      return (px * px + py * py + pz * pz) < (coreR * coreR);
    }

    function draw(ctx, w, h, camera, worldId) {
      if (!probes.length) return;
      const coreR = worldId === 'corona' ? 2.42 : worldId === 'gargantua' ? 1.38 : worldId === 'wormhole' ? 1.45 : 0.72;
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';

      for (const p of probes) {
        const tr = p.trail;
        if (tr.length < 2) continue;
        for (let i = 1; i < tr.length; i++) {
          const a = tr[i - 1], b = tr[i];
          if (isOccludedByCore(b[0], b[1], b[2], camera.cam.pos, coreR)) continue;
          const pa = camera.project(a[0], a[1], a[2], w, h);
          const pb = camera.project(b[0], b[1], b[2], w, h);
          if (!pa[3] || !pb[3]) continue;
          const f = i / tr.length;
          ctx.strokeStyle = p.color;
          ctx.globalAlpha = f * f * (p.alive ? 0.82 : 0.32);
          ctx.lineWidth = Math.max(0.8, f * 2.6);
          ctx.beginPath();
          ctx.moveTo(pa[0], pa[1]);
          ctx.lineTo(pb[0], pb[1]);
          ctx.stroke();
        }
        // Bright glowing probe head
        if (p.alive && !isOccludedByCore(p.x, p.y, p.z, camera.cam.pos, coreR)) {
          const ph = camera.project(p.x, p.y, p.z, w, h);
          if (ph[3]) {
            const rad = Math.max(2.0, 26 / Math.max(ph[2], 1.5));
            const grad = ctx.createRadialGradient(ph[0], ph[1], 0, ph[0], ph[1], rad * 2.8);
            grad.addColorStop(0, '#ffffff');
            grad.addColorStop(0.32, p.color);
            grad.addColorStop(1, 'rgba(0,0,0,0)');
            ctx.globalAlpha = 0.95;
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.arc(ph[0], ph[1], rad * 2.8, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      }
      ctx.restore();
    }

    function computeTelemetry(camera, world) {
      const r = Math.hypot(camera.cam.pos[0], camera.cam.pos[1], camera.cam.pos[2]);
      const rs = world.id === 'corona' ? 2.45 : world.id === 'wormhole' ? 1.8 : 1.0;
      const ratio = Math.max(1.01, r / rs);
      const timeDilation = Math.sqrt(Math.max(0.001, 1 - 1 / ratio));
      const escV = Math.min(0.999, Math.sqrt(1 / ratio));
      const redshift = (1 / timeDilation) - 1;
      const tidal = (2.0 / Math.pow(ratio, 3));
      return {
        r: ratio,
        timeDilation,
        escV,
        redshift,
        tidal,
        probeCount: probes.length,
        inPhotonZone: ratio < 2.2,
      };
    }

    return { probes, stats, clear, resetStats, launchVolley, step, draw, computeTelemetry };
  }

  return { create };
})();


/* ===== physics/particles.js ===== */
// Real-time 3D Curl-Field Cosmic Dust & Orbital Embers Layer
window.HZ_Particles = (function () {
  function create(count = 420) {
    const pts = [];
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 3.2 + Math.random() * 14.5;
      pts.push({
        x: Math.cos(a) * r,
        y: (Math.random() - 0.5) * 9.5,
        z: Math.sin(a) * r,
        r,
        a,
        spd: (0.08 + Math.random() * 0.24) / Math.sqrt(r * 0.35),
        size: 0.7 + Math.random() * 1.9,
        tint: Math.random(),
      });
    }

    function update(dt, world, bass) {
      const dir = world.id === 'europa' ? 0.35 : world.id === 'quantum' ? 0.5 : 1.0;
      for (const p of pts) {
        if (world.id === 'hyperion') {
          p.z += dt * (8.5 + p.size * 3.0);
          if (p.z > 14) p.z = -18;
        } else {
          p.a += dt * p.spd * dir * (1 + bass * 0.65);
          p.x = Math.cos(p.a) * p.r;
          p.z = Math.sin(p.a) * p.r;
          if (world.id === 'europa') {
            p.y += dt * 0.35;
            if (p.y > 5) p.y = -5;
          }
        }
      }
    }

    function draw(ctx, w, h, camera, world, warpAmt) {
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';
      const c1 = world.accent;
      const c2 = world.accent2;
      for (const p of pts) {
        const pr = camera.project(p.x, p.y, p.z, w, h);
        if (!pr[3]) continue;
        // Skip points hidden behind central black hole shadow
        if ((world.id === 'gargantua' || world.id === 'corona') && pr[2] > camera.cam.dist) {
          const cx = w * 0.5, cy = h * 0.5;
          if (Math.hypot(pr[0] - cx, pr[1] - cy) < Math.min(w, h) * 0.085) continue;
        }
        const rad = Math.min(2.6, (p.size * 7.5) / Math.max(pr[2], 1.5));
        ctx.fillStyle = p.tint > 0.45 ? c1 : c2;
        ctx.globalAlpha = Math.min(0.32, 0.08 + 0.65 / Math.max(pr[2], 1.5));

        if (warpAmt > 0.05) {
          const dx = pr[0] - w * 0.5;
          const dy = pr[1] - h * 0.5;
          ctx.strokeStyle = ctx.fillStyle;
          ctx.lineWidth = rad * 0.65;
          ctx.beginPath();
          ctx.moveTo(pr[0], pr[1]);
          ctx.lineTo(pr[0] + dx * warpAmt * 0.22, pr[1] + dy * warpAmt * 0.22);
          ctx.stroke();
        } else {
          ctx.beginPath();
          ctx.arc(pr[0], pr[1], rad, 0, Math.PI * 2);
          ctx.fill();
        }
      }
      ctx.restore();
    }

    return { update, draw };
  }
  return { create };
})();


/* ===== audio/synth.js ===== */
// 100% Procedural Web Audio Symphony Engine — Cathedral Reverb, Per-World Generative Soundscapes,
// LIGO Gravitational-Wave Chirp, Warp-Jump SFX, Probe Ping, & Live FFT Spectrum Analyzer.
window.HZ_Audio = (function () {
  function create() {
    let ctx = null;
    let master = null;
    let analyser = null;
    let reverb = null;
    let worldBus = null;
    let freqData = null;
    let activeNodes = [];
    let arpTimer = null;
    let enabled = false;
    let currentMood = 'gargantua';
    let currentKey = 'dmin';
    let mainFilter = null;
    let baseCutoff = 360;
    let volume = 0.58;
    let energy = 0, bass = 0, high = 0;

    const KEY_RATIOS = {
      dmin: 1.0,      // D Minor (Interstellar organ)
      clyd: 0.8909,   // C Lydian (bright wonder)
      aaeo: 0.7492,   // A Aeolian (deep cosmic void)
      fshm: 1.2599,   // F# Minor (relic cathedral)
    };

    function buildImpulse(audioCtx, duration = 4.2, decay = 2.6) {
      const rate = audioCtx.sampleRate;
      const len = Math.floor(rate * duration);
      const buf = audioCtx.createBuffer(2, len, rate);
      for (let ch = 0; ch < 2; ch++) {
        const d = buf.getChannelData(ch);
        for (let i = 0; i < len; i++) {
          const env = Math.pow(1 - i / len, decay);
          // Smooth cathedral tail with faint metallic sheen
          d[i] = (Math.random() * 2 - 1) * env * 0.65;
        }
      }
      return buf;
    }

    function createNoiseBuffer(audioCtx, seconds = 3.0) {
      const len = Math.floor(audioCtx.sampleRate * seconds);
      const buf = audioCtx.createBuffer(1, len, audioCtx.sampleRate);
      const d = buf.getChannelData(0);
      let b0 = 0, b1 = 0, b2 = 0;
      for (let i = 0; i < len; i++) {
        const white = Math.random() * 2 - 1;
        b0 = 0.997 * b0 + white * 0.029;
        b1 = 0.985 * b1 + white * 0.032;
        b2 = 0.950 * b2 + white * 0.048;
        d[i] = (b0 + b1 + b2 + white * 0.015) * 0.55;
      }
      return buf;
    }

    function init() {
      if (ctx) return;
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ctx = new AC();

      master = ctx.createGain();
      master.gain.value = volume;

      const comp = ctx.createDynamicsCompressor();
      comp.threshold.value = -16;
      comp.ratio.value = 6;

      analyser = ctx.createAnalyser();
      analyser.fftSize = 128;
      analyser.smoothingTimeConstant = 0.82;
      freqData = new Uint8Array(analyser.frequencyBinCount);

      reverb = ctx.createConvolver();
      reverb.buffer = buildImpulse(ctx, 4.6, 2.8);
      const revGain = ctx.createGain();
      revGain.gain.value = 0.42;

      master.connect(comp);
      comp.connect(analyser);
      analyser.connect(ctx.destination);

      reverb.connect(revGain);
      revGain.connect(master);

      worldBus = ctx.createGain();
      worldBus.gain.value = 0.001;
      worldBus.connect(master);
      worldBus.connect(reverb);
    }

    function clearWorldNodes() {
      if (arpTimer) { clearInterval(arpTimer); arpTimer = null; }
      for (const n of activeNodes) {
        try { if (n.stop) n.stop(); } catch {}
        try { n.disconnect(); } catch {}
      }
      activeNodes = [];
    }

    function track(node) {
      activeNodes.push(node);
      return node;
    }

    function buildMood(mood) {
      if (!ctx || !enabled) return;
      currentMood = mood;
      clearWorldNodes();

      const now = ctx.currentTime;
      worldBus.gain.cancelScheduledValues(now);
      worldBus.gain.setTargetAtTime(0.001, now, 0.08);
      worldBus.gain.setTargetAtTime(0.75, now + 0.14, 0.75);

      const moodConfigs = {
        gargantua: { freqs: [36.71, 55.0, 73.42, 110.0, 146.83], type: 'sawtooth', cutoff: 320, noise: 260, arp: [220, 261.63, 329.63, 392.0, 440, 523.25], arpMs: 2400 },
        pulsar:    { freqs: [43.65, 65.41, 87.31, 130.81], type: 'triangle', cutoff: 620, noise: 520, arp: [261.63, 311.13, 392.0, 466.16, 523.25], arpMs: 1100 },
        hyperion:  { freqs: [41.20, 61.74, 82.41, 123.47, 164.81], type: 'sawtooth', cutoff: 480, noise: 1150, arp: [246.94, 293.66, 369.99, 440.0, 493.88], arpMs: 1350 },
        europa:    { freqs: [49.0, 73.42, 98.0], type: 'sine', cutoff: 340, noise: 190, arp: [293.66, 349.23, 440.0, 523.25, 659.25], arpMs: 2800 },
        quantum:   { freqs: [55.0, 82.41, 110.0, 164.81], type: 'triangle', cutoff: 840, noise: 420, arp: [329.63, 415.30, 493.88, 622.25, 659.25, 830.61], arpMs: 920 },
        corona:    { freqs: [32.70, 49.0, 65.41, 98.0], type: 'sawtooth', cutoff: 260, noise: 380, arp: [196.0, 246.94, 293.66, 392.0], arpMs: 2100 },
        wormhole:  { freqs: [46.25, 69.30, 92.50, 138.59], type: 'sine', cutoff: 680, noise: 640, arp: [277.18, 349.23, 415.30, 554.37, 659.25], arpMs: 1550 },
        oceanus:   { freqs: [38.89, 58.27, 77.78, 116.54], type: 'triangle', cutoff: 390, noise: 460, arp: [233.08, 293.66, 349.23, 466.16, 523.25], arpMs: 2200 },
      };
      const cfg = moodConfigs[mood] || moodConfigs.gargantua;

      // Lush detuned pad oscillators filtered through breathing low-pass filter
      const ratio = KEY_RATIOS[currentKey] || 1.0;
      baseCutoff = cfg.cutoff;
      const filter = track(ctx.createBiquadFilter());
      filter.type = 'lowpass';
      filter.frequency.value = cfg.cutoff;
      filter.Q.value = mood === 'pulsar' ? 4.5 : 2.1;
      filter.connect(worldBus);
      mainFilter = filter;

      const lfo = track(ctx.createOscillator());
      const lfoGain = track(ctx.createGain());
      lfo.frequency.value = mood === 'pulsar' ? 0.55 : 0.085;
      lfoGain.gain.value = cfg.cutoff * 0.55;
      lfo.connect(lfoGain);
      lfoGain.connect(filter.frequency);
      lfo.start();

      cfg.freqs.forEach((f, idx) => {
        const osc = track(ctx.createOscillator());
        const g = track(ctx.createGain());
        osc.type = idx === 0 ? 'sine' : cfg.type;
        osc.frequency.value = f * ratio * (1 + (idx - 1.5) * 0.0022);
        osc.detune.value = (Math.random() - 0.5) * 9;
        g.gain.value = idx === 0 ? 0.14 : 0.048 / Math.sqrt(idx + 1);
        osc.connect(g);
        g.connect(filter);
        osc.start();
      });

      // Ambient pink/plasma hiss (or rain in Hyperion / ocean surf in Oceanus)
      const noiseSrc = track(ctx.createBufferSource());
      noiseSrc.buffer = createNoiseBuffer(ctx, 3.5);
      noiseSrc.loop = true;
      const nFilter = track(ctx.createBiquadFilter());
      nFilter.type = 'bandpass';
      nFilter.frequency.value = cfg.noise;
      nFilter.Q.value = 1.4;
      const nGain = track(ctx.createGain());
      nGain.gain.value = mood === 'hyperion' ? 0.055 : 0.028;
      noiseSrc.connect(nFilter);
      nFilter.connect(nGain);
      nGain.connect(worldBus);
      noiseSrc.start();

      // Generative crystalline FM/sine notes drifting inside cathedral reverb
      let step = 0;
      const playNote = () => {
        if (!ctx || !enabled) return;
        const t = ctx.currentTime;
        const f = cfg.arp[(step + Math.floor(Math.random() * 2)) % cfg.arp.length] * (KEY_RATIOS[currentKey] || 1.0);
        step++;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = (mood === 'quantum' || mood === 'wormhole') ? 'sine' : 'triangle';
        osc.frequency.setValueAtTime(f, t);
        if (mood === 'pulsar') {
          // Subtle LIGO chirp upward glide!
          osc.frequency.exponentialRampToValueAtTime(f * 1.42, t + 0.55);
        }
        g.gain.setValueAtTime(0.0001, t);
        g.gain.exponentialRampToValueAtTime(0.045, t + 0.08);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 2.2);
        osc.connect(g);
        g.connect(worldBus);
        osc.start(t);
        osc.stop(t + 2.3);
      };
      arpTimer = setInterval(playNote, cfg.arpMs);
    }

    function playWarpJump() {
      if (!ctx || !enabled) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(140, t);
      osc.frequency.exponentialRampToValueAtTime(38, t + 0.95);
      const lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.setValueAtTime(2200, t);
      lp.frequency.exponentialRampToValueAtTime(110, t + 0.9);
      g.gain.setValueAtTime(0.001, t);
      g.gain.exponentialRampToValueAtTime(0.22, t + 0.07);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 1.15);
      osc.connect(lp); lp.connect(g); g.connect(master);
      osc.start(t); osc.stop(t + 1.2);
    }

    function playProbeLaunch() {
      if (!ctx || !enabled) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(880, t);
      osc.frequency.exponentialRampToValueAtTime(240, t + 0.24);
      g.gain.setValueAtTime(0.09, t);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.28);
      osc.connect(g); g.connect(reverb);
      osc.start(t); osc.stop(t + 0.3);
    }

    async function setEnabled(on, mood) {
      enabled = on;
      if (on) {
        init();
        if (!ctx) return false;
        if (ctx.state === 'suspended') await ctx.resume();
        buildMood(mood || currentMood);
        return true;
      } else {
        clearWorldNodes();
        if (ctx && worldBus) {
          worldBus.gain.setTargetAtTime(0.0001, ctx.currentTime, 0.08);
        }
        return false;
      }
    }

    function setVolume(v) {
      volume = v;
      if (master && ctx) master.gain.setTargetAtTime(v, ctx.currentTime, 0.05);
    }

    function switchMood(mood) {
      currentMood = mood;
      if (enabled && ctx) {
        playWarpJump();
        buildMood(mood);
      }
    }

    function sample() {
      if (!analyser || !enabled || !freqData) {
        energy *= 0.92; bass *= 0.92; high *= 0.92;
        return { energy, bass, high, bins: null };
      }
      analyser.getByteFrequencyData(freqData);
      let bSum = 0, hSum = 0, total = 0;
      const n = freqData.length;
      for (let i = 0; i < n; i++) {
        const v = freqData[i] / 255;
        total += v;
        if (i < 10) bSum += v;
        if (i > n * 0.5) hSum += v;
      }
      bass = bass * 0.72 + (bSum / 10) * 0.28;
      high = high * 0.75 + (hSum / Math.max(1, n * 0.5)) * 0.25;
      energy = energy * 0.75 + (total / n) * 0.25;
      return { energy, bass, high, bins: freqData };
    }

    function setKey(k) {
      currentKey = k;
      if (enabled && ctx) buildMood(currentMood);
    }

    // Relativistic gravity audio warp: diving toward the event horizon muffles & slows the filter!
    function setTimeDilation(tau) {
      if (!mainFilter || !ctx || !enabled) return;
      const target = Math.max(95, baseCutoff * Math.pow(Math.max(0.15, Math.min(1.0, tau)), 1.65));
      mainFilter.frequency.setTargetAtTime(target, ctx.currentTime, 0.18);
    }

    return { setEnabled, setVolume, setKey, setTimeDilation, switchMood, playWarpJump, playProbeLaunch, sample, isEnabled: () => enabled };
  }
  return { create };
})();


/* ===== core/engine.js ===== */
// WebGL2 HDR Multi-Pass Raymarching Engine + Progressive Halton TAA/SPP + Dual-Kawase Bloom
// v18 Crash-Hardened: full webglcontextrestored pipeline rebuild, RGBA16F->RGBA8 fallback,
// throttled hysteresis auto-res (zero FBO thrash!), & D3D11 TDR pixel/step guards!
window.HZ_Engine = (function () {
  function parsePasses(src) {
    const out = {};
    const parts = src.split(/\/\*@PASS:([a-zA-Z0-9_]+)\*\//);
    for (let i = 1; i < parts.length; i += 2) {
      out[parts[i]] = parts[i + 1].trim();
    }
    return out;
  }

  function compileShader(gl, type, source, label) {
    const s = gl.createShader(type);
    if (!s) return { error: 'createShader returned null', shader: null };
    gl.shaderSource(s, source);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
      const log = gl.getShaderInfoLog(s) || 'Unknown shader compile error';
      console.error(`[GLSL ERROR] ${label}:\n${log}`);
      gl.deleteShader(s);
      return { error: log, shader: null };
    }
    return { error: null, shader: s };
  }

  function createProgram(gl, vsSrc, fsSrc, label) {
    const vs = compileShader(gl, gl.VERTEX_SHADER, vsSrc, `${label}:VS`);
    const fs = compileShader(gl, gl.FRAGMENT_SHADER, fsSrc, `${label}:FS`);
    if (!vs.shader || !fs.shader) return { program: null, error: vs.error || fs.error };
    const p = gl.createProgram();
    if (!p) {
      gl.deleteShader(vs.shader);
      gl.deleteShader(fs.shader);
      return { program: null, error: 'createProgram returned null' };
    }
    gl.attachShader(p, vs.shader);
    gl.attachShader(p, fs.shader);
    gl.linkProgram(p);
    gl.deleteShader(vs.shader);
    gl.deleteShader(fs.shader);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS)) {
      const log = gl.getProgramInfoLog(p) || 'Link error';
      console.error(`[GLSL LINK] ${label}:\n${log}`);
      gl.deleteProgram(p);
      return { program: null, error: log };
    }
    return { program: p, error: null };
  }

  function createFBO(gl, w, h, hdrFormat) {
    const tex = gl.createTexture();
    const fbo = gl.createFramebuffer();
    if (!tex || !fbo) {
      if (tex) gl.deleteTexture(tex);
      if (fbo) gl.deleteFramebuffer(fbo);
      return null;
    }
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.texImage2D(gl.TEXTURE_2D, 0, hdrFormat.internal, w, h, 0, gl.RGBA, hdrFormat.type, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
    const status = gl.checkFramebufferStatus(gl.FRAMEBUFFER);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    if (status !== gl.FRAMEBUFFER_COMPLETE) {
      gl.deleteTexture(tex);
      gl.deleteFramebuffer(fbo);
      return null;
    }
    return { fbo, tex, w, h };
  }

  function create(canvas, onProgress, onContextStatus) {
    const gl = canvas.getContext('webgl2', {
      antialias: false,
      alpha: false,
      depth: false,
      stencil: false,
      powerPreference: 'high-performance',
      preserveDrawingBuffer: true,
    });
    if (!gl) {
      throw new Error('WebGL2 is required to run HORIZON // ZERO.');
    }

    let rendererStr = '';
    try {
      const dbg = gl.getExtension('WEBGL_debug_renderer_info');
      if (dbg) rendererStr = gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) || '';
    } catch {}
    const isSoftware = /swiftshader|llvmpipe|software/i.test(rendererStr);
    const isMobileGPU = /adreno|mali|intel.*uhd|intel.*iris|intel.*hd|apple.*gpu/i.test(rendererStr);

    const common = window.HZ_SHADERS.common;
    const postPasses = parsePasses(window.HZ_SHADERS.post);
    const vsSrc = postPasses.fullscreen_vs;
    const worlds = window.HZ_WORLDS;

    let hdrFormat = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
    let vao = null;
    let gpuParticles = null;
    let post = {};
    let worldPrograms = {};
    let compileErrors = {};

    let sceneFbo = null;
    let accumFbos = [null, null];
    let accumIdx = 0;
    let frameIdx = 0;
    let accumCount = 0;
    let lastSig = '';
    let bloomChain = [];
    let renderW = 0, renderH = 0;
    let resScale = isSoftware ? 0.62 : (isMobileGPU ? 0.88 : 0.96);
    let lastAdaptTs = 0;
    let fboRetryAfter = 0;
    let contextLost = false;
    let ready = false;

    function pickHdrFormat() {
      const extFloat = gl.getExtension('EXT_color_buffer_float');
      const extHalf = gl.getExtension('EXT_color_buffer_half_float');
      let fmt = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
      if ((extFloat && !isSoftware) || extHalf) {
        fmt = { internal: gl.RGBA16F, type: gl.HALF_FLOAT, isHDR: true };
      }
      const probe = createFBO(gl, 8, 8, fmt);
      if (!probe) return { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
      gl.deleteTexture(probe.tex);
      gl.deleteFramebuffer(probe.fbo);
      return fmt;
    }

    function destroyFBOs() {
      if (sceneFbo) {
        try { gl.deleteTexture(sceneFbo.tex); gl.deleteFramebuffer(sceneFbo.fbo); } catch {}
        sceneFbo = null;
      }
      for (let i = 0; i < 2; i++) {
        if (accumFbos[i]) {
          try { gl.deleteTexture(accumFbos[i].tex); gl.deleteFramebuffer(accumFbos[i].fbo); } catch {}
          accumFbos[i] = null;
        }
      }
      for (const b of bloomChain) {
        if (b) {
          try { gl.deleteTexture(b.tex); gl.deleteFramebuffer(b.fbo); } catch {}
        }
      }
      bloomChain = [];
      renderW = 0;
      renderH = 0;
      accumCount = 0;
    }

    function initResources(reportProgress) {
      ready = false;
      post = {};
      worldPrograms = {};
      compileErrors = {};
      hdrFormat = pickHdrFormat();

      vao = gl.createVertexArray();
      if (!vao) return false;
      gl.bindVertexArray(vao);

      gpuParticles = window.HZ_GPUParticles ? window.HZ_GPUParticles.create(gl, 8400) : null;

      const postNames = ['accum', 'bright', 'downsample', 'upsample', 'composite'];
      for (const name of postNames) {
        const res = createProgram(gl, vsSrc, postPasses[`${name}_fs`], `post:${name}`);
        if (!res.program) {
          if (reportProgress) throw new Error(`Failed to compile post shader ${name}: ${res.error}`);
          return false;
        }
        post[name] = { program: res.program, uniforms: {} };
      }

      worlds.forEach((w, idx) => {
        if (reportProgress) reportProgress(15 + (idx / worlds.length) * 75, `Compiling ${w.name} shader…`);
        const body = window.HZ_SHADERS[w.shader];
        const fsSrc = `#version 300 es\nprecision highp float;\n${common}\n${body}`;
        const res = createProgram(gl, vsSrc, fsSrc, w.id);
        if (res.program) {
          worldPrograms[w.id] = { program: res.program, uniforms: {} };
        } else {
          compileErrors[w.id] = res.error;
        }
      });

      ready = true;
      return true;
    }

    initResources(onProgress);

    function getUniform(entry, name) {
      if (!(name in entry.uniforms)) {
        entry.uniforms[name] = gl.getUniformLocation(entry.program, name);
      }
      return entry.uniforms[name];
    }

    function halton(index, base) {
      let f = 1, r = 0, i = index;
      while (i > 0) {
        f /= base;
        r += f * (i % base);
        i = Math.floor(i / base);
      }
      return r;
    }

    function resetAccum() {
      accumCount = 0;
    }

    canvas.addEventListener('webglcontextlost', (e) => {
      e.preventDefault();
      contextLost = true;
      ready = false;
      sceneFbo = null;
      accumFbos = [null, null];
      bloomChain = [];
      renderW = 0;
      renderH = 0;
      console.warn('[HORIZON // ZERO] WebGL2 context lost — waiting for GPU restore…');
      if (onContextStatus) onContextStatus('lost');
    });

    canvas.addEventListener('webglcontextrestored', () => {
      console.info('[HORIZON // ZERO] WebGL2 context restored — rebuilding shaders & FBOs…');
      contextLost = false;
      fboRetryAfter = 0;
      // Drop resolution safely on recovery so the GPU doesn't immediately TDR again!
      resScale = Math.min(resScale, 0.72);
      const ok = initResources(null);
      if (onContextStatus) onContextStatus(ok ? 'restored' : 'error');
    });

    function ensureSize(displayW, displayH, quality, autoRes) {
      const now = performance.now();
      if (now < fboRetryAfter) return false;

      const dpr = Math.min(window.devicePixelRatio || 1, (quality === 3 && !isMobileGPU) ? 1.25 : 1.0);
      const qTarget = isSoftware
        ? [0.48, 0.62, 0.74, 0.84][quality]
        : isMobileGPU
          ? [0.60, 0.74, 0.86, 0.94][quality]
          : [0.64, 0.80, 0.96, 1.0][quality];
      const scale = autoRes ? Math.min(resScale, qTarget) : qTarget;
      let rw = Math.max(240, Math.floor(displayW * dpr * scale));
      let rh = Math.max(135, Math.floor(displayH * dpr * scale));

      // Hard TDR safety cap for integrated/Adreno GPUs on large or maximized 4K monitors!
      const maxPixels = isSoftware ? 640 * 360 : isMobileGPU ? 1056 * 640 : 1920 * 1080;
      const curPixels = rw * rh;
      if (curPixels > maxPixels) {
        const shrink = Math.sqrt(maxPixels / curPixels);
        rw = Math.max(240, Math.floor(rw * shrink));
        rh = Math.max(135, Math.floor(rh * shrink));
      }

      const cw = Math.max(320, Math.floor(displayW * dpr));
      const ch = Math.max(180, Math.floor(displayH * dpr));
      if (canvas.width !== cw || canvas.height !== ch) {
        canvas.width = cw;
        canvas.height = ch;
      }
      if (rw === renderW && rh === renderH && sceneFbo && accumFbos[0] && accumFbos[1] && bloomChain.length === 5) {
        return true;
      }

      destroyFBOs();
      renderW = rw;
      renderH = rh;
      sceneFbo = createFBO(gl, rw, rh, hdrFormat);
      accumFbos[0] = createFBO(gl, rw, rh, hdrFormat);
      accumFbos[1] = createFBO(gl, rw, rh, hdrFormat);

      let bw = Math.max(16, rw >> 1);
      let bh = Math.max(16, rh >> 1);
      for (let i = 0; i < 5; i++) {
        const fb = createFBO(gl, bw, bh, hdrFormat);
        if (fb) bloomChain.push(fb);
        bw = Math.max(8, bw >> 1);
        bh = Math.max(8, bh >> 1);
      }

      const complete = sceneFbo && accumFbos[0] && accumFbos[1] && bloomChain.length === 5 && bloomChain.every(Boolean);
      if (!complete) {
        destroyFBOs();
        // Automatic one-shot fallback from RGBA16F -> RGBA8 if memory pressure kills HDR FBOs!
        if (hdrFormat.isHDR) {
          console.warn('[HORIZON // ZERO] HDR FBO incomplete — falling back cleanly to RGBA8.');
          hdrFormat = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
          fboRetryAfter = now + 250;
        } else {
          fboRetryAfter = now + 1500;
        }
        return false;
      }
      return true;
    }

    // Hysteresis-throttled auto-res (max 1 resize per 1.4s — ZERO FBO thrashing crashes!)
    function adaptRes(frameMs, quality, worldId) {
      if (isSoftware || worldId === 'cycles') return;
      const now = performance.now();
      if (now - lastAdaptTs < 1400) return;
      const maxS = isMobileGPU ? [0.60, 0.74, 0.86, 0.94][quality] : [0.64, 0.80, 0.96, 1.0][quality];
      const minS = isMobileGPU ? [0.50, 0.62, 0.68, 0.72][quality] : [0.58, 0.70, 0.76, 0.82][quality];
      let next = resScale;
      if (frameMs > 46) next = Math.max(minS, resScale - 0.08);
      else if (frameMs < 24) next = Math.min(maxS, resScale + 0.06);
      if (Math.abs(next - resScale) >= 0.05) {
        resScale = +next.toFixed(2);
        lastAdaptTs = now;
      }
    }

    function resetResScale() {
      resScale = isSoftware ? 0.62 : (isMobileGPU ? 0.86 : 0.96);
      lastAdaptTs = performance.now();
    }

    function probeCenterPixel() {
      if (contextLost || gl.isContextLost()) {
        return { rgba: [0, 0, 0, 0], glError: -1, contextLost: true, resW: renderW, resH: renderH };
      }
      const px = new Uint8Array(4);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.readPixels(canvas.width >> 1, canvas.height >> 1, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
      return { rgba: [px[0], px[1], px[2], px[3]], glError: gl.getError(), contextLost, resW: renderW, resH: renderH };
    }

    function render(params) {
      const {
        worldId, time, worldTime, cam, seed,
        paramA, paramB, paramC, audio, warp, flash,
        quality, autoRes, showGrid, exposure, bloom, chroma, grain, flare, sharpness,
        displayW, displayH,
      } = params;

      if (contextLost || !ready || gl.isContextLost()) return;
      if (!ensureSize(displayW, displayH, quality, autoRes)) return;

      const wp = worldPrograms[worldId] || worldPrograms.gargantua;
      if (!wp || !post.accum || !post.bright || !post.downsample || !post.upsample || !post.composite) return;

      const isPathTraced = (worldId === 'cycles');
      const sig = `${worldId}|${seed.toFixed(3)}|${paramA.toFixed(3)}|${paramB.toFixed(3)}|${paramC.toFixed(3)}|` +
                  `${cam.pos[0].toFixed(3)},${cam.pos[1].toFixed(3)},${cam.pos[2].toFixed(3)}|` +
                  `${cam.fwd[0].toFixed(4)},${cam.fwd[1].toFixed(4)},${cam.fwd[2].toFixed(4)}|${cam.fov.toFixed(2)}|${showGrid ? 1 : 0}`;
      const camStatic = (sig === lastSig);
      if (!camStatic) {
        lastSig = sig;
        if (isPathTraced) accumCount = 0;
      }
      frameIdx = (frameIdx + 1) & 0x3fff;
      const jx = halton((frameIdx % 16) + 1, 2) - 0.5;
      const jy = halton((frameIdx % 16) + 1, 3) - 0.5;

      const isFlythrough = (worldId === 'hyperion' || worldId === 'hypertunnel' || worldId === 'exoterrain');
      let blend = 1.0;
      if (isPathTraced) {
        accumCount = Math.min(accumCount + 1, 1024);
        blend = 1.0 / accumCount;
      } else if (isFlythrough) {
        accumCount = 1;
        blend = 0.86;
      } else {
        accumCount = camStatic ? Math.min(accumCount + 1, 16) : 1;
        blend = camStatic ? Math.max(0.28, 1.0 / accumCount) : 0.72;
      }

      const safeQuality = isSoftware ? Math.min(quality, 1) : (isMobileGPU ? Math.min(quality, 2) : quality);

      gl.bindVertexArray(vao);

      // 1. Primary raymarched / path-traced pass -> sceneFbo
      gl.bindFramebuffer(gl.FRAMEBUFFER, sceneFbo.fbo);
      gl.viewport(0, 0, sceneFbo.w, sceneFbo.h);
      gl.useProgram(wp.program);

      gl.uniform2f(getUniform(wp, 'u_res'), sceneFbo.w, sceneFbo.h);
      gl.uniform1f(getUniform(wp, 'u_time'), time);
      gl.uniform1f(getUniform(wp, 'u_worldTime'), worldTime);
      gl.uniform3f(getUniform(wp, 'u_camPos'), cam.pos[0], cam.pos[1], cam.pos[2]);
      gl.uniform3f(getUniform(wp, 'u_camFwd'), cam.fwd[0], cam.fwd[1], cam.fwd[2]);
      gl.uniform3f(getUniform(wp, 'u_camRight'), cam.right[0], cam.right[1], cam.right[2]);
      gl.uniform3f(getUniform(wp, 'u_camUp'), cam.up[0], cam.up[1], cam.up[2]);
      gl.uniform1f(getUniform(wp, 'u_fov'), cam.fov);
      gl.uniform1f(getUniform(wp, 'u_seed'), seed);
      gl.uniform1f(getUniform(wp, 'u_paramA'), paramA);
      gl.uniform1f(getUniform(wp, 'u_paramB'), paramB);
      gl.uniform1f(getUniform(wp, 'u_paramC'), paramC);
      gl.uniform1f(getUniform(wp, 'u_audioEnergy'), audio.energy);
      gl.uniform1f(getUniform(wp, 'u_audioBass'), audio.bass);
      gl.uniform1f(getUniform(wp, 'u_audioHigh'), audio.high);
      gl.uniform1f(getUniform(wp, 'u_warp'), warp);
      gl.uniform1i(getUniform(wp, 'u_quality'), safeQuality);
      gl.uniform1f(getUniform(wp, 'u_showGrid'), showGrid ? 1.0 : 0.0);
      gl.uniform2f(getUniform(wp, 'u_jitter'), jx, jy);
      gl.uniform1i(getUniform(wp, 'u_frameIdx'), frameIdx);

      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 1b. Ping-pong Halton TAA / Progressive Path-Tracer Accumulation
      const prevFbo = accumFbos[accumIdx];
      const nextFbo = accumFbos[1 - accumIdx];
      const useAccum = params.useTAA !== false && warp < 0.02;
      const srcForPost = useAccum ? nextFbo : sceneFbo;
      if (useAccum) {
        const ap = post.accum;
        gl.bindFramebuffer(gl.FRAMEBUFFER, nextFbo.fbo);
        gl.viewport(0, 0, nextFbo.w, nextFbo.h);
        gl.useProgram(ap.program);
        gl.activeTexture(gl.TEXTURE0);
        gl.bindTexture(gl.TEXTURE_2D, sceneFbo.tex);
        gl.uniform1i(getUniform(ap, 'u_curr'), 0);
        gl.activeTexture(gl.TEXTURE1);
        gl.bindTexture(gl.TEXTURE_2D, prevFbo.tex);
        gl.uniform1i(getUniform(ap, 'u_prev'), 1);
        gl.uniform1f(getUniform(ap, 'u_blend'), blend);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        accumIdx = 1 - accumIdx;
      } else {
        accumCount = 0;
      }

      // 2. Bright extract -> bloomChain[0]
      const bp = post.bright;
      gl.bindFramebuffer(gl.FRAMEBUFFER, bloomChain[0].fbo);
      gl.viewport(0, 0, bloomChain[0].w, bloomChain[0].h);
      gl.useProgram(bp.program);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, srcForPost.tex);
      gl.uniform1i(getUniform(bp, 'u_tex'), 0);
      gl.uniform1f(getUniform(bp, 'u_threshold'), 1.05);
      gl.uniform1f(getUniform(bp, 'u_knee'), 0.38);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 3. Dual-Kawase downsample pyramid
      const dp = post.downsample;
      gl.useProgram(dp.program);
      gl.uniform1i(getUniform(dp, 'u_tex'), 0);
      for (let i = 1; i < bloomChain.length; i++) {
        const src = bloomChain[i - 1];
        const dst = bloomChain[i];
        gl.bindFramebuffer(gl.FRAMEBUFFER, dst.fbo);
        gl.viewport(0, 0, dst.w, dst.h);
        gl.bindTexture(gl.TEXTURE_2D, src.tex);
        gl.uniform2f(getUniform(dp, 'u_texel'), 1.0 / src.w, 1.0 / src.h);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      }

      // 4. Dual-Kawase upsample additive blend back up
      const up = post.upsample;
      gl.useProgram(up.program);
      gl.uniform1i(getUniform(up, 'u_tex'), 0);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE, gl.ONE);
      for (let i = bloomChain.length - 1; i >= 1; i--) {
        const src = bloomChain[i];
        const dst = bloomChain[i - 1];
        gl.bindFramebuffer(gl.FRAMEBUFFER, dst.fbo);
        gl.viewport(0, 0, dst.w, dst.h);
        gl.bindTexture(gl.TEXTURE_2D, src.tex);
        gl.uniform2f(getUniform(up, 'u_texel'), 1.0 / src.w, 1.0 / src.h);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      }
      gl.disable(gl.BLEND);

      // 5. Final Cinematic Composite -> Screen
      const cp = post.composite;
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.useProgram(cp.program);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, srcForPost.tex);
      gl.uniform1i(getUniform(cp, 'u_scene'), 0);
      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(gl.TEXTURE_2D, bloomChain[0].tex);
      gl.uniform1i(getUniform(cp, 'u_bloom'), 1);
      gl.uniform2f(getUniform(cp, 'u_res'), canvas.width, canvas.height);
      gl.uniform1f(getUniform(cp, 'u_time'), time);
      gl.uniform1f(getUniform(cp, 'u_exposure'), exposure);
      gl.uniform1f(getUniform(cp, 'u_bloomStrength'), bloom);
      gl.uniform1f(getUniform(cp, 'u_chroma'), chroma);
      gl.uniform1f(getUniform(cp, 'u_grain'), grain);
      gl.uniform1f(getUniform(cp, 'u_warp'), warp);
      gl.uniform1f(getUniform(cp, 'u_flareStrength'), flare);
      gl.uniform1f(getUniform(cp, 'u_sharpness'), sharpness !== undefined ? sharpness : 0.46);
      gl.uniform1f(getUniform(cp, 'u_flash'), flash);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 6. Optional pure-GPU stardust overlay
      if (gpuParticles && params.showParticles) {
        gpuParticles.draw(cam, canvas.width, canvas.height, worldTime, audio.bass, warp, worldId, isSoftware);
      }
    }

    function recompileWorldShader(worldId, bodySrc) {
      if (contextLost || gl.isContextLost()) return { ok: false, error: 'WebGL2 context lost — waiting for restore.' };
      const fsSrc = `#version 300 es\nprecision highp float;\n${common}\n${bodySrc}`;
      const res = createProgram(gl, vsSrc, fsSrc, `${worldId}:live`);
      if (!res.program) return { ok: false, error: res.error };
      if (worldPrograms[worldId]) {
        gl.deleteProgram(worldPrograms[worldId].program);
      }
      worldPrograms[worldId] = { program: res.program, uniforms: {} };
      accumCount = 0;
      return { ok: true, error: null };
    }

    return {
      gl,
      render,
      adaptRes,
      resetResScale,
      resetAccum,
      probeCenterPixel,
      recompileWorldShader,
      getInfo: () => ({
        renderer: rendererStr || 'WebGL2 GPU',
        isSoftware,
        isMobileGPU,
        isHDR: hdrFormat.isHDR,
        contextLost,
        renderW,
        renderH,
        spp: accumCount,
        compileErrors,
        compiledCount: Object.keys(worldPrograms).length,
        gpuParticleCount: gpuParticles ? gpuParticles.count : 0,
      }),
    };
  }

  return { create };
})();


/* ===== core/recorder.js ===== */
// High-Res PNG Photo Capture & Composite WebM Video Recorder
window.HZ_Recorder = (function () {
  function create(glCanvas, overlayCanvas, onToast) {
    let mediaRecorder = null;
    let chunks = [];
    let recording = false;
    let compCanvas = null;
    let compCtx = null;
    let compRaf = null;

    function capturePNG(worldId) {
      try {
        const w = glCanvas.width;
        const h = glCanvas.height;
        const c = document.createElement('canvas');
        c.width = w;
        c.height = h;
        const ctx = c.getContext('2d');
        ctx.drawImage(glCanvas, 0, 0, w, h);
        ctx.drawImage(overlayCanvas, 0, 0, w, h);
        const url = c.toDataURL('image/png');
        const a = document.createElement('a');
        a.href = url;
        a.download = `HORIZON_ZERO_${worldId}_${Date.now()}.png`;
        a.click();
        if (onToast) onToast(`CAPTURED ${w}×${h} PNG`);
      } catch (e) {
        console.error('[REC] PNG capture failed:', e);
        if (onToast) onToast('PNG CAPTURE FAILED');
      }
    }

    function toggleVideo(worldId) {
      if (recording) {
        recording = false;
        if (compRaf) cancelAnimationFrame(compRaf);
        if (mediaRecorder && mediaRecorder.state !== 'inactive') mediaRecorder.stop();
        return false;
      }
      if (!window.MediaRecorder) {
        if (onToast) onToast('VIDEO RECORDING UNSUPPORTED');
        return false;
      }
      compCanvas = document.createElement('canvas');
      compCanvas.width = glCanvas.width;
      compCanvas.height = glCanvas.height;
      compCtx = compCanvas.getContext('2d');

      const pump = () => {
        if (!recording) return;
        compCtx.drawImage(glCanvas, 0, 0, compCanvas.width, compCanvas.height);
        compCtx.drawImage(overlayCanvas, 0, 0, compCanvas.width, compCanvas.height);
        compRaf = requestAnimationFrame(pump);
      };

      const stream = compCanvas.captureStream(30);
      const mime = MediaRecorder.isTypeSupported('video/webm;codecs=vp9')
        ? 'video/webm;codecs=vp9'
        : 'video/webm';
      try {
        mediaRecorder = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 8_000_000 });
      } catch {
        mediaRecorder = new MediaRecorder(stream);
      }
      chunks = [];
      mediaRecorder.ondataavailable = (e) => {
        if (e.data && e.data.size > 0) chunks.push(e.data);
      };
      mediaRecorder.onstop = () => {
        const blob = new Blob(chunks, { type: mime });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `HORIZON_ZERO_${worldId}_${Date.now()}.webm`;
        a.click();
        setTimeout(() => URL.revokeObjectURL(url), 4000);
        if (onToast) onToast('SAVED WEBM CLIP');
      };
      recording = true;
      mediaRecorder.start();
      pump();
      if (onToast) onToast('RECORDING WEBM… CLICK REC TO STOP');
      return true;
    }

    return {
      capturePNG,
      toggleVideo,
      isRecording: () => recording,
    };
  }
  return { create };
})();


/* ===== labs/fluid_sim.js ===== */
// Real-Time WebGL2 Ping-Pong Stable-Fluids Navier-Stokes Plasma Lab (Toggle with U / FLUID)
// Multi-pass Eulerian solver: Advection -> Curl -> Vorticity Confinement -> Divergence
// -> 16-iter Jacobi Pressure Poisson -> Gradient Subtraction -> Iridescent Blackbody Dye Render!
window.HZ_FluidLab = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const SPLAT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_target;
uniform vec2 u_point;
uniform vec3 u_color;
uniform float u_radius;
uniform float u_aspect;
void main() {
  vec2 p = v_uv - u_point;
  p.x *= u_aspect;
  vec3 splat = exp(-dot(p, p) / max(u_radius, 1e-5)) * u_color;
  fragColor = vec4(texture(u_target, v_uv).rgb + splat, 1.0);
}`;

  const ADVECT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform sampler2D u_src;
uniform vec2 u_texel;
uniform float u_dt;
uniform float u_dissip;
void main() {
  vec2 coord = v_uv - u_dt * texture(u_vel, v_uv).xy * u_texel;
  fragColor = vec4(texture(u_src, clamp(coord, 0.002, 0.998)).rgb * u_dissip, 1.0);
}`;

  const CURL_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_vel, v_uv - vec2(u_texel.x, 0.0)).y;
  float R = texture(u_vel, v_uv + vec2(u_texel.x, 0.0)).y;
  float T = texture(u_vel, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_vel, v_uv - vec2(0.0, u_texel.y)).x;
  fragColor = vec4(0.5 * (R - L - T + B), 0.0, 0.0, 1.0);
}`;

  const VORT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform sampler2D u_curl;
uniform vec2 u_texel;
uniform float u_curlAmt;
uniform float u_dt;
void main() {
  float L = texture(u_curl, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_curl, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_curl, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_curl, v_uv - vec2(0.0, u_texel.y)).x;
  float C = texture(u_curl, v_uv).x;
  vec2 force = 0.5 * vec2(abs(T) - abs(B), abs(R) - abs(L));
  force /= length(force) + 1e-4;
  force *= u_curlAmt * C;
  force.y *= -1.0;
  vec2 vel = texture(u_vel, v_uv).xy + force * u_dt;
  fragColor = vec4(clamp(vel, -1000.0, 1000.0), 0.0, 1.0);
}`;

  const DIV_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_vel, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_vel, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_vel, v_uv + vec2(0.0, u_texel.y)).y;
  float B = texture(u_vel, v_uv - vec2(0.0, u_texel.y)).y;
  fragColor = vec4(0.5 * (R - L + T - B), 0.0, 0.0, 1.0);
}`;

  const PRESS_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_press;
uniform sampler2D u_div;
uniform vec2 u_texel;
void main() {
  float L = texture(u_press, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_press, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_press, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_press, v_uv - vec2(0.0, u_texel.y)).x;
  float div = texture(u_div, v_uv).x;
  fragColor = vec4((L + R + B + T - div) * 0.25, 0.0, 0.0, 1.0);
}`;

  const GRAD_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_press;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_press, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_press, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_press, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_press, v_uv - vec2(0.0, u_texel.y)).x;
  vec2 v = texture(u_vel, v_uv).xy - vec2(R - L, T - B);
  fragColor = vec4(v, 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_dye;
uniform sampler2D u_vel;
void main() {
  vec3 c = texture(u_dye, v_uv).rgb;
  // Subtle velocity sheen makes vortices shimmer like liquid mercury plasma
  float spd = length(texture(u_vel, v_uv).xy) * 0.008;
  c = c + c * clamp(spd, 0.0, 0.8) * 0.45;
  c = max(c, 0.0);
  // Crisp high-saturation color curve (keeps fiery oranges & crimsons instead of pale cream!)
  c = pow(max(c, 0.0), vec3(1.18)) * 0.72;
  c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
  vec3 bg = vec3(0.012, 0.016, 0.032);
  c = mix(bg, pow(c, vec3(1.0 / 1.95)), clamp(length(c) * 1.6, 0.0, 1.0));
  fragColor = vec4(c, 1.0);
}`;

  const PALETTES = [
    { name: 'SOLAR PLASMA', cols: [[1.0, 0.18, 0.02], [1.0, 0.52, 0.04], [0.85, 0.04, 0.24]] },
    { name: 'BIOLUMINESCENT', cols: [[0.04, 0.85, 0.82], [0.12, 0.38, 1.0], [0.62, 0.08, 0.96]] },
    { name: 'CYBER NEON', cols: [[1.0, 0.12, 0.52], [0.08, 0.84, 1.0], [0.52, 0.12, 1.0]] },
    { name: 'QUANTUM GOLD', cols: [[0.96, 0.58, 0.10], [0.12, 0.64, 0.96], [0.95, 0.32, 0.12]] },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-fluid-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="fluid-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">NAVIER-STOKES <span>//</span> GPU PLASMA FLUID</div>
        <button class="chip-btn active" id="fl-storm">STORM</button>
        <button class="chip-btn" id="fl-burst">BURST</button>
        <button class="chip-btn" id="fl-pal">SOLAR PLASMA</button>
        <button class="chip-btn" id="fl-clear">CLEAR</button>
        <button class="chip-btn" id="fl-close">EXIT · U</button>
      </div>
      <div class="lab-hint">Drag cursor to carve incompressible vortices · 16-iter Jacobi Poisson · RGBA16F Ping-Pong</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#fluid-canvas');
    let gl = null, progs = null, simW = 256, simH = 144, dyeW = 512, dyeH = 288;
    let vel = null, dye = null, press = null, divF = null, curlF = null, vao = null;
    let open = false, storm = true, palIdx = 0, raf = 0, lastTs = 0, stormT = 0;
    let ptr = { down: false, x: 0.5, y: 0.5, dx: 0, dy: 0 };

    function makeProg(fsSrc) {
      const c = (t, s) => {
        const sh = gl.createShader(t);
        gl.shaderSource(sh, s);
        gl.compileShader(sh);
        return sh;
      };
      const p = gl.createProgram();
      gl.attachShader(p, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(p, c(gl.FRAGMENT_SHADER, fsSrc));
      gl.linkProgram(p);
      return p;
    }

    function makeFBO(w, h, intFmt, type) {
      const tex = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texImage2D(gl.TEXTURE_2D, 0, intFmt, w, h, 0, gl.RGBA, type, null);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      const fbo = gl.createFramebuffer();
      gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
      return { tex, fbo, w, h };
    }

    function makeDouble(w, h, intFmt, type) {
      let a = makeFBO(w, h, intFmt, type);
      let b = makeFBO(w, h, intFmt, type);
      return { get read() { return a; }, get write() { return b; }, swap() { const t = a; a = b; b = t; } };
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      const extF = gl.getExtension('EXT_color_buffer_float');
      const extH = gl.getExtension('EXT_color_buffer_half_float');
      let intFmt = gl.RGBA8, type = gl.UNSIGNED_BYTE;
      if (extF) { intFmt = gl.RGBA16F; type = gl.HALF_FLOAT; }
      else if (extH) { intFmt = gl.RGBA16F; type = gl.HALF_FLOAT; }
      // Quick FBO completeness probe
      const t = makeFBO(4, 4, intFmt, type);
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) {
        intFmt = gl.RGBA8; type = gl.UNSIGNED_BYTE;
      }
      gl.deleteTexture(t.tex); gl.deleteFramebuffer(t.fbo);

      vao = gl.createVertexArray();
      gl.bindVertexArray(vao);
      progs = {
        splat: makeProg(SPLAT_FS),
        advect: makeProg(ADVECT_FS),
        curl: makeProg(CURL_FS),
        vort: makeProg(VORT_FS),
        div: makeProg(DIV_FS),
        press: makeProg(PRESS_FS),
        grad: makeProg(GRAD_FS),
        disp: makeProg(DISP_FS),
      };
      vel = makeDouble(simW, simH, intFmt, type);
      dye = makeDouble(dyeW, dyeH, intFmt, type);
      press = makeDouble(simW, simH, intFmt, type);
      divF = makeFBO(simW, simH, intFmt, type);
      curlF = makeFBO(simW, simH, intFmt, type);
      return true;
    }

    function bind(p, target) {
      gl.useProgram(p);
      gl.bindFramebuffer(gl.FRAMEBUFFER, target ? target.fbo : null);
      gl.viewport(0, 0, target ? target.w : canvas.width, target ? target.h : canvas.height);
    }

    function splat(x, y, vx, vy, col, rad = 0.0042) {
      if (!gl) return;
      const asp = canvas.width / Math.max(canvas.height, 1);
      bind(progs.splat, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.splat, 'u_target'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.splat, 'u_point'), x, y);
      gl.uniform3f(gl.getUniformLocation(progs.splat, 'u_color'), vx, vy, 0);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_radius'), rad);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_aspect'), asp);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      bind(progs.splat, dye.write);
      gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.uniform3f(gl.getUniformLocation(progs.splat, 'u_color'), col[0], col[1], col[2]);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_radius'), rad * 1.35);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      dye.swap();
    }

    function burst() {
      const cols = PALETTES[palIdx].cols;
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2 + Math.random() * 0.4;
        const c = cols[i % cols.length];
        splat(0.5 + Math.cos(a) * 0.14, 0.5 + Math.sin(a) * 0.14, Math.cos(a) * 420, Math.sin(a) * 420, [c[0] * 2.2, c[1] * 2.2, c[2] * 2.2], 0.005);
      }
    }

    function clearAll() {
      if (!gl) return;
      [vel.read, vel.write, dye.read, dye.write, press.read, press.write].forEach((f) => {
        gl.bindFramebuffer(gl.FRAMEBUFFER, f.fbo);
        gl.clearColor(0, 0, 0, 1);
        gl.clear(gl.COLOR_BUFFER_BIT);
      });
    }

    function step(ts) {
      if (!open || !gl || gl.isContextLost()) return;
      const dt = Math.min(0.025, Math.max(0.005, (ts - (lastTs || ts)) / 1000));
      lastTs = ts;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr);
      const ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }

      gl.bindVertexArray(vao);
      const cols = PALETTES[palIdx].cols;

      if (storm) {
        stormT += dt;
        // Twin counter-orbiting swirling plasma jets!
        for (let k = 0; k < 2; k++) {
          const ang = stormT * (k === 0 ? 1.15 : -0.92) + k * Math.PI;
          const x = 0.5 + Math.cos(ang) * 0.24;
          const y = 0.5 + Math.sin(ang * 1.35) * 0.22;
          const vx = -Math.sin(ang) * 280;
          const vy = Math.cos(ang * 1.35) * 280;
          const c = cols[k % cols.length];
          splat(x, y, vx, vy, [c[0] * 0.26, c[1] * 0.26, c[2] * 0.26], 0.0024);
        }
      }
      if (ptr.down && (Math.abs(ptr.dx) > 1e-4 || Math.abs(ptr.dy) > 1e-4)) {
        const c = cols[Math.floor(stormT * 1.5) % cols.length];
        splat(ptr.x, ptr.y, ptr.dx * 1650, ptr.dy * 1650, [c[0] * 0.95, c[1] * 0.95, c[2] * 0.95], 0.0034);
        ptr.dx *= 0.4; ptr.dy *= 0.4;
      }

      // Curl
      bind(progs.curl, curlF);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.curl, 'u_vel'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.curl, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // Vorticity confinement
      bind(progs.vort, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, curlF.tex);
      gl.uniform1i(gl.getUniformLocation(progs.vort, 'u_vel'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.vort, 'u_curl'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.vort, 'u_texel'), 1 / simW, 1 / simH);
      gl.uniform1f(gl.getUniformLocation(progs.vort, 'u_curlAmt'), 26.0);
      gl.uniform1f(gl.getUniformLocation(progs.vort, 'u_dt'), dt);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Divergence
      bind(progs.div, divF);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.div, 'u_vel'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.div, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 16-iteration Jacobi pressure solver
      gl.useProgram(progs.press);
      gl.uniform1i(gl.getUniformLocation(progs.press, 'u_press'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.press, 'u_div'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.press, 'u_texel'), 1 / simW, 1 / simH);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, divF.tex);
      gl.activeTexture(gl.TEXTURE0);
      for (let i = 0; i < 16; i++) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, press.write.fbo);
        gl.viewport(0, 0, simW, simH);
        gl.bindTexture(gl.TEXTURE_2D, press.read.tex);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        press.swap();
      }

      // Gradient subtract (enforce incompressibility)
      bind(progs.grad, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, press.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.grad, 'u_press'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.grad, 'u_vel'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.grad, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Advect velocity
      bind(progs.advect, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.advect, 'u_vel'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.advect, 'u_src'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.advect, 'u_texel'), 1 / simW, 1 / simH);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dt'), dt);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dissip'), 0.985);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Advect dye
      bind(progs.advect, dye.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dissip'), 0.992);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      dye.swap();

      // Display pass
      bind(progs.disp, null);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.disp, 'u_dye'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.disp, 'u_vel'), 1);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(step);
    }

    canvas.addEventListener('pointerdown', (e) => {
      ptr.down = true;
      ptr.x = e.clientX / window.innerWidth;
      ptr.y = 1 - e.clientY / window.innerHeight;
      ptr.dx = 0; ptr.dy = 0;
    });
    canvas.addEventListener('pointermove', (e) => {
      const nx = e.clientX / window.innerWidth;
      const ny = 1 - e.clientY / window.innerHeight;
      ptr.dx = nx - ptr.x; ptr.dy = ny - ptr.y;
      ptr.x = nx; ptr.y = ny;
    });
    window.addEventListener('pointerup', () => { ptr.down = false; });

    wrap.querySelector('#fl-storm').addEventListener('click', (e) => {
      storm = !storm;
      e.target.classList.toggle('active', storm);
    });
    wrap.querySelector('#fl-burst').addEventListener('click', burst);
    wrap.querySelector('#fl-pal').addEventListener('click', (e) => {
      palIdx = (palIdx + 1) % PALETTES.length;
      e.target.textContent = PALETTES[palIdx].name;
      burst();
    });
    wrap.querySelector('#fl-clear').addEventListener('click', clearAll);
    wrap.querySelector('#fl-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) {
        if (!initGL()) return;
        clearAll();
        burst();
        lastTs = 0;
        raf = requestAnimationFrame(step);
      } else {
        if (raf) cancelAnimationFrame(raf);
        if (onClose) onClose();
      }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/slingshot_game.js ===== */
// Playable Relativistic Gravity Slingshot Arcade Game (Toggle with O / GAME)
// Aim & pull back anywhere to preview the LIVE RK4 curved trajectory bending around black holes & repulsors!
// Thread the spinning cyan Orbital Gate & skim event horizons for GRAVITY ASSIST ×2 combos!
window.HZ_SlingshotGame = (function () {
  const LEVELS = [
    {
      name: 'SINGULARITY PASS',
      spawn: [0.16, 0.52],
      gate: { x: 0.84, y: 0.50, r: 42 },
      wells: [{ x: 0.50, y: 0.50, m: 46000, rs: 26, sign: 1 }],
    },
    {
      name: 'BINARY LOCK',
      spawn: [0.14, 0.68],
      gate: { x: 0.86, y: 0.30, r: 38 },
      wells: [
        { x: 0.44, y: 0.36, m: 26000, rs: 24, sign: 1 },
        { x: 0.58, y: 0.66, m: 26000, rs: 24, sign: 1 },
      ],
    },
    {
      name: 'EXOTIC REPULSOR',
      spawn: [0.15, 0.50],
      gate: { x: 0.85, y: 0.52, r: 36 },
      wells: [
        { x: 0.42, y: 0.50, m: 28000, rs: 22, sign: -1 }, // negative-mass exotic matter!
        { x: 0.64, y: 0.36, m: 24000, rs: 22, sign: 1 },
        { x: 0.64, y: 0.66, m: 24000, rs: 22, sign: 1 },
      ],
    },
    {
      name: 'LAGRANGE GAUNTLET',
      spawn: [0.13, 0.24],
      gate: { x: 0.86, y: 0.78, r: 34 },
      wells: [
        { x: 0.36, y: 0.40, m: 26000, rs: 22, sign: 1 },
        { x: 0.52, y: 0.54, m: 32000, rs: 26, sign: 1 },
        { x: 0.68, y: 0.38, m: 22000, rs: 20, sign: -1 },
      ],
    },
    {
      name: 'SUPERMASSIVE CORE',
      spawn: [0.15, 0.78],
      gate: { x: 0.84, y: 0.22, r: 32 },
      wells: [
        { x: 0.50, y: 0.50, m: 48000, rs: 34, sign: 1 },
        { x: 0.30, y: 0.34, m: 18000, rs: 18, sign: -1 },
        { x: 0.72, y: 0.68, m: 18000, rs: 18, sign: 1 },
      ],
    },
  ];

  function create(onToast, onSfx, onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-game-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="game-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">SLINGSHOT <span>//</span> <span id="gm-lvl">LVL 1 · SINGULARITY PASS</span></div>
        <div class="chip-btn" id="gm-score">SCORE 0</div>
        <div class="chip-btn" id="gm-best">BEST 0</div>
        <button class="chip-btn" id="gm-next">NEXT LVL</button>
        <button class="chip-btn" id="gm-reset">RESET</button>
        <button class="chip-btn" id="gm-close">EXIT · O</button>
      </div>
      <div class="lab-hint" id="gm-hint">Pull back &amp; drag from anywhere to aim your probe · Skim black holes for GRAVITY ASSIST bonus!</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#game-canvas');
    const ctx = canvas.getContext('2d');
    let open = false, raf = 0, lvlIdx = 0, score = 0, best = 0;
    try { best = parseInt(localStorage.getItem('hz_slingshot_best') || '0', 10) || 0; } catch {}

    let probe = null;
    let aim = { active: false, sx: 0, sy: 0, cx: 0, cy: 0 };
    let msg = '';
    let msgT = 0;
    let stars = Array.from({ length: 140 }, () => ({ x: Math.random(), y: Math.random(), r: 0.5 + Math.random() * 1.4, a: 0.25 + Math.random() * 0.6 }));

    function syncHUD() {
      wrap.querySelector('#gm-lvl').textContent = `LVL ${lvlIdx + 1}/${LEVELS.length} · ${LEVELS[lvlIdx].name}`;
      wrap.querySelector('#gm-score').textContent = `SCORE ${score}`;
      wrap.querySelector('#gm-best').textContent = `BEST ${best}`;
    }

    function getLevelGeom() {
      const w = canvas.width, h = canvas.height;
      const lv = LEVELS[lvlIdx];
      return {
        spawn: { x: lv.spawn[0] * w, y: lv.spawn[1] * h },
        gate: { x: lv.gate.x * w, y: lv.gate.y * h, r: lv.gate.r },
        wells: lv.wells.map((wl) => ({ x: wl.x * w, y: wl.y * h, m: wl.m, rs: wl.rs, sign: wl.sign })),
      };
    }

    function accel(x, y, wells) {
      let ax = 0, ay = 0;
      for (const wl of wells) {
        const dx = wl.x - x, dy = wl.y - y;
        const r2 = Math.max(dx * dx + dy * dy, wl.rs * wl.rs * 0.5);
        const r = Math.sqrt(r2);
        const f = wl.sign * wl.m / (r2 * r);
        ax += f * dx; ay += f * dy;
      }
      return [ax, ay];
    }

    function integrateRK4(state, dt, wells) {
      const [ax1, ay1] = accel(state.x, state.y, wells);
      const x2 = state.x + 0.5 * dt * state.vx, y2 = state.y + 0.5 * dt * state.vy;
      const vx2 = state.vx + 0.5 * dt * ax1, vy2 = state.vy + 0.5 * dt * ay1;
      const [ax2, ay2] = accel(x2, y2, wells);
      const x3 = state.x + 0.5 * dt * vx2, y3 = state.y + 0.5 * dt * vy2;
      const vx3 = state.vx + 0.5 * dt * ax2, vy3 = state.vy + 0.5 * dt * ay2;
      const [ax3, ay3] = accel(x3, y3, wells);
      const x4 = state.x + dt * vx3, y4 = state.y + dt * vy3;
      const vx4 = state.vx + dt * ax3, vy4 = state.vy + dt * ay3;
      const [ax4, ay4] = accel(x4, y4, wells);
      state.x += (dt / 6) * (state.vx + 2 * vx2 + 2 * vx3 + vx4);
      state.y += (dt / 6) * (state.vy + 2 * vy2 + 2 * vy3 + vy4);
      state.vx += (dt / 6) * (ax1 + 2 * ax2 + 2 * ax3 + ax4);
      state.vy += (dt / 6) * (ay1 + 2 * ay2 + 2 * ay3 + ay4);
    }

    function showMsg(txt, dur = 1.6) { msg = txt; msgT = dur; }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      const g = getLevelGeom();
      const now = performance.now() * 0.001;

      // Deep space background
      ctx.fillStyle = '#04060d';
      ctx.fillRect(0, 0, w, h);
      for (const s of stars) {
        ctx.fillStyle = `rgba(220,235,255,${s.a * (0.75 + 0.25 * Math.sin(now * 2 + s.x * 20))})`;
        ctx.beginPath(); ctx.arc(s.x * w, s.y * h, s.r, 0, Math.PI * 2); ctx.fill();
      }

      // Gravity wells (black holes = fiery amber ring; exotic repulsors = emerald-violet!)
      for (const wl of g.wells) {
        const isPos = wl.sign > 0;
        const grad = ctx.createRadialGradient(wl.x, wl.y, wl.rs * 0.7, wl.x, wl.y, wl.rs * 3.8);
        grad.addColorStop(0, isPos ? 'rgba(255,155,60,0.85)' : 'rgba(130,85,255,0.85)');
        grad.addColorStop(0.28, isPos ? 'rgba(255,110,40,0.28)' : 'rgba(50,240,210,0.25)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs * 3.8, 0, Math.PI * 2); ctx.fill();

        ctx.fillStyle = isPos ? '#020204' : '#180d33';
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = isPos ? '#ffbe66' : '#55ffd8';
        ctx.lineWidth = 2.2;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs + 2, 0, Math.PI * 2); ctx.stroke();

        // Gravity assist bonus halo
        ctx.strokeStyle = isPos ? 'rgba(255,170,70,0.2)' : 'rgba(85,255,216,0.2)';
        ctx.setLineDash([4, 6]);
        ctx.lineWidth = 1;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs * 2.1, now, now + Math.PI * 2); ctx.stroke();
        ctx.setLineDash([]);
      }

      // Spinning Orbital Gate target
      ctx.save();
      ctx.translate(g.gate.x, g.gate.y);
      ctx.rotate(now * 1.4);
      ctx.strokeStyle = '#3ef0ff';
      ctx.lineWidth = 3.5;
      ctx.setLineDash([14, 8]);
      ctx.beginPath(); ctx.arc(0, 0, g.gate.r, 0, Math.PI * 2); ctx.stroke();
      ctx.setLineDash([]);
      ctx.rotate(-now * 2.8);
      ctx.strokeStyle = '#ffffff';
      ctx.globalAlpha = 0.65;
      ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(0, 0, g.gate.r * 0.62, 0, Math.PI * 2); ctx.stroke();
      ctx.restore();

      // Launch pad marker
      ctx.strokeStyle = 'rgba(255,255,255,0.45)';
      ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(g.spawn.x, g.spawn.y, 11, 0, Math.PI * 2); ctx.stroke();
      ctx.fillStyle = '#58e8ff';
      ctx.beginPath(); ctx.arc(g.spawn.x, g.spawn.y, 4, 0, Math.PI * 2); ctx.fill();

      // Live RK4 predicted trajectory while aiming!
      if (aim.active && !probe) {
        const vx = Math.max(-520, Math.min(520, (aim.sx - aim.cx) * 2.6));
        const vy = Math.max(-520, Math.min(520, (aim.sy - aim.cy) * 2.6));
        const ghost = { x: g.spawn.x, y: g.spawn.y, vx, vy };
        ctx.strokeStyle = 'rgba(88,232,255,0.75)';
        ctx.lineWidth = 2;
        ctx.setLineDash([5, 6]);
        ctx.beginPath();
        ctx.moveTo(ghost.x, ghost.y);
        for (let i = 0; i < 120; i++) {
          integrateRK4(ghost, 0.018, g.wells);
          ctx.lineTo(ghost.x, ghost.y);
          if (g.wells.some((wl) => Math.hypot(ghost.x - wl.x, ghost.y - wl.y) < wl.rs)) break;
        }
        ctx.stroke();
        ctx.setLineDash([]);
      }

      // Live active probe simulation
      if (probe) {
        for (let s = 0; s < 3; s++) {
          integrateRK4(probe, 0.012, g.wells);
          for (const wl of g.wells) {
            const d = Math.hypot(probe.x - wl.x, probe.y - wl.y);
            if (d < wl.rs) {
              probe = null;
              showMsg('CAPTURED BY EVENT HORIZON — TRY AGAIN');
              break;
            }
            if (wl.sign > 0 && d < wl.rs * 2.15) probe.assist = true;
          }
          if (!probe) break;
          if (Math.hypot(probe.x - g.gate.x, probe.y - g.gate.y) < g.gate.r) {
            const pts = probe.assist ? 250 : 100;
            score += pts;
            if (score > best) {
              best = score;
              try { localStorage.setItem('hz_slingshot_best', String(best)); } catch {}
            }
            showMsg(probe.assist ? `GRAVITY ASSIST! +${pts}` : `GATE CLEARED! +${pts}`);
            if (onSfx) onSfx();
            lvlIdx = (lvlIdx + 1) % LEVELS.length;
            syncHUD();
            probe = null;
            break;
          }
        }
        if (probe) {
          probe.trail.push([probe.x, probe.y]);
          if (probe.trail.length > 52) probe.trail.shift();
          if (probe.x < -80 || probe.x > w + 80 || probe.y < -80 || probe.y > h + 80) {
            probe = null;
            showMsg('LOST TO DEEP SPACE');
          } else {
            ctx.strokeStyle = probe.assist ? '#ffcf5c' : '#58e8ff';
            ctx.lineWidth = 2.6;
            ctx.beginPath();
            probe.trail.forEach((p, i) => (i === 0 ? ctx.moveTo(p[0], p[1]) : ctx.lineTo(p[0], p[1])));
            ctx.stroke();
            ctx.fillStyle = '#fff';
            ctx.beginPath(); ctx.arc(probe.x, probe.y, 5, 0, Math.PI * 2); ctx.fill();
          }
        }
      }

      if (msgT > 0) {
        msgT -= 0.016;
        ctx.font = '700 20px "Cascadia Mono", Consolas, monospace';
        ctx.textAlign = 'center';
        ctx.fillStyle = '#ffffff';
        ctx.fillText(msg, w * 0.5, 118);
      }

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => {
      if (probe) return;
      aim = { active: true, sx: e.clientX, sy: e.clientY, cx: e.clientX, cy: e.clientY };
    });
    canvas.addEventListener('pointermove', (e) => {
      if (aim.active) { aim.cx = e.clientX; aim.cy = e.clientY; }
    });
    window.addEventListener('pointerup', () => {
      if (!aim.active || !open) return;
      aim.active = false;
      const dx = aim.sx - aim.cx, dy = aim.sy - aim.cy;
      if (Math.hypot(dx, dy) < 12) return;
      const g = getLevelGeom();
      probe = {
        x: g.spawn.x, y: g.spawn.y,
        vx: Math.max(-520, Math.min(520, dx * 2.6)),
        vy: Math.max(-520, Math.min(520, dy * 2.6)),
        trail: [[g.spawn.x, g.spawn.y]],
        assist: false,
      };
      if (onSfx) onSfx();
    });

    wrap.querySelector('#gm-next').addEventListener('click', () => {
      probe = null; lvlIdx = (lvlIdx + 1) % LEVELS.length; syncHUD();
    });
    wrap.querySelector('#gm-reset').addEventListener('click', () => {
      probe = null; score = 0; lvlIdx = 0; syncHUD();
    });
    wrap.querySelector('#gm-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { probe = null; syncHUD(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/nbody_sandbox.js ===== */
// Interactive 3D Symplectic Velocity-Verlet N-Body Gravity Sandbox (Toggle with N)
// Includes Solar System, exact Figure-8 Three-Body orbit, Binary+Planets, Galaxy Collision & Swarm!
window.HZ_NBody = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-nbody-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="nbody-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">N-BODY <span>//</span> 3D GRAVITY SANDBOX</div>
        <button class="chip-btn active" data-pre="fig8">FIGURE-8</button>
        <button class="chip-btn" data-pre="solar">SOLAR</button>
        <button class="chip-btn" data-pre="galaxy">GALAXY</button>
        <button class="chip-btn" data-pre="binary">BINARY</button>
        <button class="chip-btn" id="nb-spawn">+ PLANET</button>
        <button class="chip-btn" id="nb-close">EXIT · N</button>
      </div>
      <div class="lab-hint" id="nb-hint">Drag to orbit 3D · Scroll to zoom · Mergers ignite shockwaves · Symplectic Velocity-Verlet</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#nbody-canvas');
    const ctx = canvas.getContext('2d');
    let open = false, raf = 0, preset = 'fig8', bodies = [], flashes = [], merges = 0;
    let yaw = 0.25, pitch = 0.35, dist = 16, dragging = false, lx = 0, ly = 0;

    function addBody(x, y, z, vx, vy, vz, m, r, col, trailMax = 65) {
      bodies.push({ x, y, z, vx, vy, vz, ax: 0, ay: 0, az: 0, m, r, col, trail: [[x, y, z]], trailMax });
    }

    function loadPreset(name) {
      preset = name;
      bodies = [];
      flashes = [];
      merges = 0;
      wrap.querySelectorAll('[data-pre]').forEach((b) => b.classList.toggle('active', b.dataset.pre === name));

      if (name === 'fig8') {
        dist = 5.2; yaw = 0.1; pitch = 0.18;
        // Exact Chenciner-Montgomery periodic 3-body figure-eight initial conditions!
        const x = 0.97000436, y = -0.24308753;
        const vx = 0.4662036850, vy = 0.4323657300;
        addBody( x,  y, 0,  vx,  vy, 0, 1.0, 0.14, '#ff9d4a', 130);
        addBody(-x, -y, 0,  vx,  vy, 0, 1.0, 0.14, '#4cd8ff', 130);
        addBody( 0,  0, 0, -2 * vx, -2 * vy, 0, 1.0, 0.14, '#ff55aa', 130);
      } else if (name === 'solar') {
        dist = 18; yaw = 0.4; pitch = 0.45;
        addBody(0, 0, 0, 0, 0, 0, 36.0, 0.72, '#ffcf5c', 12);
        const defs = [
          [2.4, '#b8a898', 0.11, 0.08],
          [3.6, '#e8b878', 0.17, 0.18],
          [4.9, '#4cb8ff', 0.19, 0.22],
          [6.3, '#e86848', 0.14, 0.14],
          [8.4, '#e8c498', 0.34, 0.85],
          [10.8, '#8cc8e8', 0.28, 0.65],
        ];
        defs.forEach(([r, c, rad, m], i) => {
          const a = i * 1.1;
          const v = Math.sqrt(36.0 / r);
          addBody(Math.cos(a) * r, (i % 2 ? 0.1 : -0.1), Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, m, rad, c, 90);
        });
      } else if (name === 'binary') {
        dist = 15; yaw = 0.2; pitch = 0.38;
        addBody(-1.6, 0, 0, 0, 0,  1.65, 16, 0.45, '#58c8ff', 60);
        addBody( 1.6, 0, 0, 0, 0, -1.65, 16, 0.45, '#ff8854', 60);
        [5.2, 7.2, 9.4].forEach((r, i) => {
          const a = i * 2.1;
          const v = Math.sqrt(32.0 / r);
          addBody(Math.cos(a) * r, (i - 1) * 0.3, Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, 0.25, 0.20, ['#55ebb0','#ffd068','#c488ff'][i], 100);
        });
      } else {
        // Twin colliding spiral galaxies!
        dist = 24; yaw = 0.35; pitch = 0.42;
        const makeGal = (ox, oy, oz, vx0, vy0, vz0, col, tilt) => {
          addBody(ox, oy, oz, vx0, vy0, vz0, 22, 0.48, '#fff0cc', 18);
          for (let i = 0; i < 65; i++) {
            const r = 1.0 + Math.random() * 4.4;
            const a = Math.random() * Math.PI * 2;
            const v = Math.sqrt(22.0 / r) * 0.94;
            const lx = Math.cos(a) * r, lz = Math.sin(a) * r;
            const ly = Math.sin(a) * r * tilt + (Math.random() - 0.5) * 0.2;
            addBody(ox + lx, oy + ly, oz + lz, vx0 - Math.sin(a) * v, vy0 + Math.cos(a) * v * tilt, vz0 + Math.cos(a) * v, 0.04, 0.075, col, 16);
          }
        };
        makeGal(-5.8, -0.8, -1.2,  1.05,  0.14,  0.42, '#48d8ff',  0.22);
        makeGal( 5.8,  0.8,  1.2, -1.05, -0.14, -0.42, '#ff64a8', -0.22);
      }
    }

    function computeAcc() {
      const G = 1.0, eps2 = preset === 'fig8' ? 0.0 : 0.14;
      for (const b of bodies) { b.ax = 0; b.ay = 0; b.az = 0; }
      for (let i = 0; i < bodies.length; i++) {
        const a = bodies[i];
        for (let j = i + 1; j < bodies.length; j++) {
          const b = bodies[j];
          const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
          const r2 = dx * dx + dy * dy + dz * dz + eps2;
          const invR3 = G / Math.max(r2 * Math.sqrt(r2), 1e-5);
          a.ax += dx * invR3 * b.m; a.ay += dy * invR3 * b.m; a.az += dz * invR3 * b.m;
          b.ax -= dx * invR3 * a.m; b.ay -= dy * invR3 * a.m; b.az -= dz * invR3 * a.m;
        }
      }
    }

    function stepPhysics(dt) {
      const sub = preset === 'fig8' ? 8 : 3;
      const h = dt / sub;
      for (let s = 0; s < sub; s++) {
        computeAcc();
        for (const b of bodies) {
          b.vx += 0.5 * h * b.ax; b.vy += 0.5 * h * b.ay; b.vz += 0.5 * h * b.az;
          b.x += h * b.vx; b.y += h * b.vy; b.z += h * b.vz;
        }
        computeAcc();
        for (const b of bodies) {
          b.vx += 0.5 * h * b.ax; b.vy += 0.5 * h * b.ay; b.vz += 0.5 * h * b.az;
        }
      }
      // Check inelastic mergers (skip on exact fig8!)
      if (preset !== 'fig8') {
        for (let i = bodies.length - 1; i >= 0; i--) {
          for (let j = i - 1; j >= 0; j--) {
            const a = bodies[j], b = bodies[i];
            if (!a || !b) continue;
            const d = Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);
            if (d < (a.r + b.r) * 0.72) {
              const tm = a.m + b.m;
              a.x = (a.x * a.m + b.x * b.m) / tm;
              a.y = (a.y * a.m + b.y * b.m) / tm;
              a.z = (a.z * a.m + b.z * b.m) / tm;
              a.vx = (a.vx * a.m + b.vx * b.m) / tm;
              a.vy = (a.vy * a.m + b.vy * b.m) / tm;
              a.vz = (a.vz * a.m + b.vz * b.m) / tm;
              a.r = Math.min(1.1, Math.cbrt(a.r ** 3 + b.r ** 3));
              a.m = tm;
              flashes.push({ x: a.x, y: a.y, z: a.z, age: 0, col: b.col });
              merges++;
              bodies.splice(i, 1);
              break;
            }
          }
        }
      }
      for (const b of bodies) {
        b.trail.push([b.x, b.y, b.z]);
        if (b.trail.length > b.trailMax) b.trail.shift();
      }
      for (let i = flashes.length - 1; i >= 0; i--) {
        flashes[i].age += dt;
        if (flashes[i].age > 0.7) flashes.splice(i, 1);
      }
    }

    function project(x, y, z, w, h) {
      const cy = Math.cos(yaw), sy = Math.sin(yaw);
      const cp = Math.cos(pitch), sp = Math.sin(pitch);
      const x1 = x * cy - z * sy;
      const z1 = x * sy + z * cy;
      const y2 = y * cp - z1 * sp;
      const z2 = y * sp + z1 * cp + dist;
      if (z2 < 0.4) return null;
      const fov = Math.min(w, h) * 0.92;
      return [w * 0.5 + (x1 * fov) / z2, h * 0.5 - (y2 * fov) / z2, z2];
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      if (!dragging) yaw += 0.0022;

      stepPhysics(preset === 'fig8' ? 0.022 : 0.032);

      ctx.fillStyle = '#03050c';
      ctx.fillRect(0, 0, w, h);

      // Orbit trails
      ctx.globalCompositeOperation = 'lighter';
      for (const b of bodies) {
        if (b.trail.length < 2) continue;
        ctx.strokeStyle = b.col;
        ctx.lineWidth = preset === 'galaxy' ? 1.0 : 1.8;
        ctx.beginPath();
        let started = false;
        for (let i = 0; i < b.trail.length; i++) {
          const p = project(b.trail[i][0], b.trail[i][1], b.trail[i][2], w, h);
          if (!p) continue;
          if (!started) { ctx.moveTo(p[0], p[1]); started = true; }
          else ctx.lineTo(p[0], p[1]);
        }
        ctx.globalAlpha = preset === 'galaxy' ? 0.25 : 0.62;
        ctx.stroke();
      }
      ctx.globalAlpha = 1;

      // Glowing bodies sorted far -> near
      const sorted = bodies.map((b) => ({ b, p: project(b.x, b.y, b.z, w, h) })).filter((x) => x.p).sort((a, b) => b.p[2] - a.p[2]);
      for (const { b, p } of sorted) {
        const rad = Math.max(2.0, (b.r * Math.min(w, h) * 0.92) / p[2]);
        const grad = ctx.createRadialGradient(p[0], p[1], 0, p[0], p[1], rad * 3.0);
        grad.addColorStop(0, '#ffffff');
        grad.addColorStop(0.28, b.col);
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(p[0], p[1], rad * 3.0, 0, Math.PI * 2); ctx.fill();
      }

      // Merger shockwave rings
      for (const fl of flashes) {
        const p = project(fl.x, fl.y, fl.z, w, h);
        if (!p) continue;
        const t = fl.age / 0.7;
        ctx.strokeStyle = fl.col;
        ctx.globalAlpha = 1 - t;
        ctx.lineWidth = 3 * (1 - t);
        ctx.beginPath(); ctx.arc(p[0], p[1], 8 + t * 62, 0, Math.PI * 2); ctx.stroke();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;

      wrap.querySelector('#nb-hint').textContent = `BODIES ${bodies.length} · MERGERS ${merges} · Drag to orbit 3D · Scroll to zoom · Exact Symplectic Velocity-Verlet`;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { dragging = true; lx = e.clientX; ly = e.clientY; });
    canvas.addEventListener('pointermove', (e) => {
      if (!dragging) return;
      yaw += (e.clientX - lx) * 0.007;
      pitch = Math.max(-1.3, Math.min(1.3, pitch + (e.clientY - ly) * 0.006));
      lx = e.clientX; ly = e.clientY;
    });
    window.addEventListener('pointerup', () => { dragging = false; });
    canvas.addEventListener('wheel', (e) => {
      dist = Math.max(3.2, Math.min(44, dist * (1 + Math.sign(e.deltaY) * 0.1)));
    }, { passive: true });

    wrap.querySelectorAll('[data-pre]').forEach((b) => b.addEventListener('click', () => loadPreset(b.dataset.pre)));
    wrap.querySelector('#nb-spawn').addEventListener('click', () => {
      const r = 3.0 + Math.random() * 6.0;
      const a = Math.random() * Math.PI * 2;
      const v = Math.sqrt(18 / r);
      addBody(Math.cos(a) * r, (Math.random() - 0.5) * 1.6, Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, 0.8 + Math.random() * 2.5, 0.24, ['#ffd068','#55ffd8','#ff64a8'][Math.floor(Math.random() * 3)], 90);
    });
    wrap.querySelector('#nb-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { loadPreset(preset); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/turing_lab.js ===== */
// Real-Time WebGL2 Gray-Scott Turing Reaction-Diffusion Morphogenesis Lab (Toggle with B)
// Integrates ∂U/∂t = Du∇²U - UV² + F(1-U), ∂V/∂t = Dv∇²V + UV² - (F+k)V (10 sub-steps/frame!)
// Rendered as 3D bump-shaded iridescent alien biological coral & living maze tissue!
window.HZ_TuringLab = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const STEP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_state;
uniform vec2 u_texel;
uniform float u_f;
uniform float u_k;
uniform vec2 u_brush;
uniform float u_brushDown;
void main() {
  vec2 s = texture(u_state, v_uv).rg;
  float u = s.x, v = s.y;
  // 9-point isotropic Laplacian stencil
  vec2 lap = -u * vec2(1.0, 0.0) - v * vec2(0.0, 1.0);
  lap += (texture(u_state, v_uv + vec2( u_texel.x, 0.0)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x, 0.0)).rg
        + texture(u_state, v_uv + vec2(0.0,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2(0.0, -u_texel.y)).rg) * 0.2;
  lap += (texture(u_state, v_uv + vec2( u_texel.x,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2( u_texel.x, -u_texel.y)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x, -u_texel.y)).rg) * 0.05;
  float uvv = u * v * v;
  float nu = u + (1.0 * lap.x - uvv + u_f * (1.0 - u));
  float nv = v + (0.5 * lap.y + uvv - (u_f + u_k) * v);
  if (u_brushDown > 0.5 && length(v_uv - u_brush) < 0.032) nv = 0.85;
  fragColor = vec4(clamp(nu, 0.0, 1.0), clamp(nv, 0.0, 1.0), 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_state;
uniform vec2 u_texel;
uniform int u_theme;
void main() {
  float v0 = texture(u_state, v_uv).g;
  float vx = texture(u_state, v_uv + vec2(u_texel.x * 1.5, 0.0)).g;
  float vy = texture(u_state, v_uv + vec2(0.0, u_texel.y * 1.5)).g;
  vec3 n = normalize(vec3((v0 - vx) * 18.0, (v0 - vy) * 18.0, 1.0));
  vec3 l = normalize(vec3(0.55, 0.65, 0.72));
  float diff = max(dot(n, l), 0.0);
  float spec = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 28.0);
  float ridge = smoothstep(0.10, 0.42, v0);
  vec3 a = (u_theme == 0) ? vec3(0.04, 0.14, 0.24) : (u_theme == 1) ? vec3(0.08, 0.04, 0.14) : vec3(0.06, 0.05, 0.03);
  vec3 b = (u_theme == 0) ? vec3(0.18, 0.96, 0.84) : (u_theme == 1) ? vec3(0.95, 0.28, 0.68) : vec3(1.05, 0.78, 0.28);
  vec3 c = (u_theme == 0) ? vec3(0.92, 0.45, 0.95) : (u_theme == 1) ? vec3(0.28, 0.88, 1.05) : vec3(0.24, 0.85, 0.95);
  vec3 col = mix(a, mix(b, c, smoothstep(0.24, 0.52, v0)), ridge) * (0.35 + 0.95 * diff);
  col += vec3(0.9, 0.95, 1.0) * spec * 0.55 * ridge;
  fragColor = vec4(col, 1.0);
}`;

  const REGIMES = [
    { name: 'CORAL', f: 0.0545, k: 0.062, theme: 0 },
    { name: 'MITOSIS', f: 0.0367, k: 0.0649, theme: 1 },
    { name: 'SOLITONS', f: 0.030, k: 0.060, theme: 2 },
    { name: 'MAZE', f: 0.029, k: 0.057, theme: 0 },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-turing-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="turing-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">TURING <span>//</span> GRAY-SCOTT MORPHOGENESIS</div>
        ${REGIMES.map((r, i) => `<button class="chip-btn ${i === 0 ? 'active' : ''}" data-reg="${i}">${r.name}</button>`).join('')}
        <button class="chip-btn" id="tu-seed">RESEED</button>
        <button class="chip-btn" id="tu-close">EXIT · B</button>
      </div>
      <div class="lab-hint">Paint living reaction-diffusion biology with cursor · 10 PDE sub-steps/frame · Bump-lit RGBA16F</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#turing-canvas');
    let gl = null, stepP = null, dispP = null, fboA = null, fboB = null, texA = null, texB = null;
    let useFloat = false;
    const W = 256, H = 256;
    let open = false, raf = 0, regIdx = 0;
    let brush = { down: false, x: 0.5, y: 0.5 };

    function mkProg(fsSrc) {
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      const p = gl.createProgram(); gl.attachShader(p, c(gl.VERTEX_SHADER, VS)); gl.attachShader(p, c(gl.FRAGMENT_SHADER, fsSrc)); gl.linkProgram(p); return p;
    }

    function seed() {
      if (!gl || gl.isContextLost()) return;
      const count = W * H * 4;
      const fdata = useFloat ? new Float32Array(count) : null;
      const bdata = useFloat ? null : new Uint8Array(count);
      for (let i = 0; i < W * H; i++) {
        if (useFloat) { fdata[i * 4] = 1.0; fdata[i * 4 + 1] = 0.0; fdata[i * 4 + 3] = 1.0; }
        else { bdata[i * 4] = 255; bdata[i * 4 + 1] = 0; bdata[i * 4 + 3] = 255; }
      }
      for (let s = 0; s < 14; s++) {
        const cx = Math.floor(40 + Math.random() * (W - 80));
        const cy = Math.floor(40 + Math.random() * (H - 80));
        const rad = 6 + Math.floor(Math.random() * 8);
        for (let y = -rad; y <= rad; y++) {
          for (let x = -rad; x <= rad; x++) {
            if (x * x + y * y > rad * rad) continue;
            const idx = ((cy + y) * W + (cx + x)) * 4;
            if (useFloat) { fdata[idx] = 0.5; fdata[idx + 1] = 0.72 + Math.random() * 0.15; }
            else { bdata[idx] = 128; bdata[idx + 1] = Math.floor((0.72 + Math.random() * 0.15) * 255); }
          }
        }
      }
      const upload = (t) => {
        gl.bindTexture(gl.TEXTURE_2D, t);
        if (useFloat) gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, W, H, 0, gl.RGBA, gl.FLOAT, fdata);
        else gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, bdata);
      };
      upload(texA);
      upload(texB);
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      const extF = gl.getExtension('EXT_color_buffer_float');
      useFloat = Boolean(extF);
      gl.bindVertexArray(gl.createVertexArray());
      stepP = mkProg(STEP_FS);
      dispP = mkProg(DISP_FS);
      const mkTex = () => {
        const t = gl.createTexture();
        gl.bindTexture(gl.TEXTURE_2D, t);
        if (useFloat) gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, W, H, 0, gl.RGBA, gl.FLOAT, null);
        else gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
        const f = gl.createFramebuffer();
        gl.bindFramebuffer(gl.FRAMEBUFFER, f);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
        if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE && useFloat) {
          useFloat = false;
          gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
        }
        return [t, f];
      };
      [texA, fboA] = mkTex();
      [texB, fboB] = mkTex();
      seed();
      return true;
    }

    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      const reg = REGIMES[regIdx];

      gl.useProgram(stepP);
      gl.uniform1i(gl.getUniformLocation(stepP, 'u_state'), 0);
      gl.uniform2f(gl.getUniformLocation(stepP, 'u_texel'), 1 / W, 1 / H);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_f'), reg.f);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_k'), reg.k);
      gl.uniform2f(gl.getUniformLocation(stepP, 'u_brush'), brush.x, brush.y);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_brushDown'), brush.down ? 1 : 0);

      for (let i = 0; i < 10; i++) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, fboB);
        gl.viewport(0, 0, W, H);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        let tt = texA; texA = texB; texB = tt;
        let tf = fboA; fboA = fboB; fboB = tf;
      }

      gl.useProgram(dispP);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, cw, ch);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_state'), 0);
      gl.uniform2f(gl.getUniformLocation(dispP, 'u_texel'), 1 / W, 1 / H);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_theme'), reg.theme);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { brush = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (brush.down) { brush.x = e.clientX / window.innerWidth; brush.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { brush.down = false; });

    wrap.querySelectorAll('[data-reg]').forEach((b) => {
      b.addEventListener('click', () => {
        regIdx = parseInt(b.dataset.reg, 10);
        wrap.querySelectorAll('[data-reg]').forEach((x) => x.classList.toggle('active', x === b));
        seed();
      });
    });
    wrap.querySelector('#tu-seed').addEventListener('click', seed);
    wrap.querySelector('#tu-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/physarum_lab.js ===== */
// Real-Time Physarum Slime-Mold / Emergent Cosmic-Web Swarm Lab (Toggle with L)
// 14,000 autonomous sensory agents on a 256×256 chemtrail field with WebGL2 neon glow shader!
// Emergent behaviors: Golden Mycelium, Cosmic Web, Biolume Neural Pulse, & Void Synapse!
window.HZ_Physarum = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_trail;
uniform int u_pal;
void main() {
  float v = texture(u_trail, v_uv).r;
  float core = pow(clamp(v * 1.10, 0.0, 1.0), 3.1);
  float halo = pow(clamp(v * 0.92, 0.0, 1.0), 1.45) * 0.36;
  vec3 c0 = vec3(0.004, 0.006, 0.016);
  vec3 c1, c2;
  if (u_pal == 0) { c1 = vec3(0.95, 0.44, 0.08); c2 = vec3(1.25, 0.94, 0.52); }
  else if (u_pal == 1) { c1 = vec3(0.06, 0.56, 1.12); c2 = vec3(0.68, 1.15, 1.05); }
  else if (u_pal == 2) { c1 = vec3(0.92, 0.14, 0.58); c2 = vec3(0.32, 0.96, 1.22); }
  else { c1 = vec3(0.45, 0.24, 1.15); c2 = vec3(1.12, 0.78, 1.25); }
  vec3 col = c0 + c1 * halo * 1.15 + mix(c1, c2, smoothstep(0.32, 0.92, core)) * core * 1.25;
  fragColor = vec4(col, 1.0);
}`;

  const PRESETS = [
    { name: 'MYCELIUM', sa: 0.42, sd: 8,  ra: 0.48, spd: 1.22, decay: 0.900, pal: 0 },
    { name: 'COSMIC WEB', sa: 0.68, sd: 11, ra: 0.58, spd: 1.38, decay: 0.912, pal: 1 },
    { name: 'NEURAL', sa: 0.34, sd: 7,  ra: 0.52, spd: 1.15, decay: 0.892, pal: 2 },
    { name: 'SYNAPSE', sa: 0.84, sd: 10, ra: 0.42, spd: 1.48, decay: 0.908, pal: 3 },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-physarum-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="phys-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">PHYSARUM <span>//</span> 14K EMERGENT SWARM</div>
        ${PRESETS.map((p, i) => `<button class="chip-btn ${i === 1 ? 'active' : ''}" data-p="${i}">${p.name}</button>`).join('')}
        <button class="chip-btn" id="ph-seed">RESEED</button>
        <button class="chip-btn" id="ph-close">EXIT · L</button>
      </div>
      <div class="lab-hint">Hold cursor to drop chemical attractant · 14,000 autonomous sensory agents self-organizing live</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#phys-canvas');
    const S = 256, N = 14000;
    const trail = new Float32Array(S * S);
    const trailTmp = new Float32Array(S * S);
    const upload = new Uint8Array(S * S);
    const ax = new Float32Array(N), ay = new Float32Array(N), aa = new Float32Array(N);

    let gl = null, prog = null, tex = null, uPalLoc = null;
    let open = false, raf = 0, pIdx = 1;
    let ptr = { down: false, x: 0.5, y: 0.5 };

    function reseed() {
      trail.fill(0);
      for (let i = 0; i < N; i++) {
        const ang = Math.random() * Math.PI * 2;
        const r = Math.sqrt(Math.random()) * (S * 0.38);
        ax[i] = S * 0.5 + Math.cos(ang) * r;
        ay[i] = S * 0.5 + Math.sin(ang) * r;
        aa[i] = ang + Math.PI; // start facing inward for dramatic ring collapse!
      }
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      prog = gl.createProgram();
      gl.attachShader(prog, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(prog, c(gl.FRAGMENT_SHADER, FS));
      gl.linkProgram(prog);
      uPalLoc = gl.getUniformLocation(prog, 'u_pal');
      tex = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
      gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, S, S, 0, gl.RED, gl.UNSIGNED_BYTE, upload);
      reseed();
    }

    function sample(x, y) {
      const ix = ((x | 0) + S) & 255;
      const iy = ((y | 0) + S) & 255;
      return trail[(iy << 8) + ix];
    }

    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      const P = PRESETS[pIdx];

      if (ptr.down) {
        const cx = Math.floor(ptr.x * S), cy = Math.floor(ptr.y * S);
        for (let dy = -8; dy <= 8; dy++) {
          for (let dx = -8; dx <= 8; dx++) {
            if (dx * dx + dy * dy <= 64) {
              const ix = (cx + dx + S) & 255, iy = (cy + dy + S) & 255;
              trail[(iy << 8) + ix] = Math.min(1.0, trail[(iy << 8) + ix] + 0.55);
            }
          }
        }
      }

      // Sensory steering + deposit for 14,000 agents
      const sa = P.sa, sd = P.sd, ra = P.ra, spd = P.spd;
      for (let i = 0; i < N; i++) {
        let x = ax[i], y = ay[i], a = aa[i];
        const f = sample(x + Math.cos(a) * sd, y + Math.sin(a) * sd);
        const l = sample(x + Math.cos(a + sa) * sd, y + Math.sin(a + sa) * sd);
        const r = sample(x + Math.cos(a - sa) * sd, y + Math.sin(a - sa) * sd);
        if (f > l && f > r) {
          // stay course
        } else if (f < l && f < r) {
          a += (Math.random() > 0.5 ? 1 : -1) * ra;
        } else if (l > r) {
          a += ra;
        } else if (r > l) {
          a -= ra;
        }
        x = (x + Math.cos(a) * spd + S) % S;
        y = (y + Math.sin(a) * spd + S) % S;
        ax[i] = x; ay[i] = y; aa[i] = a;
        const idx = ((y | 0) << 8) + (x | 0);
        const v = trail[idx] + 0.045;
        trail[idx] = v > 1.0 ? 1.0 : v;
      }

      // Fast 5-tap diffusion + exponential evaporation
      const dec = P.decay;
      for (let y = 0; y < S; y++) {
        const yOff = y << 8;
        const yU = ((y - 1) & 255) << 8;
        const yD = ((y + 1) & 255) << 8;
        for (let x = 0; x < S; x++) {
          const xL = (x - 1) & 255, xR = (x + 1) & 255;
          const nv = (trail[yOff + x] * 0.4 + (trail[yOff + xL] + trail[yOff + xR] + trail[yU + x] + trail[yD + x]) * 0.15) * dec;
          trailTmp[yOff + x] = nv;
          upload[yOff + x] = nv > 1 ? 255 : (nv * 255) | 0;
        }
      }
      trail.set(trailTmp);

      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, S, S, gl.RED, gl.UNSIGNED_BYTE, upload);
      gl.useProgram(prog);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, cw, ch);
      gl.uniform1i(uPalLoc, P.pal);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { ptr = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (ptr.down) { ptr.x = e.clientX / window.innerWidth; ptr.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { ptr.down = false; });

    wrap.querySelectorAll('[data-p]').forEach((b) => {
      b.addEventListener('click', () => {
        pIdx = parseInt(b.dataset.p, 10);
        wrap.querySelectorAll('[data-p]').forEach((x) => x.classList.toggle('active', x === b));
      });
    });
    wrap.querySelector('#ph-seed').addEventListener('click', reseed);
    wrap.querySelector('#ph-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/sequencer.js ===== */
// Interactive 16-Step × 6-Track Procedural Web Audio Sci-Fi Step Sequencer (Toggle with J)
// Synthesizes Kick, Rim/Snare, Hat, Deep Sub-Bass, Crystal Arp, & FM Lead directly via Web Audio API!
window.HZ_Sequencer = (function () {
  const TRACKS = [
    { name: 'KICK', color: '#ff6b54' },
    { name: 'CLAP', color: '#ffbe5c' },
    { name: 'HAT',  color: '#58e8ff' },
    { name: 'BASS', color: '#a875ff' },
    { name: 'ARP',  color: '#30f0a8' },
    { name: 'BELL', color: '#ff5ea8' },
  ];

  const PATTERNS = {
    interstellar: [
      [1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,1,0],
      [0,0,0,0, 1,0,0,0, 0,0,0,0, 1,0,0,0],
      [0,0,1,0, 0,0,1,0, 0,0,1,0, 0,1,1,0],
      [1,0,0,1, 0,0,1,0, 1,0,0,1, 0,0,1,0],
      [1,0,1,0, 1,0,1,0, 1,0,1,0, 1,1,0,1],
      [1,0,0,0, 0,0,0,0, 0,0,1,0, 0,0,0,0],
    ],
    cyberpunk: [
      [1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,1],
      [0,0,0,0, 1,0,0,1, 0,0,0,0, 1,0,1,0],
      [1,1,1,1, 1,1,1,1, 1,1,1,1, 1,1,1,1],
      [1,1,0,1, 1,0,1,0, 1,1,0,1, 0,1,1,0],
      [0,0,1,0, 0,1,0,1, 0,0,1,0, 1,0,1,0],
      [1,0,0,0, 0,0,1,0, 0,0,0,0, 1,0,0,0],
    ],
    pulsar: [
      [1,0,0,1, 0,0,1,0, 1,0,0,0, 1,0,1,0],
      [0,0,1,0, 0,1,0,0, 0,0,1,0, 0,1,0,1],
      [1,0,1,1, 1,0,1,0, 1,0,1,1, 1,1,1,0],
      [1,0,0,0, 1,0,0,1, 0,0,1,0, 1,0,0,0],
      [1,1,0,1, 0,1,1,0, 1,1,0,1, 0,1,1,1],
      [0,0,0,1, 0,0,0,0, 1,0,0,0, 0,1,0,0],
    ],
  };

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-seq-wrap';
    wrap.className = 'lab-overlay seq-overlay';
    document.body.appendChild(wrap);

    let open = false, playing = false, step = 0, bpm = 114, timer = null, ac = null, master = null;
    let grid = PATTERNS.interstellar.map((r) => r.slice());
    const SCALE_BASS = [55.0, 55.0, 65.41, 73.42, 65.41, 55.0, 49.0, 55.0];
    const SCALE_ARP  = [220, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33];

    function ensureAudio() {
      if (ac) return;
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ac = new AC();
      master = ac.createGain();
      master.gain.value = 0.42;
      master.connect(ac.destination);
    }

    function trig(row, st) {
      if (!ac) return;
      const t = ac.currentTime;
      if (row === 0) {
        const o = ac.createOscillator(), g = ac.createGain();
        o.frequency.setValueAtTime(145, t);
        o.frequency.exponentialRampToValueAtTime(38, t + 0.16);
        g.gain.setValueAtTime(0.85, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + 0.24);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.26);
      } else if (row === 1) {
        const buf = ac.createBuffer(1, ac.sampleRate * 0.12, ac.sampleRate);
        const d = buf.getChannelData(0);
        for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / d.length, 2.2);
        const s = ac.createBufferSource(); s.buffer = buf;
        const f = ac.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1400;
        const g = ac.createGain(); g.gain.value = 0.35;
        s.connect(f); f.connect(g); g.connect(master); s.start(t);
      } else if (row === 2) {
        const buf = ac.createBuffer(1, ac.sampleRate * 0.04, ac.sampleRate);
        const d = buf.getChannelData(0);
        for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / d.length, 2.5);
        const s = ac.createBufferSource(); s.buffer = buf;
        const f = ac.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 6500;
        const g = ac.createGain(); g.gain.value = 0.18;
        s.connect(f); f.connect(g); g.connect(master); s.start(t);
      } else if (row === 3) {
        const o = ac.createOscillator(), f = ac.createBiquadFilter(), g = ac.createGain();
        o.type = 'sawtooth';
        o.frequency.value = SCALE_BASS[Math.floor(st / 2) % SCALE_BASS.length];
        f.type = 'lowpass'; f.frequency.setValueAtTime(520, t); f.frequency.exponentialRampToValueAtTime(140, t + 0.18);
        g.gain.setValueAtTime(0.28, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.2);
        o.connect(f); f.connect(g); g.connect(master); o.start(t); o.stop(t + 0.22);
      } else if (row === 4) {
        const o = ac.createOscillator(), g = ac.createGain();
        o.type = 'triangle';
        o.frequency.value = SCALE_ARP[(st * 3) % SCALE_ARP.length];
        g.gain.setValueAtTime(0.14, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.19);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.2);
      } else {
        const o = ac.createOscillator(), g = ac.createGain();
        o.type = 'sine';
        o.frequency.value = SCALE_ARP[(st + 2) % SCALE_ARP.length] * 2;
        g.gain.setValueAtTime(0.11, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.55);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.58);
      }
    }

    function render() {
      wrap.innerHTML = `
        <div class="atlas-card" style="max-width:940px;">
          <div class="atlas-head">
            <div>
              <div class="atlas-eyebrow">AUDIO // 16-STEP PROCEDURAL SYNTHESIZER</div>
              <div class="atlas-title">COSMIC STEP SEQUENCER · ${bpm} BPM</div>
            </div>
            <div style="display:flex;gap:6px;flex-wrap:wrap;">
              <button class="chip-btn ${playing ? 'active' : ''}" id="sq-play">${playing ? 'STOP' : 'PLAY'}</button>
              <button class="chip-btn" data-pat="interstellar">ORGANS</button>
              <button class="chip-btn" data-pat="cyberpunk">CYBER</button>
              <button class="chip-btn" data-pat="pulsar">PULSAR</button>
              <button class="chip-btn" id="sq-rand">RANDOM</button>
              <button class="chip-btn" id="sq-close">EXIT · J</button>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:12px;margin-bottom:14px;font-family:var(--font-mono);font-size:10px;color:var(--text-dim);">
            <span>TEMPO</span>
            <input type="range" class="hz-slider" id="sq-bpm" min="70" max="170" value="${bpm}" style="max-width:240px;" />
            <span>${bpm} BPM</span>
          </div>
          <div class="seq-grid">
            ${TRACKS.map((tr, r) => `
              <div class="seq-row">
                <div class="seq-label" style="color:${tr.color}">${tr.name}</div>
                ${grid[r].map((on, c) => `
                  <button class="seq-cell ${on ? 'on' : ''} ${playing && c === step ? 'head' : ''}" data-r="${r}" data-c="${c}" style="--sc:${tr.color}"></button>
                `).join('')}
              </div>
            `).join('')}
          </div>
        </div>
      `;
      wrap.querySelector('#sq-play').addEventListener('click', togglePlay);
      wrap.querySelector('#sq-close').addEventListener('click', () => setOpen(false));
      wrap.querySelector('#sq-rand').addEventListener('click', () => {
        grid = grid.map((r, ri) => r.map(() => (Math.random() < (ri === 2 ? 0.55 : ri === 0 ? 0.3 : 0.34) ? 1 : 0)));
        render();
      });
      wrap.querySelectorAll('[data-pat]').forEach((b) => {
        b.addEventListener('click', () => {
          grid = PATTERNS[b.dataset.pat].map((r) => r.slice());
          render();
        });
      });
      wrap.querySelector('#sq-bpm').addEventListener('input', (e) => {
        bpm = parseInt(e.target.value, 10);
        if (playing) { stopTimer(); startTimer(); }
        render();
      });
      wrap.querySelectorAll('.seq-cell').forEach((cell) => {
        cell.addEventListener('click', () => {
          const r = parseInt(cell.dataset.r, 10), c = parseInt(cell.dataset.c, 10);
          grid[r][c] = grid[r][c] ? 0 : 1;
          cell.classList.toggle('on', !!grid[r][c]);
          if (grid[r][c]) { ensureAudio(); if (ac.state === 'suspended') ac.resume(); trig(r, c); }
        });
      });
    }

    function tick() {
      const cells = wrap.querySelectorAll('.seq-cell');
      cells.forEach((el) => el.classList.toggle('head', parseInt(el.dataset.c, 10) === step));
      for (let r = 0; r < TRACKS.length; r++) {
        if (grid[r][step]) trig(r, step);
      }
      step = (step + 1) % 16;
    }

    function startTimer() {
      const ms = (60 / bpm / 4) * 1000;
      timer = setInterval(tick, ms);
    }
    function stopTimer() {
      if (timer) { clearInterval(timer); timer = null; }
    }
    async function togglePlay() {
      ensureAudio();
      if (ac && ac.state === 'suspended') await ac.resume();
      playing = !playing;
      if (playing) { step = 0; tick(); startTimer(); } else stopTimer();
      render();
    }

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) render();
      else { playing = false; stopTimer(); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/mandelbrot_explorer.js ===== */
// Interactive WebGL2 Deep-Zoom Mandelbrot / Burning Ship / Julia Explorer (Toggle with Z)
// Scroll to zoom infinitely around cursor · Drag to pan · 4 Cosine Palettes · Auto-Zoom Tour!
window.HZ_FractalZoom = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos * 2.0 - 1.0;
  gl_Position = vec4(v_uv, 0.0, 1.0);
}`;

  const FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform vec2 u_res;
uniform vec2 u_center;
uniform float u_zoom;
uniform float u_time;
uniform int u_mode; // 0=mandelbrot, 1=burning ship, 2=julia morph
uniform int u_pal;

vec3 pal(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
  return a + b * cos(6.2831853 * (c * t + d));
}

void main() {
  float asp = u_res.x / max(u_res.y, 1.0);
  vec2 uv = vec2(v_uv.x * asp, v_uv.y);
  vec2 c = u_center + uv / u_zoom;
  vec2 z = (u_mode == 2) ? c : vec2(0.0);
  if (u_mode == 2) {
    c = vec2(-0.745 + 0.12 * cos(u_time * 0.25), 0.186 + 0.12 * sin(u_time * 0.31));
  }

  float iter = 0.0;
  const float MAX_I = 180.0;
  for (int i = 0; i < 180; i++) {
    if (dot(z, z) > 256.0) break;
    if (u_mode == 1) z = abs(z);
    z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c;
    iter += 1.0;
  }

  if (iter >= MAX_I) {
    fragColor = vec4(0.01, 0.012, 0.024, 1.0);
    return;
  }
  float smoothI = iter - log2(max(log2(max(dot(z, z), 1.001)), 0.001)) + 4.0;
  float edgeGlow = smoothstep(2.0, 26.0, smoothI);
  float t = smoothI * 0.032 + u_time * 0.03;
  vec3 deepBg = vec3(0.008, 0.016, 0.046);
  vec3 col;
  if (u_pal == 0) {
    // Deep sapphire cosmos -> electric cobalt -> burnt copper -> incandescent gold!
    vec3 cA = mix(vec3(0.04, 0.16, 0.58), vec3(0.08, 0.62, 0.96), 0.5 + 0.5 * sin(t * 5.2));
    vec3 cB = mix(vec3(0.88, 0.32, 0.08), vec3(1.18, 0.86, 0.34), 0.5 + 0.5 * cos(t * 4.4));
    col = mix(cA, cB, smoothstep(0.25, 0.85, 0.5 + 0.5 * sin(t * 2.8 - 1.1)));
    col = mix(deepBg, col, edgeGlow);
  }
  else if (u_pal == 1) col = mix(deepBg, pal(t, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.00, 0.15, 0.38)), edgeGlow);
  else if (u_pal == 2) col = mix(vec3(0.018, 0.008, 0.028), pal(t, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.30, 0.20, 0.20)), edgeGlow);
  else col = mix(vec3(0.010, 0.014, 0.022), pal(t, vec3(0.5), vec3(0.5), vec3(1.0, 1.0, 0.5), vec3(0.80, 0.90, 0.30)), edgeGlow);
  fragColor = vec4(col, 1.0);
}`;

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-zoom-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="zoom-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">FRACTAL <span>//</span> DEEP-ZOOM EXPLORER</div>
        <button class="chip-btn active" data-m="0">MANDELBROT</button>
        <button class="chip-btn" data-m="1">BURNING SHIP</button>
        <button class="chip-btn" data-m="2">JULIA MORPH</button>
        <button class="chip-btn" id="fz-dive">AUTO DIVE</button>
        <button class="chip-btn" id="fz-pal">PALETTE</button>
        <button class="chip-btn" id="fz-reset">RESET</button>
        <button class="chip-btn" id="fz-close">EXIT · Z</button>
      </div>
      <div class="lab-hint" id="fz-hint">Scroll to zoom · Drag to pan · Smooth logarithmic escape coloring</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#zoom-canvas');
    let gl = null, prog = null, loc = {};
    let open = false, raf = 0, mode = 0, pal = 0, autoDive = false;
    let cx = -0.74364388, cy = 0.13182590, zoom = 0.72;
    let drag = false, lx = 0, ly = 0;

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      prog = gl.createProgram();
      gl.attachShader(prog, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(prog, c(gl.FRAGMENT_SHADER, FS));
      gl.linkProgram(prog);
      ['u_res','u_center','u_zoom','u_time','u_mode','u_pal'].forEach((k) => { loc[k] = gl.getUniformLocation(prog, k); });
    }

    function loop(ts) {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      if (autoDive) {
        zoom *= 1.018;
        if (zoom > 22000) zoom = 0.72;
      }
      gl.useProgram(prog);
      gl.viewport(0, 0, cw, ch);
      gl.uniform2f(loc.u_res, cw, ch);
      gl.uniform2f(loc.u_center, cx, cy);
      gl.uniform1f(loc.u_zoom, zoom);
      gl.uniform1f(loc.u_time, ts * 0.001);
      gl.uniform1i(loc.u_mode, mode);
      gl.uniform1i(loc.u_pal, pal);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      wrap.querySelector('#fz-hint').textContent = `ZOOM ×${zoom.toFixed(zoom < 10 ? 2 : 0)} · CENTER (${cx.toFixed(5)}, ${cy.toFixed(5)}) · Scroll to zoom · Drag to pan`;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { drag = true; lx = e.clientX; ly = e.clientY; });
    canvas.addEventListener('pointermove', (e) => {
      if (!drag) return;
      const dx = (e.clientX - lx) / (window.innerHeight * 0.5 * zoom);
      const dy = (e.clientY - ly) / (window.innerHeight * 0.5 * zoom);
      cx -= dx; cy += dy;
      lx = e.clientX; ly = e.clientY;
    });
    window.addEventListener('pointerup', () => { drag = false; });
    canvas.addEventListener('wheel', (e) => {
      e.preventDefault();
      zoom = Math.max(0.35, Math.min(80000, zoom * (e.deltaY < 0 ? 1.24 : 0.80)));
    }, { passive: false });

    wrap.querySelectorAll('[data-m]').forEach((b) => {
      b.addEventListener('click', () => {
        mode = parseInt(b.dataset.m, 10);
        wrap.querySelectorAll('[data-m]').forEach((x) => x.classList.toggle('active', x === b));
        if (mode === 0) { cx = -0.74364388; cy = 0.13182590; zoom = 0.72; }
        else if (mode === 1) { cx = -1.755; cy = 0.032; zoom = 14.0; }
        else { cx = 0; cy = 0; zoom = 0.75; }
      });
    });
    wrap.querySelector('#fz-dive').addEventListener('click', (e) => { autoDive = !autoDive; e.target.classList.toggle('active', autoDive); });
    wrap.querySelector('#fz-pal').addEventListener('click', () => { pal = (pal + 1) % 4; });
    wrap.querySelector('#fz-reset').addEventListener('click', () => { zoom = 0.72; autoDive = false; });
    wrap.querySelector('#fz-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/boids_3d.js ===== */
// Real-Time 3D Craig Reynolds Boids Murmuration / Starship Squadron Lab (Toggle with K)
// 260 autonomous glowing agents following Separation, Alignment, & Cohesion in 3D space!
window.HZ_Boids = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-boids-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="boids-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">BOIDS <span>//</span> 3D MURMURATION SWARM</div>
        <button class="chip-btn active" id="bd-mode">ATTRACT</button>
        <button class="chip-btn" id="bd-reset">SCATTER</button>
        <button class="chip-btn" id="bd-close">EXIT · K</button>
      </div>
      <div class="lab-hint">Move cursor to guide or repel the flock · Separation + Alignment + Cohesion · 260 3D agents</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#boids-canvas');
    const ctx = canvas.getContext('2d');
    const N = 260;
    let boids = [], open = false, raf = 0, attract = true, yaw = 0;
    let target = { x: 0, y: 0, z: 0 };

    function scatter() {
      boids = Array.from({ length: N }, (_, i) => ({
        x: (Math.random() - 0.5) * 14,
        y: (Math.random() - 0.5) * 9,
        z: (Math.random() - 0.5) * 14,
        vx: (Math.random() - 0.5) * 4,
        vy: (Math.random() - 0.5) * 3,
        vz: (Math.random() - 0.5) * 4,
        col: i % 3 === 0 ? '#3ef0ff' : i % 3 === 1 ? '#ff64a8' : '#ffd068',
        trail: [],
      }));
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      yaw += 0.003;

      const dt = 0.022;
      for (let i = 0; i < N; i++) {
        const b = boids[i];
        let sx = 0, sy = 0, sz = 0, ax = 0, ay = 0, az = 0, cx = 0, cy = 0, cz = 0, cnt = 0;
        for (let j = 0; j < N; j++) {
          if (i === j) continue;
          const o = boids[j];
          const dx = o.x - b.x, dy = o.y - b.y, dz = o.z - b.z;
          const d2 = dx * dx + dy * dy + dz * dz;
          if (d2 < 8.5) {
            cx += o.x; cy += o.y; cz += o.z;
            ax += o.vx; ay += o.vy; az += o.vz;
            if (d2 < 1.8 && d2 > 0.001) {
              const inv = 1 / d2;
              sx -= dx * inv; sy -= dy * inv; sz -= dz * inv;
            }
            cnt++;
          }
        }
        if (cnt > 0) {
          cx = cx / cnt - b.x; cy = cy / cnt - b.y; cz = cz / cnt - b.z;
          ax = ax / cnt - b.vx; ay = ay / cnt - b.vy; az = az / cnt - b.vz;
        }
        const tx = target.x - b.x, ty = target.y - b.y, tz = target.z - b.z;
        const tSign = attract ? 0.55 : -1.4;
        const tDist = Math.hypot(tx, ty, tz) + 1;
        b.vx += (sx * 2.2 + ax * 0.9 + cx * 0.65 + (tx / tDist) * tSign * 3.2 - b.x * 0.14) * dt;
        b.vy += (sy * 2.2 + ay * 0.9 + cy * 0.65 + (ty / tDist) * tSign * 3.2 - b.y * 0.16) * dt;
        b.vz += (sz * 2.2 + az * 0.9 + cz * 0.65 + (tz / tDist) * tSign * 3.2 - b.z * 0.14) * dt;
        const spd = Math.hypot(b.vx, b.vy, b.vz) || 1;
        const clamped = Math.max(2.6, Math.min(6.8, spd));
        b.vx = (b.vx / spd) * clamped; b.vy = (b.vy / spd) * clamped; b.vz = (b.vz / spd) * clamped;
        b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
        b.trail.push([b.x, b.y, b.z]);
        if (b.trail.length > 9) b.trail.shift();
      }

      ctx.fillStyle = 'rgba(4, 6, 14, 0.92)';
      ctx.fillRect(0, 0, w, h);
      ctx.globalCompositeOperation = 'lighter';
      const cy = Math.cos(yaw), sy = Math.sin(yaw), fov = Math.min(w, h) * 0.85;
      for (const b of boids) {
        if (b.trail.length < 2) continue;
        ctx.strokeStyle = b.col;
        ctx.lineWidth = 1.8;
        ctx.beginPath();
        let ok = false;
        for (const p of b.trail) {
          const rx = p[0] * cy - p[2] * sy;
          const rz = p[0] * sy + p[2] * cy + 21;
          if (rz < 1) continue;
          const sx = w * 0.5 + (rx * fov) / rz;
          const sy2 = h * 0.5 - (p[1] * fov) / rz;
          if (!ok) { ctx.moveTo(sx, sy2); ok = true; } else ctx.lineTo(sx, sy2);
        }
        ctx.globalAlpha = 0.72;
        ctx.stroke();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointermove', (e) => {
      target.x = ((e.clientX / window.innerWidth) - 0.5) * 14;
      target.y = (0.5 - (e.clientY / window.innerHeight)) * 9;
    });
    wrap.querySelector('#bd-mode').addEventListener('click', (e) => {
      attract = !attract;
      e.target.textContent = attract ? 'ATTRACT' : 'REPEL';
      e.target.classList.toggle('active', attract);
    });
    wrap.querySelector('#bd-reset').addEventListener('click', scatter);
    wrap.querySelector('#bd-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (!boids.length) scatter(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/conway_gol.js ===== */
// Real-Time WebGL2 512×512 GPU Cellular Automaton Lab (Conway / HighLife / Day&Night, Toggle with X)
// Tracks persistent glowing age heatmap in G channel for breathtaking cyberpunk neon trails!
window.HZ_LifeLab = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const STEP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
uniform vec2 u_texel;
uniform vec2 u_brush;
uniform float u_brushDown;
uniform int u_rule; // 0=Conway B3/S23, 1=HighLife B36/S23, 2=Seeds B2/S
void main() {
  vec2 st = texture(u_tex, v_uv).rg;
  float alive = step(0.5, st.x);
  int n = 0;
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      if (x == 0 && y == 0) continue;
      n += int(step(0.5, texture(u_tex, v_uv + vec2(float(x), float(y)) * u_texel).r));
    }
  }
  float next = 0.0;
  if (u_rule == 0) {
    next = (alive > 0.5) ? ((n == 2 || n == 3) ? 1.0 : 0.0) : (n == 3 ? 1.0 : 0.0);
  } else if (u_rule == 1) {
    next = (alive > 0.5) ? ((n == 2 || n == 3) ? 1.0 : 0.0) : ((n == 3 || n == 6) ? 1.0 : 0.0);
  } else {
    next = (alive < 0.5 && n == 2) ? 1.0 : 0.0;
  }
  if (u_brushDown > 0.5 && length(v_uv - u_brush) < 0.032) {
    float h = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453);
    next = step(0.45, h);
  }
  float heat = max(next, st.y * 0.94);
  fragColor = vec4(next, heat, 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
void main() {
  vec2 st = texture(u_tex, v_uv).rg;
  vec3 bg = vec3(0.010, 0.014, 0.028);
  vec3 trail = mix(vec3(0.18, 0.08, 0.42), vec3(0.12, 0.78, 1.05), st.y);
  vec3 col = mix(bg, trail, pow(st.y, 1.35));
  col = mix(col, vec3(1.15, 0.96, 0.62), st.x);
  fragColor = vec4(col, 1.0);
}`;

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-life-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="life-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">LIFE <span>//</span> 512² GPU AUTOMATON</div>
        <button class="chip-btn active" data-ru="0">CONWAY</button>
        <button class="chip-btn" data-ru="1">HIGHLIFE</button>
        <button class="chip-btn" data-ru="2">SEEDS</button>
        <button class="chip-btn" id="lf-seed">RESEED</button>
        <button class="chip-btn" id="lf-close">EXIT · X</button>
      </div>
      <div class="lab-hint">Drag cursor to spark living cells · Persistent glowing age heatmap · 262,144 GPU cells</div>
    `;
    document.body.appendChild(wrap);
    const canvas = wrap.querySelector('#life-canvas');
    const S = 384;
    let gl = null, stepP = null, dispP = null, texA = null, texB = null, fboA = null, fboB = null;
    let open = false, raf = 0, rule = 0, tick = 0;
    let brush = { down: false, x: 0.5, y: 0.5 };

    function mkProg(fs) {
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      const p = gl.createProgram(); gl.attachShader(p, c(gl.VERTEX_SHADER, VS)); gl.attachShader(p, c(gl.FRAGMENT_SHADER, fs)); gl.linkProgram(p); return p;
    }
    function seed() {
      if (!gl) return;
      const d = new Uint8Array(S * S * 4);
      for (let i = 0; i < S * S; i++) {
        const alive = Math.random() < 0.22 ? 255 : 0;
        d[i * 4] = alive; d[i * 4 + 1] = alive; d[i * 4 + 3] = 255;
      }
      gl.bindTexture(gl.TEXTURE_2D, texA); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, S, S, 0, gl.RGBA, gl.UNSIGNED_BYTE, d);
      gl.bindTexture(gl.TEXTURE_2D, texB); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, S, S, 0, gl.RGBA, gl.UNSIGNED_BYTE, d);
    }
    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      stepP = mkProg(STEP_FS); dispP = mkProg(DISP_FS);
      const mk = () => {
        const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
        const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
        return [t, f];
      };
      [texA, fboA] = mk(); [texB, fboB] = mk();
      seed();
    }
    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      tick++;
      if (tick % 2 === 0 || brush.down) {
        gl.useProgram(stepP);
        gl.bindFramebuffer(gl.FRAMEBUFFER, fboB); gl.viewport(0, 0, S, S);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
        gl.uniform1i(gl.getUniformLocation(stepP, 'u_tex'), 0);
        gl.uniform2f(gl.getUniformLocation(stepP, 'u_texel'), 1 / S, 1 / S);
        gl.uniform2f(gl.getUniformLocation(stepP, 'u_brush'), brush.x, brush.y);
        gl.uniform1f(gl.getUniformLocation(stepP, 'u_brushDown'), brush.down ? 1 : 0);
        gl.uniform1i(gl.getUniformLocation(stepP, 'u_rule'), rule);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        let tt = texA; texA = texB; texB = tt;
        let tf = fboA; fboA = fboB; fboB = tf;
      }
      gl.useProgram(dispP);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, cw, ch);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_tex'), 0);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      raf = requestAnimationFrame(loop);
    }
    canvas.addEventListener('pointerdown', (e) => { brush = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (brush.down) { brush.x = e.clientX / window.innerWidth; brush.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { brush.down = false; });
    wrap.querySelectorAll('[data-ru]').forEach((b) => {
      b.addEventListener('click', () => {
        rule = parseInt(b.dataset.ru, 10);
        wrap.querySelectorAll('[data-ru]').forEach((x) => x.classList.toggle('active', x === b));
        seed();
      });
    });
    wrap.querySelector('#lf-seed').addEventListener('click', seed);
    wrap.querySelector('#lf-close').addEventListener('click', () => setOpen(false));
    function setOpen(next) {
      open = next; wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }
    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== labs/double_pendulum.js ===== */
// Real-Time Butterfly-Effect Double Pendulum Chaos Lab (Toggle with Y)
// 28 coupled RK4 Lagrangian double pendulums differing by only 0.0005 rad diverge into rainbow chaos!
window.HZ_ChaosLab = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-chaos-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="chaos-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">CHAOS <span>//</span> 28× DOUBLE PENDULUM</div>
        <button class="chip-btn" id="ch-reset">RESTART · Δθ=0.0005</button>
        <button class="chip-btn" id="ch-close">EXIT · Y</button>
      </div>
      <div class="lab-hint" id="ch-hint">Exact RK4 Lagrangian solver · Watch 28 identical-looking pendulums diverge via the butterfly effect</div>
    `;
    document.body.appendChild(wrap);
    const canvas = wrap.querySelector('#chaos-canvas');
    const ctx = canvas.getContext('2d');
    const N = 28;
    let pends = [], open = false, raf = 0, elapsed = 0;

    function reset() {
      elapsed = 0;
      pends = Array.from({ length: N }, (_, i) => ({
        t1: Math.PI * 0.72 + i * 0.0005,
        t2: Math.PI * 0.78,
        w1: 0, w2: 0,
        col: `hsl(${(i / N) * 300}, 95%, 64%)`,
        trail: [],
      }));
    }

    function deriv(t1, t2, w1, w2) {
      const g = 9.81, m1 = 1, m2 = 1, L1 = 1, L2 = 1;
      const d = t1 - t2;
      const den1 = (2 * m1 + m2 - m2 * Math.cos(2 * d));
      const a1 = (-g * (2 * m1 + m2) * Math.sin(t1) - m2 * g * Math.sin(t1 - 2 * t2) - 2 * Math.sin(d) * m2 * (w2 * w2 * L2 + w1 * w1 * L1 * Math.cos(d))) / (L1 * den1);
      const a2 = (2 * Math.sin(d) * (w1 * w1 * L1 * (m1 + m2) + g * (m1 + m2) * Math.cos(t1) + w2 * w2 * L2 * m2 * Math.cos(d))) / (L2 * den1);
      return [w1, w2, a1, a2];
    }

    function stepRK4(p, dt) {
      const k1 = deriv(p.t1, p.t2, p.w1, p.w2);
      const k2 = deriv(p.t1 + 0.5 * dt * k1[0], p.t2 + 0.5 * dt * k1[1], p.w1 + 0.5 * dt * k1[2], p.w2 + 0.5 * dt * k1[3]);
      const k3 = deriv(p.t1 + 0.5 * dt * k2[0], p.t2 + 0.5 * dt * k2[1], p.w1 + 0.5 * dt * k2[2], p.w2 + 0.5 * dt * k2[3]);
      const k4 = deriv(p.t1 + dt * k3[0], p.t2 + dt * k3[1], p.w1 + dt * k3[2], p.w2 + dt * k3[3]);
      p.t1 += (dt / 6) * (k1[0] + 2 * k2[0] + 2 * k3[0] + k4[0]);
      p.t2 += (dt / 6) * (k1[1] + 2 * k2[1] + 2 * k3[1] + k4[1]);
      p.w1 += (dt / 6) * (k1[2] + 2 * k2[2] + 2 * k3[2] + k4[2]);
      p.w2 += (dt / 6) * (k1[3] + 2 * k2[3] + 2 * k3[3] + k4[3]);
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      const cx = w * 0.5, cy = h * 0.42, L = Math.min(w, h) * 0.21;
      elapsed += 0.016;

      ctx.fillStyle = '#04060e';
      ctx.fillRect(0, 0, w, h);
      ctx.globalCompositeOperation = 'lighter';

      for (const p of pends) {
        stepRK4(p, 0.012);
        stepRK4(p, 0.012);
        const x1 = cx + Math.sin(p.t1) * L;
        const y1 = cy + Math.cos(p.t1) * L;
        const x2 = x1 + Math.sin(p.t2) * L;
        const y2 = y1 + Math.cos(p.t2) * L;
        p.trail.push([x2, y2]);
        if (p.trail.length > 90) p.trail.shift();

        ctx.strokeStyle = p.col;
        ctx.lineWidth = 1.6;
        ctx.globalAlpha = 0.55;
        ctx.beginPath();
        p.trail.forEach((pt, idx) => (idx === 0 ? ctx.moveTo(pt[0], pt[1]) : ctx.lineTo(pt[0], pt[1])));
        ctx.stroke();

        ctx.globalAlpha = 0.35;
        ctx.lineWidth = 1.2;
        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();

        ctx.globalAlpha = 0.9;
        ctx.fillStyle = p.col;
        ctx.beginPath(); ctx.arc(x2, y2, 3.2, 0, Math.PI * 2); ctx.fill();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;
      wrap.querySelector('#ch-hint').textContent = `t = ${elapsed.toFixed(1)}s · 28 RK4 double pendulums launched Δθ₀ = 0.0005 rad apart (butterfly effect)`;
      raf = requestAnimationFrame(loop);
    }

    wrap.querySelector('#ch-reset').addEventListener('click', reset);
    wrap.querySelector('#ch-close').addEventListener('click', () => setOpen(false));
    function setOpen(next) {
      open = next; wrap.classList.toggle('open', open);
      if (open) { reset(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }
    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();


/* ===== ui/cockpit.js ===== */
// Diegetic 3D Spacecraft Canopy HUD — PILOT MODE (Toggle with V)
// Renders titanium visor struts, dynamic artificial horizon pitch/roll ladder, singularity lock reticle,
// warp-boost speed lines, recoil kick, & live SHIP CLOCK (τ) vs EARTH CLOCK (t) relativistic drift!
window.HZ_Cockpit = (function () {
  function create() {
    let shipTau = 0;
    let earthT = 0;
    let recoil = 0;
    let boostVal = 0;
    let lastYaw = 0;
    let rollBank = 0;

    function triggerRecoil() {
      recoil = 1.0;
    }

    function resetClocks() {
      shipTau = 0;
      earthT = 0;
    }

    function update(dt, tel, camera, boosting) {
      earthT += dt;
      shipTau += dt * Math.max(0.05, tel.timeDilation);
      recoil *= Math.exp(-dt * 14.0);
      boostVal += ((boosting ? 1 : 0) - boostVal) * (1 - Math.exp(-dt * 7.5));

      const dy = camera.cam.yaw - lastYaw;
      lastYaw = camera.cam.yaw;
      const targetBank = Math.max(-0.22, Math.min(0.22, dy * 6.5));
      rollBank += (targetBank - rollBank) * (1 - Math.exp(-dt * 9.0));
    }

    function draw(ctx, w, h, camera, world, tel) {
      const cx = w * 0.5;
      const cy = h * 0.5;
      const accent = world.accent || '#ff9d4a';
      const kick = recoil * 12;

      ctx.save();
      ctx.translate(cx, cy + kick);

      // Subtle dark glass canopy struts framing left/right edges
      ctx.strokeStyle = 'rgba(18, 24, 38, 0.72)';
      ctx.lineWidth = Math.max(10, w * 0.012);
      ctx.beginPath();
      ctx.moveTo(-w * 0.52, -h * 0.52);
      ctx.lineTo(-w * 0.36, -h * 0.24);
      ctx.lineTo(-w * 0.33, h * 0.52);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(w * 0.52, -h * 0.52);
      ctx.lineTo(w * 0.36, -h * 0.24);
      ctx.lineTo(w * 0.33, h * 0.52);
      ctx.stroke();

      // Subtle rim highlight along inner struts
      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.22;
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(-w * 0.36, -h * 0.24);
      ctx.lineTo(-w * 0.33, h * 0.52);
      ctx.moveTo(w * 0.36, -h * 0.24);
      ctx.lineTo(w * 0.33, h * 0.52);
      ctx.stroke();

      // Afterburner warp-boost speed lines
      if (boostVal > 0.04) {
        ctx.globalAlpha = boostVal * 0.48;
        ctx.strokeStyle = accent;
        ctx.lineWidth = 1.6;
        const now = performance.now() * 0.004;
        for (let i = 0; i < 28; i++) {
          const ang = (i / 28) * Math.PI * 2 + Math.sin(i * 7.3) * 0.1;
          const r0 = Math.min(w, h) * (0.28 + ((i * 0.37 + now) % 1) * 0.14);
          const r1 = r0 + Math.min(w, h) * 0.22 * boostVal;
          ctx.beginPath();
          ctx.moveTo(Math.cos(ang) * r0, Math.sin(ang) * r0);
          ctx.lineTo(Math.cos(ang) * r1, Math.sin(ang) * r1);
          ctx.stroke();
        }
      }

      // Rotating holo pitch/roll artificial horizon ladder
      ctx.save();
      ctx.rotate(rollBank);
      ctx.strokeStyle = accent;
      ctx.fillStyle = accent;
      ctx.globalAlpha = 0.58;
      ctx.lineWidth = 1.2;
      const pitchPx = (camera.cam.pitch / (Math.PI * 0.5)) * (h * 0.34);
      for (let k = -2; k <= 2; k++) {
        const y = k * 44 + (pitchPx % 44);
        const span = k === 0 ? 110 : 54;
        const gap = k === 0 ? 28 : 22;
        ctx.beginPath();
        ctx.moveTo(-span, y);
        ctx.lineTo(-gap, y);
        ctx.moveTo(gap, y);
        ctx.lineTo(span, y);
        ctx.stroke();
        if (k !== 0) {
          ctx.font = '600 9px "Cascadia Mono", Consolas, monospace';
          ctx.fillText(`${-k * 15}°`, span + 6, y + 3);
        }
      }
      ctx.restore();

      // Center precision flight-vector reticle
      ctx.globalAlpha = 0.85;
      ctx.strokeStyle = '#eaf4ff';
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.arc(0, 0, 14 + recoil * 8, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(-26, 0); ctx.lineTo(-17, 0);
      ctx.moveTo(17, 0); ctx.lineTo(26, 0);
      ctx.moveTo(0, -26); ctx.lineTo(0, -17);
      ctx.moveTo(0, 17); ctx.lineTo(0, 26);
      ctx.stroke();

      // Target lock-on diamond projected onto central object (0, 0, 0)
      const tp = camera.project(0, 0, 0, w, h);
      if (tp[3] && world.supportsProbes) {
        const tx = tp[0] - cx;
        const ty = tp[1] - cy - kick;
        const s = 28 + Math.sin(performance.now() * 0.006) * 2.5;
        ctx.strokeStyle = tel.inPhotonZone ? '#ff4455' : accent;
        ctx.globalAlpha = 0.72;
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.moveTo(tx, ty - s);
        ctx.lineTo(tx + s, ty);
        ctx.lineTo(tx, ty + s);
        ctx.lineTo(tx - s, ty);
        ctx.closePath();
        ctx.stroke();
        ctx.font = '600 10px "Cascadia Mono", Consolas, monospace';
        ctx.fillStyle = tel.inPhotonZone ? '#ff5566' : accent;
        ctx.fillText(tel.inPhotonZone ? 'PHOTON SPHERE PROXIMITY!' : `LOCK · ${world.name}`, tx + s + 8, ty - 2);
        ctx.fillStyle = 'rgba(235,244,255,0.78)';
        ctx.fillText(`RNG ${tel.r.toFixed(2)} rₛ · Z ${tel.redshift.toFixed(3)}`, tx + s + 8, ty + 11);
      }

      // Curved arc gauges left (Velocity % c) & right (Time Dilation τ/t)
      const gaugeR = Math.min(w, h) * 0.28;
      const vFrac = Math.min(1, Math.max(0.08, boostVal * 0.65 + (1 - Math.min(1, tel.timeDilation)) * 1.4));
      ctx.lineWidth = 3;
      ctx.strokeStyle = 'rgba(255,255,255,0.12)';
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, Math.PI * 0.80, Math.PI * 1.20); ctx.stroke();
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, -Math.PI * 0.20, Math.PI * 0.20); ctx.stroke();

      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.85;
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, Math.PI * 1.20 - vFrac * Math.PI * 0.40, Math.PI * 1.20); ctx.stroke();
      const tauFrac = Math.min(1, Math.max(0.05, tel.timeDilation));
      ctx.strokeStyle = tel.inPhotonZone ? '#ff5566' : '#55ebb0';
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, -Math.PI * 0.20, -Math.PI * 0.20 + tauFrac * Math.PI * 0.40); ctx.stroke();

      // Relativistic Ship Clock vs Earth Clock readout cleanly ABOVE the 13-world dock!
      const drift = Math.max(0, earthT - shipTau);
      const clockY = h * 0.5 - Math.max(118, h * 0.17);
      const clockText = `SHIP τ ${shipTau.toFixed(1)}s   |   EARTH t ${earthT.toFixed(1)}s   |   DRIFT −${drift.toFixed(2)}s   |   ${boostVal > 0.2 ? 'WARP BOOST' : 'PILOT · V EXIT'}`;
      ctx.font = '600 11px "Cascadia Mono", Consolas, monospace';
      const tw = ctx.measureText(clockText).width + 26;
      ctx.fillStyle = 'rgba(6, 9, 16, 0.68)';
      ctx.globalAlpha = 1;
      ctx.beginPath();
      ctx.roundRect ? ctx.roundRect(-tw * 0.5, clockY - 15, tw, 24, 12) : ctx.rect(-tw * 0.5, clockY - 15, tw, 24);
      ctx.fill();
      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.42;
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.globalAlpha = 0.95;
      ctx.textAlign = 'center';
      ctx.fillStyle = '#eef4ff';
      ctx.fillText(clockText, 0, clockY + 1);
      if (tel.inPhotonZone) {
        ctx.fillStyle = '#ff5566';
        ctx.fillText('⚠ GRAVITATIONAL WELL WARNING — TIME DILATION ACTIVE', 0, -h * 0.5 + 114);
      }

      ctx.restore();
    }

    return { update, draw, triggerRecoil, resetClocks, getDrift: () => Math.max(0, earthT - shipTau) };
  }
  return { create };
})();


/* ===== ui/atlas.js ===== */
// Full-Screen Interactive Star-Chart Sector Atlas (Toggle with Tab or ATLAS button)
window.HZ_Atlas = (function () {
  function create(onSelectWorld, onClose, onLaunchLab) {
    const el = document.createElement('div');
    el.id = 'hz-atlas';
    el.className = 'atlas-overlay';
    document.body.appendChild(el);

    let open = false;

    function render(activeId) {
      const worlds = window.HZ_WORLDS;
      el.innerHTML = `
        <div class="atlas-card">
          <div class="atlas-head">
            <div>
              <div class="atlas-eyebrow">NAVIGATION // GENESIS ENGINE ATLAS</div>
              <div class="atlas-title">${worlds.length} RAYMARCHED &amp; PATH-TRACED WORLDS &amp; 10 LABS</div>
            </div>
            <div style="display:flex;gap:4px;flex-wrap:wrap;justify-content:flex-end;">
              <button class="chip-btn" id="atlas-fluid" style="border-color:#ff7048;">FLUID · U</button>
              <button class="chip-btn" id="atlas-game" style="border-color:#3ef0ff;">SLING · O</button>
              <button class="chip-btn" id="atlas-nbody" style="border-color:#ffd068;">N-BODY · N</button>
              <button class="chip-btn" id="atlas-turing" style="border-color:#30f0a8;">TURING · B</button>
              <button class="chip-btn" id="atlas-physarum" style="border-color:#ff9642;">SWARM · L</button>
              <button class="chip-btn" id="atlas-seq" style="border-color:#c074ff;">SYNTH · J</button>
              <button class="chip-btn" id="atlas-zoom" style="border-color:#68a8ff;">ZOOM · Z</button>
              <button class="chip-btn" id="atlas-boids" style="border-color:#ff5ea8;">BOIDS · K</button>
              <button class="chip-btn" id="atlas-life" style="border-color:#55ebb0;">LIFE · X</button>
              <button class="chip-btn" id="atlas-chaos" style="border-color:#ffbe5c;">CHAOS · Y</button>
              <button class="chip-btn" id="atlas-close">CLOSE · TAB</button>
            </div>
          </div>
          <div class="atlas-grid">
            ${worlds.map((w) => `
              <button class="atlas-node ${w.id === activeId ? 'active' : ''}" data-id="${w.id}" style="--node-c:${w.accent};">
                <div class="atlas-node-top">
                  <span class="atlas-idx">${w.index}</span>
                  <span class="atlas-badges">
                    ${w.supportsProbes ? '<span>RK4</span>' : ''}
                    ${w.supportsGrid ? '<span>GR</span>' : ''}
                    <span>${w.shortName}</span>
                  </span>
                </div>
                <div class="atlas-name">${w.name}</div>
                <div class="atlas-tag">${w.tagline}</div>
              </button>
            `).join('')}
          </div>
        </div>
      `;
      el.querySelector('#atlas-close').addEventListener('click', () => setOpen(false));
      el.querySelector('#atlas-fluid').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('fluid'); });
      el.querySelector('#atlas-game').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('game'); });
      el.querySelector('#atlas-nbody').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('nbody'); });
      el.querySelector('#atlas-turing').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('turing'); });
      el.querySelector('#atlas-physarum').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('physarum'); });
      el.querySelector('#atlas-seq').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('seq'); });
      el.querySelector('#atlas-zoom').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('zoom'); });
      el.querySelector('#atlas-boids').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('boids'); });
      el.querySelector('#atlas-life').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('life'); });
      el.querySelector('#atlas-chaos').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('chaos'); });
      el.querySelectorAll('.atlas-node').forEach((btn) => {
        btn.addEventListener('click', () => {
          setOpen(false);
          onSelectWorld(btn.dataset.id);
        });
      });
    }

    function setOpen(next, activeId) {
      open = next;
      el.classList.toggle('open', open);
      if (open) render(activeId || window.HZ_STATE.state.worldId);
      if (!open && onClose) onClose();
    }

    el.addEventListener('click', (e) => {
      if (e.target === el) setOpen(false);
    });

    return { setOpen, isOpen: () => open, toggle: (id) => setOpen(!open, id) };
  }
  return { create };
})();


/* ===== ui/hud.js ===== */
// Aerospace-Observatory Glassmorphism HUD & Live Telemetry Renderer
window.HZ_HUD = (function () {
  function create(root, callbacks) {
    // Letterbox bars
    const lbTop = document.createElement('div'); lbTop.className = 'letterbox top';
    const lbBot = document.createElement('div'); lbBot.className = 'letterbox bottom';
    document.body.appendChild(lbTop);
    document.body.appendChild(lbBot);

    const toastEl = document.createElement('div');
    toastEl.id = 'hz-toast';
    document.body.appendChild(toastEl);
    let toastTimer = null;

    function toast(msg, ms = 2200) {
      toastEl.textContent = msg;
      toastEl.classList.add('show');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toastEl.classList.remove('show'), ms);
    }

    root.innerHTML = `
      <button class="hud-restore-pill" id="btn-restore-hud" title="Show HUD (H)">SHOW HUD · H</button>

      <div class="top-bar">
        <div class="brand-card">
          <div class="brand-logo">HORIZON<span>//</span>ZERO</div>
          <div class="brand-divider"></div>
          <div class="world-meta">
            <div class="world-name" id="hud-world-name">GARGANTUA</div>
            <div class="world-tagline" id="hud-world-tagline"></div>
          </div>
        </div>
        <div class="top-actions">
          <button class="chip-btn" id="btn-atlas" title="24-World Sector Atlas (Tab)">ATLAS</button>
          <button class="chip-btn" id="btn-pilot" title="Pilot Spacecraft Cockpit (V)"><span class="chip-dot"></span>PILOT</button>
          <button class="chip-btn" id="btn-fluid" title="GPU Navier-Stokes Plasma Fluid Lab (U)">FLUID</button>
          <button class="chip-btn" id="btn-game" title="Gravity Slingshot Game (O)">GAME</button>
          <button class="chip-btn" id="btn-audio" title="Procedural Symphony (M)"><span class="chip-dot"></span>AUDIO</button>
          <button class="chip-btn" id="btn-grid" title="Spacetime Curvature Grid (G)"><span class="chip-dot"></span>GRID</button>
          <button class="chip-btn" id="btn-director" title="Director's Cut Cinema Tour (C)"><span class="chip-dot"></span>CINEMA</button>
          <button class="chip-btn" id="btn-photo" title="Capture High-Res PNG (P)">PNG</button>
          <button class="chip-btn" id="btn-panel" title="Inspector Console / GLSL Studio / Probes (I)">CTRL</button>
          <button class="chip-btn" id="btn-hide" title="Zen Mode (H)">HIDE</button>
        </div>
      </div>

      <div id="cinema-banner">
        <div class="cb-eyebrow" id="cb-eyebrow">SECTOR 01</div>
        <div class="cb-title" id="cb-title">GARGANTUA</div>
        <div class="cb-note" id="cb-note"></div>
      </div>

      <div class="telemetry-strip">
        <div class="tel-header">
          <span>TELEMETRY</span>
          <span class="tel-live" id="tel-fps">60 FPS</span>
        </div>
        <div class="tel-grid">
          <div class="tel-cell"><span class="tel-k">RADIUS r / r<span style="text-transform:none;font-size:0.85em">s</span></span><span class="tel-v accent" id="tel-r">15.80</span></div>
          <div class="tel-cell"><span class="tel-k">TIME dτ / dt</span><span class="tel-v" id="tel-tau">0.968</span></div>
          <div class="tel-cell"><span class="tel-k">v_esc / c</span><span class="tel-v" id="tel-esc">0.252</span></div>
          <div class="tel-cell"><span class="tel-k">REDSHIFT z</span><span class="tel-v" id="tel-z">0.033</span></div>
          <div class="tel-cell"><span class="tel-k">PROBES LIVE</span><span class="tel-v" id="tel-probes">0</span></div>
          <div class="tel-cell"><span class="tel-k">SEED</span><span class="tel-v" id="tel-seed">1.00</span></div>
        </div>
        <canvas id="fps-spark" width="220" height="30"></canvas>
        <canvas id="audio-spark" width="220" height="22"></canvas>
      </div>

      <div class="world-dock" id="world-dock"></div>

      <aside class="hud-panel collapsed" id="hud-panel">
        <div class="panel-tabs">
          <button class="panel-tab active" data-tab="controls">CTRL</button>
          <button class="panel-tab" data-tab="presets">SHOTS</button>
          <button class="panel-tab" data-tab="lab">LAB</button>
          <button class="panel-tab" data-tab="shader">GLSL</button>
        </div>
        <div class="panel-body" id="panel-body"></div>
      </aside>
    `;

    const dock = root.querySelector('#world-dock');
    const worldButtons = {};
    for (const w of window.HZ_WORLDS) {
      const btn = document.createElement('button');
      btn.className = 'world-pill';
      btn.dataset.id = w.id;
      btn.innerHTML = `<span class="world-pill-idx">${w.index}</span><span class="world-pill-name">${w.shortName}</span>`;
      btn.addEventListener('click', () => callbacks.selectWorld(w.id));
      dock.appendChild(btn);
      worldButtons[w.id] = btn;
    }

    const $ = (id) => root.querySelector(`#${id}`);
    $('btn-atlas').addEventListener('click', () => callbacks.toggleAtlas());
    $('btn-pilot').addEventListener('click', () => callbacks.togglePilot());
    $('btn-fluid').addEventListener('click', () => callbacks.toggleFluid());
    $('btn-game').addEventListener('click', () => callbacks.toggleGame());
    $('btn-audio').addEventListener('click', () => callbacks.toggleAudio());
    $('btn-grid').addEventListener('click', () => callbacks.toggleGrid());
    $('btn-director').addEventListener('click', () => callbacks.toggleDirector());
    $('btn-photo').addEventListener('click', () => callbacks.capturePNG());
    $('btn-panel').addEventListener('click', () => callbacks.togglePanel());
    $('btn-hide').addEventListener('click', () => callbacks.toggleHud());
    $('btn-restore-hud').addEventListener('click', () => callbacks.toggleHud());

    const tabButtons = root.querySelectorAll('.panel-tab');
    tabButtons.forEach((tb) => {
      tb.addEventListener('click', () => {
        tabButtons.forEach((x) => x.classList.remove('active'));
        tb.classList.add('active');
        window.HZ_STATE.set({ panelTab: tb.dataset.tab });
        renderPanelBody();
      });
    });

    function sliderHTML(id, label, min, max, step, val, fmt = (v) => v.toFixed(2)) {
      return `
        <div class="slider-row">
          <div class="slider-meta"><span>${label}</span><span class="slider-val" id="val-${id}">${fmt(val)}</span></div>
          <input class="hz-slider" type="range" id="sld-${id}" min="${min}" max="${max}" step="${step}" value="${val}" />
        </div>
      `;
    }

    function bindSlider(id, onChange, fmt = (v) => v.toFixed(2)) {
      const sld = root.querySelector(`#sld-${id}`);
      const valEl = root.querySelector(`#val-${id}`);
      if (!sld) return;
      sld.addEventListener('input', () => {
        const v = parseFloat(sld.value);
        if (valEl) valEl.textContent = fmt(v);
        onChange(v);
      });
    }

    function renderPanelBody() {
      const { state, getWorld } = window.HZ_STATE;
      const world = getWorld();
      const body = $('panel-body');

      if (state.panelTab === 'controls') {
        const labels = world.paramLabels || ['Param A', 'Param B', 'Param C'];
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">${world.name} PARAMETERS</div>
            ${sliderHTML('pA', labels[0], 0, 1, 0.01, state.paramA)}
            ${sliderHTML('pB', labels[1], 0, 1, 0.01, state.paramB)}
            ${sliderHTML('pC', labels[2], 0, 1, 0.01, state.paramC)}
            ${sliderHTML('time', 'Time Scale', 0, 2.5, 0.05, state.timeScale, (v) => `${v.toFixed(2)}×`)}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">CINEMATIC POST-PROCESSING</div>
            ${sliderHTML('exp', 'Exposure', 0.4, 2.0, 0.02, state.exposure)}
            ${sliderHTML('bloom', 'Bloom Pyramid', 0, 1.4, 0.02, state.bloom)}
            ${sliderHTML('flare', 'Anamorphic Flare', 0, 1.5, 0.02, state.flare)}
            ${sliderHTML('sharp', 'CAS Sharpness', 0, 1.0, 0.02, state.sharpness !== undefined ? state.sharpness : 0.46)}
            ${sliderHTML('chroma', 'Chromatic Aberration', 0, 1.2, 0.02, state.chroma)}
            ${sliderHTML('grain', 'Film Grain', 0, 1.2, 0.02, state.grain)}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">AUDIO &amp; QUALITY</div>
            ${sliderHTML('vol', 'Master Audio Volume', 0, 1, 0.02, state.volume, (v) => `${Math.round(v * 100)}%`)}
            <div class="btn-grid">
              ${[['dmin','D MIN'], ['clyd','C LYD'], ['aaeo','A VOID'], ['fshm','F# MIN']].map(([k, lbl]) => `
                <button class="action-btn ${state.audioKey === k ? 'active' : ''}" data-key="${k}">${lbl}</button>
              `).join('')}
            </div>
            <div class="btn-grid">
              ${['FAST', 'BALANCED', 'HIGH', 'ULTRA'].map((name, i) => `
                <button class="action-btn ${state.quality === i ? 'active' : ''}" data-q="${i}">${name}</button>
              `).join('')}
            </div>
            <div class="btn-grid">
              <button class="action-btn ${state.showParticles ? 'active' : ''}" id="act-particles">DUST FIELD</button>
              <button class="action-btn ${state.autoRes ? 'active' : ''}" id="act-autores">AUTO-RES</button>
              <button class="action-btn ${state.useTAA !== false ? 'active' : ''}" id="act-taa">TAA / SPP</button>
              <button class="action-btn ${state.cinemaBars ? 'active' : ''}" id="act-bars">LETTERBOX</button>
              <button class="action-btn ${state.paused ? 'active' : ''}" id="act-pause">${state.paused ? 'RESUME' : 'PAUSE'}</button>
              <button class="action-btn" id="act-reset">RESET CAM</button>
            </div>
          </div>
        `;
        bindSlider('pA', (v) => window.HZ_STATE.set({ paramA: v }));
        bindSlider('pB', (v) => window.HZ_STATE.set({ paramB: v }));
        bindSlider('pC', (v) => window.HZ_STATE.set({ paramC: v }));
        bindSlider('time', (v) => window.HZ_STATE.set({ timeScale: v }), (v) => `${v.toFixed(2)}×`);
        bindSlider('exp', (v) => window.HZ_STATE.set({ exposure: v }));
        bindSlider('bloom', (v) => window.HZ_STATE.set({ bloom: v }));
        bindSlider('flare', (v) => window.HZ_STATE.set({ flare: v }));
        bindSlider('sharp', (v) => window.HZ_STATE.set({ sharpness: v }));
        bindSlider('chroma', (v) => window.HZ_STATE.set({ chroma: v }));
        bindSlider('grain', (v) => window.HZ_STATE.set({ grain: v }));
        bindSlider('vol', (v) => callbacks.setVolume(v), (v) => `${Math.round(v * 100)}%`);

        body.querySelectorAll('[data-key]').forEach((b) => {
          b.addEventListener('click', () => {
            callbacks.setAudioKey(b.dataset.key);
            renderPanelBody();
          });
        });
        body.querySelectorAll('[data-q]').forEach((b) => {
          b.addEventListener('click', () => {
            window.HZ_STATE.set({ quality: parseInt(b.dataset.q, 10) });
            renderPanelBody();
            toast(`QUALITY · ${b.textContent}`);
          });
        });
        body.querySelector('#act-particles').addEventListener('click', () => {
          window.HZ_STATE.set({ showParticles: !window.HZ_STATE.state.showParticles });
          renderPanelBody();
        });
        body.querySelector('#act-autores').addEventListener('click', () => {
          const next = !window.HZ_STATE.state.autoRes;
          window.HZ_STATE.set({ autoRes: next });
          if (callbacks.resetRes) callbacks.resetRes();
          renderPanelBody();
          toast(next ? 'AUTO-RES · ADAPTIVE' : 'AUTO-RES · LOCKED NATIVE');
        });
        body.querySelector('#act-taa').addEventListener('click', () => {
          const next = window.HZ_STATE.state.useTAA === false;
          window.HZ_STATE.set({ useTAA: next });
          renderPanelBody();
          toast(next ? 'TAA / SPP ACCUM · ON' : 'TAA / SPP ACCUM · OFF');
        });
        body.querySelector('#act-bars').addEventListener('click', () => {
          callbacks.toggleCinemaBars();
          renderPanelBody();
        });
        body.querySelector('#act-pause').addEventListener('click', () => {
          callbacks.togglePause();
          renderPanelBody();
        });
        body.querySelector('#act-reset').addEventListener('click', () => callbacks.resetCamera());
      } else if (state.panelTab === 'presets') {
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">CURATED SHOTS</div>
            ${window.HZ_PRESETS.map((p, idx) => `
              <button class="preset-card" data-preset="${idx}">
                <span class="preset-name">${p.name}</span>
                <span class="preset-desc">${p.desc}</span>
              </button>
            `).join('')}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">SHAREABLE COSMIC SEED</div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-rand-seed">NEW SEED</button>
              <button class="action-btn" id="act-copy-link">COPY LINK</button>
            </div>
          </div>
        `;
        body.querySelectorAll('[data-preset]').forEach((b) => {
          b.addEventListener('click', () => callbacks.applyPreset(window.HZ_PRESETS[parseInt(b.dataset.preset, 10)]));
        });
        body.querySelector('#act-rand-seed').addEventListener('click', () => callbacks.randomizeSeed());
        body.querySelector('#act-copy-link').addEventListener('click', () => {
          window.HZ_STATE.syncHash();
          if (navigator.clipboard) navigator.clipboard.writeText(location.href).catch(() => {});
          toast('SEED URL COPIED');
        });
      } else if (state.panelTab === 'shader') {
        const w = getWorld();
        const rawSrc = (window.HZ_SHADERS && window.HZ_SHADERS[w.shader]) || '// unavailable';
        const esc = rawSrc.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">LIVE GLSL STUDIO · ${w.shader}.glsl</div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-compile-glsl">COMPILE · ⌃↵</button>
              <button class="action-btn" id="act-reset-glsl">RESET SRC</button>
            </div>
            <div id="glsl-status" class="glsl-status ok">READY · Edit math below &amp; compile live</div>
            <textarea id="glsl-editor" class="glsl-editor" spellcheck="false">${esc}</textarea>
            <button class="action-btn" id="act-copy-glsl">COPY SHADER SOURCE</button>
          </div>
        `;
        const ed = body.querySelector('#glsl-editor');
        const st = body.querySelector('#glsl-status');
        const runCompile = () => {
          const res = callbacks.compileWorldShader(w.id, ed.value);
          if (res.ok) {
            st.className = 'glsl-status ok';
            st.textContent = `COMPILED OK · ${w.name} hot-swapped live!`;
            toast('GLSL HOT-RELOADED');
          } else {
            st.className = 'glsl-status err';
            st.textContent = (res.error || 'Compile error').slice(0, 420);
          }
        };
        body.querySelector('#act-compile-glsl').addEventListener('click', runCompile);
        ed.addEventListener('keydown', (e) => {
          if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') { e.preventDefault(); runCompile(); }
        });
        body.querySelector('#act-reset-glsl').addEventListener('click', () => {
          ed.value = rawSrc;
          runCompile();
        });
        body.querySelector('#act-copy-glsl').addEventListener('click', () => {
          if (navigator.clipboard) navigator.clipboard.writeText(ed.value).catch(() => {});
          toast('GLSL SOURCE COPIED');
        });
      } else {
        const info = callbacks.getEngineInfo();
        const stats = callbacks.getProbeStats ? callbacks.getProbeStats() : { captured: 0, escaped: 0, peakSpeed: 0 };
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">SLINGSHOT &amp; RK4 LAB</div>
            <div style="font-family:var(--font-mono);font-size:10px;color:var(--text-dim);display:grid;grid-template-columns:1fr 1fr 1fr;gap:4px;text-align:center;background:rgba(255,255,255,0.04);padding:7px;border-radius:8px;">
              <div><div style="color:var(--danger);font-size:13px;font-weight:700;">${stats.captured}</div>CAP</div>
              <div><div style="color:var(--ok);font-size:13px;font-weight:700;">${stats.escaped}</div>ESC</div>
              <div><div style="color:var(--accent);font-size:13px;font-weight:700;">${stats.peakSpeed.toFixed(2)}</div>VMAX</div>
            </div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-volley-ring">24-PROBE RING</button>
              <button class="action-btn" id="act-volley-stream">TIDAL STREAM</button>
              <button class="action-btn" id="act-volley-one">SINGLE PROBE</button>
              <button class="action-btn" id="act-clear-probes">CLEAR ALL</button>
              <button class="action-btn" id="act-rec-webm">REC WEBM · R</button>
              <button class="action-btn" id="act-rand-seed2">NEW SEED · T</button>
            </div>
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">KEYBOARD SHORTCUTS</div>
            ${[
              ['Tab', '23-World Genesis Atlas'],
              ['V', 'Pilot Spacecraft Cockpit'],
              ['U / O', 'Fluid Lab / Slingshot Game'],
              ['N / B', '3D N-Body / Turing Lab'],
              ['L / J', 'Physarum Swarm / Synth Seq'],
              ['Z / K', 'Fractal Zoom / 3D Boids'],
              ['X / Y', 'GPU Life / Chaos Pendulums'],
              ['1–9, 0', 'Warp jump worlds 1–10'],
              ['WASD / QE', 'Fly / pitch (Shift boost)'],
              ['F', 'Fire 24-probe geodesic ring'],
              ['G', 'Spacetime curvature grid'],
              ['C', "Director's Cut Cinema Mode"],
              ['M', 'Procedural Web Audio synth'],
              ['T', 'Randomize cosmic seed'],
              ['P / R', 'PNG Photo / WebM Video'],
              ['Space / H', 'Pause / Zen Mode'],
            ].map(([k, d]) => `<div class="key-row"><span>${d}</span><span class="kbd">${k}</span></div>`).join('')}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">ENGINE DIAGNOSTICS</div>
            <div style="font-family:var(--font-mono);font-size:10px;color:var(--text-dim);line-height:1.6;word-break:break-word;">
              PIPELINE: ${info.isHDR ? 'RGBA16F HDR' : 'RGBA8'} · DUAL-KAWASE 5-MIP<br/>
              SHADERS: ${info.compiledCount} / ${window.HZ_WORLDS.length} COMPILED<br/>
              GPU PARTICLES: ${(info.gpuParticleCount || 0).toLocaleString()}<br/>
              RENDER: ${info.renderW}×${info.renderH}${info.isSoftware ? ' (SW)' : ''}<br/>
              GPU: ${info.renderer || 'WebGL2'}
            </div>
          </div>
        `;
        body.querySelector('#act-volley-ring').addEventListener('click', () => callbacks.fireProbes('ring'));
        body.querySelector('#act-volley-stream').addEventListener('click', () => callbacks.fireProbes('stream'));
        body.querySelector('#act-volley-one').addEventListener('click', () => callbacks.fireProbes('single'));
        body.querySelector('#act-clear-probes').addEventListener('click', () => callbacks.clearProbes());
        body.querySelector('#act-rec-webm').addEventListener('click', () => callbacks.toggleRecord());
        body.querySelector('#act-rand-seed2').addEventListener('click', () => callbacks.randomizeSeed());
      }
    }

    function sync(state, world) {
      $('hud-world-name').textContent = `${world.index} · ${world.name}`;
      $('hud-world-tagline').textContent = world.tagline;
      Object.entries(worldButtons).forEach(([id, btn]) => {
        btn.classList.toggle('active', id === world.id);
      });
      $('btn-pilot').classList.toggle('active', state.pilotMode);
      $('btn-audio').classList.toggle('active', state.audioEnabled);
      $('btn-grid').classList.toggle('active', state.showGrid);
      $('btn-director').classList.toggle('active', state.directorMode);
      $('btn-panel').classList.toggle('active', state.panelOpen);
      $('hud-panel').classList.toggle('collapsed', !state.panelOpen);
      root.classList.toggle('hud-hidden', state.hudHidden);
      document.body.classList.toggle('cinema-bars', state.cinemaBars || state.directorMode);
      $('tel-seed').textContent = state.seed.toFixed(2);
    }

    let bannerTimer = null;
    function showBanner(world, duration = 4400) {
      const el = $('cinema-banner');
      $('cb-eyebrow').textContent = `SECTOR ${world.index} · ${world.shortName}`;
      $('cb-title').textContent = world.name;
      $('cb-note').textContent = world.scienceNote;
      el.classList.add('visible');
      clearTimeout(bannerTimer);
      bannerTimer = setTimeout(() => el.classList.remove('visible'), duration);
    }

    const fpsSpark = $('fps-spark').getContext('2d');
    const audioSpark = $('audio-spark').getContext('2d');
    const fpsHist = new Array(55).fill(60);

    function updateTelemetry(fps, tel, audio, accent, spp = 0, isPT = false) {
      $('tel-fps').textContent = isPT ? `${Math.round(fps)} FPS · ${spp} SPP` : `${Math.round(fps)} FPS`;
      $('tel-r').textContent = tel.r.toFixed(2);
      $('tel-tau').textContent = tel.timeDilation.toFixed(3);
      $('tel-esc').textContent = tel.escV.toFixed(3);
      $('tel-z').textContent = tel.redshift.toFixed(3);
      $('tel-probes').textContent = `${tel.probeCount}`;

      fpsHist.push(Math.min(120, Math.max(1, fps)));
      if (fpsHist.length > 55) fpsHist.shift();

      const fw = 220, fh = 30;
      fpsSpark.clearRect(0, 0, fw, fh);
      fpsSpark.strokeStyle = accent;
      fpsSpark.lineWidth = 1.5;
      fpsSpark.beginPath();
      fpsHist.forEach((v, i) => {
        const x = (i / (fpsHist.length - 1)) * fw;
        const y = fh - (Math.min(v, 75) / 75) * (fh - 4) - 2;
        if (i === 0) fpsSpark.moveTo(x, y);
        else fpsSpark.lineTo(x, y);
      });
      fpsSpark.stroke();

      const aw = 220, ah = 22;
      audioSpark.clearRect(0, 0, aw, ah);
      audioSpark.fillStyle = accent;
      if (audio.bins) {
        const count = 40;
        const bw = aw / count;
        for (let i = 0; i < count; i++) {
          const val = audio.bins[i] / 255;
          const bh = Math.max(2, val * (ah - 3));
          audioSpark.globalAlpha = 0.35 + val * 0.65;
          audioSpark.fillRect(i * bw + 1, ah - bh, bw - 2, bh);
        }
        audioSpark.globalAlpha = 1;
      } else {
        audioSpark.globalAlpha = 0.25;
        audioSpark.fillRect(8, ah * 0.5 - 0.5, aw - 16, 1);
        audioSpark.globalAlpha = 1;
      }
    }

    function setRecActive(on) {
      const btn = $('btn-rec');
      if (btn) btn.classList.toggle('active', on);
    }

    return { sync, renderPanelBody, showBanner, updateTelemetry, toast, setRecActive };
  }
  return { create };
})();


/* ===== main.js ===== */
// HORIZON // ZERO — Master Orchestrator
(function () {
  const glCanvas = document.getElementById('gl-canvas');
  const overlayCanvas = document.getElementById('overlay-canvas');
  const overlayCtx = overlayCanvas.getContext('2d');
  const hudRoot = document.getElementById('hud-root');
  const bootScreen = document.getElementById('boot-screen');
  const bootFill = document.getElementById('boot-fill');
  const bootStatus = document.getElementById('boot-status');

  function setBoot(pct, msg) {
    if (bootFill) bootFill.style.width = `${pct}%`;
    if (bootStatus) bootStatus.textContent = msg;
  }

  let hud;
  let engine;
  try {
    setBoot(12, 'Initializing WebGL2 HDR context…');
    engine = window.HZ_Engine.create(glCanvas, setBoot, (st) => {
      if (!hud) return;
      if (st === 'lost') hud.toast('GPU CONTEXT LOST · AUTO-RECOVERING…', 4500);
      else if (st === 'restored') hud.toast('GPU CONTEXT RESTORED · SHADERS REBUILT', 3200);
      else hud.toast('GPU RECOVERY FAILED · REFRESH PAGE', 6000);
    });
  } catch (err) {
    setBoot(100, String(err.message || err));
    console.error(err);
    return;
  }

  const camera = window.HZ_Camera.create();
  const geodesic = window.HZ_Geodesic.create();
  const particles = window.HZ_Particles.create(420);
  const audio = window.HZ_Audio.create();
  const cockpit = window.HZ_Cockpit.create();

  // Exact finite-duration warp-jump curve (guaranteed zero lingering starburst rays!)
  let warpActive = false;
  let warpStartTs = 0;
  let warpSwapped = false;
  const WARP_DUR_MS = 650;
  let warpVal = 0;
  let flashVal = 0;
  let pendingWorld = null;
  let pendingPreset = null;
  let directorClock = 0;
  let lastWorldTime = 0;
  let worldTime = 0;
  let globalTime = 0;
  let smoothFps = 60;
  let telAccum = 0;

  const { state, getWorld, applyWorldAccent, set } = window.HZ_STATE;

  const fluidLab = window.HZ_FluidLab.create();
  const gameLab = window.HZ_SlingshotGame.create((m) => hud && hud.toast(m), () => audio.playProbeLaunch());
  const nbodyLab = window.HZ_NBody.create();
  const turingLab = window.HZ_TuringLab.create();
  const physarumLab = window.HZ_Physarum.create();
  const seqLab = window.HZ_Sequencer.create();
  const zoomLab = window.HZ_FractalZoom.create();
  const boidsLab = window.HZ_Boids.create();
  const lifeLab = window.HZ_LifeLab.create();
  const chaosLab = window.HZ_ChaosLab.create();
  function closeLabs(except) {
    if (except !== 'fluid') fluidLab.setOpen(false);
    if (except !== 'game') gameLab.setOpen(false);
    if (except !== 'nbody') nbodyLab.setOpen(false);
    if (except !== 'turing') turingLab.setOpen(false);
    if (except !== 'physarum') physarumLab.setOpen(false);
    if (except !== 'seq') seqLab.setOpen(false);
    if (except !== 'zoom') zoomLab.setOpen(false);
    if (except !== 'boids') boidsLab.setOpen(false);
    if (except !== 'life') lifeLab.setOpen(false);
    if (except !== 'chaos') chaosLab.setOpen(false);
  }
  function openLab(which) {
    closeLabs(which);
    if (which === 'fluid') fluidLab.toggle();
    else if (which === 'game') gameLab.toggle();
    else if (which === 'nbody') nbodyLab.toggle();
    else if (which === 'turing') turingLab.toggle();
    else if (which === 'physarum') physarumLab.toggle();
    else if (which === 'seq') seqLab.toggle();
    else if (which === 'zoom') zoomLab.toggle();
    else if (which === 'boids') boidsLab.toggle();
    else if (which === 'life') lifeLab.toggle();
    else if (which === 'chaos') chaosLab.toggle();
  }
  const atlas = window.HZ_Atlas.create((id) => warpToWorld(id), null, (which) => openLab(which));
  const recorder = window.HZ_Recorder.create(glCanvas, overlayCanvas, (m) => hud && hud.toast(m));

  function syncOverlaySize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const w = Math.floor(window.innerWidth * dpr);
    const h = Math.floor(window.innerHeight * dpr);
    if (overlayCanvas.width !== w || overlayCanvas.height !== h) {
      overlayCanvas.width = w;
      overlayCanvas.height = h;
    }
  }

  function applyWorldImmediate(worldId, preset = null) {
    const world = getWorld(worldId);
    const params = preset?.params || world.params;
    set({
      worldId: world.id,
      paramA: params.a,
      paramB: params.b,
      paramC: params.c,
      ...(preset?.post ? {
        exposure: preset.post.exposure,
        bloom: preset.post.bloom,
        chroma: preset.post.chroma,
        flare: preset.post.flare,
      } : {}),
      ...(preset?.grid !== undefined ? { showGrid: preset.grid } : {}),
    });
    applyWorldAccent(world);
    if (engine.resetResScale) engine.resetResScale();
    if (engine.resetAccum) engine.resetAccum();
    camera.snapToWorld(world);
    if (preset?.cam) camera.setTarget(preset.cam);
    geodesic.clear();
    if (world.id === 'gargantua') {
      geodesic.launchVolley(camera.cam, world.id, 'ring');
    }
    worldTime = 0;
    audio.switchMood(world.audioMood);
    hud.sync(state, world);
    hud.renderPanelBody();
    hud.showBanner(world);
    window.HZ_STATE.syncHash();
  }

  function warpToWorld(worldId, preset = null) {
    if (worldId === state.worldId && !preset) {
      hud.showBanner(getWorld(worldId), 3200);
      return;
    }
    pendingWorld = worldId;
    pendingPreset = preset;
    warpActive = true;
    warpStartTs = performance.now();
    warpSwapped = false;
    audio.playWarpJump();
  }

  const callbacks = {
    selectWorld: (id) => warpToWorld(id),
    toggleAtlas: () => atlas.toggle(state.worldId),
    toggleFluid: () => openLab('fluid'),
    toggleGame: () => openLab('game'),
    toggleNBody: () => openLab('nbody'),
    toggleTuring: () => openLab('turing'),
    togglePhysarum: () => openLab('physarum'),
    toggleSeq: () => openLab('seq'),
    toggleZoom: () => openLab('zoom'),
    toggleBoids: () => openLab('boids'),
    toggleLife: () => openLab('life'),
    toggleChaos: () => openLab('chaos'),
    togglePilot: () => {
      const next = !state.pilotMode;
      set({ pilotMode: next });
      if (next) cockpit.resetClocks();
      hud.sync(state, getWorld());
      hud.toast(next ? 'PILOT COCKPIT · ENGAGED' : 'PILOT COCKPIT · OFF');
    },
    toggleAudio: async () => {
      const next = !state.audioEnabled;
      const ok = await audio.setEnabled(next, getWorld().audioMood);
      set({ audioEnabled: ok });
      hud.sync(state, getWorld());
      hud.toast(ok ? 'SYMPHONY ENGINE · ON' : 'AUDIO MUTED');
    },
    setVolume: (v) => {
      set({ volume: v });
      audio.setVolume(v);
    },
    setAudioKey: (k) => {
      set({ audioKey: k });
      audio.setKey(k);
      hud.toast(`HARMONIC KEY · ${k.toUpperCase()}`);
    },
    compileWorldShader: (worldId, src) => engine.recompileWorldShader(worldId, src),
    resetRes: () => engine.resetResScale && engine.resetResScale(),
    getProbeStats: () => geodesic.stats,
    fireProbes: (mode = 'ring') => {
      const w = getWorld();
      geodesic.launchVolley(camera.cam, w.id, mode);
      cockpit.triggerRecoil();
      audio.playProbeLaunch();
      hud.toast(mode === 'ring' ? '24 GEODESIC PROBES LAUNCHED' : mode === 'stream' ? 'TIDAL STREAM RELEASED' : 'PROBE LAUNCHED');
    },
    clearProbes: () => {
      geodesic.clear();
      hud.toast('PROBES CLEARED');
    },
    toggleGrid: () => {
      set({ showGrid: !state.showGrid });
      hud.sync(state, getWorld());
      hud.toast(state.showGrid ? 'CURVATURE GRID · ON' : 'CURVATURE GRID · OFF');
    },
    toggleDirector: () => {
      const next = !state.directorMode;
      directorClock = 0;
      set({ directorMode: next, cinemaBars: next });
      hud.sync(state, getWorld());
      if (next) {
        hud.showBanner(getWorld(), 4600);
        hud.toast("DIRECTOR'S CUT · ACTIVE");
      } else {
        hud.toast("DIRECTOR'S CUT · OFF");
      }
    },
    toggleCinemaBars: () => {
      set({ cinemaBars: !state.cinemaBars });
      hud.sync(state, getWorld());
    },
    togglePause: () => {
      set({ paused: !state.paused });
      hud.toast(state.paused ? 'PAUSED' : 'RESUMED');
    },
    togglePanel: () => {
      set({ panelOpen: !state.panelOpen });
      hud.sync(state, getWorld());
      if (state.panelOpen) hud.renderPanelBody();
    },
    toggleHud: () => {
      set({ hudHidden: !state.hudHidden });
      hud.sync(state, getWorld());
    },
    randomizeSeed: () => {
      const nextSeed = +(1 + Math.random() * 98).toFixed(2);
      set({ seed: nextSeed });
      window.HZ_STATE.syncHash();
      hud.sync(state, getWorld());
      hud.toast(`COSMIC SEED · ${nextSeed.toFixed(2)}`);
    },
    resetCamera: () => {
      camera.snapToWorld(getWorld());
      hud.toast('CAMERA RESET');
    },
    capturePNG: () => recorder.capturePNG(state.worldId),
    toggleRecord: () => {
      const on = recorder.toggleVideo(state.worldId);
      hud.setRecActive(on);
    },
    applyPreset: (preset) => {
      warpToWorld(preset.world, preset);
      hud.toast(`PRESET · ${preset.name.toUpperCase()}`);
    },
    getEngineInfo: () => engine.getInfo(),
  };

  hud = window.HZ_HUD.create(hudRoot, callbacks);
  camera.bindCanvas(glCanvas);

  // Keyboard shortcuts
  window.addEventListener('keydown', (e) => {
    if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
    if (e.code === 'Tab') { e.preventDefault(); callbacks.toggleAtlas(); return; }
    if (e.code === 'KeyU') { callbacks.toggleFluid(); return; }
    if (e.code === 'KeyO') { callbacks.toggleGame(); return; }
    if (e.code === 'KeyN') { callbacks.toggleNBody(); return; }
    if (e.code === 'KeyB') { callbacks.toggleTuring(); return; }
    if (e.code === 'KeyL') { callbacks.togglePhysarum(); return; }
    if (e.code === 'KeyJ') { callbacks.toggleSeq(); return; }
    if (e.code === 'KeyZ') { callbacks.toggleZoom(); return; }
    if (e.code === 'KeyK') { callbacks.toggleBoids(); return; }
    if (e.code === 'KeyX') { callbacks.toggleLife(); return; }
    if (e.code === 'KeyY') { callbacks.toggleChaos(); return; }
    if (e.code === 'KeyV') { callbacks.togglePilot(); return; }
    if (e.key >= '1' && e.key <= '9') {
      const w = window.HZ_WORLDS[parseInt(e.key, 10) - 1];
      if (w) callbacks.selectWorld(w.id);
    } else if (e.key === '0') {
      const w = window.HZ_WORLDS[9];
      if (w) callbacks.selectWorld(w.id);
    } else if (e.code === 'KeyF') callbacks.fireProbes('ring');
    else if (e.code === 'KeyG') callbacks.toggleGrid();
    else if (e.code === 'KeyH') callbacks.toggleHud();
    else if (e.code === 'KeyC') callbacks.toggleDirector();
    else if (e.code === 'KeyM') callbacks.toggleAudio();
    else if (e.code === 'KeyP') callbacks.capturePNG();
    else if (e.code === 'KeyR') callbacks.toggleRecord();
    else if (e.code === 'KeyI') callbacks.togglePanel();
    else if (e.code === 'Space') { e.preventDefault(); callbacks.togglePause(); }
    else if (e.code === 'KeyT') callbacks.randomizeSeed();
  });

  // Boot into starting world immediately with dramatic probe ring already orbiting!
  applyWorldImmediate(state.worldId);
  syncOverlaySize();
  window.addEventListener('resize', syncOverlaySize);

  const info = engine.getInfo();
  if (Object.keys(info.compileErrors).length > 0) {
    console.warn('[HORIZON // ZERO] Shader compile errors:', info.compileErrors);
  }
  // Expose tiny inspection handle for diagnostics / automated testing
  window.HZ_APP = {
    selectWorld: (id) => applyWorldImmediate(id),
    warpToWorld,
    fireProbes: (m) => callbacks.fireProbes(m),
    setState: (p) => { set(p); hud.sync(state, getWorld()); hud.renderPanelBody(); },
    getInfo: () => engine.getInfo(),
    probeCenterPixel: () => engine.probeCenterPixel(),
    getState: () => ({ ...state }),
  };

  setBoot(100, `Ready · ${info.compiledCount}/${window.HZ_WORLDS.length} worlds compiled`);
  setTimeout(() => {
    if (bootScreen) bootScreen.classList.add('done');
  }, 420);

  let prevTs = performance.now();
  function frame(ts) {
    const rawDt = Math.max(0.001, (ts - prevTs) / 1000);
    prevTs = ts;
    const dt = Math.min(rawDt, 0.05);
    const frameMs = rawDt * 1000;
    smoothFps = smoothFps * 0.9 + (1 / rawDt) * 0.1;

    const world = getWorld();
    globalTime += dt;
    if (!state.paused) {
      worldTime += dt * state.timeScale;
    }

    // Exact real-wall-clock warp-jump transition (never lingers in slow-mo!)
    if (warpActive) {
      const u = Math.min(1, (ts - warpStartTs) / WARP_DUR_MS);
      warpVal = Math.sin(u * Math.PI);
      warpVal = warpVal * warpVal;
      if (u >= 0.46 && !warpSwapped) {
        warpSwapped = true;
        if (pendingWorld) {
          applyWorldImmediate(pendingWorld, pendingPreset);
          pendingWorld = null;
          pendingPreset = null;
          flashVal = 0.55;
        }
      }
      if (u >= 1) {
        warpActive = false;
        warpVal = 0;
      }
    } else {
      warpVal = 0;
    }
    flashVal *= Math.exp(-dt * 6.5);
    if (flashVal < 0.004) flashVal = 0;

    // Director's Cut auto-progression across all 8 worlds
    if (state.directorMode && !state.paused) {
      directorClock += dt;
      if (directorClock > 16.5) {
        directorClock = 0;
        const idx = window.HZ_WORLDS.findIndex((w) => w.id === world.id);
        const nextW = window.HZ_WORLDS[(idx + 1) % window.HZ_WORLDS.length];
        warpToWorld(nextW.id);
      } else if (Math.abs(directorClock - 5.5) < dt && world.supportsProbes) {
        geodesic.launchVolley(camera.cam, world.id, 'ring');
      }
    }

    const aud = audio.sample();
    const boosting = state.pilotMode && (camera.cam.keys.has('ShiftLeft') || camera.cam.keys.has('ShiftRight'));
    if (boosting) camera.cam.tFov = Math.min(82, camera.cam.tFov + dt * 28);
    camera.update(dt, world, state.directorMode, state.paused);

    const liveTel = geodesic.computeTelemetry(camera, world);
    audio.setTimeDilation(liveTel.timeDilation);
    if (state.pilotMode && !state.paused) cockpit.update(dt, liveTel, camera, boosting);

    if (!state.paused) {
      geodesic.step(dt * state.timeScale, world.id);
      if (state.showParticles) particles.update(dt * state.timeScale, world, aud.bass);
    }

    if (fluidLab.isOpen() || gameLab.isOpen() || nbodyLab.isOpen() || turingLab.isOpen() || physarumLab.isOpen() || seqLab.isOpen() || zoomLab.isOpen() || boidsLab.isOpen() || lifeLab.isOpen() || chaosLab.isOpen()) {
      requestAnimationFrame(frame);
      return;
    }

    // Primary WebGL2 HDR Raymarching + Dual-Kawase Bloom Composite (crash-guarded!)
    try {
      engine.render({
        worldId: world.id,
        time: globalTime,
        worldTime,
        cam: camera.cam,
        seed: state.seed,
        paramA: state.paramA,
        paramB: state.paramB,
        paramC: state.paramC,
        audio: aud,
        warp: warpVal,
        flash: flashVal,
        quality: state.quality,
        autoRes: state.autoRes,
        useTAA: state.useTAA,
        showGrid: state.showGrid,
        showParticles: state.showParticles,
        exposure: state.exposure,
        bloom: state.bloom,
        chroma: state.chroma,
        grain: state.grain,
        flare: state.flare,
        sharpness: state.sharpness,
        displayW: window.innerWidth,
        displayH: window.innerHeight,
      });
      if (state.autoRes) engine.adaptRes(frameMs, state.quality, world.id);
    } catch (renderErr) {
      console.error('[HORIZON // ZERO] Render frame error:', renderErr);
    }

    // Crisp 2D Canvas Physics Overlay (Geodesic Probe Ribbon Trails + Ambient Dust)
    const ow = overlayCanvas.width;
    const oh = overlayCanvas.height;
    overlayCtx.clearRect(0, 0, ow, oh);
    if (state.showParticles) {
      particles.draw(overlayCtx, ow, oh, camera, world, warpVal);
    }
    if (state.showProbes) {
      geodesic.draw(overlayCtx, ow, oh, camera, world.id);
    }
    if (state.pilotMode) {
      cockpit.draw(overlayCtx, ow, oh, camera, world, liveTel);
    }

    telAccum += dt;
    if (telAccum > 0.1) {
      telAccum = 0;
      const ei = engine.getInfo();
      hud.updateTelemetry(smoothFps, liveTel, aud, world.accent, ei.spp || 0, world.id === 'cycles');
    }

    requestAnimationFrame(frame);
  }

  requestAnimationFrame(frame);
})();
