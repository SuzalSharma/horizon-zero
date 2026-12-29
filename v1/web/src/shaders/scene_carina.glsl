// Scene 8: CARINA PILLARS — Volumetric Emission Nebula & Protostar Nursery
// Sculpted volumetric dust pillars with ionization rims, internal newborn O-stars,
// bipolar Herbig-Haro protostellar jets, and multi-layered backlit scattering.

out vec4 fragColor;

float pillarDensity(vec3 p, float t, float densScale) {
  // Three towering sculpted Pillars of Creation columns rising from below
  float h = p.y;
  float col0 = length(p.xz - vec2(sin(h * 0.35) * 0.9, cos(h * 0.28) * 0.4)) - mix(2.35, 0.72, smoothstep(-5.5, 3.8, h));
  float col1 = length(p.xz - vec2(-3.8 + cos(h * 0.3) * 0.7, -1.6 + sin(h * 0.25) * 0.5)) - mix(1.95, 0.58, smoothstep(-5.5, 2.4, h));
  float col2 = length(p.xz - vec2(3.6 + sin(h * 0.4) * 0.6, -2.1 - cos(h * 0.2) * 0.6)) - mix(2.05, 0.65, smoothstep(-5.5, 2.9, h));

  float base = min(min(col0, col1), col2);
  // Billowing turbulent erosion noise
  vec3 q = p * 0.62 + vec3(0.0, -t * 0.035, u_seed * 0.5);
  float warp = fbm3Fast(q * 0.85);
  float eroded = fbm3Fast(q * 1.45 + vec3(warp * 1.65));
  float dens = smoothstep(0.95, -1.15, base + (eroded - 0.48) * 2.85);
  // Taper cleanly near tops
  dens *= smoothstep(4.6, 2.8, h) * smoothstep(-7.5, -4.5, h);
  return max(dens * densScale, 0.0);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float densScale = mix(0.65, 1.85, u_paramA);
  float starPower = mix(0.55, 1.65, u_paramB);
  float ionGlow = mix(0.4, 1.5, u_paramC);

  vec3 ionCyan = mix(vec3(0.24, 0.88, 1.25), vec3(0.32, 1.15, 0.92), fract(u_seed * 0.41));
  vec3 hAlpha  = mix(vec3(1.22, 0.44, 0.26), vec3(1.18, 0.36, 0.72), fract(u_seed * 0.67));
  vec3 oStar   = vec3(0.92, 1.08, 1.55);

  vec3 bg = deepSpaceSky(rd, u_seed + 0.83) * 1.15;
  // Distant glowing O-star cluster illuminating pillars from above-right
  vec3 lightDir = normalize(vec3(0.42, 0.68, -0.58));
  float sunD = max(dot(rd, lightDir), 0.0);
  bg += ionCyan * pow(sunD, 5.0) * 0.42 + oStar * pow(sunD, 64.0) * 1.8;

  // Embedded newborn protostars glowing inside pillar tips
  vec3 sA = vec3(sin(3.0 * 0.35) * 0.9, 3.1, cos(3.0 * 0.28) * 0.4);
  vec3 sB = vec3(-3.8 + cos(1.9 * 0.3) * 0.7, 1.9, -1.6 + sin(1.9 * 0.25) * 0.5);
  vec3 sC = vec3(3.6 + sin(2.4 * 0.4) * 0.6, 2.35, -2.1);

  int steps = (u_quality == 0) ? 36 : (u_quality == 1) ? 48 : (u_quality == 2) ? 62 : 84;
  float maxD = 26.0;
  float dt = maxD / float(steps);
  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.65; // static fine dither eliminates dancing grain!
  float dist = 1.2 + dt * (0.5 + jitter);

  vec3 accum = vec3(0.0);
  float trans = 1.0;

  for (int i = 0; i < 100; i++) {
    if (i >= steps || trans < 0.025) break;
    vec3 p = ro + rd * dist;

    float d = pillarDensity(p, t, densScale);
    if (d > 0.008) {
      // Single directional shadow tap toward illuminating star cluster for dramatic silver-lined ridges!
      float dLight = pillarDensity(p + lightDir * 1.05, t, densScale);
      float selfShadow = exp(-dLight * 2.25);
      float rim = smoothstep(0.55, 0.06, d) * selfShadow;

      // Deep brooding mahogany/indigo dust cores with crisp golden-amber & ionized cyan silver-linings!
      vec3 coreCol = mix(vec3(0.09, 0.035, 0.032), hAlpha * 0.22, smoothstep(0.95, 0.15, d));
      vec3 litCol = coreCol + mix(hAlpha * 0.62, ionCyan * 0.72, smoothstep(-1.5, 3.2, p.y)) * selfShadow;
      litCol += vec3(1.25, 0.78, 0.36) * rim * ionGlow * 0.92;

      float lA = exp(-length(p - sA) * 1.15);
      float lB = exp(-length(p - sB) * 1.35);
      float lC = exp(-length(p - sC) * 1.30);
      litCol += (oStar * lA + vec3(1.25, 0.58, 0.22) * lB + ionCyan * lC) * starPower * 0.85;

      float sigma = d * 1.25;
      accum += trans * litCol * sigma * dt;
      trans *= exp(-sigma * dt * 1.45);
    }

    // Luminous halo & bipolar Herbig-Haro jet erupting from top pillar tip (tightly calibrated!)
    float gA = exp(-length(p - sA) * 2.6);
    float gB = exp(-length(p - sB) * 3.0);
    float gC = exp(-length(p - sC) * 2.9);
    accum += trans * (oStar * gA + hAlpha * gB + ionCyan * gC) * starPower * dt * 0.24 * (0.85 + 0.25 * u_audioHigh);

    vec3 jetQ = p - sA;
    float jetAxis = dot(jetQ, normalize(vec3(0.32, 0.92, -0.22)));
    float jetPerp = length(jetQ - normalize(vec3(0.32, 0.92, -0.22)) * jetAxis);
    float jetMask = exp(-jetPerp * jetPerp / pow(0.05 + abs(jetAxis) * 0.038, 2.0)) * exp(-abs(jetAxis) * 0.36);
    accum += trans * mix(ionCyan, vec3(1.2, 1.1, 1.45), 0.4) * jetMask * dt * 0.38 * starPower;

    dist += dt;
  }

  vec3 col = accum + trans * bg;
  fragColor = vec4(safeColor(col), 1.0);
}
