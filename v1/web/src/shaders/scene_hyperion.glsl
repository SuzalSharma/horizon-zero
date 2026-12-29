// Scene 2: HYPERION — Moody Blade-Runner Neon Megacity Canyon Flythrough
// Deep obsidian night sky, dark architectural skyscrapers with slender illuminated floor ribbons,
// crisp glowing overhead Dyson Ring arch, wet mirrored street reflections, & vivid flying traffic!

out vec4 fragColor;

float hashCity(vec2 p) {
  return hash12(p + vec2(u_seed * 13.7, 7.1));
}

float mapCity(vec3 p, out vec2 cellId, out float bHeight) {
  float z = p.z;
  float canyonHalf = 5.6 + sin(z * 0.07) * 1.25;
  float floorY = -3.8;
  float dFloor = p.y - floorY;

  float cellZ = 4.8;
  float cellX = 5.4;
  float iz = floor(z / cellZ);
  float side = (p.x < 0.0) ? -1.0 : 1.0;
  float ax = abs(p.x) - canyonHalf;
  float ix = floor(max(ax, 0.0) / cellX);
  cellId = vec2(side * (ix + 1.0), iz);

  float hSeed = hashCity(cellId);
  float wSeed = hashCity(cellId + 31.4);
  bHeight = mix(5.0, 23.0, pow(hSeed, 0.85)) + ix * 3.8;

  vec3 q = p;
  q.z = (fract(z / cellZ) - 0.5) * cellZ;
  q.x = (ax >= 0.0) ? ((fract(ax / cellX) - 0.5) * cellX) : ax - 1.6;

  float bw = mix(1.38, 2.08, wSeed);
  float bd = mix(1.30, 1.98, fract(hSeed * 7.3));
  float dBox = sdBox(q - vec3(0.0, floorY + bHeight * 0.5, 0.0), vec3(bw, bHeight * 0.5, bd)) - 0.05;
  float tierH = bHeight + 2.8 + hSeed * 3.6;
  float dTier = sdBox(q - vec3(0.0, floorY + tierH * 0.5, 0.0), vec3(bw * 0.54, tierH * 0.5, bd * 0.54));
  float dTower = min(dBox, dTier);

  float bridgeZ = mod(z + 18.0, 32.0) - 16.0;
  float bH = 6.2 + sin(floor((z + 18.0) / 32.0) * 3.1) * 1.4;
  float dBridge = sdBox(vec3(p.x, p.y - bH, bridgeZ), vec3(canyonHalf + 2.2, 0.24, 0.42));

  return min(min(dFloor, dTower), dBridge);
}

vec3 shadeCity(vec3 p, vec3 rd, vec2 cellId, float bHeight, float t) {
  float hSeed = hashCity(cellId);
  vec2 id2; float bh2;
  float eps = 0.03;
  float d0 = mapCity(p, id2, bh2);
  vec3 n = normalize(vec3(
    mapCity(p + vec3(eps, 0.0, 0.0), id2, bh2) - d0,
    mapCity(p + vec3(0.0, eps, 0.0), id2, bh2) - d0,
    mapCity(p + vec3(0.0, 0.0, eps), id2, bh2) - d0
  ) + vec3(1e-6));

  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));
  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));
  vec3 tint = (hSeed > 0.48) ? neonMag : neonCyan;

  bool isFloor = (n.y > 0.82 && p.y < -3.65);
  // Deep wet obsidian asphalt / architectural titanium
  vec3 col = vec3(0.008, 0.011, 0.022);

  if (isFloor) {
    float wet = fbm2(p.xz * 0.52);
    float fineAsp = noise2(p.xz * 6.5);
    float lane = smoothstep(0.055, 0.012, abs(fract(p.x * 0.36) - 0.5));
    float dashes = smoothstep(0.65, 0.88, sin(p.z * 2.2 + t * 1.8));
    // Real PBR wet asphalt puddles reflecting vivid neon sky & canyon signs!
    float puddle = smoothstep(0.38, 0.72, wet);
    float rough = mix(0.62 + 0.16 * fineAsp, 0.06, puddle);
    vec3 aspAlb = mix(vec3(0.016, 0.019, 0.030), vec3(0.005, 0.007, 0.014), puddle);
    col = aspAlb + vec3(0.95, 0.82, 0.55) * lane * dashes * 0.36;
    vec3 reflDir = reflect(rd, normalize(n + vec3((fineAsp - 0.5) * 0.04 * (1.0 - puddle), 0.0, 0.0)));
    vec3 skyBounce = envReflection(reflDir, neonCyan * 0.95, neonMag * 0.95);
    float edgeGlow = exp(-abs(abs(p.x) - 5.2) * 0.45);
    col += pbrIBL(n, -rd, aspAlb, 0.04, rough, skyBounce * mix(0.35, 1.35, puddle), vec3(0.012, 0.018, 0.035), 1.0);
    col += mix(neonMag, neonCyan, 0.5 + 0.5 * sin(p.z * 0.25)) * edgeGlow * puddle * 0.42;
  } else {
    // Recessed glass curtain-wall bays with PBR metallic mullions & specular neon reflections!
    vec2 wuv = (abs(n.x) > abs(n.z)) ? p.zy : p.xy;
    vec2 gScale = vec2(3.6, 4.8);
    vec2 g = floor(wuv * gScale);
    vec2 f = fract(wuv * gScale);
    float win = smoothstep(0.14, 0.20, f.x) * smoothstep(0.86, 0.80, f.x) * smoothstep(0.32, 0.38, f.y) * smoothstep(0.70, 0.64, f.y);
    float rnd = hash12(g + cellId * 17.3);
    float litFloor = step(0.32, fract(g.y * 0.17 + hSeed));
    float lit = step(0.70, rnd) * win * litFloor;
    // Slight interior warm-room depth variation inside lit windows
    float shade = 0.55 + 0.45 * noise2(wuv * 11.0);
    vec3 wCol = mix(vec3(1.12, 0.72, 0.32), tint * 1.18, smoothstep(0.78, 0.96, rnd));
    vec3 facadeAlb = mix(vec3(0.016, 0.020, 0.034), vec3(0.008, 0.014, 0.028), win);
    float facadeRough = mix(0.54, 0.14, win);
    vec3 envS = envReflection(reflect(rd, n), neonCyan * 0.62, neonMag * 0.62);
    col = pbrIBL(n, -rd, facadeAlb, mix(0.35, 0.85, win), facadeRough, envS * 0.55, vec3(0.01, 0.016, 0.032), 1.0);
    col += wCol * lit * shade * (0.55 + 0.85 * rnd);

    // Sleek neon vertical edge & horizontal holo-billboard accent strips
    float band = smoothstep(0.955, 0.985, sin(p.y * 0.68 + hSeed * 12.0));
    float scan = 0.72 + 0.28 * sin(p.y * 55.0 - t * 9.0);
    col += tint * band * scan * 1.15 * step(0.38, hSeed);

    if (p.y > -3.8 + bHeight - 0.14 && n.y > 0.65) {
      col += vec3(1.15, 0.16, 0.24) * (0.45 + 0.55 * sin(t * 4.2 + hSeed * 10.0)) * 0.55;
    }
    col += vec3(0.025, 0.055, 0.11) * max(n.y * 0.5 + 0.5, 0.0);
  }
  return col;
}

vec3 citySky(vec3 rd, float t) {
  vec3 d = normalize(rd + vec3(1e-6));
  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));
  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));
  // Rich deep midnight indigo-blue sky (eliminates dusty mauve haze!)
  vec3 col = mix(vec3(0.008, 0.010, 0.036), vec3(0.001, 0.002, 0.010), smoothstep(-0.04, 0.62, d.y));
  col += mix(neonMag, neonCyan, 0.5 + 0.5 * d.x) * exp(-abs(d.y) * 9.5) * 0.11;

  // Crisp glowing Dyson Cylinder ring arch overhead
  float archCoord = d.y * 0.82 - abs(d.x) * 0.34;
  float ringBand = exp(-pow((archCoord - 0.44) * 20.0, 2.0));
  float ringLines = 0.5 + 0.5 * sin(d.x * 65.0 + t * 0.35);
  col += mix(neonCyan, vec3(0.95, 0.82, 0.68), 0.35) * ringBand * ringLines * 0.58 * smoothstep(-0.05, 0.18, d.y);

  // Subtle distant ruby/cyan moon glow
  vec3 sunDir = normalize(vec3(0.08, 0.24, -1.0));
  float sd = max(dot(d, sunDir), 0.0);
  col += mix(neonMag, vec3(1.2, 0.72, 0.55), 0.45) * (pow(sd, 120.0) * 1.15 + pow(sd, 10.0) * 0.16);
  col += deepSpaceSky(d, u_seed + 0.7) * smoothstep(0.12, 0.78, d.y) * 0.55;
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  float t = u_worldTime;
  float speed = mix(2.2, 11.5, u_paramA);
  float traffic = mix(0.35, 1.45, u_paramB);
  float hazeAmt = mix(0.012, 0.036, u_paramC);

  vec3 ro = vec3(
    sin(t * 0.30) * 1.15 + u_camPos.x * 0.16,
    clamp(0.6 + (u_camPos.y - 1.0) * 0.25 + cos(t * 0.25) * 0.35, -2.0, 5.8),
    -t * speed
  );
  vec3 baseFwd = normalize(vec3(u_camFwd.x * 0.72, u_camFwd.y * 0.72, -max(abs(u_camFwd.z), 0.52)));
  vec3 right = normalize(cross(baseFwd, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(right, baseFwd);
  float aspect = u_res.x / max(u_res.y, 1.0);
  float tanHalf = tan(radians(u_fov) * 0.5);
  vec3 rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

  int maxSteps = (u_quality == 0) ? 56 : (u_quality == 1) ? 74 : (u_quality == 2) ? 94 : 114;
  float dist = 0.0;
  float maxD = 66.0;
  bool hit = false;
  vec2 cellId = vec2(0.0);
  float bHeight = 8.0;
  vec3 p = ro;

  for (int i = 0; i < 138; i++) {
    if (i >= maxSteps) break;
    p = ro + rd * dist;
    float d = mapCity(p, cellId, bHeight);
    if (d < 0.012 * (1.0 + dist * 0.04)) { hit = true; break; }
    dist += max(d * 0.72, 0.045);
    if (dist > maxD) break;
  }

  vec3 neonMag  = mix(vec3(1.15, 0.14, 0.52), vec3(0.14, 0.85, 1.25), fract(u_seed * 0.37));
  vec3 neonCyan = mix(vec3(0.12, 0.88, 1.22), vec3(1.22, 0.52, 0.14), fract(u_seed * 0.53));
  vec3 col = citySky(rd, t);

  if (hit) {
    vec3 sc = shadeCity(p, rd, cellId, bHeight, t);
    float fog = 1.0 - exp(-dist * hazeAmt);
    vec3 fogCol = mix(neonMag, neonCyan, 0.5 + 0.5 * smoothstep(-2.0, 9.0, p.y)) * 0.038 + vec3(0.006, 0.005, 0.018);
    col = mix(sc, fogCol, fog);
  }

  // Vivid crimson & cyan flying spinner traffic trails down the canyon
  vec3 glowAcc = vec3(0.0);
  float hitCap = hit ? dist : maxD;
  for (int lane = 0; lane < 4; lane++) {
    float lf = float(lane);
    float ly = -1.7 + lf * 1.85 + sin(lf * 2.1) * 0.38;
    float lx = (lane % 2 == 0 ? -1.0 : 1.0) * (1.45 + floor(lf * 0.5) * 1.65);
    float denom = max(dot(rd.xy, rd.xy), 1e-4);
    float s = dot(vec2(lx, ly) - ro.xy, rd.xy) / denom;
    if (s > 0.25 && s < hitCap) {
      vec3 cp = ro + rd * s;
      float dLine = length(cp.xy - vec2(lx, ly));
      if (dLine < 0.55) {
        float dir = (lane % 2 == 0) ? 1.0 : -1.0;
        float streak = fract(cp.z * 0.12 + t * (1.35 + lf * 0.32) * dir + lf * 0.37);
        float head = pow(smoothstep(0.68, 0.995, streak), 1.4);
        vec3 tCol = (lane % 2 == 0) ? vec3(1.45, 0.18, 0.42) : vec3(0.18, 1.25, 1.55);
        float atten = exp(-s * hazeAmt * 0.9) * exp(-dLine * 16.0);
        glowAcc += tCol * head * atten * traffic * 1.35 * (0.9 + 0.3 * u_audioHigh);
      }
    }
  }
  col += glowAcc;

  // Sweeping Blade Runner 2049 volumetric cyan/magenta searchlight shafts slicing through the rain!
  for (int bIdx = 0; bIdx < 2; bIdx++) {
    float fb = float(bIdx);
    vec3 bOrig = vec3((bIdx == 0 ? -4.2 : 4.2), -3.5, ro.z - (20.0 + fb * 14.0));
    float sway = sin(t * (0.42 + fb * 0.16) + fb * 2.4) * 0.36;
    vec3 bDir = normalize(vec3((bIdx == 0 ? 0.32 : -0.32) + sway, 0.94, 0.12));
    vec3 w0 = ro - bOrig;
    float bDot = dot(rd, bDir);
    float denom = max(1.0 - bDot * bDot, 1e-4);
    float sRay = (bDot * dot(bDir, w0) - dot(rd, w0)) / denom;
    float sBeam = (dot(bDir, w0) - bDot * dot(rd, w0)) / denom;
    if (sRay > 0.5 && sRay < hitCap && sBeam > 0.0) {
      float dBeam = length((ro + rd * sRay) - (bOrig + bDir * sBeam));
      float coneW = 0.25 + sBeam * 0.085;
      float beam = exp(-dBeam * dBeam / (coneW * coneW)) * exp(-sBeam * 0.075) * exp(-sRay * 0.025);
      col += (bIdx == 0 ? neonCyan : neonMag) * beam * 0.34;
    }
  }

  // Fine slanted neon rain streaks
  float rx = gl_FragCoord.x + gl_FragCoord.y * 0.08;
  float rainCol = floor(rx * 0.28);
  float rainSpd = 0.8 + hash11(rainCol) * 1.4;
  float rain = pow(max(sin(gl_FragCoord.y * 0.052 + t * 22.0 * rainSpd + rainCol * 13.7), 0.0), 44.0);
  col += neonCyan * rain * 0.09 * step(0.66, hash11(rainCol + 5.1));

  fragColor = vec4(safeColor(col), 1.0);
}
