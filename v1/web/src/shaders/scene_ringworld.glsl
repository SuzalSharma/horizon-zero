// Scene 10: EVENT RING — Colossal Halo-Style Curved Orbital Ringworld
// Fly above a monumental curved megastructure rising all the way up and arching overhead:
// continents, azure oceans, swirling clouds, mountain ridges, day-night terminator, & central hub star!

out vec4 fragColor;

vec3 ringSurfaceColor(vec2 uv, float t, float cloudAmt, float seedOff) {
  // uv.x = around ring circumference [0..TAU], uv.y = across ring width [-1..1]
  float edge = abs(uv.y);
  if (edge > 1.0) return vec3(0.0);

  vec2 p = vec2(uv.x * 4.5, uv.y * 3.8 + seedOff * 2.1);
  float cont = fbm2(p);
  float detail = fbm2(p * 3.4 + vec2(4.2, 1.7));
  float elev = cont * 0.72 + detail * 0.34;

  // Deep turquoise ocean -> sandy coast -> emerald forest -> alpine peaks
  vec3 ocean = mix(vec3(0.015, 0.085, 0.24), vec3(0.03, 0.24, 0.44), smoothstep(0.2, 0.52, elev));
  vec3 land = mix(vec3(0.08, 0.30, 0.14), vec3(0.32, 0.36, 0.20), smoothstep(0.55, 0.74, elev));
  land = mix(land, vec3(0.68, 0.66, 0.64), smoothstep(0.76, 0.90, elev));
  vec3 col = mix(ocean, land, smoothstep(0.49, 0.53, elev));

  // Subtle glittering twilight megacity clusters along coasts
  float coast = smoothstep(0.47, 0.52, elev) * (1.0 - smoothstep(0.52, 0.58, elev));
  float city = pow(max(noise2(p * 26.0), 0.0), 5.0) * coast;
  col += vec3(1.15, 0.78, 0.34) * city * 0.95;

  // Swirling atmospheric cloud ribbons
  float cloud = smoothstep(mix(0.72, 0.38, cloudAmt), 0.90, fbm2(p * 1.45 + vec2(t * 0.08, 0.0)));
  col = mix(col, vec3(0.86, 0.90, 0.96), cloud * 0.72);

  // Gleaming metallic rim retaining walls bordering the atmosphere
  float rim = smoothstep(0.88, 0.97, edge);
  col = mix(col, vec3(0.58, 0.66, 0.78), rim);
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  float t = u_worldTime;
  float ringSpin = mix(0.04, 0.38, u_paramA);
  float cloudAmt = clamp(u_paramB, 0.1, 0.95);
  float sunPhase = mix(0.0, TAU, u_paramC) + t * 0.08;

  // Smooth orbit camera nested inside the colossal curved ringworld!
  float R = 8.2;
  float W = 1.65;
  vec3 ro = vec3(u_camPos.x * 0.42, clamp(u_camPos.y * 0.35 - 1.8, -5.8, 3.5), u_camPos.z * 0.42);
  vec3 rd = getCameraRay(ndc);

  vec3 col = deepSpaceSky(rd, u_seed + 0.29) * 0.95;

  // Radiant hub star hovering near center of the ringworld
  vec3 sunPos = vec3(cos(sunPhase) * 2.1, 0.55 + sin(sunPhase * 0.5) * 0.4, sin(sunPhase) * 2.1);
  vec3 toSun = normalize(sunPos - ro);
  float sDot = max(dot(rd, toSun), 0.0);
  col += vec3(1.15, 0.88, 0.54) * pow(sDot, 16.0) * 0.35;
  col += vec3(2.2, 1.85, 1.35) * smoothstep(0.996, 0.999, sDot) * 1.9;

  // Analytical ray-cylinder intersection (axis along Z, radius R, half-width W)
  float a = rd.x * rd.x + rd.y * rd.y;
  float b = 2.0 * (ro.x * rd.x + ro.y * rd.y);
  float c = ro.x * ro.x + ro.y * ro.y - R * R;
  float disc = b * b - 4.0 * a * c;

  float tBest = 1e6;
  bool hitInner = false;
  bool hitOuter = false;
  vec3 hitP = vec3(0.0);

  if (disc >= 0.0 && a > 1e-5) {
    float sq = sqrt(disc);
    for (int k = 0; k < 2; k++) {
      float th = (k == 0) ? (-b - sq) / (2.0 * a) : (-b + sq) / (2.0 * a);
      if (th > 0.08 && th < tBest) {
        vec3 p = ro + rd * th;
        if (abs(p.z) <= W) {
          tBest = th;
          hitP = p;
          hitInner = (dot(rd, normalize(vec3(p.x, p.y, 0.0))) > 0.0);
          hitOuter = !hitInner;
        }
      }
    }
  }

  // Thin atmospheric halo around outer ring edge
  if (!hitInner && !hitOuter) {
    // Check slightly larger radius for crisp turquoise sky-band glow along arch silhouette!
    float cAtm = ro.x * ro.x + ro.y * ro.y - (R + 0.32) * (R + 0.32);
    float dAtm = b * b - 4.0 * a * cAtm;
    if (dAtm > 0.0 && a > 1e-5) {
      float ta = (-b + sqrt(dAtm)) / (2.0 * a);
      if (ta > 0.08) {
        vec3 ap = ro + rd * ta;
        if (abs(ap.z) < W * 1.12) {
          col += vec3(0.24, 0.68, 1.15) * 0.16;
        }
      }
    }
  }

  if (hitInner || hitOuter) {
    vec3 n = normalize(vec3(hitP.x, hitP.y, 0.0));
    if (hitInner) n = -n;
    vec3 lDir = normalize(sunPos - hitP);
    float ndl = max(dot(n, lDir), 0.0);
    float ang = atan(hitP.y, hitP.x) + t * ringSpin;
    float v = hitP.z / W;

    if (hitInner) {
      vec3 surf = ringSurfaceColor(vec2(ang, v), t, cloudAmt, u_seed);
      // Warm atmospheric Fresnel sky glow wrapping the curving world upward!
      float fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 2.8);
      // Night-side city illumination + vivid sunlit oceans
      float day = smoothstep(-0.08, 0.25, dot(n, lDir));
      vec3 nightGlow = vec3(0.06, 0.12, 0.22) * 0.28 + surf * 0.09;
      col = mix(nightGlow, surf * (0.14 + ndl * 1.18), day);
      col += vec3(0.28, 0.72, 1.18) * fres * (0.25 + 0.65 * day);
      // Specular glint on ringworld oceans
      vec3 halfV = normalize(lDir - rd);
      float spec = pow(max(dot(n, halfV), 0.0), 48.0) * day;
      col += vec3(1.15, 0.92, 0.65) * spec * 0.42;
    } else {
      // Exterior ribbed megastructure titanium hull armor with glowing docking strips!
      float rib = 0.55 + 0.45 * sin(ang * 48.0);
      float panel = step(0.84, fract(v * 9.0));
      float litWin = step(0.76, hash12(floor(vec2(ang * 55.0, v * 28.0))));
      col = vec3(0.11, 0.14, 0.20) * rib * (0.16 + ndl * 0.95);
      col += vec3(0.32, 0.85, 1.25) * (panel * 0.35 + litWin * 0.55);
    }

    // Crisp illuminated twin metallic shadow-square structural struts flanking hub star
    float fog = 1.0 - exp(-tBest * 0.018);
    col = mix(col, vec3(0.04, 0.10, 0.22), fog * 0.35);
  }

  fragColor = vec4(safeColor(col), 1.0);
}
