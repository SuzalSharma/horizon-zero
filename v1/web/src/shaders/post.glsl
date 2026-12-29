// Post-Processing v10 — Dual-Kawase HDR Bloom + FidelityFX-Style Contrast Adaptive Sharpening (CAS)
// + Anamorphic Streaks + Subtle Film Halation + Punchy ACES Filmic Color Grade!

/*@PASS:fullscreen_vs*/
#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}

/*@PASS:accum_fs*/
#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_curr;
uniform sampler2D u_prev;
uniform float u_blend;

void main() {
  vec3 c = texture(u_curr, v_uv).rgb;
  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);
  c = clamp(c, 0.0, 18.0);
  if (u_blend >= 0.999) {
    fragColor = vec4(c, 1.0);
    return;
  }
  vec3 p = texture(u_prev, v_uv).rgb;
  if (any(isnan(p)) || any(isinf(p))) p = c;
  p = clamp(p, 0.0, 18.0);
  fragColor = vec4(mix(p, c, u_blend), 1.0);
}

/*@PASS:bright_fs*/
#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
uniform float u_threshold;
uniform float u_knee;

void main() {
  vec3 c = texture(u_tex, v_uv).rgb;
  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);
  c = clamp(c, 0.0, 12.0);
  float br = max(c.r, max(c.g, c.b));
  float soft = clamp(br - u_threshold + u_knee, 0.0, 2.0 * u_knee);
  soft = (soft * soft) / max(4.0 * u_knee, 1e-4);
  float contrib = max(soft, br - u_threshold) / max(br, 1e-4);
  vec3 outC = c * max(contrib, 0.0);
  outC = outC / (1.0 + outC * 0.52);
  fragColor = vec4(outC, 1.0);
}

/*@PASS:downsample_fs*/
#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
uniform vec2 u_texel;

void main() {
  vec3 c = texture(u_tex, v_uv).rgb * 4.0;
  c += texture(u_tex, v_uv + u_texel * vec2(-1.0, -1.0)).rgb;
  c += texture(u_tex, v_uv + u_texel * vec2( 1.0, -1.0)).rgb;
  c += texture(u_tex, v_uv + u_texel * vec2(-1.0,  1.0)).rgb;
  c += texture(u_tex, v_uv + u_texel * vec2( 1.0,  1.0)).rgb;
  c /= 8.0;
  if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);
  fragColor = vec4(clamp(c, 0.0, 8.0), 1.0);
}

/*@PASS:upsample_fs*/
#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
uniform vec2 u_texel;

void main() {
  vec3 sum = vec3(0.0);
  sum += texture(u_tex, v_uv + u_texel * vec2(-2.0,  0.0)).rgb;
  sum += texture(u_tex, v_uv + u_texel * vec2(-1.0,  1.0)).rgb * 2.0;
  sum += texture(u_tex, v_uv + u_texel * vec2( 0.0,  2.0)).rgb;
  sum += texture(u_tex, v_uv + u_texel * vec2( 1.0,  1.0)).rgb * 2.0;
  sum += texture(u_tex, v_uv + u_texel * vec2( 2.0,  0.0)).rgb;
  sum += texture(u_tex, v_uv + u_texel * vec2( 1.0, -1.0)).rgb * 2.0;
  sum += texture(u_tex, v_uv + u_texel * vec2( 0.0, -2.0)).rgb;
  sum += texture(u_tex, v_uv + u_texel * vec2(-1.0, -1.0)).rgb * 2.0;
  sum /= 12.0;
  if (any(isnan(sum)) || any(isinf(sum))) sum = vec3(0.0);
  fragColor = vec4(clamp(sum * 0.34, 0.0, 6.0), 1.0);
}

/*@PASS:composite_fs*/
#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;

uniform sampler2D u_scene;
uniform sampler2D u_bloom;
uniform vec2  u_res;
uniform float u_time;
uniform float u_exposure;
uniform float u_bloomStrength;
uniform float u_chroma;
uniform float u_grain;
uniform float u_warp;
uniform float u_flareStrength;
uniform float u_sharpness;
uniform float u_flash;

float hash12c(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec3 acesFilm(vec3 x) {
  const float a = 2.51;
  const float b = 0.03;
  const float c = 2.43;
  const float d = 0.59;
  const float e = 0.14;
  return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

// AgX-inspired cinema highlight roll-off (desaturates extreme peaks naturally to warm white, zero plastic neon!)
vec3 agxFilm(vec3 x) {
  x = max(x, vec3(0.0));
  // True column-major Rec.709 inset/outset (neutral white stays pure 1.000!)
  const mat3 inset = mat3(
    0.84247906, 0.04232824, 0.04237565,
    0.07843360, 0.87846864, 0.07843360,
    0.07922375, 0.07916613, 0.87914297
  );
  const mat3 outset = mat3(
    1.19687900, -0.05289685, -0.05297163,
    -0.09802088, 1.15190313, -0.09804345,
    -0.09902974, -0.09896118, 1.15107368
  );
  x = transpose(inset) * x;
  // ACES curve blended with natural highlight desaturation
  vec3 c = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
  float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
  c = mix(c, vec3(luma), smoothstep(0.68, 1.0, max(c.r, max(c.g, c.b))) * 0.42);
  return clamp(transpose(outset) * c, 0.0, 1.0);
}

// Fast 5-tap FXAA-lite edge smoother + Contrast Adaptive Sharpening (razor-clean antialiasing!)
vec3 sampleFXAACAS(sampler2D tex, vec2 uv, vec2 texel, float sharp) {
  vec3 c  = texture(tex, uv).rgb;
  vec3 nw = texture(tex, clamp(uv + texel * vec2(-1.0,  1.0), 0.0, 1.0)).rgb;
  vec3 ne = texture(tex, clamp(uv + texel * vec2( 1.0,  1.0), 0.0, 1.0)).rgb;
  vec3 sw = texture(tex, clamp(uv + texel * vec2(-1.0, -1.0), 0.0, 1.0)).rgb;
  vec3 se = texture(tex, clamp(uv + texel * vec2( 1.0, -1.0), 0.0, 1.0)).rgb;

  vec3 lW = vec3(0.299, 0.587, 0.114);
  float lC  = dot(c, lW);
  float lNW = dot(nw, lW);
  float lNE = dot(ne, lW);
  float lSW = dot(sw, lW);
  float lSE = dot(se, lW);
  float lMin = min(lC, min(min(lNW, lNE), min(lSW, lSE)));
  float lMax = max(lC, max(max(lNW, lNE), max(lSW, lSE)));
  float contrast = lMax - lMin;

  vec3 aa = c;
  if (contrast > max(0.045, lMax * 0.11)) {
    vec2 dir;
    dir.x = -((lNW + lNE) - (lSW + lSE));
    dir.y =  ((lNW + lSW) - (lNE + lSE));
    float dirRed = max((lNW + lNE + lSW + lSE) * 0.03125, 0.0078125);
    float rcp = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirRed);
    dir = clamp(dir * rcp, vec2(-4.0), vec2(4.0)) * texel;
    vec3 rgbA = 0.5 * (
      texture(tex, clamp(uv + dir * (1.0/3.0 - 0.5), 0.0, 1.0)).rgb +
      texture(tex, clamp(uv + dir * (2.0/3.0 - 0.5), 0.0, 1.0)).rgb
    );
    vec3 rgbB = rgbA * 0.5 + 0.25 * (
      texture(tex, clamp(uv - dir * 0.5, 0.0, 1.0)).rgb +
      texture(tex, clamp(uv + dir * 0.5, 0.0, 1.0)).rgb
    );
    float lB = dot(rgbB, lW);
    aa = (lB < lMin || lB > lMax) ? rgbA : rgbB;
  }

  // Gentle adaptive CAS micro-sharpening strictly on mid-contrast texture (never re-aliases hard edges!)
  vec3 n = texture(tex, clamp(uv + vec2(0.0,  texel.y), 0.0, 1.0)).rgb;
  vec3 s = texture(tex, clamp(uv + vec2(0.0, -texel.y), 0.0, 1.0)).rgb;
  vec3 e = texture(tex, clamp(uv + vec2( texel.x, 0.0), 0.0, 1.0)).rgb;
  vec3 w = texture(tex, clamp(uv + vec2(-texel.x, 0.0), 0.0, 1.0)).rgb;
  vec3 mn = min(aa, min(min(n, s), min(e, w)));
  vec3 mx = max(aa, max(max(n, s), max(e, w)));
  vec3 amp = sqrt(clamp(min(mn, 1.0 - mx) / max(mx, vec3(1e-4)), 0.0, 1.0));
  vec3 wt = -amp * mix(0.0, 0.145, sharp) * (1.0 - smoothstep(0.35, 1.15, contrast));
  return clamp((aa + (n + s + e + w) * wt) / max(1.0 + 4.0 * wt, vec3(0.1)), 0.0, 16.0);
}

void main() {
  vec2 texel = 1.0 / max(u_res, vec2(1.0));
  vec2 centered = v_uv - 0.5;
  float r2 = dot(centered, centered);
  float r = sqrt(r2);

  float lensAmt = u_warp * 0.28;
  vec2 uv = 0.5 + centered * (1.0 - lensAmt * r2);

  float ca = (u_chroma * 0.0018 + u_warp * 0.016) * (0.16 + r2 * 3.4);
  vec2 dir = centered / max(r, 1e-4);

  vec3 col;
  if (u_warp > 0.01) {
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 9; i++) {
      float t = float(i) / 8.0;
      float s = t * u_warp * 0.085;
      vec2 suv = clamp(uv - dir * s * r, 0.0, 1.0);
      vec3 samp;
      samp.r = texture(u_scene, clamp(suv + dir * ca * 1.4, 0.0, 1.0)).r;
      samp.g = texture(u_scene, suv).g;
      samp.b = texture(u_scene, clamp(suv - dir * ca * 1.4, 0.0, 1.0)).b;
      acc += samp * (1.0 - 0.35 * t);
    }
    col = acc / 7.425;
  } else {
    vec3 sharpCenter = sampleFXAACAS(u_scene, clamp(uv, 0.0, 1.0), texel, clamp(u_sharpness, 0.0, 1.0));
    col.r = texture(u_scene, clamp(uv + dir * ca, 0.0, 1.0)).r * 0.35 + sharpCenter.r * 0.65;
    col.g = sharpCenter.g;
    col.b = texture(u_scene, clamp(uv - dir * ca, 0.0, 1.0)).b * 0.35 + sharpCenter.b * 0.65;
  }

  vec3 bloom = texture(u_bloom, clamp(uv, 0.0, 1.0)).rgb;

  // Crisp subtle horizontal anamorphic cinema lens streak
  vec3 streak = vec3(0.0);
  if (u_flareStrength > 0.001) {
    for (int i = -4; i <= 4; i++) {
      float fi = float(i);
      float w = exp(-abs(fi) * 0.42);
      vec2 fuv = vec2(clamp(uv.x + fi * 0.022, 0.0, 1.0), uv.y);
      vec3 s = max(texture(u_bloom, fuv).rgb - 0.38, 0.0);
      streak += s * w;
    }
    streak = streak / 5.2 * vec3(0.58, 0.84, 1.32) * u_flareStrength * 0.36;
  }

  vec2 ghostUv = clamp(1.0 - uv, 0.0, 1.0);
  vec3 ghost = max(texture(u_bloom, ghostUv).rgb - 0.55, 0.0) * vec3(0.32, 0.62, 1.05) * 0.05 * u_flareStrength;

  if (u_warp > 0.02) {
    float ang = atan(centered.y, centered.x);
    float rays = pow(max(sin(ang * 38.0 + u_time * 9.0) * 0.5 + 0.5, 0.0), 10.0);
    float rays2 = pow(max(sin(ang * 67.0 - u_time * 14.0 + 1.3) * 0.5 + 0.5, 0.0), 14.0);
    float radial = smoothstep(0.04, 0.55, r);
    vec3 wCol = mix(vec3(0.45, 0.78, 1.35), vec3(1.15, 0.85, 0.55), rays);
    col += wCol * (rays * 0.9 + rays2 * 1.4) * radial * u_warp * 1.2;
  }

  // Subtle physical optical lens-dirt micro-veiling around intense bloom highlights
  float lensDirt = 0.65 + 0.35 * sin(uv.x * 24.0 + uv.y * 17.0) * sin(uv.x * 13.0 - uv.y * 29.0);
  col += bloom * u_bloomStrength * (0.40 + 0.06 * lensDirt * u_flareStrength) + streak + ghost;
  col += vec3(0.82, 0.90, 1.05) * u_flash * 0.42;

  if (any(isnan(col)) || any(isinf(col))) col = vec3(0.0);

  // Clean subtle optical lens vignette preserving deep shadows
  float vig = smoothstep(1.02, 0.28, r * 1.08);
  col *= mix(0.64, 1.0, vig);

  // Filmic AgX-inspired highlight roll-off + subtle cinema teal/amber split-tone
  col *= u_exposure * 0.96;
  col = agxFilm(col);
  float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
  vec3 shadows = vec3(0.95, 0.985, 1.045);
  vec3 highs = vec3(1.035, 1.008, 0.975);
  col *= mix(shadows, highs, smoothstep(0.14, 0.84, luma));
  // Natural cinema contrast curve + tasteful vibrance
  col = pow(max(col, 0.0), vec3(1.06));
  luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
  col = mix(vec3(luma), col, 1.18);
  col = pow(max(col, 0.0), vec3(1.0 / 2.2));

  // Fine anti-banding film grain
  float g = (hash12c(gl_FragCoord.xy + fract(u_time) * 971.0) - 0.5) * u_grain * 0.024;
  col = clamp(col + g, 0.0, 1.0);

  fragColor = vec4(col, 1.0);
}
