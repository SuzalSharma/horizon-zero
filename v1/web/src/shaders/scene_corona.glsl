// Scene 5: SOLARIS PRIME — v10 NASA SDO 4K Extreme-UV Photorealism Edition
// Sharp cellular convection granules, fibrous umbra/penumbra sunspots, deep crimson chromosphere limb,
// & multi-strand twisting magnetic coronal plasma flux loops against deep black space!

out vec4 fragColor;

float solarGranulationHQ(vec3 n, float t) {
  vec3 p = n * 4.8;
  float w1 = fbm3Fast(p * 1.15 + vec3(t * 0.08, -t * 0.06, t * 0.07));
  float w2 = fbm3Fast(p * 2.35 + vec3(w1 * 1.45 + t * 0.07));
  // Sharp convective plasma cell boundaries + ultra-fine chromospheric fibril texture
  float cells = ridgedFbm3(p * 4.8 + vec3(w2 * 1.05, -t * 0.05, 0.0));
  float micro = fbm3Fast(p * 13.5 + vec3(t * 0.09, w1 * 1.6, 0.0));
  float fibrils = 0.5 + 0.5 * sin(micro * 16.0 + w2 * 8.0);
  return clamp(cells * 0.56 + w2 * 0.22 + micro * 0.18 + fibrils * 0.08, 0.0, 1.45);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float flareAmt = mix(0.45, 1.55, u_paramA);
  float granDetail = mix(0.65, 1.5, u_paramB);
  float coronaAmt = mix(0.45, 1.45, u_paramC);

  float starR = 2.40;
  vec3 col = deepSpaceSky(rd, u_seed + 0.67);

  float b = dot(ro, rd);
  float c = dot(ro, ro) - starR * starR;
  float disc = b * b - c;
  float tHit = 1e6;
  bool hit = false;

  if (disc > 0.0) {
    float th = -b - sqrt(disc);
    if (th > 0.0) {
      hit = true;
      tHit = th;
      vec3 p = ro + rd * th;
      vec3 n = normalize(p);
      float ndv = max(dot(n, -rd), 0.0);

      vec3 rn = n;
      rn.xz = rot2(t * 0.055) * rn.xz;

      float gran = solarGranulationHQ(rn, t * 0.85) * granDetail;
      // High-contrast magnetic sunspot umbrae & radiant fibrous penumbra flares
      float spotField = fbm3Fast(rn * 2.5 + vec3(u_seed, t * 0.02, 0.0));
      float umbra = smoothstep(0.65, 0.77, spotField);
      float faculae = smoothstep(0.54, 0.62, spotField) * (1.0 - smoothstep(0.62, 0.70, spotField)) * flareAmt;

      // Rich burnt crimson -> blazing orange -> vivid molten amber-gold (NASA SDO 4K look!)
      float heat = clamp(smoothstep(0.24, 1.02, gran), 0.0, 1.0) * (1.0 - 0.94 * umbra);
      float limb = pow(ndv, 0.82);
      vec3 darkRed = vec3(0.14, 0.010, 0.002);
      vec3 magma = vec3(0.88, 0.19, 0.015);
      vec3 gold = vec3(1.48, 0.66, 0.09);
      vec3 whiteHot = vec3(1.88, 1.24, 0.44);
      vec3 surf = mix(darkRed, magma, smoothstep(0.0, 0.46, heat));
      surf = mix(surf, gold, smoothstep(0.42, 0.86, heat));
      surf = mix(surf, whiteHot, smoothstep(0.84, 1.0, heat) * 0.55);
      surf *= mix(0.24, 1.12, limb);
      surf += vec3(1.55, 0.68, 0.12) * faculae * 0.65;

      // Crisp incandescent crimson-orange chromosphere limb glow
      float rim = pow(max(1.0 - ndv, 0.0), 3.8);
      surf += vec3(1.65, 0.26, 0.03) * rim * 1.28 * (0.9 + 0.18 * u_audioBass);
      col = surf;
    }
  }

  // Smooth zero-stipple coronal halo & silky plasma flux arches tightly bounded to corona shell!
  float cR = starR + 2.15;
  float discC = b * b - (dot(ro, ro) - cR * cR);
  vec3 accum = vec3(0.0);
  if (discC > 0.0) {
    float sqC = sqrt(discC);
    float t0 = max(0.0, -b - sqC);
    float t1 = min(hit ? tHit : 1e6, -b + sqC);
    if (t1 > t0) {
      int steps = (u_quality == 0) ? 28 : (u_quality == 1) ? 38 : 48;
      float dt = (t1 - t0) / float(steps);
      for (int i = 0; i < 48; i++) {
        if (i >= steps) break;
        float dRay = t0 + (float(i) + 0.5) * dt;
        vec3 p = ro + rd * dRay;
        float r = length(p);
        float h = max(r - starR, 0.0);
        vec3 n = p / max(r, 0.01);
        n.xz = rot2(t * 0.05) * n.xz;
        float cn = fbm3Fast(n * 3.8 + vec3(t * 0.14, -t * 0.10, r * 0.7));
        float rayBurst = exp(-h * 2.25) * (0.14 + 0.92 * cn * cn);
        vec3 cCol = mix(vec3(1.32, 0.22, 0.03), vec3(1.42, 0.64, 0.14), exp(-h * 2.4));
        accum += cCol * rayBurst * coronaAmt * dt * 0.20;

        if (h < 1.85) {
          float ang = atan(p.z, p.x) - t * 0.06;
          for (int k = 0; k < 5; k++) {
            float fk = float(k);
            float baseAng = fk * 1.256 + 0.35 + sin(fk * 2.3 + u_seed) * 0.32;
            float dAng = atan(sin(ang - baseAng), cos(ang - baseAng));
            float archH = max(0.0, 1.44 * (1.0 - pow(dAng / 0.48, 2.0)));
            float lat = p.y - sin(fk * 1.9 + u_seed) * 0.78;
            if (archH > 0.02) {
              float tube = length(vec2(h - archH, lat));
              if (tube < 0.28) {
                float flow = 0.62 + 0.38 * sin(dAng * 12.0 - t * 4.5 + fk * 1.7);
                float lum = exp(-tube * tube * 34.0) * flow * flareAmt;
                accum += vec3(1.68, 0.56, 0.10) * lum * dt * 0.92;
              }
            }
          }
        }
      }
    }
  }

  fragColor = vec4(safeColor(col + accum), 1.0);
}
