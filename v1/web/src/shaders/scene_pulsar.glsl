// Scene 1: PSR J0737 — Crisp Binary Neutron Star Inspiral, Distinct Twin Cores,
// Tight Relativistic Synchrotron Jets, & Smooth Quadrupole Gravitational-Wave Fabric.

out vec4 fragColor;

float distToSegment(vec3 p, vec3 a, vec3 b, out float h) {
  vec3 pa = p - a, ba = b - a;
  h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
  return length(pa - ba * h);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float freq = mix(0.65, 2.85, u_paramA);
  float jetGain = mix(0.45, 1.55, u_paramB);
  float strain = mix(0.25, 1.35, u_paramC);

  float phase = t * freq;
  float orbitR = 2.35 - 0.35 * (0.5 + 0.5 * sin(t * 0.25));
  vec3 s1 = vec3(cos(phase) * orbitR, 0.0, sin(phase) * orbitR);
  vec3 s2 = -s1;

  float spin1 = t * 4.8;
  float spin2 = -t * 4.1 + 1.1;
  vec3 j1 = normalize(vec3(sin(0.48) * cos(spin1), cos(0.48), sin(0.48) * sin(spin1)));
  vec3 j2 = normalize(vec3(sin(0.44) * cos(spin2), cos(0.44), sin(0.44) * sin(spin2)));

  vec3 c1 = mix(vec3(0.24, 0.78, 1.35), vec3(0.38, 0.92, 1.45), fract(u_seed * 0.31));
  vec3 c2 = mix(vec3(0.95, 0.34, 1.25), vec3(1.22, 0.45, 0.82), fract(u_seed * 0.57));

  vec3 col = deepSpaceSky(rd, u_seed + 0.41) * 0.85;
  vec3 accum = vec3(0.0);

  // Analytical crisp twin neutron stars
  float tHit = 1e6;
  vec3 starCol = vec3(0.0);
  float starR = 0.50;
  for (int k = 0; k < 2; k++) {
    vec3 sc = (k == 0) ? s1 : s2;
    vec3 jc = (k == 0) ? j1 : j2;
    vec3 cc = (k == 0) ? c1 : c2;
    vec3 oc = ro - sc;
    float b = dot(oc, rd);
    float disc = b * b - (dot(oc, oc) - starR * starR);
    if (disc > 0.0) {
      float th = -b - sqrt(disc);
      if (th > 0.0 && th < tHit) {
        tHit = th;
        vec3 p = ro + rd * th;
        vec3 n = normalize(p - sc);
        float ndv = max(dot(n, -rd), 0.0);
        float polar = pow(abs(dot(n, jc)), 4.5);
        float tex = fbm3Fast(n * 8.0 + vec3(t * 0.6));
        starCol = cc * (0.45 + 0.65 * tex + polar * 1.15) + vec3(0.95, 1.05, 1.25) * (polar * 0.85 + pow(1.0 - ndv, 2.8) * 0.72);
      }
    }
  }

  // Tight volumetric march (controlled emissive levels -> vivid cyan/magenta contrast!)
  int steps = (u_quality == 0) ? 54 : (u_quality == 1) ? 72 : (u_quality == 2) ? 92 : 112;
  float maxD = 28.0;
  float dt = maxD / float(steps);
  float jitter = hash12(gl_FragCoord.xy + fract(u_time) * 31.7);
  float dist = dt * jitter;

  for (int i = 0; i < 132; i++) {
    if (i >= steps || dist >= tHit || dist > maxD) break;
    vec3 p = ro + rd * dist;
    float r = length(p);

    for (int k = 0; k < 2; k++) {
      vec3 sc = (k == 0) ? s1 : s2;
      vec3 jc = (k == 0) ? j1 : j2;
      vec3 cc = (k == 0) ? c1 : c2;
      vec3 q = p - sc;
      float d = length(q);
      // Tight colored corona tightly hugging each star (does NOT wash out gap between stars!)
      accum += cc * exp(-d * 3.4) * dt * 0.48;

      // Narrow glowing lighthouse beams
      float along = dot(q, jc);
      float perp = length(q - jc * along);
      float coneW = 0.045 + abs(along) * 0.042;
      float jetMask = exp(-perp * perp / (coneW * coneW)) * exp(-abs(along) * 0.16) * smoothstep(0.38, 0.85, abs(along));
      if (jetMask > 0.004) {
        float pulse = 0.74 + 0.26 * sin(abs(along) * 4.2 - t * 12.0 + float(k) * 2.1);
        accum += mix(cc, vec3(1.15, 1.25, 1.45), 0.28) * jetMask * pulse * jetGain * dt * 0.72;
      }

      // Crisp magnetic dipole field line rings
      float axY = dot(q, jc);
      float axR = length(q - jc * axY);
      float shell = abs(length(vec2(axR - 1.12, axY * 0.74)) - 0.032);
      if (shell < 0.18) {
        float az = atan(q.z, q.x);
        float ribs = pow(max(sin(az * 6.0 + t * 2.2 * (k == 0 ? 1.0 : -1.0)), 0.0), 8.0);
        accum += cc * exp(-shell * 28.0) * (0.12 + 0.55 * ribs) * dt * 0.42;
      }
    }

    // Thin swirling plasma bridge
    float bh;
    float dBridge = distToSegment(p, s1, s2, bh);
    if (dBridge < 0.85) {
      float bn = fbm3Fast(p * 2.0 - vec3(t * 1.4, 0.0, t * 0.9));
      float bridge = exp(-dBridge * dBridge * 9.5) * (0.35 + 0.85 * bn);
      accum += mix(c1, c2, bh) * bridge * dt * 0.55;
    }

    // Subtle spiral kilonova wave arcs (keeps dark space between arms!)
    if (abs(p.y) < 0.52 && r > 1.8 && r < 11.0) {
      float ang = atan(p.z, p.x);
      float spiral = ang - phase - r * 1.38;
      float wave = pow(max(cos(spiral * 2.0) * 0.5 + 0.5, 0.0), 6.0);
      float turb = fbm3Fast(vec3(p.xz * 0.7, p.y * 2.2 - t * 0.18));
      float disk = exp(-p.y * p.y * 14.0) * smoothstep(1.8, 3.0, r) * smoothstep(11.0, 4.5, r);
      vec3 dCol = mix(c2, c1, 0.5 + 0.5 * sin(spiral));
      accum += dCol * disk * wave * (0.35 + 0.75 * turb) * dt * 0.36;
    }

    // Smooth analytic quadrupole gravitational-wave ripple grid beneath binary
    float gridVis = mix(0.55, 1.0, u_showGrid);
    if (r < 17.0 && p.y < 0.1 && p.y > -4.6) {
      float ang = atan(p.z, p.x);
      float gwWave = cos(2.0 * ang - r * 2.05 + 2.0 * phase) * (1.25 / (1.0 + r * 0.25)) * strain;
      float well = -2.1 / (1.0 + 0.32 * r * r);
      float memY = -1.65 + well + gwWave * 0.42 * smoothstep(1.4, 3.5, r);
      float dMem = abs(p.y - memY);
      if (dMem < 0.12) {
        float gx = abs(fract(p.x * 0.65 + 0.5) - 0.5);
        float gz = abs(fract(p.z * 0.65 + 0.5) - 0.5);
        float gridLine = smoothstep(0.042, 0.012, min(gx, gz));
        float crest = smoothstep(-0.35, 0.9, gwWave);
        vec3 gwCol = mix(vec3(0.08, 0.38, 0.88), vec3(0.28, 0.92, 1.25), crest);
        gwCol = mix(gwCol, vec3(1.05, 0.36, 1.18), crest * 0.42 * strain);
        float fade = smoothstep(17.0, 6.5, r) * smoothstep(0.4, 1.4, r);
        accum += gwCol * gridLine * smoothstep(0.12, 0.02, dMem) * fade * gridVis * dt * 0.72;
      }
    }

    dist += dt * (0.9 + r * 0.02);
  }

  vec3 outCol = (tHit < 1e5) ? starCol : col;
  outCol += accum;
  fragColor = vec4(safeColor(outCol), 1.0);
}
