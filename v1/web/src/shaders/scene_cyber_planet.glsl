// Scene 20: TERRA EXODUS — v10 8K-Detail Low-Orbit Exoplanet Edition
// Crisp fractal coastlines, mountain shadows, turquoise continental shelves,
// fibrous swirling hurricane cloud bands, pinpoint golden city-light networks & razor Rayleigh limb!

out vec4 fragColor;

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;

  float rotSpd = mix(0.035, 0.24, u_paramA);
  float cloudAmt = clamp(u_paramB, 0.1, 0.95);
  float sunAng = mix(-0.75, 1.35, u_paramC) + t * 0.035;
  vec3 sunDir = normalize(vec3(cos(sunAng), 0.20, sin(sunAng)));

  float pR = 3.1;
  vec3 col = deepSpaceSky(rd, u_seed + 0.19);
  float sDot = max(dot(rd, sunDir), 0.0);
  col += vec3(1.25, 0.92, 0.58) * pow(sDot, 64.0) * 1.15;

  float b = dot(ro, rd);
  float c = dot(ro, ro) - pR * pR;
  float disc = b * b - c;

  if (disc > 0.0) {
    float th = -b - sqrt(disc);
    if (th > 0.0) {
      vec3 p = ro + rd * th;
      vec3 n = normalize(p);
      vec3 rn = n;
      rn.xz = rot2(t * rotSpd) * rn.xz;

      // 8K-detail NASA Blue Marble domain-warped continents + latitude desert/jungle/tundra biomes!
      float warp = fbm3Fast(rn * 2.0 + vec3(u_seed * 0.4));
      float cont = fbm3(rn * 2.75 + vec3(warp * 0.88));
      float ridge = ridgedFbm3(rn * 8.4 + vec3(warp * 0.45));
      float micro = fbm3(rn * 19.0);
      float elev = cont * 0.68 + ridge * 0.18 + micro * 0.18;
      float lat = abs(rn.y);

      vec3 deepSea = vec3(0.004, 0.022, 0.095);
      vec3 midSea = vec3(0.008, 0.068, 0.21);
      vec3 reef = vec3(0.018, 0.34, 0.46);
      vec3 ocean = mix(deepSea, midSea, smoothstep(0.28, 0.46, elev));
      ocean = mix(ocean, reef, smoothstep(0.45, 0.502, elev));

      // Latitude-accurate climate belts (equatorial rainforest -> Sahara deserts -> temperate -> alpine)
      float arid = smoothstep(0.14, 0.32, lat) * (1.0 - smoothstep(0.46, 0.62, lat));
      float humidity = clamp(fbm3Fast(rn * 5.2 + 3.4) - arid * 0.45, 0.0, 1.0);
      vec3 jungle = vec3(0.022, 0.115, 0.042);
      vec3 tempForest = vec3(0.055, 0.165, 0.065);
      vec3 sahara = vec3(0.56, 0.40, 0.22);
      vec3 rock = vec3(0.32, 0.28, 0.24);
      vec3 snow = vec3(0.86, 0.90, 0.95);
      vec3 land = mix(sahara, mix(tempForest, jungle, smoothstep(0.0, 0.25, 0.35 - lat)), smoothstep(0.28, 0.58, humidity));
      land = mix(land, rock, smoothstep(0.64, 0.78, elev));
      land = mix(land, snow, smoothstep(0.76, 0.88, elev + ridge * 0.10));

      float isLand = smoothstep(0.496, 0.508, elev);
      vec3 surf = mix(ocean, land, isLand);
      float ice = smoothstep(0.79, 0.89, lat + micro * 0.11);
      surf = mix(surf, snow, ice);

      // Real tangent-basis mountain relief normal for dramatic sunlit terminator shadows!
      vec3 tang = normalize(cross(vec3(0.0, 1.0, 0.01), n));
      vec3 bitg = cross(n, tang);
      float mDx = fbm3Fast((rn + vec3(0.06, 0.0, 0.0)) * 8.5) - fbm3Fast((rn - vec3(0.06, 0.0, 0.0)) * 8.5);
      float mDz = fbm3Fast((rn + vec3(0.0, 0.0, 0.06)) * 8.5) - fbm3Fast((rn - vec3(0.0, 0.0, 0.06)) * 8.5);
      vec3 litN = normalize(n - (tang * mDx + bitg * mDz) * mix(0.10, 1.85, isLand));

      // Crisp wispy cyclonic cloud spirals + projected cloud shadows cast onto surface below!
      vec3 cn = n;
      cn.xz = rot2(t * rotSpd * 1.25 + 0.5) * cn.xz;
      float cw = fbm3Fast(cn * 2.5);
      float cTex = fbm3(cn * 5.4 + vec3(cw * 1.4, -cw * 0.85, 0.0));
      float clouds = smoothstep(mix(0.68, 0.40, cloudAmt), 0.90, cTex);
      // Sample clouds shifted slightly toward sun to cast real soft shadows on continents & ocean!
      vec3 cShN = normalize(cn + sunDir * 0.048);
      float cShTex = fbm3Fast(cShN * 5.4 + vec3(cw * 1.4, -cw * 0.85, 0.0));
      float cloudShadow = 1.0 - 0.58 * smoothstep(mix(0.66, 0.38, cloudAmt), 0.92, cShTex);

      float ndl = dot(n, sunDir);
      float day = smoothstep(-0.08, 0.24, ndl);
      float ndv = clamp(dot(n, -rd), 0.0, 1.0);

      // Physical GGX ocean sun glint + warm terminator Mie scatter
      float oceanRough = mix(0.11, 0.28, micro);
      vec3 oceanSpec = pbrDirect(n, -rd, sunDir, vec3(2.2, 1.65, 1.15), vec3(0.04), 0.0, oceanRough) * (1.0 - isLand) * (1.0 - clouds) * day * cloudShadow;
      float dayLit = (0.02 + max(dot(litN, sunDir), 0.0) * 1.22) * cloudShadow;
      vec3 dayCol = mix(surf * dayLit, vec3(0.94, 0.95, 0.99) * (0.06 + max(ndl, 0.0) * 1.06), clouds * 0.84) + oceanSpec;

      // Ultra-crisp pinpoint golden metropolis spark clusters (zero blobby melted gold!)
      float region = smoothstep(0.46, 0.76, fbm3Fast(rn * 6.8));
      float sparks = pow(max(noise3(rn * 88.0), 0.0), 10.5);
      float hubs = pow(max(noise3(rn * 48.0 + 3.1), 0.0), 9.0);
      float coast = smoothstep(0.485, 0.515, elev) * (1.0 - smoothstep(0.53, 0.64, elev));
      vec3 cityLights = vec3(1.55, 0.88, 0.28) * (sparks * 2.4 + hubs * 2.2) * region * (coast * 2.2 + isLand * 0.65) * (1.0 - ice) * (1.0 - clouds * 0.82);

      // Delicate emerald-cyan polar aurora ribbons crowning the night-side poles
      float aurBand = exp(-pow((lat - 0.82) * 16.0, 2.0));
      float aurWave = pow(max(0.5 + 0.5 * sin(atan(rn.z, rn.x) * 6.0 + t * 0.85 + warp * 4.0), 0.0), 3.0);
      vec3 aurora = vec3(0.14, 1.15, 0.78) * aurBand * aurWave * (1.0 - day * 0.85) * 0.75;

      col = mix(cityLights + aurora + surf * 0.008, dayCol + aurora * 0.2, day);

      // Thin electric sapphire Rayleigh halo with warm amber sunset terminator glow!
      float limb = pow(1.0 - ndv, 4.2);
      vec3 atmo = mix(vec3(0.14, 0.58, 1.38), vec3(1.35, 0.44, 0.14), smoothstep(0.10, -0.06, ndl) * smoothstep(-0.28, -0.04, ndl));
      col += atmo * limb * (0.24 + 1.05 * max(ndl + 0.20, 0.0));
    }
  } else {
    float hAtmo = max(length(cross(ro, rd)) - pR, 0.0);
    if (hAtmo < 0.65) {
      col += vec3(0.18, 0.64, 1.42) * exp(-hAtmo * 9.5) * 0.78;
    }
  }

  fragColor = vec4(safeColor(col), 1.0);
}
