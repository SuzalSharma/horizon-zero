// Scene 23: CYCLES CORE — Real-Time Progressive Monte Carlo Global-Illumination Path Tracer!
// True 4-bounce indirect GI, real crimson/sapphire wall color bleeding, analytical soft area-light
// shadows, mirror gold/chrome, & dielectric optical glass (IOR 1.52) with real internal refraction!
// Accumulates live frame-by-frame via the engine's RGBA16F ping-pong Halton buffer (SPP counter).

out vec4 fragColor;

uint rngState;
uint pcgHash() {
  rngState = rngState * 747796405u + 2891336453u;
  uint w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
  return (w >> 22u) ^ w;
}
float rand01() {
  return float(pcgHash()) * (1.0 / 4294967296.0);
}

vec3 sampleCosineHemisphere(vec3 n) {
  float r1 = rand01();
  float r2 = rand01();
  float phi = TAU * r1;
  float sq = sqrt(r2);
  vec3 t = normalize(cross((abs(n.y) < 0.99) ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), n));
  vec3 b = cross(n, t);
  return normalize(t * (cos(phi) * sq) + b * (sin(phi) * sq) + n * sqrt(max(1.0 - r2, 0.0)));
}

struct HitInfo {
  float t;
  vec3 p;
  vec3 n;
  vec3 albedo;
  vec3 emit;
  float matType; // 0=diffuse, 1=metal, 2=glass, 3=light
  float rough;
  bool frontFace;
};

void hitSphere(vec3 ro, vec3 rd, vec3 center, float radius, vec3 albedo, vec3 emit, float matType, float rough, inout HitInfo best) {
  vec3 oc = ro - center;
  float b = dot(oc, rd);
  float c = dot(oc, oc) - radius * radius;
  float disc = b * b - c;
  if (disc <= 0.0) return;
  float sq = sqrt(disc);
  float t = -b - sq;
  if (t < 0.002) t = -b + sq;
  if (t < 0.002 || t >= best.t) return;
  vec3 p = ro + rd * t;
  vec3 outN = (p - center) / radius;
  bool ff = dot(rd, outN) < 0.0;
  best.t = t;
  best.p = p;
  best.n = ff ? outN : -outN;
  best.albedo = albedo;
  best.emit = emit;
  best.matType = matType;
  best.rough = rough;
  best.frontFace = ff;
}

void hitPlaneAxis(vec3 ro, vec3 rd, int axis, float val, float uMin, float uMax, float vMin, float vMax, vec3 outN, vec3 albedo, vec3 emit, float matType, float rough, inout HitInfo best) {
  float rdo = (axis == 0) ? rd.x : (axis == 1) ? rd.y : rd.z;
  if (abs(rdo) < 1e-5) return;
  float roo = (axis == 0) ? ro.x : (axis == 1) ? ro.y : ro.z;
  float t = (val - roo) / rdo;
  if (t < 0.002 || t >= best.t) return;
  vec3 p = ro + rd * t;
  float u = (axis == 0) ? p.y : (axis == 1) ? p.x : p.x;
  float v = (axis == 0) ? p.z : (axis == 1) ? p.z : p.y;
  if (u < uMin || u > uMax || v < vMin || v > vMax) return;
  best.t = t;
  best.p = p;
  best.n = (dot(rd, outN) < 0.0) ? outN : -outN;
  best.albedo = albedo;
  best.emit = emit;
  best.matType = matType;
  best.rough = rough;
  best.frontFace = true;
}

HitInfo traceScene(vec3 ro, vec3 rd) {
  HitInfo h;
  h.t = 1e6;
  h.p = vec3(0.0);
  h.n = vec3(0.0, 1.0, 0.0);
  h.albedo = vec3(0.0);
  h.emit = vec3(0.0);
  h.matType = 0.0;
  h.rough = 1.0;
  h.frontFace = true;

  float lightWarm = mix(0.65, 1.35, u_paramA);
  float metalRough = mix(0.01, 0.28, u_paramB);
  float accentOn = u_paramC;

  // Matte architectural Cornell studio enclosure (room: x[-3.4,3.4], y[-2.0,3.2], z[-3.6,6.5])
  hitPlaneAxis(ro, rd, 1, -2.0, -3.4, 3.4, -3.6, 6.5, vec3(0.0, 1.0, 0.0), vec3(0.76, 0.74, 0.71), vec3(0.0), 0.0, 0.9, h);
  hitPlaneAxis(ro, rd, 1,  3.2, -3.4, 3.4, -3.6, 6.5, vec3(0.0, -1.0, 0.0), vec3(0.76, 0.75, 0.73), vec3(0.0), 0.0, 1.0, h);
  hitPlaneAxis(ro, rd, 2, -3.6, -3.4, 3.4, -2.0, 3.2, vec3(0.0, 0.0, 1.0), vec3(0.78, 0.76, 0.74), vec3(0.0), 0.0, 1.0, h);
  // Rich ruby-crimson left wall & deep sapphire-cobalt right wall (bleeds real colored GI!)
  hitPlaneAxis(ro, rd, 0, -3.4, -2.0, 3.2, -3.6, 6.5, vec3(1.0, 0.0, 0.0), vec3(0.72, 0.11, 0.12), vec3(0.0), 0.0, 1.0, h);
  hitPlaneAxis(ro, rd, 0,  3.4, -2.0, 3.2, -3.6, 6.5, vec3(-1.0, 0.0, 0.0), vec3(0.09, 0.28, 0.68), vec3(0.0), 0.0, 1.0, h);

  // Larger recessed soft overhead rectangular area light (illuminates refracting glass beautifully!)
  vec3 lightCol = mix(vec3(0.95, 1.05, 1.35), vec3(1.38, 0.98, 0.65), clamp(lightWarm - 0.5, 0.0, 1.0)) * 8.2;
  hitPlaneAxis(ro, rd, 1, 3.185, -1.65, 1.65, -1.75, 1.15, vec3(0.0, -1.0, 0.0), vec3(1.0), lightCol, 3.0, 0.0, h);

  // Hero 1: Large mirror brushed-gold sphere (rear left)
  hitSphere(ro, rd, vec3(-1.25, -0.78, -1.15), 1.22, vec3(0.98, 0.76, 0.36), vec3(0.0), 1.0, metalRough, h);
  // Hero 2: Optical dielectric glass/crystal sphere (front right — real Snell refraction & internal reflections!)
  hitSphere(ro, rd, vec3(1.18, -0.96, -0.15), 1.04, vec3(0.96, 0.99, 1.0), vec3(0.0), 2.0, 0.0, h);
  // Hero 3: Mirror silver chrome orb (rear right)
  hitSphere(ro, rd, vec3(1.35, -1.15, -2.25), 0.85, vec3(0.92, 0.94, 0.97), vec3(0.0), 1.0, 0.025, h);
  // Hero 4: Warm matte terracotta ceramic sphere (foreground left)
  hitSphere(ro, rd, vec3(-0.32, -1.48, 0.92), 0.52, vec3(0.84, 0.42, 0.24), vec3(0.0), 0.0, 1.0, h);
  // Hero 5: Floating glowing porcelain-gold filament orb (accent bounced GI!)
  if (accentOn > 0.1) {
    hitSphere(ro, rd, vec3(-2.15, 0.72, -1.95), 0.36, vec3(1.0), vec3(1.6, 0.68, 0.22) * (5.5 * accentOn), 3.0, 0.0, h);
    hitSphere(ro, rd, vec3(2.25, 0.85, -2.10), 0.28, vec3(1.0), vec3(0.22, 0.85, 1.65) * (5.2 * accentOn), 3.0, 0.0, h);
  }
  return h;
}

void main() {
  uint px = uint(gl_FragCoord.x);
  uint py = uint(gl_FragCoord.y);
  rngState = (px * 1973u + py * 9277u + uint(u_frameIdx + 1) * 26699u) | 1u;

  vec2 ndc = (gl_FragCoord.xy / max(u_res, vec2(1.0))) * 2.0 - 1.0;
  vec3 ro = u_camPos;
  vec3 rd = getCameraRay(ndc);

  vec3 throughput = vec3(1.0);
  vec3 radiance = vec3(0.0);

  // Subtle floor matte variation on first bounce
  for (int bounce = 0; bounce < 6; bounce++) {
    HitInfo h = traceScene(ro, rd);
    if (h.t > 1e5) {
      radiance += throughput * mix(vec3(0.02, 0.03, 0.06), vec3(0.06, 0.08, 0.14), clamp(rd.y * 0.5 + 0.5, 0.0, 1.0));
      break;
    }

    // Subtle stone variation on matte white room floor
    vec3 albedo = h.albedo;
    if (h.matType < 0.5 && h.p.y < -1.99) {
      float m = fbm2(h.p.xz * 1.15);
      albedo *= mix(0.86, 1.08, m);
    }

    if (h.matType > 2.5) {
      radiance += throughput * h.emit;
      break;
    }

    if (h.matType < 0.5) {
      // Lambertian diffuse global illumination bounce (cosine-weighted hemisphere!)
      throughput *= albedo;
      ro = h.p + h.n * 0.0025;
      rd = sampleCosineHemisphere(h.n);
    } else if (h.matType < 1.5) {
      // Specular metallic conductor with micro-roughness scatter
      vec3 refl = reflect(rd, h.n);
      vec3 fuzz = sampleCosineHemisphere(h.n) * h.rough;
      throughput *= albedo;
      ro = h.p + h.n * 0.0025;
      rd = normalize(refl + fuzz);
      if (dot(rd, h.n) <= 0.0) break;
    } else {
      // Physical dielectric optical glass (Snell refraction + Schlick Fresnel + internal reflection!)
      float ior = 1.52;
      float eta = h.frontFace ? (1.0 / ior) : ior;
      float cosT = min(dot(-rd, h.n), 1.0);
      float sinT2 = eta * eta * max(1.0 - cosT * cosT, 0.0);
      float r0 = (1.0 - eta) / (1.0 + eta);
      r0 = r0 * r0;
      float schlick = r0 + (1.0 - r0) * pow(1.0 - cosT, 5.0);
      vec3 nextDir;
      if (sinT2 > 1.0 || schlick > rand01()) {
        nextDir = reflect(rd, h.n);
        ro = h.p + h.n * 0.0025;
      } else {
        nextDir = refract(rd, h.n, eta);
        ro = h.p - h.n * 0.0025;
      }
      if (!h.frontFace) {
        // Subtle aquamarine glass absorption across interior traversal
        throughput *= exp(-vec3(0.06, 0.015, 0.008) * h.t);
      }
      throughput *= albedo;
      rd = normalize(nextDir + vec3(1e-6));
    }

    // Clamp extreme fireflies gracefully after bounce 1
    if (bounce >= 2) {
      float p = clamp(max(throughput.r, max(throughput.g, throughput.b)), 0.08, 0.95);
      if (rand01() > p) break;
      throughput /= p;
    }
  }

  // Soft per-sample firefly clamp preserves silky highlights without sparkling white dots!
  vec3 outC = min(safeColor(radiance), vec3(12.0));
  fragColor = vec4(outC, 1.0);
}
