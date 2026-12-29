// Scene 24: CYCLES CORE — Cinema 8-Bounce Monte Carlo GI Path Tracer with NEE Direct Light Sampling!
// Next-Event Estimation (direct area-light sampling + shadow rays) reduces noise ~8-10x at equal SPP!
// Fully enclosed studio box eliminates any dark void reflection inside the brushed-gold mirror orb.

var<private> rngState: u32;

fn pcgHash() -> u32 {
    rngState = rngState * 747796405u + 2891336453u;
    let w = ((rngState >> ((rngState >> 28u) + 4u)) ^ rngState) * 277803737u;
    return (w >> 22u) ^ w;
}

fn rand01() -> f32 {
    return f32(pcgHash()) * (1.0 / 4294967296.0);
}

fn sampleCosineHemisphere(n: vec3<f32>) -> vec3<f32> {
    let r1 = rand01();
    let r2 = rand01();
    let phi = TAU * r1;
    let sq = sqrt(r2);
    let up = select(vec3<f32>(1.0, 0.0, 0.0), vec3<f32>(0.0, 1.0, 0.0), abs(n.y) < 0.99);
    let t = normalize(cross(up, n));
    let b = cross(n, t);
    return normalize(t * (cos(phi) * sq) + b * (sin(phi) * sq) + n * sqrt(max(1.0 - r2, 0.0)));
}

struct HitInfo {
    t: f32,
    p: vec3<f32>,
    n: vec3<f32>,
    albedo: vec3<f32>,
    emit: vec3<f32>,
    matType: f32, // 0=diffuse, 1=metal, 2=glass, 3=light
    rough: f32,
    frontFace: bool,
};

fn hitSphere(ro: vec3<f32>, rd: vec3<f32>, center: vec3<f32>, radius: f32, albedo: vec3<f32>, emit: vec3<f32>, matType: f32, rough: f32, best: ptr<function, HitInfo>) {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - radius * radius;
    let disc = b * b - c;
    if (disc <= 0.0) { return; }
    let sq = sqrt(disc);
    var t = -b - sq;
    if (t < 0.002) { t = -b + sq; }
    if (t < 0.002 || t >= (*best).t) { return; }
    let p = ro + rd * t;
    let outN = (p - center) / radius;
    let ff = dot(rd, outN) < 0.0;
    (*best).t = t;
    (*best).p = p;
    (*best).n = select(-outN, outN, ff);
    (*best).albedo = albedo;
    (*best).emit = emit;
    (*best).matType = matType;
    (*best).rough = rough;
    (*best).frontFace = ff;
}

fn hitPlaneAxis(ro: vec3<f32>, rd: vec3<f32>, axis: i32, val: f32, uMin: f32, uMax: f32, vMin: f32, vMax: f32, outN: vec3<f32>, albedo: vec3<f32>, emit: vec3<f32>, matType: f32, rough: f32, best: ptr<function, HitInfo>) {
    let rdo = select(select(rd.z, rd.y, axis == 1), rd.x, axis == 0);
    if (abs(rdo) < 1e-5) { return; }
    let roo = select(select(ro.z, ro.y, axis == 1), ro.x, axis == 0);
    let t = (val - roo) / rdo;
    if (t < 0.002 || t >= (*best).t) { return; }
    let p = ro + rd * t;
    let u = select(p.x, p.y, axis == 0);
    let v = select(p.z, p.y, axis == 2);
    if (u < uMin || u > uMax || v < vMin || v > vMax) { return; }
    (*best).t = t;
    (*best).p = p;
    (*best).n = select(-outN, outN, dot(rd, outN) < 0.0);
    (*best).albedo = albedo;
    (*best).emit = emit;
    (*best).matType = matType;
    (*best).rough = rough;
    (*best).frontFace = true;
}

fn areaLightCol() -> vec3<f32> {
    let lightWarm = mix(0.65, 1.35, u_paramA());
    return mix(vec3<f32>(0.92, 1.04, 1.38), vec3<f32>(1.42, 0.98, 0.62), clamp(lightWarm - 0.5, 0.0, 1.0)) * 7.8;
}

fn traceScene(ro: vec3<f32>, rd: vec3<f32>) -> HitInfo {
    var h: HitInfo;
    h.t = 1e6;
    h.p = vec3<f32>(0.0);
    h.n = vec3<f32>(0.0, 1.0, 0.0);
    h.albedo = vec3<f32>(0.0);
    h.emit = vec3<f32>(0.0);
    h.matType = 0.0;
    h.rough = 1.0;
    h.frontFace = true;

    let metalRough = mix(0.01, 0.24, u_paramB());
    let accentOn = u_paramC();

    // Fully enclosed Cornell architectural studio (eliminates black rectangle reflection in gold orb!)
    hitPlaneAxis(ro, rd, 1, -2.0, -3.4, 3.4, -3.6, 6.6, vec3<f32>(0.0, 1.0, 0.0), vec3<f32>(0.76, 0.74, 0.71), vec3<f32>(0.0), 0.0, 0.9, &h);
    hitPlaneAxis(ro, rd, 1,  3.2, -3.4, 3.4, -3.6, 6.6, vec3<f32>(0.0, -1.0, 0.0), vec3<f32>(0.76, 0.75, 0.73), vec3<f32>(0.0), 0.0, 1.0, &h);
    hitPlaneAxis(ro, rd, 2, -3.6, -3.4, 3.4, -2.0, 3.2, vec3<f32>(0.0, 0.0, 1.0), vec3<f32>(0.78, 0.76, 0.74), vec3<f32>(0.0), 0.0, 1.0, &h);
    hitPlaneAxis(ro, rd, 2,  6.6, -3.4, 3.4, -2.0, 3.2, vec3<f32>(0.0, 0.0, -1.0), vec3<f32>(0.24, 0.25, 0.30), vec3<f32>(0.0), 0.0, 1.0, &h);
    hitPlaneAxis(ro, rd, 0, -3.4, -2.0, 3.2, -3.6, 6.6, vec3<f32>(1.0, 0.0, 0.0), vec3<f32>(0.74, 0.11, 0.13), vec3<f32>(0.0), 0.0, 1.0, &h);
    hitPlaneAxis(ro, rd, 0,  3.4, -2.0, 3.2, -3.6, 6.6, vec3<f32>(-1.0, 0.0, 0.0), vec3<f32>(0.09, 0.29, 0.72), vec3<f32>(0.0), 0.0, 1.0, &h);

    // Overhead rectangular area light
    hitPlaneAxis(ro, rd, 1, 3.185, -1.65, 1.65, -1.75, 1.15, vec3<f32>(0.0, -1.0, 0.0), vec3<f32>(1.0), areaLightCol(), 3.0, 0.0, &h);
    // Subtle front studio rim strip reflected softly in the gold & glass spheres
    hitPlaneAxis(ro, rd, 2, 6.55, -1.4, 1.4, 0.4, 1.8, vec3<f32>(0.0, 0.0, -1.0), vec3<f32>(1.0), vec3<f32>(1.8, 1.7, 1.5), 3.0, 0.0, &h);

    hitSphere(ro, rd, vec3<f32>(-1.25, -0.78, -1.15), 1.22, vec3<f32>(0.99, 0.77, 0.36), vec3<f32>(0.0), 1.0, metalRough, &h);
    hitSphere(ro, rd, vec3<f32>(1.18, -0.96, -0.15), 1.04, vec3<f32>(0.97, 0.99, 1.0), vec3<f32>(0.0), 2.0, 0.0, &h);
    hitSphere(ro, rd, vec3<f32>(1.35, -1.15, -2.25), 0.85, vec3<f32>(0.93, 0.95, 0.98), vec3<f32>(0.0), 1.0, 0.02, &h);
    hitSphere(ro, rd, vec3<f32>(-0.32, -1.48, 0.92), 0.52, vec3<f32>(0.86, 0.42, 0.24), vec3<f32>(0.0), 0.0, 1.0, &h);
    if (accentOn > 0.1) {
        hitSphere(ro, rd, vec3<f32>(-2.15, 0.72, -1.95), 0.36, vec3<f32>(1.0), vec3<f32>(1.7, 0.72, 0.22) * (5.8 * accentOn), 3.0, 0.0, &h);
        hitSphere(ro, rd, vec3<f32>(2.25, 0.85, -2.10), 0.28, vec3<f32>(1.0), vec3<f32>(0.22, 0.88, 1.72) * (5.4 * accentOn), 3.0, 0.0, &h);
    }
    return h;
}

// Next-Event Estimation: directly samples the overhead rectangular area light with a shadow ray!
fn sampleAreaLightNEE(p: vec3<f32>, n: vec3<f32>, albedo: vec3<f32>) -> vec3<f32> {
    let lx = mix(-1.65, 1.65, rand01());
    let lz = mix(-1.75, 1.15, rand01());
    let lPos = vec3<f32>(lx, 3.17, lz);
    let toL = lPos - p;
    let dist2 = max(dot(toL, toL), 0.05);
    let dist = sqrt(dist2);
    let lDir = toL / dist;
    let ndl = max(dot(n, lDir), 0.0);
    let cosL = max(-lDir.y, 0.0);
    if (ndl <= 0.0 || cosL <= 0.0) { return vec3<f32>(0.0); }

    let sh = traceScene(p + n * 0.004, lDir);
    if (sh.t < dist - 0.06) { return vec3<f32>(0.0); }
    let area = 3.30 * 2.90;
    let geom = (ndl * cosL * area) / (PI * dist2);
    return (albedo * areaLightCol()) * geom;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let fc = in.uv * u_res();
    let px = u32(fc.x);
    let py = u32(fc.y);
    rngState = (px * 1973u + py * 9277u + u32(u_frameIdx() + 1) * 26699u) | 1u;

    let ndc = in.uv * 2.0 - 1.0;
    var ro = u_camPos();
    var rd = getCameraRay(ndc);

    var throughput = vec3<f32>(1.0);
    var radiance = vec3<f32>(0.0);
    var lastSpecular = true; // count direct emissive hit on camera & mirror/glass rays

    for (var bounce = 0; bounce < 8; bounce++) {
        let h = traceScene(ro, rd);
        if (h.t > 1e5) {
            radiance += throughput * vec3<f32>(0.02, 0.03, 0.06);
            break;
        }
        var albedo = h.albedo;
        if (h.matType < 0.5 && h.p.y < -1.99) {
            let m = fbm2(h.p.xz * 1.15);
            albedo *= mix(0.84, 1.08, m);
        }
        if (h.matType > 2.5) {
            // Avoid double-counting area light when previous bounce was diffuse (handled by NEE!)
            let isOverhead = h.p.y > 3.15;
            if (lastSpecular || !isOverhead) {
                radiance += throughput * h.emit;
            }
            break;
        }
        if (h.matType < 0.5) {
            // Direct area-light NEE gives silky smooth shadows & GI immediately!
            radiance += throughput * sampleAreaLightNEE(h.p, h.n, albedo);
            throughput *= albedo;
            ro = h.p + h.n * 0.0025;
            rd = sampleCosineHemisphere(h.n);
            lastSpecular = false;
        } else if (h.matType < 1.5) {
            let refl = reflect(rd, h.n);
            let fuzz = sampleCosineHemisphere(h.n) * h.rough;
            throughput *= albedo;
            ro = h.p + h.n * 0.0025;
            rd = normalize(refl + fuzz);
            lastSpecular = true;
            if (dot(rd, h.n) <= 0.0) { break; }
        } else {
            let ior = 1.52;
            let eta = select(ior, 1.0 / ior, h.frontFace);
            let cosT = min(dot(-rd, h.n), 1.0);
            let sinT2 = eta * eta * max(1.0 - cosT * cosT, 0.0);
            var r0 = (1.0 - eta) / (1.0 + eta);
            r0 = r0 * r0;
            let schlick = r0 + (1.0 - r0) * pow(1.0 - cosT, 5.0);
            var nextDir: vec3<f32>;
            if (sinT2 > 1.0 || schlick > rand01()) {
                nextDir = reflect(rd, h.n);
                ro = h.p + h.n * 0.0025;
            } else {
                nextDir = refract(rd, h.n, eta);
                ro = h.p - h.n * 0.0025;
            }
            if (!h.frontFace) {
                throughput *= exp(-vec3<f32>(0.055, 0.014, 0.008) * h.t);
            }
            throughput *= albedo;
            rd = normalize(nextDir + vec3<f32>(1e-6));
            lastSpecular = true;
        }

        if (bounce >= 3) {
            let p = clamp(max(throughput.x, max(throughput.y, throughput.z)), 0.08, 0.95);
            if (rand01() > p) { break; }
            throughput /= p;
        }
    }

    let outC = min(safeColor(radiance), vec3<f32>(9.0));
    return vec4<f32>(outC, 1.0);
}
