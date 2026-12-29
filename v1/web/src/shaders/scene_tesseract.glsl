// Scene 11: TESSERACT — True 4D Rotating Hypercube & Infinite Interstellar Golden Memory Atrium
// Projects all 16 vertices & 32 edges of a 4D hypercube (XW/YW/ZW plane rotations) directly in 3D,
// suspended inside a towering volumetric amber-lit infinite dimensional lattice!

out vec4 fragColor;

float sdSeg(vec3 p, vec3 a, vec3 b) {
  vec3 pa = p - a, ba = b - a;
  float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
  return length(pa - ba * h);
}

vec3 project4D(vec4 v, float aXW, float aYW, float aZW) {
  // Rotate in XW plane
  float c = cos(aXW), s = sin(aXW);
  v.xw = mat2(c, -s, s, c) * v.xw;
  // Rotate in YW plane
  c = cos(aYW); s = sin(aYW);
  v.yw = mat2(c, -s, s, c) * v.yw;
  // Rotate in ZW plane
  c = cos(aZW); s = sin(aZW);
  v.zw = mat2(c, -s, s, c) * v.zw;

  // Perspective projection from 4D -> 3D (eye at w = 3.2)
  float wDist = 3.1;
  float scale = 2.65 / max(wDist - v.w, 0.45);
  return v.xyz * scale;
}

float evalAtrium(vec3 p, float t, float dens) {
  // Infinite repeating golden Interstellar bookcase/memory-thread lattice surrounding the hypercube!
  vec3 q = p;
  float cell = 4.6;
  vec3 g = mod(q + cell * 0.5, cell) - cell * 0.5;
  // Keep central viewing chamber hollow so the 4D hypercube commands the frame!
  float coreCut = length(p) - 4.3;
  float px = max(abs(g.y) - 0.045, abs(g.z) - 0.045);
  float py = max(abs(g.x) - 0.045, abs(g.z) - 0.045);
  float pz = max(abs(g.x) - 0.045, abs(g.y) - 0.045);
  float lat = min(min(px, py), pz);
  return max(lat, -coreCut * dens);
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / u_res) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  float t = u_worldTime;
  float rotSpd = mix(0.18, 1.15, u_paramA);
  float beamAmt = mix(0.35, 1.45, u_paramB);
  float latticeOn = mix(0.55, 1.0, u_paramC);

  float aXW = t * 0.45 * rotSpd;
  float aYW = t * 0.31 * rotSpd + 0.6;
  float aZW = t * 0.23 * rotSpd + 1.2;

  // Precompute all 16 projected hypercube vertices once per pixel
  vec3 vtx[16];
  for (int i = 0; i < 16; i++) {
    vec4 v4 = vec4(
      (i & 1) != 0 ? 1.0 : -1.0,
      (i & 2) != 0 ? 1.0 : -1.0,
      (i & 4) != 0 ? 1.0 : -1.0,
      (i & 8) != 0 ? 1.0 : -1.0
    );
    vtx[i] = project4D(v4, aXW, aYW, aZW);
  }

  vec3 gold = mix(vec3(1.25, 0.80, 0.28), vec3(0.45, 0.92, 1.32), fract(u_seed * 0.37));
  vec3 cyan = mix(vec3(0.24, 0.88, 1.32), vec3(1.18, 0.42, 0.86), fract(u_seed * 0.63));
  vec3 bg = vec3(0.012, 0.008, 0.006);

  // Subtle volumetric amber background gradient (warm cathedral bulk space!)
  bg += gold * exp(-abs(rd.y) * 4.5) * 0.08 * beamAmt;
  bg += deepSpaceSky(rd, u_seed + 0.57) * 0.16;

  vec3 col = bg;

  // Analytical distance accumulation over ALL 32 exact 4D edges (razor sharp, zero aliasing!)
  vec3 glow = vec3(0.0);
  int steps = (u_quality == 0) ? 44 : (u_quality == 1) ? 58 : (u_quality == 2) ? 74 : 96;
  float maxD = 22.0;
  float dt = maxD / float(steps);
  float dist = 0.4;
  bool hitLat = false;
  vec3 latP = ro;

  // Check ray-to-edge closest approach directly (analytic 32 edges — blazing fast!)
  for (int i = 0; i < 16; i++) {
    for (int bit = 0; bit < 4; bit++) {
      int j = i | (1 << bit);
      if (j <= i) continue;
      vec3 A = vtx[i];
      vec3 B = vtx[j];
      vec3 AB = B - A;
      float lenAB = length(AB);
      vec3 uAB = AB / max(lenAB, 1e-4);
      vec3 w0 = ro - A;
      float b = dot(rd, uAB);
      float denom = max(1.0 - b * b, 1e-4);
      float d = dot(rd, w0);
      float e = dot(uAB, w0);
      float s = max((b * e - d) / denom, 0.0);
      float u = clamp((e - b * d) / denom, 0.0, lenAB);
      vec3 pR = ro + rd * s;
      vec3 pE = A + uAB * u;
      float dEdge = length(pR - pE);
      if (dEdge < 0.42) {
        float core = exp(-dEdge * dEdge * 135.0);
        float halo = exp(-dEdge * 16.0) * 0.20;
        // Inner W-edges glow brilliant cyan; outer XYZ-edges gleam molten gold!
        vec3 eCol = (bit == 3) ? cyan : gold;
        glow += eCol * (core * 1.15 + halo * beamAmt) * exp(-s * 0.045);
      }
    }
  }

  // Soft glowing 16-vertex crystal nodes
  for (int i = 0; i < 16; i++) {
    vec3 oc = vtx[i] - ro;
    float s = dot(oc, rd);
    if (s > 0.0) {
      float dn = length(oc - rd * s);
      if (dn < 0.5) {
        glow += mix(gold, vec3(1.4, 1.3, 1.1), 0.45) * (exp(-dn * dn * 72.0) * 1.2 + exp(-dn * 11.0) * 0.16);
      }
    }
  }

  // Infinite golden dimensional bookcase / memory lattice enveloping the Tesseract!
  for (int i = 0; i < 96; i++) {
    if (i >= steps) break;
    latP = ro + rd * dist;
    float d = evalAtrium(latP, t, latticeOn);
    if (d < 0.015) { hitLat = true; break; }
    dist += max(d * 0.85, 0.08);
    if (dist > maxD) break;
  }

  if (hitLat) {
    float fog = exp(-dist * 0.11);
    float pulse = 0.55 + 0.45 * sin(latP.y * 1.8 - t * 2.4 + latP.x * 0.7);
    col = mix(bg, mix(gold * 0.85, vec3(1.0, 0.62, 0.22), pulse) * (0.45 + 0.65 * pulse), fog);
  }

  // Delicate center quantum seed aura
  float bc = length(cross(ro, rd));
  glow += mix(gold, cyan, 0.5 + 0.5 * sin(t * 0.9)) * exp(-bc * 1.9) * 0.18 * (0.85 + 0.3 * u_audioBass);

  col += glow;
  fragColor = vec4(safeColor(col), 1.0);
}
