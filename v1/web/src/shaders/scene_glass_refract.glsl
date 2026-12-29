// Scene 19: PRISM MONOLITH — v10 Photorealism Edition
// True studio-lit RGB dispersion glass torus + core floating over a dark obsidian mirror floor
// reflecting both sky softboxes AND glowing rainbow caustic rings!

out vec4 fragColor;

float mapPrismScene(vec3 p, float t, out float matId) {
  float dFloor = p.y + 2.4;
  vec3 q = p - vec3(0.0, 0.35 + sin(t * 0.65) * 0.22, 0.0);
  q.xz = rot2(t * 0.32) * q.xz;
  q.xy = rot2(t * 0.20 + 0.45) * q.xy;
  float dTorus = sdTorus(q, vec2(1.95, 0.46));
  float dCore = length(q) - 0.86;
  float dGlass = smin(dTorus, dCore, 0.14);
  if (dGlass < dFloor) { matId = 1.0; return dGlass; }
  matId = 0.0;
  return dFloor;
}

vec3 prismEnv(vec3 rd, float t) {
  vec3 d = normalize(rd + vec3(1e-6));
  // Moody obsidian luxury studio backdrop with razor-sharp linear softboxes (Octane/Redshift look!)
  vec3 col = mix(vec3(0.008, 0.011, 0.026), vec3(0.002, 0.003, 0.009), smoothstep(-0.1, 0.8, d.y));
  col += envReflection(d, vec3(1.55, 0.72, 0.32), vec3(0.24, 0.88, 1.48)) * 0.48;
  float strip = smoothstep(0.96, 0.992, sin(d.x * 5.2 + d.y * 4.0 + t * 0.22));
  col += vec3(0.85, 0.38, 1.25) * strip * smoothstep(0.05, 0.65, d.y) * 0.26;
  col += deepSpaceSky(d, u_seed + 0.39) * 0.42;
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;
  float disp = mix(0.025, 0.14, u_paramA);
  float glow = mix(0.55, 1.55, u_paramB);

  vec3 col = prismEnv(rd, t);
  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 78;
  float dist = 0.0, matId = 0.0;
  bool hit = false;
  vec3 p = ro;
  for (int i = 0; i < 82; i++) {
    if (i >= steps) break;
    p = ro + rd * dist;
    float d = mapPrismScene(p, t, matId);
    if (d < 0.004 * (1.0 + dist * 0.04)) { hit = true; break; }
    dist += max(d * 0.86, 0.018);
    if (dist > 32.0) break;
  }

  if (hit) {
    float dum, e = 0.009;
    float d0 = mapPrismScene(p, t, dum);
    vec3 n = normalize(vec3(
      mapPrismScene(p + vec3(e,0.0,0.0), t, dum) - d0,
      mapPrismScene(p + vec3(0.0,e,0.0), t, dum) - d0,
      mapPrismScene(p + vec3(0.0,0.0,e), t, dum) - d0
    ) + vec3(1e-6));

    float ndv = max(dot(n, -rd), 0.0);
    float fres = 0.06 + 0.94 * pow(1.0 - ndv, 3.6);

    if (matId > 0.5) {
      vec3 refl = prismEnv(reflect(rd, n), t);
      vec3 rr = prismEnv(refract(rd, n, 0.65 - disp), t);
      vec3 rg = prismEnv(refract(rd, n, 0.65), t);
      vec3 rb = prismEnv(refract(rd, n, 0.65 + disp), t);
      // Beer-Lambert optical glass absorption (richer thick aquamarine body, crystal-clear thin rims!)
      vec3 absorb = exp(-vec3(0.18, 0.05, 0.02) * (1.2 + 2.2 * ndv));
      vec3 refr = vec3(rr.r, rg.g, rb.b) * absorb;
      // Physical dielectric Schlick Fresnel (F0 = 0.04 glass!)
      float glassF = 0.04 + 0.96 * pow(max(1.0 - ndv, 0.0), 5.0);
      vec3 irid = palette(fres * 1.55 + p.y * 0.28 + t * 0.08, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));
      vec3 specKey = pbrDirect(n, -rd, normalize(vec3(0.72, 0.62, 0.35)), vec3(3.4, 3.1, 2.8), vec3(0.04), 0.0, 0.055);
      vec3 specFill = pbrDirect(n, -rd, normalize(vec3(-0.75, 0.42, -0.45)), vec3(0.9, 1.5, 2.4), vec3(0.04), 0.0, 0.09);
      col = mix(refr, refl * 1.18, clamp(glassF * 1.35, 0.0, 1.0)) + irid * pow(max(1.0 - ndv, 0.0), 3.6) * 0.42 * glow + specKey + specFill;
    } else {
      // Lit honed Nero Marquina black-and-gold veined marble mirror floor!
      float warp = fbm2(p.xz * 0.55);
      float vein = pow(max(1.0 - abs(sin((p.x * 0.85 + p.z * 0.55) * 2.0 + warp * 5.2)), 0.0), 10.0);
      float fineVein = pow(max(1.0 - abs(sin((p.x * -1.1 + p.z * 1.4) * 3.4 + warp * 6.5)), 0.0), 16.0);
      float goldVein = clamp(vein + fineVein * 0.55, 0.0, 1.0);
      float grain = noise2(p.xz * 6.2);
      vec3 marble = mix(vec3(0.012, 0.014, 0.022), vec3(0.88, 0.68, 0.36), goldVein * 0.85);
      vec3 rDir = reflect(rd, normalize(n + vec3((grain - 0.5) * 0.008, 0.0, (grain - 0.5) * 0.008)));
      vec3 refl = prismEnv(rDir, t);
      // Real 1-bounce raymarched reflection of the floating chromatic glass torus in the marble floor!
      float rDist = 0.08;
      for (int k = 0; k < 22; k++) {
        float dm;
        vec3 rp = p + n * 0.05 + rDir * rDist;
        float rdHit = mapPrismScene(rp, t, dm);
        if (dm > 0.5 && rdHit < 0.03) {
          vec3 irR = palette(rp.y * 0.4 + rDist * 0.12 + t * 0.08, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));
          refl = mix(refl, irR * 1.15 + vec3(0.28, 0.42, 0.58), 0.78);
          break;
        }
        rDist += max(rdHit * 0.88, 0.08);
        if (rDist > 10.0) break;
      }
      float rr = length(p.xz);
      float rip = 0.5 + 0.5 * sin(rr * 6.5 - t * 2.2 + warp * 3.5);
      float caust = exp(-pow(abs(rr - 2.15), 1.55) * 0.95) * (0.35 + 0.65 * rip);
      float innerC = exp(-rr * 1.15) * (0.28 + 0.38 * rip);
      vec3 cCol = palette(rr * 0.28 - t * 0.12 + warp * 0.15, vec3(0.6), vec3(0.45), vec3(1.0), vec3(0.0, 0.33, 0.67));
      // Soft contact shadow directly under floating monolith
      float sh = smoothstep(0.35, 2.35, rr);
      vec3 keyL = normalize(vec3(0.65, 0.68, 0.35));
      col = pbrDirect(n, -rd, keyL, vec3(1.85, 1.65, 1.38) * mix(0.28, 1.0, sh), marble, mix(0.04, 0.65, goldVein), mix(0.10, 0.34, goldVein));
      col += pbrIBL(n, -rd, marble * mix(0.30, 1.0, sh), mix(0.06, 0.6, goldVein), mix(0.09, 0.28, goldVein), refl * 0.78, vec3(0.09, 0.10, 0.14), mix(0.42, 1.0, sh));
      col += cCol * (caust + innerC) * 0.58 * glow;
    }
    col = mix(col, prismEnv(rd, t), 1.0 - exp(-dist * 0.028));
  }

  fragColor = vec4(safeColor(col), 1.0);
}
