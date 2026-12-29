// Scene 16: AURORA BOREALIS — Arctic Fjord & Volumetric Dancing Northern Lights
// Mirror-still glacial lake reflecting multi-layered emerald-magenta-cyan aurora curtains,
// snow-capped alpine mountains, starry polar zenith, & gentle drifting frost!

out vec4 fragColor;

float mountainH(vec2 p) {
  float ridge = abs(p.x) * 0.24 - 1.2;
  float n = fbm2(p * 0.11) * 4.8 + fbm2(p * 0.28) * 1.6;
  return max(-0.2, ridge + n * smoothstep(3.5, 16.0, abs(p.x)) * 0.92 + smoothstep(22.0, 62.0, -p.y) * n * 0.75);
}

vec3 evalAurora(vec3 ro, vec3 rd, float t, float intensity, float curtainSpeed) {
  if (rd.y < 0.015) return vec3(0.0);
  vec3 acc = vec3(0.0);
  vec3 cGreen = mix(vec3(0.08, 1.18, 0.56), vec3(0.18, 1.05, 0.98), fract(u_seed * 0.37));
  vec3 cViolet = mix(vec3(0.78, 0.18, 1.12), vec3(1.12, 0.28, 0.62), fract(u_seed * 0.61));

  // 14 volumetric ribbon slices floating high across the polar sky
  for (int i = 0; i < 14; i++) {
    float fi = float(i) / 13.0;
    float planeH = mix(3.2, 11.5, fi);
    float s = planeH / max(rd.y, 0.04);
    if (s > 95.0) continue;
    vec3 p = ro + rd * s;

    // Sweeping sinuous curtain ribbon equations
    float wave1 = sin(p.x * 0.14 + t * 0.35 * curtainSpeed + fi * 0.55) * 3.8 + sin(p.z * 0.08 - t * 0.22 * curtainSpeed) * 2.4;
    float ribbonDist1 = abs(p.z + 24.0 - wave1);
    float ribbonDist2 = abs(p.z + 42.0 + sin(p.x * 0.11 - t * 0.28 * curtainSpeed) * 6.5);

    float ray = 0.45 + 0.55 * noise2(vec2(p.x * 0.52 + t * 0.18 * curtainSpeed, fi * 1.6));
    float d1 = exp(-ribbonDist1 * 0.38) * ray;
    float d2 = exp(-ribbonDist2 * 0.32) * (0.55 + 0.45 * noise2(vec2(p.x * 0.4 - t * 0.15, fi * 2.2)));

    // Lower curtain rim glows vivid emerald green; upper altitudes transition into magenta/violet!
    vec3 col = mix(cGreen, cViolet, smoothstep(0.18, 0.88, fi));
    float vFade = smoothstep(0.0, 0.18, fi) * smoothstep(1.0, 0.32, fi);
    acc += col * (d1 + d2 * 0.72) * vFade * smoothstep(0.015, 0.18, rd.y) * exp(-s * 0.012) * 0.19 * intensity;
  }
  return acc;
}

vec3 polarSky(vec3 ro, vec3 rd, float t, float intensity, float speed) {
  vec3 d = normalize(rd + vec3(1e-6));
  vec3 zenith = vec3(0.006, 0.012, 0.032);
  vec3 hor = vec3(0.018, 0.042, 0.068);
  vec3 col = mix(hor, zenith, pow(max(d.y, 0.0), 0.55));
  col += deepSpaceSky(d, u_seed + 0.73) * smoothstep(0.04, 0.45, d.y) * 0.65;
  col += evalAurora(ro, d, t, intensity, speed);
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  float t = u_worldTime;
  float intensity = mix(0.55, 1.65, u_paramA);
  float speed = mix(0.35, 1.6, u_paramB);
  float ripple = mix(0.0, 0.028, u_paramC);

  vec3 ro = vec3(u_camPos.x * 0.32, max(1.45 + u_camPos.y * 0.25, 0.65), 2.5 + u_camPos.z * 0.25);
  vec3 rd = getCameraRay(ndc);
  vec3 col = polarSky(ro, rd, t, intensity, speed);

  // Mirror-still glacial lake plane at y = 0 reflecting sky, mountains, & aurora curtains!
  if (rd.y < -0.002) {
    float wt = -ro.y / rd.y;
    vec3 wp = ro + rd * wt;
    float rip = (noise2(wp.xz * 1.4 + vec2(t * 0.32, -t * 0.18)) - 0.5) * ripple;
    float rip2 = (noise2(wp.xz * 2.8 - vec2(t * 0.2, t * 0.24)) - 0.5) * ripple * 0.55;
    vec3 wn = normalize(vec3(rip, 1.0, rip2));
    vec3 reflRd = reflect(rd, wn);
    reflRd.y = max(reflRd.y, 0.005);
    float fres = 0.22 + 0.78 * pow(1.0 - max(dot(wn, -rd), 0.0), 3.6);
    vec3 refl = polarSky(wp, reflRd, t, intensity, speed);
    // Check silhouette of reflected alpine peaks
    float mHit = 0.0;
    for (int i = 0; i < 16; i++) {
      float s = 4.0 + float(i) * 3.8;
      vec3 mp = wp + reflRd * s;
      if (mp.y < mountainH(mp.xz)) { mHit = 1.0; break; }
    }
    vec3 darkWater = vec3(0.004, 0.012, 0.024);
    col = mix(darkWater, mix(refl, vec3(0.01, 0.022, 0.036), mHit * 0.85), fres);
    // Subtle shimmering icy shore mist
    col = mix(col, vec3(0.025, 0.068, 0.088), (1.0 - exp(-wt * 0.016)) * 0.55);
  } else {
    // Raymarch jagged snow-capped alpine fjord peaks framing the glowing aurora!
    int steps = (u_quality == 0) ? 28 : 42;
    float s = 4.0;
    bool hit = false;
    vec3 p = ro;
    for (int i = 0; i < 44; i++) {
      if (i >= steps) break;
      p = ro + rd * s;
      float h = mountainH(p.xz);
      if (p.y < h) { hit = true; break; }
      s += max((p.y - h) * 0.65, 0.85 + s * 0.04);
      if (s > 78.0) break;
    }
    if (hit) {
      float e = 0.45;
      float h0 = mountainH(p.xz);
      vec3 n = normalize(vec3(h0 - mountainH(p.xz + vec2(e, 0.0)), e * 1.4, h0 - mountainH(p.xz + vec2(0.0, e))));
      float snow = smoothstep(0.55, 0.82, n.y) * smoothstep(0.8, 3.2, p.y);
      // Mountains softly lit from above by glowing emerald aurora!
      vec3 rock = mix(vec3(0.022, 0.030, 0.048), vec3(0.18, 0.34, 0.32), snow * 0.72);
      col = rock * (0.35 + max(n.y, 0.0) * 0.95) * intensity;
      col = mix(col, vec3(0.02, 0.055, 0.075), 1.0 - exp(-s * 0.018));
    }
  }

  fragColor = vec4(safeColor(col), 1.0);
}
