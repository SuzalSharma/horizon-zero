// Scene 9: CHRONOS ORRERY — v10 Raytraced Museum-Grade Horology Edition
// Real analytical environment-map metallic reflections on antique gold/brass gears & brushed obsidian steel,
// jewel-like specular ruby/sapphire/emerald worlds, & blazing crystalline sun core!

out vec4 fragColor;

float sdGearRing(vec3 p, float R, float thickness, float width, float teeth, float rotAngle) {
  float ang = atan(p.z, p.x) + rotAngle;
  float tooth = 0.062 * smoothstep(-0.42, 0.42, sin(ang * teeth));
  float rad = length(p.xz) - R;
  vec2 q = vec2(abs(rad) - width * 0.5 - tooth * 0.5, abs(p.y) - thickness * 0.5);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.024;
}

vec2 mapOrrery(vec3 p, float t, float speed, float tilt) {
  vec2 res = vec2(length(p) - 0.68 - 0.03 * sin(t * 4.0), 2.0);

  vec3 p1 = p; p1.xy = rot2(tilt * 0.7 + t * 0.22 * speed) * p1.xy; p1.yz = rot2(0.32) * p1.yz;
  float r1 = sdGearRing(p1, 2.2, 0.14, 0.18, 24.0, t * 0.35 * speed);
  if (r1 < res.x) res = vec2(r1, 0.0);

  vec3 p2 = p; p2.yz = rot2(-0.58 + t * 0.18 * speed) * p2.yz; p2.xz = rot2(t * 0.28 * speed) * p2.xz;
  float r2 = sdGearRing(p2, 3.05, 0.16, 0.22, 36.0, -t * 0.24 * speed);
  if (r2 < res.x) res = vec2(r2, 0.0);

  vec3 p3 = p; p3.xy = rot2(0.45 - t * 0.10 * speed) * p3.xy;
  float r3 = sdGearRing(p3, 4.15, 0.18, 0.26, 48.0, t * 0.15 * speed);
  if (r3 < res.x) res = vec2(r3, 1.0);

  vec3 p4 = p; p4.yz = rot2(1.18) * p4.yz;
  float r4 = sdTorus(p4, vec2(4.75, 0.095));
  if (r4 < res.x) res = vec2(r4, 0.0);

  float dAxle = max(length(p.xz) - 0.075, abs(p.y) - 4.78);
  if (dAxle < res.x) res = vec2(dAxle, 1.0);

  vec3 w1 = vec3(cos(t * 1.15 * speed) * 1.55, sin(t * 1.15 * speed) * 0.22, sin(t * 1.15 * speed) * 1.55);
  float dw1 = length(p - w1) - 0.24;
  if (dw1 < res.x) res = vec2(dw1, 3.0);

  vec3 w2 = vec3(cos(-t * 0.72 * speed + 1.8) * 2.62, sin(t * 0.5) * 0.45, sin(-t * 0.72 * speed + 1.8) * 2.62);
  float dw2 = length(p - w2) - 0.34;
  if (dw2 < res.x) res = vec2(dw2, 4.0);

  vec3 w3 = vec3(cos(t * 0.44 * speed + 4.1) * 3.62, -0.35 + cos(t * 0.35) * 0.25, sin(t * 0.44 * speed + 4.1) * 3.62);
  float dw3 = length(p - w3) - 0.30;
  float dw3Ring = max(abs(length((p - w3).xz) - 0.56) - 0.048, abs((p - w3).y) - 0.02);
  if (dw3 < res.x) res = vec2(dw3, 5.0);
  if (dw3Ring < res.x) res = vec2(dw3Ring, 0.0);

  float dTracks = min(min(sdTorus(p, vec2(1.55, 0.024)), sdTorus(p, vec2(2.62, 0.026))), sdTorus(p, vec2(3.62, 0.028)));
  if (dTracks < res.x) res = vec2(dTracks, 0.0);
  return res;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;
  float speed = mix(0.25, 1.85, u_paramA);
  float brassHeat = mix(0.75, 1.35, u_paramB);
  float tilt = mix(0.0, 1.2, u_paramC);

  vec3 bg = mix(vec3(0.002, 0.003, 0.008), vec3(0.010, 0.008, 0.020), smoothstep(-0.6, 0.7, rd.y));
  bg += deepSpaceSky(rd, u_seed + 0.51) * 0.45;
  // Soft warm golden central corona behind the crystalline sun core
  float bC = length(cross(ro, rd));
  bg += vec3(1.15, 0.68, 0.22) * exp(-bC * 1.15) * 0.22;

  int maxSteps = (u_quality == 0) ? 54 : (u_quality == 1) ? 74 : 96;
  float dist = 0.0, matId = 0.0;
  bool hit = false;
  vec3 p = ro, glow = vec3(0.0);

  for (int i = 0; i < 100; i++) {
    if (i >= maxSteps) break;
    p = ro + rd * dist;
    vec2 m = mapOrrery(p, t, speed, tilt);
    glow += vec3(1.45, 0.84, 0.28) * exp(-length(p) * 2.2) * 0.014 * (0.9 + 0.2 * u_audioBass);
    if (m.x < 0.004 * (1.0 + dist * 0.045)) { hit = true; matId = m.y; break; }
    dist += max(m.x * 0.86, 0.012);
    if (dist > 26.0) break;
  }

  vec3 col = bg;
  if (hit) {
    float e = 0.006;
    float d0 = mapOrrery(p, t, speed, tilt).x;
    vec3 n = normalize(vec3(
      mapOrrery(p + vec3(e,0.0,0.0), t, speed, tilt).x - d0,
      mapOrrery(p + vec3(0.0,e,0.0), t, speed, tilt).x - d0,
      mapOrrery(p + vec3(0.0,0.0,e), t, speed, tilt).x - d0
    ) + vec3(1e-6));

    // 4-tap AO carves crisp recessed shadow into brass gear teeth & gimbal joints
    float ao = 0.0, wAO = 1.0;
    for (int j = 1; j <= 4; j++) {
      float h = 0.065 * float(j);
      ao += (h - mapOrrery(p + n * h, t, speed, tilt).x) * wAO;
      wAO *= 0.62;
    }
    ao = clamp(1.0 - ao * 2.1, 0.16, 1.0);

    vec3 lSun = normalize(-p + vec3(1e-6));
    float d2 = max(dot(p, p), 0.75);
    vec3 sunCol = vec3(4.8, 2.9, 1.25) / d2;
    vec3 lKey = normalize(vec3(0.62, 0.74, 0.42));
    float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.2);
    vec3 env = envReflection(reflect(rd, n), vec3(1.55, 1.08, 0.50), vec3(0.38, 0.76, 1.35));

    if (matId == 2.0) {
      float pulse = 0.80 + 0.20 * ridgedFbm3(n * 5.6 + vec3(t * 0.9));
      col = vec3(2.25, 1.28, 0.38) * pulse + vec3(1.5, 0.48, 0.12) * fres * 1.4;
    } else if (matId == 0.0) {
      // Tourbillon PBR brushed antique gold/brass!
      float engrave = 0.78 + 0.22 * sin(atan(p.z, p.x) * 72.0 + p.y * 18.0);
      vec3 brass = vec3(0.94, 0.66, 0.26) * brassHeat * engrave;
      float rough = mix(0.18, 0.34, noise2(vec2(atan(p.z, p.x) * 18.0, p.y * 20.0)));
      col = pbrDirect(n, -rd, lSun, sunCol * 2.1, brass, 0.96, rough) * ao;
      col += pbrDirect(n, -rd, lKey, vec3(1.2, 1.3, 1.5), brass, 0.96, rough) * ao;
      col += pbrIBL(n, -rd, brass, 0.96, rough, env * 0.86, vec3(0.03), ao);
    } else if (matId == 1.0) {
      // Brushed blued gunmetal steel outer frame
      vec3 steel = vec3(0.26, 0.32, 0.44);
      float rough = 0.28;
      col = pbrDirect(n, -rd, lSun, sunCol * 1.8, steel, 0.92, rough) * ao;
      col += pbrDirect(n, -rd, lKey, vec3(1.1, 1.25, 1.5), steel, 0.92, rough) * ao;
      col += pbrIBL(n, -rd, steel, 0.92, rough, env * 0.78, vec3(0.02), ao);
    } else {
      // Textured miniature marble/banded gemstone worlds (NOT flat plastic spheres!)
      float swirl = fbm3Fast(p * 4.5 + vec3(matId * 3.1));
      vec3 gem = (matId == 3.0) ? mix(vec3(0.06, 0.32, 0.95), vec3(0.32, 0.78, 1.35), swirl)
               : (matId == 4.0) ? mix(vec3(0.82, 0.16, 0.24), vec3(1.25, 0.58, 0.32), swirl)
               : mix(vec3(0.06, 0.58, 0.42), vec3(0.32, 1.15, 0.78), swirl);
      col = pbrDirect(n, -rd, lSun, sunCol * 2.2, gem, 0.08, 0.14) * ao;
      col += pbrIBL(n, -rd, gem, 0.12, 0.12, env * 0.68, gem * 0.10, ao);
    }
    col = mix(col, bg, 1.0 - exp(-dist * 0.022));
  }

  fragColor = vec4(safeColor(col + glow), 1.0);
}
