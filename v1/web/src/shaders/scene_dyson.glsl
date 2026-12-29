// Scene 15: DYSON SPHERE — v11 Dark-Titanium Kardashev Type-II Megastructure
// Eliminates chunky voxel blocks & pastel washout! Sleek dark-titanium spherical geodesic
// trusswork & armor bands, sharp electric cyan conduits, deep molten orange star inside,
// & smooth anti-aliased segmented orbital energy-harvester ring.

out vec4 fragColor;

void main() {
  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float openGap = mix(0.32, 0.62, u_paramA);
  float starHeat = mix(0.85, 1.38, u_paramB);
  float conduitGlow = mix(0.55, 1.55, u_paramC);

  vec3 col = deepSpaceSky(rd, u_seed + 0.49) * 0.85;
  vec3 coreCol = vec3(1.55, 0.56, 0.12) * starHeat;
  vec3 techCol = mix(vec3(0.10, 0.86, 1.48), vec3(0.24, 1.25, 0.92), fract(u_seed * 0.41));

  // Deep molten orange internal Dyson star
  float starR = 1.62;
  float bS = dot(ro, rd);
  float discS = bS * bS - (dot(ro, ro) - starR * starR);
  float tHit = 1e6;
  bool hitStar = false;
  if (discS > 0.0) {
    float th = -bS - sqrt(discS);
    if (th > 0.0) {
      tHit = th; hitStar = true;
      vec3 sp = ro + rd * th;
      vec3 sn = normalize(sp);
      float ndv = clamp(dot(sn, -rd), 0.0, 1.0);
      float gran = ridgedFbm3(sn * 7.2 + vec3(t * 0.20, -t * 0.14, 0.0));
      col = mix(vec3(0.95, 0.16, 0.02), vec3(1.78, 0.88, 0.18), gran) * (0.45 + 0.92 * pow(ndv, 0.62)) * starHeat;
      col += vec3(1.55, 0.30, 0.04) * pow(max(1.0 - ndv, 0.0), 3.0) * 1.15;
    }
  }

  // Sleek dark-titanium spherical lattice shell (zero voxel square blobs!)
  float shellR = 3.15;
  float bD = dot(ro, rd);
  float discD = bD * bD - (dot(ro, ro) - shellR * shellR);
  bool hitFrontShell = false;
  if (discD > 0.0) {
    float sq = sqrt(discD);
    for (int side = 1; side >= 0; side--) {
      float th = (side == 0) ? (-bD - sq) : (-bD + sq);
      if (th <= 0.05 || (side == 0 && th > tHit)) continue;
      if (side == 1 && hitStar && th > tHit) continue;
      vec3 p = ro + rd * th;
      vec3 n = normalize(p);
      vec3 rn = n;
      rn.xz = rot2(t * 0.08) * rn.xz;
      rn.xy = rot2(0.18) * rn.xy;

      float lat = asin(clamp(rn.y, -1.0, 1.0));
      float lon = atan(rn.z, rn.x);
      float eqSlot = smoothstep(0.05, 0.12, abs(lat));
      float latTruss = smoothstep(0.91, 0.96, abs(cos(lat * 6.0)));
      float lonFreq = mix(6.0, 12.0, smoothstep(0.95, 0.25, abs(rn.y)));
      float lonTruss = smoothstep(0.90, 0.95, abs(cos(lon * lonFreq)));
      float diagTruss = smoothstep(0.94, 0.985, abs(cos(lon * 6.0 + lat * 6.0))) * eqSlot;
      // Clean shuttered solar-collector armor panels aligned to spherical grid!
      vec2 tileId = floor(vec2(lon / TAU * 12.0, lat / PI * 6.0));
      float plateOn = step(openGap, hash12(tileId + 7.3)) * eqSlot;
      float solid = max(max(latTruss, lonTruss * eqSlot), max(diagTruss * 0.85, plateOn));
      if (solid < 0.38) continue;

      vec3 surfN = (side == 0) ? n : -n;
      vec3 V = -rd;
      float ndv = clamp(dot(surfN, V), 0.0, 1.0);
      float fres = pow(max(1.0 - ndv, 0.0), 3.2);
      vec3 reflDir = reflect(rd, surfN);
      vec3 envSpec = envReflection(reflDir, vec3(0.32, 0.72, 1.18), vec3(0.08, 0.14, 0.28));

      // Micro-panel greeble seams & brushed titanium roughness variation (NO blocky voxels!)
      float panelSeam = smoothstep(0.92, 0.985, abs(sin(lat * 30.0))) + smoothstep(0.95, 0.99, abs(sin(lon * 36.0)));
      float brushed = noise2(vec2(lon * 28.0, lat * 90.0));
      float rough = mix(0.24, 0.46, brushed) + clamp(panelSeam * 0.25, 0.0, 0.3);
      vec3 albedo = mix(vec3(0.048, 0.058, 0.082), vec3(0.018, 0.024, 0.036), clamp(panelSeam, 0.0, 1.0));

      // Real Cook-Torrance GGX PBR lighting: cool key light + blazing molten underside glow!
      vec3 keyL = normalize(vec3(0.72, 0.56, 0.42));
      vec3 panelCol = pbrDirect(surfN, V, keyL, vec3(0.95, 1.12, 1.38) * 1.45, albedo, 0.88, rough);
      panelCol += pbrIBL(surfN, V, albedo, 0.88, rough, envSpec * 0.58, vec3(0.02, 0.03, 0.055), 1.0 - clamp(panelSeam * 0.35, 0.0, 0.45));

      // Incandescent chamfered cut edges glowing orange where internal starlight escapes vents!
      float ventEdge = smoothstep(0.14, 0.04, abs(abs(lat) - 0.11));
      float conduit = smoothstep(0.972, 0.994, max(abs(cos(lat * 6.0)), abs(cos(lon * 6.0)))) * conduitGlow;
      float innerBounce = (side == 1) ? 0.26 : 0.003;
      panelCol += coreCol * (innerBounce * 0.26 + ventEdge * 0.28 * (side == 1 ? 1.0 : 0.08) + fres * (side == 1 ? 0.36 : 0.06));
      panelCol += techCol * conduit * 0.82;
      col = panelCol;
      if (side == 0) { tHit = th; hitFrontShell = true; }
    }
  }

  // Smooth beveled gunmetal orbital harvester ring (r = 4.42)
  vec3 rNorm = normalize(vec3(0.16, 0.97, 0.16));
  float dn = dot(rd, rNorm);
  if (abs(dn) > 1e-4) {
    float rt = -dot(ro, rNorm) / dn;
    if (rt > 0.1 && rt < tHit) {
      vec3 rp = ro + rd * rt;
      float rr = length(rp);
      if (rr > 4.08 && rr < 4.76) {
        float ang = atan(rp.z, rp.x) - t * 0.18;
        float fSeg = fract(ang / TAU * 18.0);
        float seg = smoothstep(0.08, 0.14, fSeg) * smoothstep(0.92, 0.86, fSeg);
        if (seg > 0.12) {
          float innerGlow = exp(-(rr - 4.08) * 7.5);
          float outerRim = smoothstep(4.64, 4.75, rr);
          vec3 envR = envReflection(reflect(rd, rNorm), vec3(0.28, 0.72, 1.18), vec3(0.06, 0.12, 0.28));
          vec3 rc = vec3(0.008, 0.012, 0.022) + envR * 0.32 + techCol * outerRim * 1.12 * conduitGlow + coreCol * innerGlow * 0.55;
          col = mix(col, rc, seg * 0.96);
        }
      }
    }
  }

  // Inner star corona halo (occluded cleanly behind solid front titanium plates!)
  if (!hitFrontShell) {
    float b = length(cross(ro, rd));
    col += coreCol * exp(-max(b - starR, 0.0) * 1.45) * smoothstep(0.0, 1.5, -dot(ro, rd)) * 0.24;
  }
  for (int i = 0; i < 20; i++) {
    float s = 0.8 + float(i) * 0.72;
    vec3 p = ro + rd * s;
    float dAxis = length(p.xz);
    if (abs(p.y) > 3.1 && dAxis < 0.72) {
      float pulse = 0.6 + 0.4 * sin(abs(p.y) * 3.8 - t * 10.5);
      col += techCol * exp(-dAxis * dAxis * 26.0) * exp(-abs(p.y) * 0.11) * pulse * conduitGlow * 0.34;
    }
  }

  fragColor = vec4(safeColor(col), 1.0);
}
