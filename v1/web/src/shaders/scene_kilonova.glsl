// Scene 12: KILONOVA — Crisp Crab-Nebula Rayleigh-Taylor Supernova Remnant
// Deep dark void between fiery crimson/magenta/cyan filaments, vivid outer forward shock rim,
// & pulsing sapphire millisecond magnetar gleaming cleanly at the center!

out vec4 fragColor;

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float expansion = mix(0.68, 1.32, u_paramA);
  float filament = mix(0.55, 1.55, u_paramB);
  float shockGlow = mix(0.42, 1.35, u_paramC);

  float shellR = (2.85 + 0.65 * sin(t * 0.28)) * expansion;
  vec3 coreC = vec3(0.28, 0.78, 1.45);
  vec3 filA  = mix(vec3(1.25, 0.22, 0.18), vec3(1.18, 0.18, 0.72), fract(u_seed * 0.43));
  vec3 filB  = mix(vec3(0.18, 0.88, 1.15), vec3(1.22, 0.68, 0.18), fract(u_seed * 0.71));

  vec3 col = deepSpaceSky(rd, u_seed + 0.91) * 0.92;

  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : (u_quality == 2) ? 78 : 98;
  float maxD = 22.0;
  float dt = maxD / float(steps);
  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.5;
  float dist = 1.6 + dt * (0.5 + jitter);

  vec3 accum = vec3(0.0);
  float trans = 1.0;

  for (int i = 0; i < 100; i++) {
    if (i >= steps || trans < 0.04) break;
    vec3 p = ro + rd * dist;
    float r = length(p);

    if (r < shellR + 2.4) {
      vec3 n = p / max(r, 0.05);
      float wob = fbm3Fast(n * 2.6 + vec3(t * 0.08, -t * 0.05, u_seed));
      float rLocal = shellR * (0.84 + 0.28 * wob);
      float dShell = abs(r - rLocal);

      if (dShell < 1.15) {
        // High-contrast razor Rayleigh-Taylor lace webs (dark windows show central magnetar!)
        float ridge = ridgedFbm3(p * 1.65 - vec3(t * 0.12));
        float shellEnv = exp(-dShell * dShell * 4.2);
        float web = smoothstep(0.58, 0.92, ridge) * filament;
        vec3 sCol = mix(filA, filB, smoothstep(0.28, 0.80, wob));
        float outerRim = exp(-pow((r - (rLocal + 0.36)) * 6.5, 2.0));
        vec3 emit = (sCol * web * 0.42 + coreC * outerRim * 0.14 * shockGlow) * shellEnv;
        float sigma = (web * 0.65 + outerRim * 0.12) * shellEnv;
        accum += trans * emit * dt * 0.72;
        trans *= exp(-sigma * dt * 0.95);
      }

      // Faint inner synchrotron pulsar wind nebula wisps
      if (r < shellR * 0.72) {
        float pwn = fbm3Fast(p * 1.3 + vec3(0.0, t * 0.18, 0.0));
        float glowW = exp(-r * 1.15) * pow(pwn, 2.8) * shockGlow;
        accum += trans * coreC * glowW * dt * 0.22;
      }
    }

    // Crisp pulsing central millisecond magnetar beacon
    float coreDot = exp(-r * r * 26.0) * (1.2 + 0.4 * sin(t * 6.0));
    accum += trans * vec3(1.1, 1.35, 1.75) * coreDot * dt * 0.85;

    // Equatorial relativistic debris ring
    if (abs(p.y) < 0.28 && r > 1.8 && r < shellR * 1.55) {
      float rn = fbm3Fast(vec3(p.xz * 1.0, t * 0.10));
      float ring = exp(-p.y * p.y * 28.0) * exp(-abs(r - shellR * 1.12) * 2.2) * smoothstep(0.35, 0.85, rn);
      accum += trans * mix(filB, vec3(1.15, 0.76, 0.28), 0.45) * ring * dt * 0.36 * shockGlow;
    }

    dist += dt;
  }

  col = accum + trans * col;
  fragColor = vec4(safeColor(col), 1.0);
}
