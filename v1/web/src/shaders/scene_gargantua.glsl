// Scene 0: GARGANTUA — v10 Feature-Film Photorealism Edition
// Exact Schwarzschild/Kerr photon geodesic bending with multi-scale MRI domain-warped
// accretion plasma filaments, dark absorbing dust rifts, blazing Doppler blue-white ISCO,
// & razor-crisp double photon sub-ring around an obsidian event horizon!

out vec4 fragColor;

float diskNoiseHQ(float r, float angle, float t) {
  float kepler = 1.65 / pow(max(r, 1.0), 1.38);
  float phi = angle + t * kepler * 0.44;
  float logR = log(max(r, 0.45));
  float twist = phi + 3.8 * logR;

  // Silky organic turbulent MRI spiral plasma (NO repetitive vinyl-record sine stripes!)
  vec2 uv1 = vec2(cos(twist), sin(twist)) * (r * 0.42);
  vec2 uv2 = vec2(cos(phi * 1.0 + logR * 6.2), sin(phi * 1.0 + logR * 6.2)) * (r * 0.65);
  float warp = fbm2(uv1 * 0.72 + vec2(r * 0.35, -t * 0.04));
  float n1 = fbm2(uv2 + vec2(warp * 1.35, -warp * 0.85));
  float wisps = noise2(uv1 * 2.2 + vec2(n1 * 2.8, t * 0.08));
  float shear = 0.52 + 0.48 * sin(r * 4.4 + n1 * 5.2 - phi * 2.0);
  // Dark dust lane modulation for cinema-grade depth & fiery incandescent edges
  float dustLane = smoothstep(0.32, 0.78, noise2(uv2 * 1.45 + vec2(3.7, warp * 1.8)));
  float filaments = smoothstep(0.16, 0.88, n1 * 0.58 + wisps * 0.46) * mix(0.38, 1.18, dustLane);
  return max(filaments * mix(0.26, 1.38, shear), 0.0);
}

vec4 sampleDiskPlane(vec3 hit, vec3 vel, float rs, float rIn, float rOut, float spin, float t, float tempScale) {
  float r = length(hit.xz);
  if (r < rIn || r > rOut) return vec4(0.0);

  float u = clamp((r - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0);
  float innerFade = smoothstep(rIn, rIn + 0.14, r);
  float outerFade = smoothstep(rOut, rOut - 2.35, r);
  float mask = innerFade * outerFade;
  if (mask < 0.002) return vec4(0.0);

  float angle = atan(hit.z, hit.x);
  float tex = diskNoiseHQ(r, angle, t * (0.65 + 0.85 * u_paramB));
  float isco = exp(-(r - rIn) * 1.85) * 2.05;
  // Solid optically-thick foreground disk stops back arch X-ray bleed completely!
  float alpha = mask * clamp(0.58 + tex * 0.45 + isco * 0.35, 0.0, 1.0);

  vec3 tang = normalize(vec3(-hit.z, 0.0, hit.x) + vec3(1e-6));
  float beta = clamp(sqrt(0.5 * rs / max(r, rs * 0.72)) * (0.95 + 0.32 * spin), 0.0, 0.67);
  float cosTheta = dot(-normalize(vel + vec3(1e-6)), tang);
  float gravRed = sqrt(max(1.0 - rs / max(r, rs * 1.04), 0.12));
  float gamma = inversesqrt(max(1.0 - beta * beta, 0.16));
  float gFactor = clamp(gravRed / max(gamma * (1.0 - beta * cosTheta), 0.28), 0.32, 1.85);

  // Molten amber-gold outer filaments fading into fiery orange, hot incandescent gold-white strictly at ISCO!
  float baseT = mix(6400.0, 1450.0, pow(u, 0.54)) * tempScale;
  float shiftedT = baseT * mix(0.50, 1.14, clamp((gFactor - 0.55) / 1.18, 0.0, 1.0));
  vec3 col = blackbody(shiftedT);
  col = pow(max(col, 0.0), vec3(0.95, 1.24, 1.62));

  float beam = pow(gFactor, 1.44);
  float emissive = (0.14 + tex * 1.02 + isco * 0.78) * beam * (0.92 + 0.18 * u_audioEnergy);
  return vec4(col * emissive, alpha);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float rs = 1.0;
  float spin = clamp(u_paramA, 0.0, 0.98);
  float tempScale = mix(0.76, 1.34, u_paramC);
  float rIn = mix(2.02, 1.58, spin * 0.72);
  float rOut = 7.9;
  float t = u_worldTime;

  int maxSteps = (u_quality == 0) ? 84 : (u_quality == 1) ? 108 : (u_quality == 2) ? 128 : 156;

  vec3 pos = ro;
  vec3 vel = rd;
  vec3 hVec = cross(pos, vel);
  float h2 = dot(hVec, hVec);

  vec3 accum = vec3(0.0);
  float trans = 1.0;
  bool absorbed = false;
  float minR = 999.0;
  float gridGlow = 0.0;
  int crossings = 0;

  for (int i = 0; i < 208; i++) {
    if (i >= maxSteps) break;
    float r = length(pos);
    minR = min(minR, r);

    float rHorizon = rs * (0.72 + 0.28 * sqrt(max(1.0 - spin * spin * 0.6, 0.16)));
    if (r < rHorizon * 1.01) { absorbed = true; break; }
    if (r > 38.0 && dot(pos, vel) > 0.0) break;

    float dt = clamp(0.060 * max(r - rHorizon * 0.85, 0.20), 0.032, 1.32);
    if (r < rOut * 1.3 && abs(pos.y) < 1.2) {
      dt = min(dt, 0.082 + abs(pos.y) * 0.16);
    }

    float r2 = max(r * r, 0.06);
    float invR5 = 1.0 / max(r2 * r2 * r, 0.003);
    vec3 acc = -1.5 * rs * h2 * pos * invR5;
    if (spin > 0.02) {
      acc += cross(vec3(0.0, 1.0, 0.0), vel) * (spin * 0.30 * rs * rs / max(r2 * r, 0.08));
    }

    vec3 nextVel = normalize(vel + acc * dt);
    vec3 nextPos = pos + (vel + nextVel) * (0.5 * dt);

    // Thin volumetric warm plasma corona hugging midplane (gives real 3D slab thickness!)
    float prNow = length(pos.xz);
    float slabH = mix(0.14, 0.48, clamp((prNow - rIn) / max(rOut - rIn, 0.01), 0.0, 1.0));
    if (prNow > rIn && prNow < rOut && abs(pos.y) < slabH && trans > 0.04) {
      float vFall = exp(-pow(pos.y / max(slabH * 0.52, 0.04), 2.0));
      float rFade = smoothstep(rIn, rIn + 0.35, prNow) * smoothstep(rOut, rOut - 1.8, prNow);
      float haze = vFall * rFade * dt * 0.14;
      vec3 hCol = mix(vec3(1.15, 0.42, 0.08), vec3(1.35, 0.88, 0.44), exp(-(prNow - rIn) * 0.9));
      accum += trans * hCol * haze;
    }

    if ((pos.y * nextPos.y) <= 0.0 && crossings < 4) {
      float f = abs(pos.y) / max(abs(nextPos.y - pos.y), 1e-5);
      vec3 hit = mix(pos, nextPos, clamp(f, 0.0, 1.0));
      float hr = length(hit.xz);
      if (hr > rIn && hr < rOut) {
        crossings++;
        vec4 dSample = sampleDiskPlane(hit, vel, rs, rIn, rOut, spin, t, tempScale);
        float archBoost = (crossings == 1) ? 1.0 : (crossings == 2 ? 0.88 : 0.68);
        // Prevent HDR back-arch bleed through optically thick foreground filaments!
        vec3 contrib = (crossings == 1) ? dSample.rgb : min(dSample.rgb, vec3(2.8));
        accum += trans * contrib * archBoost;
        float opac = smoothstep(0.08, 0.72, dSample.a);
        trans *= (1.0 - clamp(max(dSample.a * 0.96, opac * 0.992), 0.0, 0.996));
      }
    }

    if (u_showGrid > 0.01 && r > 1.35 && r < 18.0) {
      float wellY = -3.2 / pow(max(r - 0.55, 0.5), 0.78) - 0.35;
      float nextR = length(nextPos);
      float nextWellY = -3.2 / pow(max(nextR - 0.55, 0.5), 0.78) - 0.35;
      float d0 = pos.y - wellY;
      float d1 = nextPos.y - nextWellY;
      if (d0 * d1 <= 0.0) {
        float gf = abs(d0) / max(abs(d1 - d0), 1e-5);
        vec3 gp = mix(pos, nextPos, clamp(gf, 0.0, 1.0));
        float gr = length(gp.xz);
        if (gr > 1.4 && gr < 18.0) {
          float lx = abs(fract(gp.x * 0.55 + 0.5) - 0.5);
          float lz = abs(fract(gp.z * 0.55 + 0.5) - 0.5);
          float line = smoothstep(0.032, 0.008, min(lx, lz));
          float fade = smoothstep(18.0, 8.5, gr) * smoothstep(1.4, 2.8, gr);
          gridGlow += line * fade * 0.88;
        }
      }
    }

    if (trans < 0.018) break;
    pos = nextPos;
    vel = nextVel;
  }

  vec3 col = accum;
  // Crisp n=1 primary + n=2 ultra-thin razor photon ring hugging the obsidian shadow!
  float pr1 = exp(-abs(minR - 1.50 * rs) * 42.0);
  float pr2 = exp(-abs(minR - 1.56 * rs) * 14.0) * 0.34;
  float einsteinHalo = exp(-abs(minR - 1.72 * rs) * 5.2) * 0.14;
  vec3 ringCol = mix(vec3(1.15, 0.74, 0.34), vec3(0.86, 0.94, 1.25), clamp(spin * 0.45, 0.0, 1.0));

  if (!absorbed) {
    col += trans * ringCol * (pr1 * 2.25 + pr2 + einsteinHalo) * (0.9 + 0.18 * u_audioBass);
    // Boost crisp gravitationally lensed Einstein-ring background starfield around shadow!
    float starBoost = 1.0 + 0.85 * exp(-max(minR - 1.55 * rs, 0.0) * 0.65);
    col += trans * deepSpaceSky(vel, u_seed + 0.13) * starBoost;
  } else {
    col += trans * ringCol * pr1 * 0.48;
  }

  col += vec3(0.18, 0.82, 1.15) * gridGlow * u_showGrid * 0.65;
  fragColor = vec4(safeColor(col), 1.0);
}
