// Scene 14: EXOTERRAIN — Alien Sunset Canyon Flyover & Towering Crescent Moon
// Multi-octave ridged desert mesas (Dune meets Mars!), golden Rayleigh/Mie atmospheric haze,
// distant sculpted alien obelisks, & colossal cratered crescent moon rising above the valley!

out vec4 fragColor;

float terrainH(vec2 p, float rugged) {
  float valley = smoothstep(2.2, 13.5, abs(p.x - sin(p.y * 0.085) * 3.6));
  float ridge = 0.0;
  float amp = 2.45 * rugged;
  float freq = 0.135;
  vec2 q = p;
  mat2 m = mat2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 4; i++) {
    float n = 1.0 - abs(noise2(q * freq) * 2.0 - 1.0);
    ridge += amp * n * n;
    q = m * q * 1.92;
    amp *= 0.36;
  }
  // Gentle sedimentary sandstone stratification (zero steep overhang slicing!)
  float strata = sin(ridge * 4.2) * 0.045;
  return ((ridge + strata) * (0.28 + 0.86 * valley)) - 2.6;
}

// Fast 8-tap directional soft sun shadow across canyon ridges
float terrainShadow(vec3 p, vec3 sunDir, float rugged) {
  float sh = 1.0;
  float t = 0.35;
  for (int i = 0; i < 8; i++) {
    vec3 sp = p + sunDir * t;
    float h = sp.y - terrainH(sp.xz, rugged);
    if (h < 0.0) return 0.14;
    sh = min(sh, 3.8 * h / max(t, 0.25));
    t += 0.55 + t * 0.26;
  }
  return clamp(sh, 0.14, 1.0);
}

vec3 exoSky(vec3 rd, vec3 sunDir) {
  vec3 d = normalize(rd + vec3(1e-6));
  float elev = max(d.y, 0.0);
  vec3 zenith = mix(vec3(0.028, 0.042, 0.125), vec3(0.055, 0.025, 0.095), fract(u_seed * 0.37));
  vec3 mid = vec3(0.32, 0.15, 0.16);
  vec3 hor = mix(vec3(0.95, 0.42, 0.18), vec3(0.88, 0.56, 0.24), fract(u_seed * 0.61));
  vec3 sky = mix(hor, mid, smoothstep(0.0, 0.22, elev));
  sky = mix(sky, zenith, smoothstep(0.18, 0.68, elev));

  float sd = max(dot(d, sunDir), 0.0);
  sky += vec3(1.15, 0.62, 0.24) * pow(sd, 14.0) * 0.28;
  sky += vec3(2.2, 1.55, 0.95) * smoothstep(0.9988, 0.9996, sd) * 1.4;

  // Sculpted crescent moon clearly framed to the right of the HUD brand badge!
  vec3 mDir = normalize(vec3(-0.20, 0.19, -1.0));
  vec3 mPos = mDir * 14.0;
  float mR = 1.92;
  float b = dot(mPos, d);
  float disc = b * b - (dot(mPos, mPos) - mR * mR);
  if (disc > 0.0 && b > 0.0 && d.y > 0.02) {
    float mh = b - sqrt(disc);
    vec3 mn = normalize(d * mh - mPos);
    vec3 moonC = craterMoon(mn, normalize(vec3(0.92, 0.16, 0.28)), vec3(1.16, 0.92, 0.70), vec3(0.032, 0.028, 0.062), 6.2);
    // Subtle sunlit atmospheric halo around moon crescent edge
    float edgeSoft = smoothstep(0.0, 0.12, disc / (mR * mR));
    sky = mix(sky, moonC, smoothstep(0.02, 0.09, d.y) * 0.96 * edgeSoft);
  }

  // Subtle high-altitude dust cirrus streaks
  if (d.y > 0.04) {
    vec2 cuv = d.xz * (2.2 / d.y) * 0.22 + vec2(u_worldTime * 0.015, 0.0);
    float cirrus = smoothstep(0.54, 0.88, fbm2(cuv));
    sky = mix(sky, mix(hor, vec3(1.0, 0.78, 0.55), 0.35), cirrus * 0.32 * smoothstep(0.04, 0.25, d.y));
  }
  return sky;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  float t = u_worldTime;
  float rugged = mix(0.62, 1.38, u_paramA);
  float sunElev = mix(0.08, 0.34, u_paramB);
  float fogAmt = mix(0.014, 0.042, u_paramC);

  // Smooth gliding canyon flight path
  vec3 ro = vec3(sin(t * 0.22) * 2.2 + u_camPos.x * 0.18, max(2.2 + u_camPos.y * 0.25, 0.8), -t * 2.8);
  vec3 baseFwd = normalize(vec3(u_camFwd.x * 0.65, u_camFwd.y * 0.55 - 0.04, -max(abs(u_camFwd.z), 0.55)));
  vec3 right = normalize(cross(baseFwd, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(right, baseFwd);
  float aspect = u_res.x / max(u_res.y, 1.0);
  float tanHalf = tan(radians(u_fov) * 0.5);
  vec3 rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

  vec3 sunDir = normalize(vec3(0.26, sunElev, -1.0));
  vec3 sky = exoSky(rd, sunDir);
  vec3 col = sky;

  int steps = (u_quality == 0) ? 50 : (u_quality == 1) ? 68 : (u_quality == 2) ? 86 : 104;
  float dist = 0.4;
  float maxD = 62.0;
  bool hit = false;
  vec3 p = ro;
  float prevD = 0.4;

  for (int i = 0; i < 128; i++) {
    if (i >= steps) break;
    p = ro + rd * dist;
    float h = terrainH(p.xz, rugged);
    float diff = p.y - h;
    if (diff < 0.012 * (1.0 + dist * 0.02)) { hit = true; break; }
    prevD = dist;
    dist += max(diff * 0.24, 0.05 + dist * 0.012);
    if (dist > maxD) break;
  }

  // Binary-search root refinement eliminates EVERY floating horizon ridge speck!
  if (hit) {
    float lo = prevD, hi = dist;
    for (int j = 0; j < 5; j++) {
      float mid = 0.5 * (lo + hi);
      vec3 mp = ro + rd * mid;
      if (mp.y - terrainH(mp.xz, rugged) > 0.0) lo = mid;
      else hi = mid;
    }
    dist = 0.5 * (lo + hi);
    p = ro + rd * dist;
  }

  if (hit) {
    float e = 0.10 + dist * 0.008;
    float h0 = terrainH(p.xz, rugged);
    float hx = terrainH(p.xz + vec2(e, 0.0), rugged);
    float hz = terrainH(p.xz + vec2(0.0, e), rugged);
    vec3 n = normalize(vec3(h0 - hx, e * 1.15, h0 - hz));
    // Subtle sandstone micro-grain normal relief
    float grain = (noise2(p.xz * 6.5) - 0.5) * 0.08;
    n = normalize(n + vec3(grain, 0.0, -grain));

    float sunSh = terrainShadow(p + n * 0.12, sunDir, rugged);
    float strata = 0.5 + 0.5 * sin(p.y * 5.6 + fbm2(p.xz * 0.45) * 3.0);
    vec3 rockDark = vec3(0.11, 0.038, 0.026);
    vec3 rockWarm = vec3(0.56, 0.21, 0.095);
    vec3 sand = vec3(0.84, 0.49, 0.22);
    vec3 albedo = mix(rockDark, mix(rockWarm, sand, smoothstep(0.62, 0.92, n.y)), strata * 0.68 + 0.32);

    // Real GGX PBR desert sandstone lit by low golden sun + cool violet twilight sky bounce!
    vec3 direct = pbrDirect(n, -rd, sunDir, vec3(1.85, 0.94, 0.46) * sunSh, albedo, 0.0, 0.86);
    vec3 skyAmb = albedo * vec3(0.10, 0.12, 0.28) * (0.45 + 0.55 * max(n.y, 0.0));
    float rim = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6) * pow(max(dot(rd, sunDir), 0.0), 2.8) * sunSh;
    vec3 lit = direct + skyAmb + vec3(1.35, 0.62, 0.20) * rim * 0.42;

    float fog = clamp(max(1.0 - exp(-dist * fogAmt), smoothstep(maxD * 0.62, maxD, dist)), 0.0, 1.0);
    float mie = pow(max(dot(rd, sunDir), 0.0), 6.0);
    vec3 hazeCol = mix(vec3(0.58, 0.24, 0.14), vec3(1.05, 0.58, 0.24), mie) * 0.56;
    col = mix(lit, mix(hazeCol, sky, 0.48), fog);
  }

  fragColor = vec4(safeColor(col), 1.0);
}
