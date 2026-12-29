// Scene 21: QUANTUM ORBITAL — Volumetric 3D Hydrogen Wavefunction |ψ(n,l,m)|²
// Morphs smoothly between real analytic spherical harmonics (2p_z, 3d_z2, 3d_xz, 4f_xyz)
// glowing in volumetric sapphire/amber/magenta electron probability clouds!

out vec4 fragColor;

float orbitalDensity(vec3 p, float mode, float t) {
  float r = max(length(p), 0.05);
  vec3 n = p / r;
  float cosT = n.y;
  float sinT = sqrt(max(1.0 - cosT * cosT, 0.0));
  float phi = atan(n.z, n.x) + t * 0.25;

  // Real spherical harmonic angular lobes
  float y2p = abs(cosT);
  float y3dz2 = abs(3.0 * cosT * cosT - 1.0) * 0.52;
  float y3dxz = abs(sinT * cosT * cos(phi)) * 2.1;
  float y4f = abs(sinT * sinT * cosT * sin(2.0 * phi)) * 3.1;

  float radial = pow(r, 1.35) * exp(-r * 1.04) * 1.95;
  float psi;
  if (mode < 0.33) psi = mix(y2p, y3dz2, mode / 0.33);
  else if (mode < 0.66) psi = mix(y3dz2, y3dxz, (mode - 0.33) / 0.33);
  else psi = mix(y3dxz, y4f, (mode - 0.66) / 0.34);

  // Crisp nodal shell contour bands
  float node = abs(cos(r * 1.05 - 0.45));
  return pow(max(psi * radial * (0.35 + 0.65 * node), 0.0), 2.55);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float mode = fract(u_paramA + t * 0.035);
  float gain = mix(0.55, 1.75, u_paramB);
  float phaseCol = u_paramC;

  vec3 bg = mix(vec3(0.002, 0.004, 0.010), vec3(0.006, 0.005, 0.016), smoothstep(-0.5, 0.6, rd.y));
  bg += deepSpaceSky(rd, u_seed + 0.14) * 0.42;

  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 78;
  float maxD = 24.0;
  float dt = maxD / float(steps);
  float jitter = (hash12(gl_FragCoord.xy) - 0.5) * 0.5;
  float dist = 3.2 + dt * (0.5 + jitter);
  vec3 accum = vec3(0.0);

  vec3 cPos = mix(vec3(0.12, 0.88, 1.42), vec3(0.28, 1.25, 0.82), phaseCol);
  vec3 cNeg = mix(vec3(1.32, 0.28, 0.68), vec3(1.28, 0.78, 0.22), phaseCol);

  for (int i = 0; i < 80; i++) {
    if (i >= steps) break;
    vec3 p = ro + rd * dist;
    float r = length(p);
    if (r < 6.4) {
      float dens = orbitalDensity(p, mode, t);
      if (dens > 0.008) {
        // Subtle crisp quantum probability spark grains inside lobes!
        float grain = 0.65 + 0.65 * pow(max(noise3(p * 12.0 + vec3(t * 0.8)), 0.0), 3.0);
        vec3 lobCol = (p.y >= 0.0) ? cPos : cNeg;
        accum += lobCol * dens * grain * dt * 1.12 * gain * (0.9 + 0.22 * u_audioHigh);
      }
      // Crisp atomic nucleus beacon
      accum += vec3(1.45, 1.35, 1.15) * exp(-r * r * 38.0) * dt * 1.4;
    }
    dist += dt;
  }

  fragColor = vec4(safeColor(bg + accum), 1.0);
}
