// Scene 4: MANDELBOX IV — v10 Mirror-Gold & Brushed-Obsidian Architectural Sanctuary
// Real studio envReflection metallic sheen on chamfered Menger pillars & molten gold gimbal rings,
// glowing sapphire heart crystal, & crisp raymarched crevice ambient occlusion!

out vec4 fragColor;

float mapSanctuary(vec3 p, float morph, float twistT, out vec2 matAndCrev) {
  vec3 q = p;
  q.xz = rot2(twistT * 0.12) * q.xz;

  float d = sdBox(q, vec3(1.85)) - 0.04;
  float s = 1.0, crev = 0.0;
  float gapScale = mix(0.28, 0.38, morph);

  for (int i = 0; i < 3; i++) {
    vec3 a = mod(q * s + 1.0, 2.0) - 1.0;
    s *= 3.0;
    vec3 r = abs(1.0 - 3.0 * abs(a));
    float c = (min(max(r.x, r.y), min(max(r.y, r.z), max(r.z, r.x))) - (1.0 + gapScale * 0.45)) / s;
    d = max(d, c);
    crev += smoothstep(0.065, 0.0, abs(c)) * (0.48 / float(i + 1));
  }

  float dCore = length(p) - 0.64;
  float dR1 = sdTorus(p, vec2(2.68, 0.095));
  vec3 p2 = p; p2.xy = rot2(0.82 + twistT * 0.24) * p2.xy;
  float dR2 = sdTorus(p2, vec2(3.15, 0.072));
  vec3 p3 = p; p3.yz = rot2(-0.62 - twistT * 0.18) * p3.yz;
  float dR3 = sdTorus(p3, vec2(3.55, 0.048));

  float dRings = min(min(dR1, dR2), dR3);
  if (dCore < d && dCore < dRings) { matAndCrev = vec2(2.0, crev); return dCore; }
  if (dRings < d) { matAndCrev = vec2(1.0, crev); return dRings; }
  matAndCrev = vec2(0.0, clamp(crev, 0.0, 1.0));
  return d;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;
  float morph = clamp(u_paramA, 0.0, 1.0);
  float glowAmt = mix(0.45, 1.5, u_paramB);
  float specAmt = mix(0.6, 1.55, u_paramC);

  vec3 bg = mix(vec3(0.0012, 0.0018, 0.0042), vec3(0.0045, 0.0048, 0.0115), smoothstep(-0.5, 0.7, rd.y));
  bg += deepSpaceSky(rd, u_seed + 0.9) * 0.36;

  int maxSteps = (u_quality == 0) ? 54 : (u_quality == 1) ? 74 : 98;
  float dist = 0.0;
  bool hit = false;
  vec2 mc = vec2(0.0);
  vec3 p = ro;
  int iter = 0;

  for (int i = 0; i < 102; i++) {
    if (i >= maxSteps) break;
    p = ro + rd * dist;
    float d = mapSanctuary(p, morph, t, mc);
    if (d < 0.0035 * (1.0 + dist * 0.05)) { hit = true; iter = i; break; }
    dist += max(d * 0.88, 0.009);
    if (dist > 20.0) break;
  }

  vec3 gold = vec3(1.22, 0.76, 0.20);
  vec3 cyan = vec3(0.14, 0.88, 1.38);

  vec3 col = bg;
  if (hit) {
    vec2 dum; float e = 0.005;
    float d0 = mapSanctuary(p, morph, t, dum);
    vec3 n = normalize(vec3(
      mapSanctuary(p + vec3(e,0.0,0.0), morph, t, dum) - d0,
      mapSanctuary(p + vec3(0.0,e,0.0), morph, t, dum) - d0,
      mapSanctuary(p + vec3(0.0,0.0,e), morph, t, dum) - d0
    ) + vec3(1e-6));

    // 4-tap hemispheric AO gives monumental architectural weight inside hollowed chambers!
    vec2 dumAO;
    float ao = 0.0, wAO = 1.0;
    for (int j = 1; j <= 4; j++) {
      float h = 0.075 * float(j);
      ao += (h - mapSanctuary(p + n * h, morph, t, dumAO)) * wAO;
      wAO *= 0.6;
    }
    ao = clamp(1.0 - ao * 1.85, 0.10, 1.0);

    vec3 lCore = normalize(-p + vec3(1e-6));
    float d2 = max(dot(p, p), 0.75);
    vec3 lKey = normalize(vec3(0.66, 0.72, 0.42));
    float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);
    vec3 env = envReflection(reflect(rd, n), gold, cyan);

    if (mc.x > 1.5) {
      col = mix(cyan, vec3(1.25, 1.18, 1.05), 0.35 + 0.3 * sin(t * 2.2)) * (0.72 + 1.25 * fres) * glowAmt;
    } else if (mc.x > 0.5) {
      // Gleaming PBR brushed molten-gold orbital gimbal rings!
      float brush = 0.85 + 0.15 * noise2(vec2(atan(p.z, p.x) * 28.0, p.y * 12.0));
      float rG = mix(0.14, 0.28, brush);
      col = pbrDirect(n, -rd, lCore, cyan * (4.0 / d2) * glowAmt, gold * brush, 0.98, rG) * ao;
      col += pbrDirect(n, -rd, lKey, vec3(1.5, 1.35, 1.15), gold * brush, 0.98, rG) * ao;
      col += pbrIBL(n, -rd, gold * brush, 0.98, rG, env * (0.95 * specAmt), vec3(0.02), ao);
    } else {
      // Honed dark obsidian basalt stone with micro-grain, PBR sheen & subtle seam glow
      float seamAA = smoothstep(0.045 + dist * 0.008, 0.12 + dist * 0.016, 1.0 - mc.y);
      float micro = noise3(p * 14.0);
      vec3 obsidian = mix(vec3(0.022, 0.026, 0.038), vec3(0.010, 0.012, 0.020), micro);
      float rObs = mix(0.26, 0.52, micro);
      col = pbrDirect(n, -rd, lCore, mix(cyan, vec3(1.0, 0.82, 0.48), 0.22) * (5.2 / d2) * glowAmt, obsidian, 0.15, rObs) * ao;
      col += pbrDirect(n, -rd, lKey, vec3(0.75, 0.88, 1.18), obsidian, 0.15, rObs) * ao;
      col += pbrIBL(n, -rd, obsidian, 0.22, rObs, env * (0.68 * specAmt), vec3(0.015, 0.020, 0.036), ao);
      col += mix(gold, cyan, 0.35) * pow(max(1.0 - seamAA, 0.0), 2.2) * (0.18 * glowAmt) * smoothstep(14.0, 4.0, dist);
    }
    col = mix(col, bg, 1.0 - exp(-dist * 0.055));
  } else {
    float b = length(cross(ro, rd));
    col += cyan * exp(-b * 1.45) * 0.22 * glowAmt;
  }

  fragColor = vec4(safeColor(col), 1.0);
}
