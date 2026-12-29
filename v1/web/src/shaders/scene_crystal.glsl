// Scene 13: CRYSTALLINE — v11 Bulletproof Translucent Amethyst & Sapphire Geode
// Zero NaN, zero TDR! Fast polar-folded twin rings of faceted quartz spires, glowing core
// octahedron prism, & wet obsidian mirror cavern floor reflecting ambient crystal light.

out vec4 fragColor;

float sdHexSpire(vec3 p, float h, float r) {
  float lenXZ = length(p.xz);
  float ang = (lenXZ > 1e-4) ? atan(p.z, p.x) : 0.0;
  float sector = TAU / 6.0;
  float hex = cos(floor(0.5 + ang / sector) * sector - ang) * lenXZ;
  float taper = clamp((h - p.y) / max(h * 0.34, 0.12), 0.0, 1.0);
  return max(hex - r * mix(0.02, 1.0, taper), max(-p.y, p.y - h)) - 0.018;
}

vec2 mapGeode(vec3 p, float t, float spireScale) {
  vec2 res = vec2(p.y + 2.55, 0.0);

  // Floating rotating core octahedron prism
  vec3 coreC = vec3(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);
  vec3 q = p - coreC;
  q.xz = rot2(t * 0.48) * q.xz;
  q.xy = rot2(t * 0.28 + 0.35) * q.xy;
  vec3 aq = abs(q);
  float dOcta = (aq.x + aq.y + aq.z - 1.08) * 0.577;
  if (dOcta < res.x) res = vec2(dOcta, 2.0);

  // Primary polar-folded ring of 6 tall inward-tilted quartz spires
  float rXZ = length(p.xz);
  float ang = (rXZ > 1e-4) ? atan(p.z, p.x) : 0.0;
  float sec6 = TAU / 6.0;
  float id6 = floor(ang / sec6 + 0.5);
  float a6 = ang - id6 * sec6;
  vec3 sp1 = vec3(cos(a6) * rXZ - 2.95, p.y + 2.55, sin(a6) * rXZ);
  sp1.xy = rot2(-0.26) * sp1.xy;
  float h1 = (3.85 + 0.85 * sin(id6 * 2.1 + u_seed)) * spireScale;
  float d1 = sdHexSpire(sp1, h1, 0.58);
  if (d1 < res.x) res = vec2(d1, 1.0 + 0.5 * step(0.5, fract(abs(id6) * 0.5)));

  // Secondary lower outer crown of 6 smaller rose/sapphire crystal shards (offset 30 deg)
  float ang2 = ang + sec6 * 0.5;
  float id2 = floor(ang2 / sec6 + 0.5);
  float a2 = ang2 - id2 * sec6;
  vec3 sp2 = vec3(cos(a2) * rXZ - 4.35, p.y + 2.55, sin(a2) * rXZ);
  sp2.xy = rot2(-0.38) * sp2.xy;
  float h2 = (2.35 + 0.65 * cos(id2 * 1.9 + u_seed * 0.7)) * spireScale;
  float d2 = sdHexSpire(sp2, h2, 0.44);
  if (d2 < res.x) res = vec2(d2, 1.5 - 0.5 * step(0.5, fract(abs(id2) * 0.5)));

  return res;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;
  float spireScale = mix(0.76, 1.24, u_paramA);
  float glowAmt = mix(0.58, 1.52, u_paramB);
  float irid = mix(0.25, 1.25, u_paramC);

  vec3 cAmethyst = mix(vec3(0.76, 0.24, 1.42), vec3(0.24, 0.94, 1.28), fract(u_seed * 0.41));
  vec3 cSapphire = mix(vec3(0.16, 0.72, 1.48), vec3(1.24, 0.30, 0.78), fract(u_seed * 0.63));
  vec3 corePos = vec3(0.0, 0.72 + sin(t * 0.85) * 0.24, 0.0);

  vec3 bg = mix(vec3(0.014, 0.008, 0.032), vec3(0.003, 0.005, 0.016), smoothstep(-0.2, 0.7, rd.y));
  bg += deepSpaceSky(rd, u_seed + 0.33) * 0.48;

  int maxSteps = (u_quality == 0) ? 44 : (u_quality == 1) ? 58 : 72;
  float dist = 0.0;
  float matId = 0.0;
  bool hit = false;
  vec3 p = ro;
  vec3 glow = vec3(0.0);

  for (int i = 0; i < 72; i++) {
    if (i >= maxSteps) break;
    p = ro + rd * dist;
    vec2 m = mapGeode(p, t, spireScale);
    float dCore = length(p - corePos);
    glow += mix(cAmethyst, cSapphire, 0.5 + 0.5 * sin(t * 0.9)) * exp(-dCore * 1.55) * 0.026 * glowAmt;
    if (m.x < 0.014 * (1.0 + dist * 0.04)) {
      hit = true;
      matId = m.y;
      break;
    }
    dist += max(m.x * 0.78, 0.035);
    if (dist > 28.0) break;
  }

  vec3 col = bg;
  if (hit) {
    float e = 0.018;
    float d0 = mapGeode(p, t, spireScale).x;
    vec3 n = normalize(vec3(
      mapGeode(p + vec3(e, 0.0, 0.0), t, spireScale).x - d0,
      mapGeode(p + vec3(0.0, e, 0.0), t, spireScale).x - d0,
      mapGeode(p + vec3(0.0, 0.0, e), t, spireScale).x - d0
    ) + vec3(1e-6));

    // 4-tap hemispheric ambient occlusion grounds crystal bases realistically!
    float ao = 0.0, wAO = 1.0;
    for (int j = 1; j <= 4; j++) {
      float h = 0.10 * float(j);
      ao += (h - mapGeode(p + n * h, t, spireScale).x) * wAO;
      wAO *= 0.62;
    }
    ao = clamp(1.0 - ao * 1.45, 0.18, 1.0);

    vec3 toCore = corePos - p;
    float d2Core = max(dot(toCore, toCore), 0.5);
    vec3 lCore = normalize(toCore + vec3(1e-6));
    vec3 lKey = normalize(vec3(0.65, 0.72, 0.38));
    float ndv = clamp(dot(n, -rd), 0.0, 1.0);
    float fres = pow(max(1.0 - ndv, 0.0), 3.0);
    vec3 reflDir = reflect(rd, n);
    vec3 env = envReflection(reflDir, cAmethyst, cSapphire);

    if (matId > 1.8) {
      vec3 irCol = palette(fres * 1.3 + t * 0.25, vec3(0.55), vec3(0.45), vec3(1.0), vec3(0.65, 0.35, 0.08));
      col = mix(cSapphire, vec3(1.42, 1.32, 1.58), 0.35 + fres * 0.55) * (0.52 + 1.18 * fres) * glowAmt;
      col += pbrDirect(n, -rd, lKey, vec3(2.8, 2.6, 3.0), cSapphire, 0.2, 0.06) + env * 0.55 + irCol * fres * irid * 0.42;
    } else if (matId > 0.5) {
      // Razor-clear faceted jewel quartz (deep saturated amethyst/sapphire, zero blotchy mottling!)
      vec3 baseC = (matId < 1.25) ? cAmethyst * 0.72 : cSapphire * 0.72;
      float growth = 0.82 + 0.18 * sin(p.y * 18.0 + dot(p.xz, vec2(1.4, -0.9)));
      float inner = pow(clamp(1.0 - smoothstep(-2.4, 2.2, p.y) * 0.68, 0.0, 1.0), 1.6);
      float edgeGlow = pow(max(1.0 - ndv, 0.0), 4.0);
      col = pbrDirect(n, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (9.5 / d2Core) * glowAmt, baseC * growth, 0.14, 0.045) * ao;
      col += pbrDirect(n, -rd, lKey, vec3(2.2, 2.1, 2.5), baseC, 0.14, 0.045) * ao;
      col += pbrIBL(n, -rd, baseC, 0.22, 0.04, env * 1.15, baseC * 0.16 * inner, ao);
      col += baseC * (edgeGlow * 1.25 + inner * 0.26) * glowAmt * ao;
    } else {
      // REAL 1-bounce raymarched obsidian mirror pool reflecting the actual crystal spires & core!
      float rr = length(p.xz);
      float micro = noise2(p.xz * 7.5);
      vec3 fn = normalize(n + vec3((micro - 0.5) * 0.014, 0.0, (micro - 0.5) * 0.014));
      vec3 rDir = reflect(rd, fn);
      vec3 rCol = envReflection(rDir, cAmethyst, cSapphire) * 0.35;
      float rDist = 0.06;
      for (int k = 0; k < 24; k++) {
        vec3 rp = p + fn * 0.04 + rDir * rDist;
        vec2 rm = mapGeode(rp, t, spireScale);
        if (rm.x < 0.025) {
          vec3 rc = (rm.y > 1.8) ? vec3(1.38, 1.25, 1.55) * 1.4
                  : (rm.y < 1.25) ? cAmethyst * 0.92 : cSapphire * 0.92;
          rCol = rc * exp(-rDist * 0.14);
          break;
        }
        rDist += max(rm.x * 0.85, 0.07);
        if (rDist > 12.0) break;
      }
      float halo = exp(-rr * 0.48) * 0.48;
      vec3 basalt = vec3(0.008, 0.008, 0.016);
      float poolF = 0.22 + 0.72 * pow(max(1.0 - ndv, 0.0), 2.4);
      col = pbrDirect(fn, -rd, lCore, mix(cAmethyst, cSapphire, 0.5) * (6.2 / d2Core) * glowAmt, basalt, 0.08, 0.075) * ao;
      col += mix(basalt, rCol, poolF * ao) + mix(cAmethyst, cSapphire, 0.5) * halo * glowAmt * 0.22 * ao;
    }
    col = mix(col, bg, 1.0 - exp(-dist * 0.042));
  }

  fragColor = vec4(safeColor(col + glow), 1.0);
}
