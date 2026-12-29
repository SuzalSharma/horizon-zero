// Scene 22: SPORE GROVE — v11 Bulletproof Avatar-Pandora Bioluminescent Mushroom Sanctuary
// Zero NaN, blazing fast (zero fbm2 inside mushroom loop)! Polar-folded glowing canopies,
// luminous fluted gill undersides, curved organic stems, misty twilight god-rays, floating
// golden spores, & towering crescent alien moon hanging overhead!

out vec4 fragColor;

float floorHeight(vec2 xz) {
  return -2.2 + 0.34 * sin(xz.x * 0.42) * cos(xz.y * 0.38) + 0.16 * sin(length(xz) * 0.65);
}

float mapSingleMushroom(vec3 q, float h, float capR, out float isCap) {
  vec3 sq = q;
  sq.x -= sin(sq.y * 1.25) * 0.14;
  float stemR = mix(0.14, 0.068, clamp(sq.y / max(h, 0.2), 0.0, 1.0));
  float stem = max(length(sq.xz) - stemR, max(-sq.y, sq.y - h));

  vec3 cq = q - vec3(sin(h * 1.25) * 0.14, h, 0.0);
  float cap = length(cq * vec3(1.0, 2.15, 1.0)) - capR;
  cap = max(cap, -(cq.y + 0.12));
  if (cap < stem) { isCap = 1.0; return cap; }
  isCap = 0.0;
  return stem;
}

vec2 mapGrove(vec3 p, float t) {
  float fy = floorHeight(p.xz);
  vec2 res = vec2(p.y - fy, 0.0);

  // Hero central giant bioluminescent mushroom tree
  float isCap;
  float dHero = mapSingleMushroom(p - vec3(0.0, floorHeight(vec2(0.0)), 0.0), 2.55, 1.38, isCap);
  if (dHero < res.x) res = vec2(dHero, isCap > 0.5 ? 1.0 : 3.0);

  // Polar-folded ring of 6 DISTINCT round bioluminescent mushrooms (fixed sector bisector!)
  float rXZ = length(p.xz);
  float ang = (rXZ > 1e-4) ? atan(p.z, p.x) : 0.0;
  float sec = TAU / 6.0;
  float id = floor(ang / sec + 0.5);
  float a = ang - id * sec;
  float rad = 3.25;
  vec3 fp = vec3(cos(a) * rXZ, p.y, sin(a) * rXZ);
  vec3 mp = vec3(rad, floorHeight(vec2(cos(id * sec) * rad, sin(id * sec) * rad)), 0.0);
  float mh = 1.68 + 0.36 * cos(id * 1.7 + u_seed * 0.6);
  float mcr = 0.86 + 0.14 * sin(id * 2.9);
  float dRing = mapSingleMushroom(fp - mp, mh, mcr, isCap);
  if (dRing < res.x) {
    float capMat = (mod(abs(id), 2.0) < 0.5) ? 2.0 : 1.0;
    res = vec2(dRing, isCap > 0.5 ? capMat : 3.0);
  }
  return res;
}

vec3 groveSky(vec3 rd, float t) {
  vec3 d = normalize(rd + vec3(1e-6));
  vec3 zenith = vec3(0.006, 0.014, 0.042);
  vec3 hor = vec3(0.018, 0.072, 0.135);
  vec3 col = mix(hor, zenith, smoothstep(-0.08, 0.62, d.y));
  col += deepSpaceSky(d, u_seed + 0.63) * smoothstep(0.04, 0.52, d.y) * 0.58;

  // Apollo-grade cratered moon centered cleanly below top HUD bar in open sky!
  vec3 mDir = normalize(vec3(-0.34, 0.06, -1.0));
  vec3 mPos = mDir * 14.0;
  float mR = 1.42;
  float b = dot(mPos, d);
  float disc = b * b - (dot(mPos, mPos) - mR * mR);
  if (disc > 0.0 && b > 0.0 && d.y > 0.05) {
    float th = b - sqrt(disc);
    vec3 mn = normalize(d * th - mPos);
    vec3 mCol = craterMoon(mn, normalize(vec3(-0.78, 0.35, 0.35)), vec3(0.86, 0.96, 1.08), vec3(0.012, 0.028, 0.062), 6.0);
    float edgeAA = smoothstep(0.0, 0.10, disc / (mR * mR));
    col = mix(col, mCol, smoothstep(0.05, 0.14, d.y) * 0.94 * edgeAA);
  }
  return col;
}

void main() {
  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);
  float t = u_worldTime;
  float bio = mix(0.62, 1.48, u_paramA);
  float mist = mix(0.025, 0.082, u_paramB);

  vec3 bg = groveSky(rd, t);
  vec3 cCyan = vec3(0.10, 1.18, 0.98);
  vec3 cViolet = vec3(1.08, 0.28, 1.24);
  vec3 cAmber = vec3(1.25, 0.82, 0.32);

  int steps = (u_quality == 0) ? 46 : (u_quality == 1) ? 62 : 76;
  float dist = 0.0;
  float mat = 0.0;
  bool hit = false;
  vec3 p = ro;
  vec3 glow = vec3(0.0);

  for (int i = 0; i < 76; i++) {
    if (i >= steps) break;
    p = ro + rd * dist;
    vec2 m = mapGrove(p, t);
    // Soft bioluminescent aura wrapping hero canopy & ring
    float dHeroGlow = length(p - vec3(0.0, 0.4, 0.0));
    glow += cCyan * exp(-dHeroGlow * 0.95) * 0.012 * bio;
    if (m.x < 0.018 * (1.0 + dist * 0.04)) {
      hit = true;
      mat = m.y;
      break;
    }
    dist += max(m.x * 0.78, 0.045);
    if (dist > 34.0) break;
  }

  vec3 col = bg;
  if (hit) {
    float e = 0.024;
    float d0 = mapGrove(p, t).x;
    vec3 n = normalize(vec3(
      mapGrove(p + vec3(e, 0.0, 0.0), t).x - d0,
      mapGrove(p + vec3(0.0, e, 0.0), t).x - d0,
      mapGrove(p + vec3(0.0, 0.0, e), t).x - d0
    ) + vec3(1e-6));
    float ndv = clamp(dot(n, -rd), 0.0, 1.0);
    float fres = pow(max(1.0 - ndv, 0.0), 2.5);
    // 4-tap hemispheric AO casts realistic soft shadows under every mushroom cap!
    float ao = 0.0, wAO = 1.0;
    for (int j = 1; j <= 4; j++) {
      float h = 0.16 * float(j);
      ao += (h - mapGrove(p + n * h, t).x) * wAO;
      wAO *= 0.62;
    }
    ao = clamp(1.0 - ao * 1.15, 0.22, 1.0);
    vec3 lMoon = normalize(vec3(0.22, 0.38, -1.0));
    vec3 env = envReflection(reflect(rd, n), cCyan * 0.45, cViolet * 0.45);

    if (mat > 0.5 && mat < 2.5) {
      // Silky translucent Avatar umbrella dome with crisp radial bioluminescent ribs & tiny pin-light spores
      vec3 gCol = (mat < 1.5) ? cCyan : cViolet;
      float radAng = atan(p.z, p.x + 1e-5);
      float ribs = 0.45 + 0.55 * pow(max(0.5 + 0.5 * sin(radAng * 32.0), 0.0), 2.5);
      float pin = pow(max(noise3(p * 34.0 + vec3(0.0, t * 0.04, 0.0)), 0.0), 9.0) * 3.8;
      float gill = smoothstep(0.18, -0.45, n.y) * (0.45 + 0.55 * sin(radAng * 36.0));
      vec3 capBase = gCol * (0.08 + 0.16 * ribs);
      col = pbrDirect(n, -rd, lMoon, vec3(0.55, 0.78, 1.05), capBase, 0.0, 0.22) * ao;
      col += pbrIBL(n, -rd, capBase, 0.04, 0.20, env * 0.48, capBase * 0.28, ao);
      col += gCol * (0.72 * fres + 0.34 * ribs * (0.25 + 0.75 * fres) + 0.65 * pin + 0.96 * gill) * bio * ao;
    } else if (mat > 2.5) {
      // Fibrous translucent pale teal stem with subtle vertical ridges
      float fiber = 0.72 + 0.28 * sin(atan(p.z, p.x + 1e-5) * 18.0 + p.y * 4.0);
      vec3 stemC = vec3(0.06, 0.14, 0.20) * fiber;
      col = pbrDirect(n, -rd, lMoon, vec3(0.45, 0.68, 0.92), stemC, 0.0, 0.68) * ao;
      col += mix(cCyan, cViolet, 0.32) * (0.18 + 0.48 * fres) * bio * 0.52 * ao;
    } else {
      // Velvety moss hill + glistening twilight rain puddles reflecting glowing caps!
      float moss = noise2(p.xz * 2.2) * 0.62 + noise2(p.xz * 5.8) * 0.38;
      float puddle = smoothstep(0.58, 0.80, noise2(p.xz * 0.85 + 2.4));
      vec3 fn = normalize(n + vec3((moss - 0.5) * 0.18 * (1.0 - puddle), 0.0, (moss - 0.5) * 0.18 * (1.0 - puddle)));
      float underHero = exp(-length(p.xz) * 0.68);
      float underRing = exp(-abs(length(p.xz) - 3.25) * 1.15);
      vec3 mAlb = mix(vec3(0.010, 0.032, 0.042), vec3(0.022, 0.048, 0.038), moss);
      // Real 1-bounce puddle reflection of glowing mushroom caps above!
      vec3 poolEnv = env;
      if (puddle > 0.12) {
        vec3 rDir = reflect(rd, fn);
        float rDist = 0.1;
        for (int k = 0; k < 16; k++) {
          vec3 rp = p + fn * 0.06 + rDir * rDist;
          vec2 rm = mapGrove(rp, t);
          if (rm.x < 0.04) {
            poolEnv = (rm.y > 0.5 && rm.y < 1.5) ? cCyan * 1.15 : (rm.y > 1.5 && rm.y < 2.5) ? cViolet * 1.15 : poolEnv * 0.3;
            break;
          }
          rDist += max(rm.x * 0.85, 0.12);
          if (rDist > 9.0) break;
        }
      }
      col = pbrDirect(fn, -rd, lMoon, vec3(0.42, 0.65, 0.95), mAlb, 0.0, mix(0.84, 0.05, puddle)) * ao;
      col += pbrIBL(fn, -rd, mAlb, 0.04, mix(0.80, 0.05, puddle), poolEnv * (0.18 + 0.95 * puddle), mAlb * 0.4, ao);
      col += mix(cCyan, cViolet, moss) * (underHero * 0.46 + underRing * 0.34) * bio * ao;
    }
    col = mix(col, bg + cCyan * 0.05, 1.0 - exp(-dist * mist));
  }

  // Drifting golden firefly spores
  for (int l = 0; l < 2; l++) {
    vec3 sp = rd * (l == 0 ? 16.0 : 28.0) + vec3(sin(t * 0.22) * 0.8, -t * 0.28, cos(t * 0.18) * 0.6);
    vec3 id = floor(sp);
    vec3 f = fract(sp) - 0.5;
    vec3 rnd = hash33(id + float(l) * 23.1);
    if (rnd.x > 0.94) {
      float dd = length(f - (rnd - 0.5) * 0.55);
      float tw = 0.5 + 0.5 * sin(t * 3.4 + rnd.y * 18.0);
      col += mix(cAmber, cCyan, rnd.z) * exp(-dd * dd * 115.0) * tw * 0.95;
    }
  }

  fragColor = vec4(safeColor(col + glow), 1.0);
}
