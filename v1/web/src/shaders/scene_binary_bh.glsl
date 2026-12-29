// Scene 17: BINARY HORIZON — v10 Photorealism Edition
// Smooth high-contrast filamentary amber/sapphire dual accretion streams, zero rim aliasing,
// glowing twisted tidal bridge, & razor cross-lensed Einstein silhouettes!

out vec4 fragColor;

float binDiskTexHQ(vec3 p, vec3 c, float t, float phiOff) {
  vec3 q = p - c;
  float r = length(q.xz);
  float a = atan(q.z, q.x) + phiOff + t * (1.3 / pow(max(r, 0.8), 1.25));
  float logR = log(max(r, 0.4));
  vec2 uv = vec2(cos(a + logR * 2.8), sin(a + logR * 2.8)) * r * 0.62;
  // Multi-scale turbulent MRI spiral plasma with dark absorbing lanes
  float warp = fbm2(uv * 0.78 + vec2(r * 0.25, -t * 0.03));
  float n1 = fbm2(uv + vec2(warp * 1.15, -warp * 0.65));
  float wisps = noise2(uv * 2.4 + vec2(n1 * 2.2, t * 0.06));
  float rings = 0.40 + 0.60 * pow(max(0.5 + 0.5 * sin(r * 8.5 + n1 * 4.4), 0.0), 1.9);
  return max(smoothstep(0.18, 0.88, n1 * 0.62 + wisps * 0.44) * rings, 0.0);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float orbitSpd = mix(0.25, 1.3, u_paramA);
  float sep = mix(2.45, 3.65, u_paramB);
  float plasma = mix(0.58, 1.45, u_paramC);

  float ph = t * orbitSpd;
  vec3 bh1 = vec3(cos(ph) * sep, 0.0, sin(ph) * sep);
  vec3 bh2 = -bh1;
  float rs1 = 0.90, rs2 = 0.78;
  int maxSteps = (u_quality == 0) ? 72 : (u_quality == 1) ? 96 : 118;

  vec3 pos = ro, vel = rd, accum = vec3(0.0);
  float trans = 1.0, minD1 = 999.0, minD2 = 999.0;
  bool absorbed = false;
  int crossings = 0;

  for (int i = 0; i < 142; i++) {
    if (i >= maxSteps) break;
    vec3 q1 = pos - bh1, q2 = pos - bh2;
    float r1 = length(q1), r2 = length(q2);
    minD1 = min(minD1, r1); minD2 = min(minD2, r2);
    if (r1 < rs1 * 0.98 || r2 < rs2 * 0.98) { absorbed = true; break; }
    float rMin = min(r1, r2);
    if (length(pos) > 36.0 && dot(pos, vel) > 0.0) break;

    float dt = clamp(0.068 * max(rMin - 0.65, 0.22), 0.036, 1.25);
    if (rMin < 6.5 && abs(pos.y) < 1.0) dt = min(dt, 0.095 + abs(pos.y) * 0.16);

    vec3 h1 = cross(q1, vel), h2 = cross(q2, vel);
    float r1_2 = max(r1 * r1, 0.10), r2_2 = max(r2 * r2, 0.10);
    vec3 acc = -1.5 * rs1 * dot(h1, h1) * q1 / max(r1_2 * r1_2 * r1, 0.008)
               -1.5 * rs2 * dot(h2, h2) * q2 / max(r2_2 * r2_2 * r2, 0.008);

    vec3 nextVel = normalize(vel + acc * dt);
    vec3 nextPos = pos + (vel + nextVel) * (0.5 * dt);

    if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {
      float f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
      vec3 hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
      float d1 = length(hit.xz - bh1.xz), d2 = length(hit.xz - bh2.xz);
      float hitR = length(hit.xz);
      float w1 = smoothstep(3.85, 1.55, d1) * smoothstep(rs1 * 1.48, rs1 * 1.95, d1);
      float w2 = smoothstep(3.45, 1.35, d2) * smoothstep(rs2 * 1.48, rs2 * 1.85, d2);
      float br = exp(-pow(hitR / max(sep * 1.05, 1.0), 2.4)) * exp(-pow(abs(d1 - d2) * 0.85, 2.0)) * 0.42;
      float mask = clamp(w1 * 0.96 + w2 * 0.96 + br * 0.65, 0.0, 1.0);
      if (mask > 0.02) {
        crossings++;
        float tex = max(binDiskTexHQ(hit, bh1, t, 0.0) * w1, binDiskTexHQ(hit, bh2, -t, 2.1) * w2);
        float blend = smoothstep(0.05, 0.95, w2 / max(w1 + w2, 0.01));
        vec3 c1 = mix(vec3(0.95, 0.34, 0.06), vec3(1.52, 1.06, 0.56), clamp(tex * 1.15, 0.0, 1.0));
        vec3 c2 = mix(vec3(0.08, 0.48, 1.32), vec3(0.76, 0.88, 1.55), clamp(tex * 1.15, 0.0, 1.0));
        vec3 dCol = mix(c1, c2, blend);
        float edgeSoft = smoothstep(0.02, 0.35, mask);
        float brTex = br * (0.25 + 0.75 * tex);
        vec3 emit = dCol * (0.08 + tex * 1.12 + brTex * 0.45) * plasma * edgeSoft * (crossings == 1 ? 1.0 : 0.76);
        accum += trans * ((crossings == 1) ? emit : min(emit, vec3(2.4)));
        float opac = smoothstep(0.08, 0.72, mask);
        trans *= (1.0 - clamp(max(mask * 0.94, opac * 0.985), 0.0, 0.992));
      }
    }

    if (trans < 0.02) break;
    pos = nextPos; vel = nextVel;
  }

  vec3 col = accum;
  float pr1 = exp(-abs(minD1 - rs1 * 1.48) * 38.0);
  float pr2 = exp(-abs(minD2 - rs2 * 1.48) * 38.0);
  vec3 ring = vec3(1.25, 0.76, 0.28) * pr1 + vec3(0.38, 0.88, 1.45) * pr2;
  col += absorbed ? (trans * ring * 0.52) : (trans * (ring * 1.65 + deepSpaceSky(vel, u_seed + 0.21)));
  fragColor = vec4(safeColor(col), 1.0);
}
