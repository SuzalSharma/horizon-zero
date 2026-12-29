// Scene 6: EINSTEIN-ROSEN — Crystal-Clear Traversable Morris-Thorne Wormhole
// Zero center pinwheel artifact! Peer directly through the spherical throat into an emerald-magenta
// alien galaxy featuring a sharp colossal ringed gas giant, framed by a razor Einstein ring.

out vec4 fragColor;

vec3 universeB(vec3 dir, float t) {
  vec3 d = normalize(dir + vec3(1e-6));
  vec3 col = vec3(0.010, 0.006, 0.026);
  float n1 = fbm3Fast(d * 2.6 + vec3(0.0, 0.0, t * 0.025) + u_seed * 1.7);
  float n2 = fbm3Fast(d * 5.8 + vec3(n1 * 1.35));
  vec3 nebA = vec3(0.08, 0.88, 0.78);
  vec3 nebB = vec3(0.95, 0.22, 0.74);
  vec3 nebC = vec3(1.05, 0.54, 0.18);
  col += mix(nebA, nebB, smoothstep(0.28, 0.76, n1)) * pow(n1, 1.85) * 0.68;
  col += nebC * pow(n2, 3.6) * 0.52;

  // Alien bright starfield
  vec3 sp = d * 190.0;
  vec3 id = floor(sp);
  vec3 f = fract(sp) - 0.5;
  vec3 rnd = hash33(id + 88.2);
  if (rnd.x > 0.942) {
    float dd = length(f - (rnd - 0.5) * 0.55);
    col += mix(nebA, vec3(1.2, 1.1, 0.95), rnd.y) * exp(-dd * dd * 130.0) * 2.4;
  }

  // Sharp ringed exoplanet cleanly framed inside the wormhole aperture!
  vec3 pDir = normalize(vec3(-0.02, 0.02, -1.0));
  vec3 pCenter = pDir * 13.5;
  float pR = 2.25;
  float b = dot(pCenter, d);
  float disc = b * b - (dot(pCenter, pCenter) - pR * pR);
  float pHitT = 1e6;
  vec3 pCol = vec3(0.0);
  if (disc > 0.0 && b > 0.0) {
    pHitT = b - sqrt(disc);
    vec3 hit = d * pHitT;
    vec3 n = normalize(hit - pCenter);
    float band = 0.5 + 0.5 * sin(n.y * 16.0 + fbm3Fast(n * 4.2) * 2.8);
    vec3 lDir = normalize(vec3(-0.72, 0.42, 0.55));
    float diff = max(dot(n, lDir), 0.0);
    float rim = pow(max(1.0 - max(dot(n, -d), 0.0), 0.0), 3.2);
    pCol = mix(vec3(0.88, 0.42, 0.18), vec3(0.18, 0.78, 0.92), band) * (0.06 + diff * 1.18);
    pCol += vec3(0.32, 0.92, 1.22) * rim * 0.85;
  }

  vec3 rNorm = normalize(vec3(0.24, 0.93, 0.22));
  float denom = dot(d, rNorm);
  if (abs(denom) > 1e-4) {
    float rt = dot(pCenter, rNorm) / denom;
    if (rt > 0.0 && rt < pHitT) {
      vec3 rp = d * rt - pCenter;
      float rr = length(rp);
      if (rr > 3.7 && rr < 6.8) {
        float bands = 0.5 + 0.5 * sin(rr * 13.0 + fbm3Fast(rp * 0.9) * 2.2);
        float gap = smoothstep(5.0, 5.15, rr) * (1.0 - smoothstep(5.45, 5.6, rr));
        // Real Saturn-style planet shadow cast across the back half of the rings!
        vec3 sunL = normalize(vec3(-0.72, 0.42, 0.55));
        float shadowDist = length(cross(d * rt - pCenter, sunL));
        float inShadow = (dot(d * rt - pCenter, sunL) < 0.0) ? smoothstep(pR * 1.02, pR * 0.88, shadowDist) : 0.0;
        float rAlpha = smoothstep(3.7, 4.1, rr) * smoothstep(6.8, 6.2, rr) * (1.0 - 0.88 * gap) * (0.35 + 0.65 * bands);
        vec3 rCol = mix(vec3(0.95, 0.72, 0.44), vec3(0.32, 0.82, 1.05), bands) * mix(1.05, 0.12, inShadow);
        col = mix(col, rCol, rAlpha * 0.86);
      }
    }
  }
  if (pHitT < 1e5) col = pCol;
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float throatR = mix(1.65, 2.85, u_paramA);
  float shear = mix(0.25, 1.4, u_paramB);
  float transitW = mix(0.45, 1.35, u_paramC);

  float bParam = length(cross(ro, rd));
  float tClosest = -dot(ro, rd);
  bool entersThroat = (tClosest > 0.0 && bParam < throatR);
  float rNorm = bParam / max(throatR, 0.1);

  vec3 col = vec3(0.0);
  float gridGlow = 0.0;

  if (entersThroat) {
    // Smooth spherical fisheye window distortion into Universe B (ZERO center singularity!)
    vec3 closest = ro + rd * tClosest;
    vec3 radial = closest / max(throatR, 0.1);
    vec3 exitDir = normalize(rd + radial * (0.48 * rNorm * rNorm));

    col = universeB(exitDir, t);

    // Subtle iridescent lensing shimmer strictly hugging the inner throat rim (rNorm > 0.74)!
    float rimT = smoothstep(0.74, 1.0, rNorm);
    float swirl = fbm3Fast(radial * 3.8 + vec3(t * 0.32 * shear, -t * 0.24 * shear, 0.0));
    vec3 throatTint = mix(vec3(0.32, 0.82, 1.32), vec3(0.88, 0.36, 1.28), swirl);
    col = mix(col, col * 0.88 + throatTint * (0.45 + 0.65 * swirl) * transitW, rimT * rimT);
  } else {
    float bend = (throatR * throatR) / max(bParam * bParam, 0.12) * 1.25;
    vec3 closest = ro + rd * max(tClosest, 0.0);
    vec3 towardCenter = -normalize(closest + vec3(1e-6));
    vec3 bentDir = normalize(rd + towardCenter * clamp(bend, 0.0, 2.2));

    col = deepSpaceSky(bentDir, u_seed + 0.17) * 0.92;

    // Razor-sharp shimmering Einstein ring separating both universes!
    float ringBand = exp(-pow((rNorm - 1.0) * 24.0, 2.0));
    float halo = exp(-max(rNorm - 1.0, 0.0) * 5.2);
    float arcs = 0.5 + 0.5 * fbm3Fast(normalize(closest + vec3(1e-6)) * 3.2 + vec3(t * 0.2 * shear, 0.0, 0.0));
    vec3 rimCol = mix(vec3(0.45, 0.32, 1.25), vec3(0.22, 0.98, 1.32), arcs);

    col += universeB(reflect(bentDir, towardCenter), t) * ringBand * 0.42;
    col += rimCol * (ringBand * 1.28 * (0.8 + 0.3 * u_audioHigh) + halo * 0.18 * arcs) * transitW;
  }

  if (u_showGrid > 0.01) {
    for (int i = 0; i < 42; i++) {
      float s = 0.5 + float(i) * 0.55;
      vec3 p = ro + rd * s;
      float r = length(p.xz);
      if (r < 14.0 && r > throatR * 0.92) {
        float neckY = -throatR * 1.4 * exp(-max(r - throatR, 0.0) * 0.45) - 0.8;
        float dG = abs(p.y - neckY);
        if (dG < 0.18) {
          float gx = abs(fract(p.x * 0.6 + 0.5) - 0.5);
          float gz = abs(fract(p.z * 0.6 + 0.5) - 0.5);
          float l = smoothstep(0.045, 0.008, min(gx, gz));
          gridGlow += l * smoothstep(0.18, 0.02, dG) * smoothstep(14.0, 5.0, r) * 0.32;
        }
      }
    }
    col += vec3(0.45, 0.72, 1.32) * gridGlow * u_showGrid;
  }

  fragColor = vec4(safeColor(col), 1.0);
}
