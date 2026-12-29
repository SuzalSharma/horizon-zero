// Scene 7: OCEANUS — Deep Twilight Alien Ocean, Sunlit Sculptural Cumulus Clouds,
// Crisp Twin Suns, & Unmistakable Colossal Ringed Gas Giant Rising Over the Sea.

out vec4 fragColor;

// True Seascape-style sharp-crested Gerstner/Trochoidal ocean waves (wide troughs, razor crests!)
float seaOctave(vec2 uv, float choppy) {
  uv += noise2(uv) * 2.0 - 1.0;
  vec2 wv = 1.0 - abs(sin(uv));
  vec2 swv = abs(cos(uv));
  wv = mix(wv, swv, wv);
  return pow(max(1.0 - pow(max(wv.x * wv.y, 0.0), 0.65), 0.0), choppy);
}

// Fast 2-octave Gerstner march height (4× faster — ZERO D3D11 TDR on Adreno!)
float waveHeightRay(vec2 p, float t, float energy) {
  float freq = 0.22;
  float amp = 0.58 * energy;
  float choppy = 2.4;
  vec2 uv = p * vec2(0.85, 1.0);
  float h = 0.0;
  mat2 octM = mat2(1.6, 1.2, -1.2, 1.6);
  for (int i = 0; i < 2; i++) {
    h += seaOctave((uv + t * 0.40) * freq, choppy) * amp * 1.85;
    uv = octM * uv;
    freq *= 1.88;
    amp *= 0.28;
  }
  return h * 0.72;
}

// High-detail 4-octave sharp-crested Gerstner height (evaluated ONLY at final surface hit!)
float waveHeight(vec2 p, float t, float energy) {
  float freq = 0.22;
  float amp = 0.58 * energy;
  float choppy = 2.65;
  vec2 uv = p * vec2(0.85, 1.0);
  float h = 0.0;
  mat2 octM = mat2(1.6, 1.2, -1.2, 1.6);
  for (int i = 0; i < 4; i++) {
    float d = seaOctave((uv + t * 0.42) * freq, choppy)
            + seaOctave((uv - t * 0.34) * freq, choppy);
    h += d * amp;
    uv = octM * uv;
    freq *= 1.88;
    amp *= 0.28;
    choppy = mix(choppy, 1.0, 0.22);
  }
  return h * 0.72;
}

vec3 oceanSky(vec3 rd, vec3 sunDir, float t, float cloudDens) {
  vec3 d = normalize(rd + vec3(1e-6));
  float elev = max(d.y, 0.0);
  // Rich deep twilight sapphire zenith -> glowing amber-rose horizon (ZERO whiteout!)
  vec3 zenith = mix(vec3(0.018, 0.048, 0.145), vec3(0.032, 0.024, 0.115), fract(u_seed * 0.29));
  vec3 midSky = vec3(0.14, 0.16, 0.34);
  vec3 horizon = mix(vec3(0.76, 0.32, 0.16), vec3(0.28, 0.48, 0.72), smoothstep(0.06, 0.52, sunDir.y));
  vec3 sky = mix(horizon, midSky, smoothstep(0.0, 0.22, elev));
  sky = mix(sky, zenith, smoothstep(0.16, 0.72, elev));

  // Crisp primary golden sun & cool blue companion star
  float sDot = max(dot(d, sunDir), 0.0);
  sky += vec3(1.15, 0.62, 0.24) * pow(sDot, 14.0) * 0.28;
  sky += vec3(2.4, 1.75, 1.15) * smoothstep(0.9978, 0.9994, sDot) * 1.65;

  vec3 sun2 = normalize(vec3(0.56, 0.13, -1.0));
  float s2 = max(dot(d, sun2), 0.0);
  sky += vec3(0.42, 0.78, 1.35) * (pow(s2, 32.0) * 0.22 + smoothstep(0.9986, 0.9996, s2) * 1.35);

  // Ringed gas giant cleanly framed between top-left badge and top-right buttons!
  vec3 gDir = normalize(vec3(-0.08, 0.145, -1.0));
  vec3 gPos = gDir * 12.0;
  float gR = 1.48;
  float b = dot(gPos, d);
  float disc = b * b - (dot(gPos, gPos) - gR * gR);
  float hitG = 1e6;
  if (disc > 0.0 && b > 0.0 && d.y > -0.02) {
    hitG = b - sqrt(disc);
    vec3 gp = d * hitG;
    vec3 gn = normalize(gp - gPos);
    float band = 0.5 + 0.5 * sin(gn.y * 18.0 + fbm3Fast(gn * 3.4) * 2.4);
    float lit = max(dot(gn, sunDir), 0.0);
    float rim = pow(max(1.0 - max(dot(gn, -d), 0.0), 0.0), 3.4);
    vec3 pCol = mix(vec3(0.28, 0.22, 0.40), vec3(0.78, 0.52, 0.32), band) * (0.05 + lit * 0.92);
    pCol += vec3(0.95, 0.64, 0.42) * rim * lit * 0.55;
    float edgeAA = smoothstep(0.0, 0.08, disc / (gR * gR));
    sky = mix(sky, pCol, smoothstep(-0.02, 0.05, d.y) * 0.94 * edgeAA);
  }
  vec3 rn = normalize(vec3(0.24, 0.94, 0.22));
  float dn = dot(d, rn);
  if (abs(dn) > 1e-4 && d.y > 0.01) {
    float rt = dot(gPos, rn) / dn;
    if (rt > 0.0 && rt < hitG) {
      vec3 rRel = d * rt - gPos;
      float rr = length(rRel);
      if (rr > 1.95 && rr < 3.45) {
        float rb = 0.5 + 0.5 * sin(rr * 22.0);
        float cassini = 1.0 - 0.86 * smoothstep(2.68, 2.75, rr) * (1.0 - smoothstep(2.86, 2.94, rr));
        // Real planet shadow cast across back half of the rings!
        float sDist = length(cross(rRel, sunDir));
        float inShadow = (dot(rRel, sunDir) < 0.0) ? smoothstep(gR * 1.03, gR * 0.88, sDist) : 0.0;
        float a = smoothstep(1.95, 2.15, rr) * smoothstep(3.45, 3.15, rr) * (0.28 + 0.58 * rb) * cassini;
        vec3 rCol = mix(horizon, vec3(0.95, 0.78, 0.62), 0.45) * mix(1.0, 0.14, inShadow);
        sky = mix(sky, rCol, a * 0.62 * smoothstep(0.01, 0.09, d.y));
      }
    }
  }

  // Dramatic sunlit cumulus clouds (dark slate undersides + glowing golden-peach rims!)
  if (d.y > 0.02) {
    float planeT = 2.6 / d.y;
    vec2 cuv = d.xz * planeT * 0.20 + vec2(t * 0.032, -t * 0.016);
    float c1 = fbm2(cuv);
    float c2 = fbm2(cuv * 2.5 + vec2(1.7, -t * 0.02));
    float cov = smoothstep(mix(0.70, 0.32, cloudDens), 0.92, c1 * 0.72 + c2 * 0.40);
    float rimLit = smoothstep(0.25, 0.95, sDot) * 0.8 + 0.2;
    vec3 cDark = vec3(0.055, 0.068, 0.145);
    vec3 cBright = mix(vec3(0.92, 0.48, 0.24), vec3(0.88, 0.74, 0.62), clamp(sunDir.y * 2.0, 0.0, 1.0));
    vec3 cCol = mix(cDark, cBright, smoothstep(0.25, 0.88, c2 * rimLit + 0.2 * sDot));
    float fade = smoothstep(0.02, 0.18, d.y) * exp(-planeT * 0.048);
    sky = mix(sky, cCol, cov * fade * 0.86);
  }
  return sky;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  float t = u_worldTime;
  float energy = mix(0.35, 1.5, u_paramA);
  float sunElev = mix(0.065, 0.38, u_paramB);
  float cloudDens = clamp(u_paramC, 0.15, 0.92);

  vec3 ro = vec3(u_camPos.x * 0.3, max(1.6 + u_camPos.y * 0.32, 1.15), u_camPos.z * 0.3 - t * 0.45);
  vec3 rd = getCameraRay(ndc);
  vec3 sunDir = normalize(vec3(0.36, sunElev, -1.0));

  vec3 col = oceanSky(rd, sunDir, t, cloudDens);

  if (rd.y < 0.04) {
    int steps = (u_quality == 0) ? 34 : (u_quality == 1) ? 44 : 56;
    float dist = 0.0;
    bool hit = false;
    vec3 p = ro;
    for (int i = 0; i < 58; i++) {
      if (i >= steps) break;
      p = ro + rd * dist;
      float h = waveHeightRay(p.xz, t, energy);
      float diff = p.y - h;
      if (diff < 0.03 * (1.0 + dist * 0.06)) { hit = true; break; }
      dist += max(diff * 0.62, 0.11 + dist * 0.032);
      if (dist > 82.0) break;
    }

    if (hit) {
      float e = 0.06 + dist * 0.008;
      float h0 = waveHeight(p.xz, t, energy);
      float hx = waveHeight(p.xz + vec2(e, 0.0), t, energy);
      float hz = waveHeight(p.xz + vec2(0.0, e), t, energy);
      vec3 n = normalize(vec3(h0 - hx, e * 1.45, h0 - hz));
      // Fine capillary micro-ripples so sunlight sparkles crisply across wave facets!
      float cap1 = noise2(p.xz * 4.8 + vec2(t * 0.9, -t * 0.5)) - 0.5;
      float cap2 = noise2(p.xz * 9.2 - vec2(t * 0.6, t * 0.8)) - 0.5;
      n = normalize(n + vec3((cap1 * 0.08 + cap2 * 0.04) * exp(-dist * 0.03), 0.0, (cap2 * 0.08 - cap1 * 0.04) * exp(-dist * 0.03)));

      float ndv = clamp(dot(n, -rd), 0.0, 1.0);
      float fres = 0.02 + 0.98 * pow(max(1.0 - ndv, 0.0), 4.6);
      vec3 refl = reflect(rd, n);
      refl.y = abs(refl.y) + 0.015; // true wave reflection (fixes vertical barcode smear!)
      vec3 skyRefl = oceanSky(refl, sunDir, t, cloudDens);

      // Beer-Lambert deep indigo water + backlit turquoise subsurface scatter + crest seafoam!
      vec3 deepSea = vec3(0.003, 0.016, 0.046);
      float crest = smoothstep(0.24 * energy, 0.66 * energy, h0);
      vec3 sss = vec3(0.018, 0.28, 0.38) * pow(max(dot(n, sunDir), 0.0), 2.0) * crest * (0.45 + 0.55 * pow(max(dot(rd, sunDir), 0.0), 2.0));
      vec3 water = mix(deepSea + sss, skyRefl * 0.82, fres);
      float foam = smoothstep(0.56 * energy, 0.84 * energy, h0) * smoothstep(0.35, 0.85, noise2(p.xz * 5.2 + t * 0.3));
      water = mix(water, vec3(0.76, 0.82, 0.88) * (0.35 + 0.65 * max(dot(n, sunDir), 0.0)), foam * 0.55);

      // Crisp Cook-Torrance GGX sun glitter with restrained wave trough sheen
      water += pbrDirect(n, -rd, sunDir, vec3(2.1, 1.32, 0.70), vec3(0.04), 0.0, 0.14) * 1.15;

      float fog = 1.0 - exp(-dist * 0.024);
      col = mix(water, oceanSky(vec3(rd.x, 0.02, rd.z), sunDir, t, cloudDens), fog);
    }
  }

  fragColor = vec4(safeColor(col), 1.0);
}
