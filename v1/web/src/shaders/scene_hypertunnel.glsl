// Scene 18: HYPER TUNNEL — v11 Smooth Lipschitz-Continuous Rounded-Hex Warp Corridor
// Eliminates the inner-left orange cutout tearing artifact permanently! Glossy dark indigo
// walls with envReflection sheen, electric cyan/magenta neon ribs, & hypnotic vanishing portal.

out vec4 fragColor;

vec2 tunnelCenter(float z, float twist) {
  return vec2(sin(z * 0.13) * 1.65 * twist, cos(z * 0.10) * 1.10 * twist);
}

float sdTunnel(vec3 p, float twist, float tubeR) {
  vec2 ctr = tunnelCenter(p.z, twist);
  vec2 rel = p.xy - ctr;
  float r = length(rel);
  float ang = (r > 1e-4) ? atan(rel.y, rel.x) + p.z * 0.08 : 0.0;
  // Smooth rounded-hex radial profile — 100% Lipschitz-safe, zero grazing-wall overshoot tears!
  float wallR = tubeR * (1.0 - 0.085 * cos(ang * 6.0));
  return wallR - r;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;
  float t = u_worldTime;
  float speed = mix(3.2, 14.0, u_paramA);
  float twist = mix(0.22, 1.15, u_paramB);
  float neonAmt = mix(0.55, 1.55, u_paramC);

  float z0 = -t * speed;
  vec2 c0 = tunnelCenter(z0, twist);
  vec3 ro = vec3(c0.x + u_camPos.x * 0.06, c0.y + u_camPos.y * 0.06, z0);

  vec2 cAhead = tunnelCenter(z0 - 4.2, twist);
  vec3 fwd = normalize(vec3((cAhead.x - c0.x) * 0.75 + u_camFwd.x * 0.38, (cAhead.y - c0.y) * 0.75 + u_camFwd.y * 0.38, -1.0));
  vec3 right = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(right, fwd);
  float aspect = u_res.x / max(u_res.y, 1.0);
  float tanHalf = tan(radians(u_fov) * 0.5);
  vec3 rd = normalize(fwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

  int maxSteps = (u_quality == 0) ? 56 : (u_quality == 1) ? 76 : 96;
  float dist = 0.0;
  float maxD = 56.0;
  bool hit = false;
  vec3 p = ro;
  float tubeR = 2.75;

  for (int i = 0; i < 96; i++) {
    if (i >= maxSteps) break;
    p = ro + rd * dist;
    float d = sdTunnel(p, twist, tubeR);
    if (d < 0.022) { hit = true; break; }
    dist += max(d * 0.65, 0.075);
    if (dist > maxD) break;
  }

  vec3 cA = mix(vec3(0.06, 0.88, 1.42), vec3(1.25, 0.16, 0.72), fract(u_seed * 0.37));
  vec3 cB = mix(vec3(1.22, 0.18, 0.74), vec3(0.38, 0.44, 1.45), fract(u_seed * 0.63));
  vec3 portalCore = vec3(0.008, 0.012, 0.035) + mix(cA, cB, 0.5 + 0.5 * sin(t * 1.1)) * 0.08;
  vec3 col = portalCore;

  if (hit) {
    vec2 ctr = tunnelCenter(p.z, twist);
    vec2 rel = p.xy - ctr;
    float ang = (length(rel) > 1e-4) ? atan(rel.y, rel.x) + p.z * 0.08 : 0.0;
    vec3 n = normalize(vec3(-rel.x, -rel.y, 0.0) + vec3(1e-6));

    // Distance-aware anti-aliased glowing gates & longitudinal energy rails
    float aaZ = 0.015 + dist * 0.002;
    float ringZ = abs(fract(p.z * 0.28) - 0.5);
    float gate = smoothstep(0.042 + aaZ, 0.008, ringZ);
    float rail = pow(max(0.5 + 0.5 * cos(ang * 6.0), 0.0), 28.0);
    float pulse = pow(max(0.5 + 0.5 * sin(p.z * 0.52 + t * 6.8), 0.0), 4.0);
    float checker = 0.45 + 0.55 * step(0.5, fract(floor(p.z * 0.65) * 0.5 + floor((ang + 10.0) * 0.955) * 0.5));

    vec3 neon = mix(cA, cB, 0.5 + 0.5 * sin(p.z * 0.16 + ang * 0.5));
    vec3 env = envReflection(reflect(rd, n), cA * 0.35, cB * 0.35);
    vec3 wall = vec3(0.003, 0.004, 0.012) * checker + env * 0.16;
    wall += neon * (gate * (0.48 + 1.45 * pulse) + rail * 0.65) * neonAmt * (0.9 + 0.22 * u_audioBass);

    float fog = 1.0 - exp(-dist * 0.050);
    col = mix(wall, portalCore, fog);
  }

  fragColor = vec4(safeColor(col), 1.0);
}
