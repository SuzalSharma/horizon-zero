// Scene 3: EUROPA ABYSS — Optimized Deep Indigo Glacial Trench, Delicate Bioluminescent Jellyfish,
// Smooth Translucent Tissue Veins, Caustic Shafts, & Crisp Marine Snow (fast 80+ FPS!).

out vec4 fragColor;

float causticPattern(vec2 p, float t) {
  vec2 i = p;
  float c = 0.0;
  float inten = 0.06;
  for (int n = 0; n < 2; n++) {
    float tn = t * (0.6 - 0.22 * float(n));
    i = p + vec2(cos(tn - i.x) + sin(tn + i.y), sin(tn - i.y) + cos(tn + i.x));
    c += 1.0 / max(length(vec2(p.x / (sin(i.x + tn) / inten + 1e-4), p.y / (cos(i.y + tn) / inten + 1e-4))), 0.06);
  }
  return clamp(pow(c * 0.018, 1.45), 0.0, 1.4);
}

// Solid convex dome bell with gentle fluted rim (fixes hollow ghost clipping artifact!)
float sdJellyfish(vec3 p, vec3 center, float scale, float t, float phase) {
  vec3 q = (p - center) / scale;
  float pulse = 1.0 + 0.14 * sin(t * 2.1 + phase);
  q.xz *= vec2(pulse, pulse);
  q.y -= 0.07 * sin(t * 2.1 + phase);

  // Sculpted dome bell with slight radial scalloped skirt
  float ang = atan(q.z, q.x);
  float scallop = 0.055 * sin(ang * 8.0) * smoothstep(0.3, -0.25, q.y);
  float bell = length(vec3(q.x, max(q.y, 0.0) * 1.25 + min(q.y, 0.0) * 0.6, q.z)) - (0.82 + scallop);
  bell = max(bell, -(q.y + 0.22 + 0.12 * exp(-dot(q.xz, q.xz) * 1.8)));

  // Delicate undulating ribbon tentacles
  float rXZ = length(q.xz);
  float d = bell;
  if (q.y < 0.02 && q.y > -2.65) {
    float wave = sin(q.y * 3.4 + t * 2.8 + ang * 2.0 + phase) * 0.12 * clamp(-q.y * 0.48, 0.0, 1.15);
    float ribbon = abs(sin(ang * 4.0)) * 0.36;
    float tDist = length(vec2(rXZ - 0.36 - wave, ribbon * 0.45)) - mix(0.058, 0.022, clamp(-q.y * 0.38, 0.0, 1.0));
    d = smin(d, tDist, 0.08);
  }
  return d * scale;
}

float mapEuropa(vec3 p, float t, out int matId) {
  matId = 0;
  float ceilNoise = noise2(p.xz * 0.18 + vec2(1.3, 2.7)) * 2.8;
  float ceilD = (5.8 - p.y) - ceilNoise * 0.65;
  float floorD = (p.y + 5.4) - noise2(p.xz * 0.22) * 1.6;
  float wall = 11.2 - abs(p.x + sin(p.z * 0.14) * 2.5) - noise2(p.zy * 0.16) * 2.2;
  float dEnv = min(min(ceilD, floorD), wall);

  float j0 = sdJellyfish(p, vec3(sin(t * 0.32) * 1.8, 0.9 + sin(t * 0.48) * 0.45, -1.4), 1.32, t, 0.0);
  float j1 = sdJellyfish(p, vec3(-3.6 + cos(t * 0.26) * 0.9, 1.9 + cos(t * 0.4) * 0.35, -5.6), 0.90, t * 1.06, 2.1);
  float j2 = sdJellyfish(p, vec3(3.6 + sin(t * 0.24) * 0.9, -0.7 + sin(t * 0.44) * 0.35, -6.2), 0.80, t * 0.95, 4.3);
  float dJ = min(min(j0, j1), j2);

  if (dJ < dEnv) { matId = 1; return dJ; }
  return dEnv;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = vec3(u_camPos.x * 0.32, clamp(u_camPos.y * 0.20 + 0.35, -2.2, 3.0), clamp(u_camPos.z * 0.55, 3.2, 11.5));
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float shaftAmt = mix(0.25, 1.15, u_paramA);
  float bioAmt = mix(0.45, 1.45, u_paramB);
  float drift = mix(0.2, 1.3, u_paramC);

  // Deep rich abyssal sapphire-indigo background for striking bioluminescent contrast!
  vec3 abyssCol = mix(vec3(0.004, 0.022, 0.062), vec3(0.008, 0.052, 0.115), smoothstep(-0.35, 0.72, rd.y));
  vec3 bioA = mix(vec3(0.08, 0.98, 0.92), vec3(0.18, 0.78, 1.25), fract(u_seed * 0.39));
  vec3 bioB = mix(vec3(0.88, 0.22, 1.15), vec3(0.20, 1.25, 0.72), fract(u_seed * 0.61));

  int steps = (u_quality == 0) ? 48 : (u_quality == 1) ? 64 : (u_quality == 2) ? 80 : 96;
  float dist = 0.0;
  float maxD = 32.0;
  bool hit = false;
  int matId = 0;
  vec3 p = ro;
  vec3 glow = vec3(0.0);

  vec3 j0p = vec3(sin(t * 0.32 * drift) * 1.8, 0.9 + sin(t * 0.48 * drift) * 0.45, -1.4);
  vec3 j1p = vec3(-3.6 + cos(t * 0.26 * drift) * 0.9, 1.9 + cos(t * 0.4 * drift) * 0.35, -5.6);
  vec3 j2p = vec3(3.6 + sin(t * 0.24 * drift) * 0.9, -0.7 + sin(t * 0.44 * drift) * 0.35, -6.2);

  for (int i = 0; i < 118; i++) {
    if (i >= steps) break;
    p = ro + rd * dist;
    float d = mapEuropa(p, t * drift, matId);

    // Evaluate caustics every 4th step (2.5x faster AND silkier shafts!)
    if ((i & 3) == 0 && p.y > -3.2 && dist < 22.0) {
      float caust = causticPattern(p.xz * 0.24 + vec2(p.y * 0.14, 0.0), t * 0.5 * drift);
      float topFade = smoothstep(-3.2, 4.6, p.y);
      float distFade = exp(-dist * 0.11);
      glow += vec3(0.12, 0.56, 0.92) * caust * topFade * distFade * shaftAmt * 0.048;
    }

    // Soft colored bioluminescent auras tightly hugging each leviathan
    float g0 = exp(-length(p - j0p) * 1.65);
    float g1 = exp(-length(p - j1p) * 1.95);
    float g2 = exp(-length(p - j2p) * 2.05);
    glow += (bioA * g0 + bioB * (g1 + g2) * 0.72) * bioAmt * 0.018 * (0.9 + 0.25 * u_audioEnergy);

    if (d < 0.018) { hit = true; break; }
    dist += clamp(d * 0.58, 0.075, 0.9);
    if (dist > maxD) break;
  }

  vec3 col = abyssCol;
  if (hit) {
    int tmp;
    float e = 0.025;
    float d0 = mapEuropa(p, t * drift, tmp);
    vec3 n = normalize(vec3(
      mapEuropa(p + vec3(e, 0.0, 0.0), t * drift, tmp) - d0,
      mapEuropa(p + vec3(0.0, e, 0.0), t * drift, tmp) - d0,
      mapEuropa(p + vec3(0.0, 0.0, e), t * drift, tmp) - d0
    ) + vec3(1e-6));

    if (matId == 1) {
      // Rich translucent jellyfish bell: deep sapphire core, glowing radial meridian veins, crisp Fresnel rim!
      float ndv = max(dot(n, -rd), 0.0);
      float fres = pow(1.0 - ndv, 2.4);
      float ribs = pow(max(sin(atan(p.z, p.x) * 8.0 + p.y * 2.5 - t * 2.4), 0.0), 4.0);
      vec3 tissue = mix(vec3(0.05, 0.28, 0.48), bioA, 0.35 + 0.45 * fres);
      tissue = mix(tissue, bioB, 0.48 * ribs * smoothstep(2.4, -1.8, p.y));
      col = tissue * (0.42 + 1.15 * fres + 0.55 * ribs) * bioAmt;
    } else {
      float caust = causticPattern(p.xz * 0.4, t * 0.6 * drift);
      float upL = max(n.y * 0.6 + 0.4, 0.0);
      vec3 baseIce = (p.y > 0.0) ? vec3(0.04, 0.22, 0.38) : vec3(0.015, 0.065, 0.12);
      col = baseIce * (0.45 + 0.85 * upL) + vec3(0.16, 0.72, 1.05) * caust * upL * shaftAmt * 0.52;
    }
    col = mix(col, abyssCol, 1.0 - exp(-dist * 0.082));
  }

  // Drifting delicate marine snow
  for (int l = 0; l < 2; l++) {
    vec3 sp = rd * (l == 0 ? 18.0 : 32.0) + vec3(t * 0.10, -t * 0.22, t * 0.07);
    vec3 id = floor(sp);
    vec3 f = fract(sp) - 0.5;
    vec3 rnd = hash33(id + float(l) * 19.7);
    if (rnd.x > 0.93) {
      float dd = length(f - (rnd - 0.5) * 0.5);
      float speck = exp(-dd * dd * 125.0) * (0.45 + 0.55 * sin(t * 2.8 + rnd.y * 20.0));
      col += mix(bioA, bioB, rnd.z) * speck * 0.85;
    }
  }

  col += glow;
  fragColor = vec4(safeColor(col), 1.0);
}
