// Scene 03: HYPERION — Blade-Runner Neon Megacity Canyon & Sweeping Searchlights (WGSL)

fn hashCity(p: vec2<f32>) -> f32 {
    return hash12(p + vec2<f32>(u_seed() * 13.7, 7.1));
}

struct CityHit {
    d: f32,
    cellId: vec2<f32>,
    bHeight: f32,
};

fn mapCity(p: vec3<f32>) -> CityHit {
    let z = p.z;
    let canyonHalf = 5.6 + sin(z * 0.07) * 1.25;
    let floorY = -3.8;
    let dFloor = p.y - floorY;

    let cellZ = 4.8;
    let cellX = 5.4;
    let iz = floor(z / cellZ);
    let side = select(1.0, -1.0, p.x < 0.0);
    let ax = abs(p.x) - canyonHalf;
    let ix = floor(max(ax, 0.0) / cellX);
    let cellId = vec2<f32>(side * (ix + 1.0), iz);

    let hSeed = hashCity(cellId);
    let wSeed = hashCity(cellId + vec2<f32>(31.4));
    let bHeight = mix(5.0, 23.0, pow(hSeed, 0.85)) + ix * 3.8;

    var q = p;
    q.z = (fract(z / cellZ) - 0.5) * cellZ;
    q.x = select(ax - 1.6, (fract(ax / cellX) - 0.5) * cellX, ax >= 0.0);

    let bw = mix(1.38, 2.08, wSeed);
    let bd = mix(1.30, 1.98, fract(hSeed * 7.3));
    let dBox = sdBox(q - vec3<f32>(0.0, floorY + bHeight * 0.5, 0.0), vec3<f32>(bw, bHeight * 0.5, bd)) - 0.05;
    let tierH = bHeight + 2.8 + hSeed * 3.6;
    let dTier = sdBox(q - vec3<f32>(0.0, floorY + tierH * 0.5, 0.0), vec3<f32>(bw * 0.54, tierH * 0.5, bd * 0.54));
    let dTower = min(dBox, dTier);

    let bridgeZ = modf_pos(z + 18.0, 32.0) - 16.0;
    let bH = 6.2 + sin(floor((z + 18.0) / 32.0) * 3.1) * 1.4;
    let dBridge = sdBox(vec3<f32>(p.x, p.y - bH, bridgeZ), vec3<f32>(canyonHalf + 2.2, 0.24, 0.42));

    return CityHit(min(min(dFloor, dTower), dBridge), cellId, bHeight);
}

fn shadeCity(p: vec3<f32>, rd: vec3<f32>, cellId: vec2<f32>, bHeight: f32, t: f32) -> vec3<f32> {
    let hSeed = hashCity(cellId);
    let eps = 0.03;
    let d0 = mapCity(p).d;
    let n = normalize(vec3<f32>(
        mapCity(p + vec3<f32>(eps, 0.0, 0.0)).d - d0,
        mapCity(p + vec3<f32>(0.0, eps, 0.0)).d - d0,
        mapCity(p + vec3<f32>(0.0, 0.0, eps)).d - d0
    ) + vec3<f32>(1e-6));

    let neonMag = mix(vec3<f32>(1.15, 0.14, 0.52), vec3<f32>(0.14, 0.85, 1.25), fract(u_seed() * 0.37));
    let neonCyan = mix(vec3<f32>(0.12, 0.88, 1.22), vec3<f32>(1.22, 0.52, 0.14), fract(u_seed() * 0.53));
    let tint = select(neonCyan, neonMag, hSeed > 0.48);

    let isFloor = (n.y > 0.82 && p.y < -3.65);
    var col = vec3<f32>(0.008, 0.011, 0.022);

    if (isFloor) {
        let wet = fbm2(p.xz * 0.48);
        let fineAsp = noise2(p.xz * 7.5);
        let lane = smoothstep(0.052, 0.010, abs(fract(p.x * 0.36) - 0.5));
        let dashes = smoothstep(0.62, 0.88, sin(p.z * 2.2 + t * 1.8));
        let puddle = smoothstep(0.32, 0.66, wet);
        let rough = mix(0.56 + 0.16 * fineAsp, 0.035, puddle);
        let aspAlb = mix(vec3<f32>(0.009, 0.011, 0.018), vec3<f32>(0.002, 0.003, 0.007), puddle);
        col = aspAlb + vec3<f32>(1.15, 0.88, 0.50) * lane * dashes * 0.44;
        let reflDir = reflect(rd, normalize(n + vec3<f32>((fineAsp - 0.5) * 0.035 * (1.0 - puddle), 0.0, 0.0)));
        let skyBounce = envReflection(reflDir, neonCyan * 1.25, neonMag * 1.25);
        let edgeGlow = exp(-abs(abs(p.x) - 5.2) * 0.42);
        col += pbrIBL(n, -rd, aspAlb, 0.06, rough, skyBounce * mix(0.28, 1.75, puddle), vec3<f32>(0.006, 0.009, 0.020), 1.0);
        col += mix(neonMag, neonCyan, 0.5 + 0.5 * sin(p.z * 0.25)) * edgeGlow * puddle * 0.62;
    } else {
        let wuv = select(p.xy, p.zy, abs(n.x) > abs(n.z));
        let gScale = vec2<f32>(3.6, 4.8);
        let g = floor(wuv * gScale);
        let f = fract(wuv * gScale);
        let win = smoothstep(0.14, 0.20, f.x) * smoothstep(0.86, 0.80, f.x) * smoothstep(0.32, 0.38, f.y) * smoothstep(0.70, 0.64, f.y);
        let rnd = hash12(g + cellId * 17.3);
        let litFloor = step(0.30, fract(g.y * 0.17 + hSeed));
        let lit = step(0.68, rnd) * win * litFloor;
        let shade = 0.55 + 0.45 * noise2(wuv * 11.0);
        let wCol = mix(vec3<f32>(1.45, 0.82, 0.30), tint * 1.45, smoothstep(0.76, 0.95, rnd));
        let facadeAlb = mix(vec3<f32>(0.008, 0.011, 0.020), vec3<f32>(0.004, 0.008, 0.018), win);
        let facadeRough = mix(0.48, 0.10, win);
        let envS = envReflection(reflect(rd, n), neonCyan * 0.72, neonMag * 0.72);
        col = pbrIBL(n, -rd, facadeAlb, mix(0.42, 0.90, win), facadeRough, envS * 0.62, vec3<f32>(0.005, 0.009, 0.020), 1.0);
        col += wCol * lit * shade * (0.68 + 1.05 * rnd);

        // Crisp neon horizontal ribbons & mid-tower holographic billboard panels
        let band = smoothstep(0.958, 0.988, sin(p.y * 0.68 + hSeed * 12.0));
        let scan = 0.74 + 0.26 * sin(p.y * 62.0 - t * 10.0);
        let billY = smoothstep(0.36, 0.04, abs(p.y - (hSeed * 6.0 - 0.5)));
        let billBars = step(0.45, fract(wuv.x * 1.8 + floor(wuv.y * 4.0) * 0.37));
        let holoSign = billY * billBars * step(0.62, fract(hSeed * 5.7)) * scan * 0.82;
        col += tint * band * scan * 1.42 * step(0.36, hSeed);
        col += mix(neonMag, vec3<f32>(1.45, 0.78, 0.18), step(0.5, fract(hSeed * 3.1))) * holoSign;

        if (p.y > -3.8 + bHeight - 0.14 && n.y > 0.65) {
            col += vec3<f32>(1.45, 0.16, 0.24) * (0.45 + 0.55 * sin(t * 4.2 + hSeed * 10.0)) * 0.72;
        }
        col += vec3<f32>(0.015, 0.036, 0.082) * max(n.y * 0.5 + 0.5, 0.0);
    }
    return col;
}

fn citySky(rd: vec3<f32>, t: f32) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let neonMag = mix(vec3<f32>(1.15, 0.14, 0.52), vec3<f32>(0.14, 0.85, 1.25), fract(u_seed() * 0.37));
    let neonCyan = mix(vec3<f32>(0.12, 0.88, 1.22), vec3<f32>(1.22, 0.52, 0.14), fract(u_seed() * 0.53));
    var col = mix(vec3<f32>(0.008, 0.010, 0.036), vec3<f32>(0.001, 0.002, 0.010), smoothstep(-0.04, 0.62, d.y));
    col += mix(neonMag, neonCyan, 0.5 + 0.5 * d.x) * exp(-abs(d.y) * 9.5) * 0.11;

    let archCoord = d.y * 0.82 - abs(d.x) * 0.34;
    let ringBand = exp(-pow((archCoord - 0.44) * 20.0, 2.0));
    let ringLines = 0.5 + 0.5 * sin(d.x * 65.0 + t * 0.35);
    col += mix(neonCyan, vec3<f32>(0.95, 0.82, 0.68), 0.35) * ringBand * ringLines * 0.58 * smoothstep(-0.05, 0.18, d.y);

    let sunDir = normalize(vec3<f32>(0.08, 0.24, -1.0));
    let sd = max(dot(d, sunDir), 0.0);
    col += mix(neonMag, vec3<f32>(1.2, 0.72, 0.55), 0.45) * (pow(sd, 120.0) * 1.15 + pow(sd, 10.0) * 0.16);
    col += deepSpaceSky(d, u_seed() + 0.7) * smoothstep(0.12, 0.78, d.y) * 0.55;
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let fc = in.uv * u_res();
    let t = u_worldTime();
    let speed = mix(2.2, 11.5, u_paramA());
    let traffic = mix(0.35, 1.45, u_paramB());
    let hazeAmt = mix(0.012, 0.036, u_paramC());

    let ro = vec3<f32>(
        sin(t * 0.30) * 1.15 + u_camPos().x * 0.16,
        clamp(0.6 + (u_camPos().y - 1.0) * 0.25 + cos(t * 0.25) * 0.35, -2.0, 5.8),
        -t * speed
    );
    let baseFwd = normalize(vec3<f32>(u_camFwd().x * 0.72, u_camFwd().y * 0.72, -max(abs(u_camFwd().z), 0.52)));
    let right = normalize(cross(baseFwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, baseFwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let q = u_quality();
    let maxSteps = select(select(select(124, 102, q == 2), 78, q == 1), 58, q == 0);
    var dist = 0.0;
    let maxD = 66.0;
    var hit = false;
    var ch = CityHit(1e6, vec2<f32>(0.0), 8.0);
    var p = ro;

    for (var i = 0; i < 130; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        ch = mapCity(p);
        if (ch.d < 0.012 * (1.0 + dist * 0.04)) { hit = true; break; }
        dist += max(ch.d * 0.72, 0.045);
        if (dist > maxD) { break; }
    }

    let neonMag = mix(vec3<f32>(1.15, 0.14, 0.52), vec3<f32>(0.14, 0.85, 1.25), fract(u_seed() * 0.37));
    let neonCyan = mix(vec3<f32>(0.12, 0.88, 1.22), vec3<f32>(1.22, 0.52, 0.14), fract(u_seed() * 0.53));
    var col = citySky(rd, t);

    if (hit) {
        let sc = shadeCity(p, rd, ch.cellId, ch.bHeight, t);
        let hDecay = exp(-max(p.y + 3.5, 0.0) * 0.085);
        let fog = (1.0 - exp(-dist * hazeAmt * 0.88)) * mix(0.42, 1.0, hDecay);
        let fogCol = mix(neonMag, neonCyan, 0.5 + 0.5 * smoothstep(-2.0, 9.0, p.y)) * 0.028 + vec3<f32>(0.003, 0.003, 0.011);
        col = mix(sc, fogCol, fog);
    }

    var glowAcc = vec3<f32>(0.0);
    let hitCap = select(maxD, dist, hit);
    for (var lane = 0; lane < 4; lane++) {
        let lf = f32(lane);
        let ly = -1.7 + lf * 1.85 + sin(lf * 2.1) * 0.38;
        let lx = select(1.0, -1.0, (lane % 2) == 0) * (1.45 + floor(lf * 0.5) * 1.65);
        let denom = max(dot(rd.xy, rd.xy), 1e-4);
        let s = dot(vec2<f32>(lx, ly) - ro.xy, rd.xy) / denom;
        if (s > 0.25 && s < hitCap) {
            let cp = ro + rd * s;
            let dLine = length(cp.xy - vec2<f32>(lx, ly));
            if (dLine < 0.55) {
                let dir = select(-1.0, 1.0, (lane % 2) == 0);
                let streak = fract(cp.z * 0.12 + t * (1.35 + lf * 0.32) * dir + lf * 0.37);
                let head = pow(smoothstep(0.68, 0.995, streak), 1.4);
                let tCol = select(vec3<f32>(0.18, 1.25, 1.55), vec3<f32>(1.45, 0.18, 0.42), (lane % 2) == 0);
                let atten = exp(-s * hazeAmt * 0.9) * exp(-dLine * 16.0);
                glowAcc += tCol * head * atten * traffic * 1.35 * (0.9 + 0.3 * u_audioHigh());
            }
        }
    }
    col += glowAcc;

    for (var bIdx = 0; bIdx < 2; bIdx++) {
        let fb = f32(bIdx);
        let bOrig = vec3<f32>(select(4.2, -4.2, bIdx == 0), -3.5, ro.z - (20.0 + fb * 14.0));
        let sway = sin(t * (0.42 + fb * 0.16) + fb * 2.4) * 0.36;
        let bDir = normalize(vec3<f32>(select(-0.32, 0.32, bIdx == 0) + sway, 0.94, 0.12));
        let w0 = ro - bOrig;
        let bDot = dot(rd, bDir);
        let denom = max(1.0 - bDot * bDot, 1e-4);
        let sRay = (bDot * dot(bDir, w0) - dot(rd, w0)) / denom;
        let sBeam = (dot(bDir, w0) - bDot * dot(rd, w0)) / denom;
        if (sRay > 0.5 && sRay < hitCap && sBeam > 0.0) {
            let dBeam = length((ro + rd * sRay) - (bOrig + bDir * sBeam));
            let coneW = 0.25 + sBeam * 0.085;
            let beam = exp(-dBeam * dBeam / (coneW * coneW)) * exp(-sBeam * 0.075) * exp(-sRay * 0.025);
            col += select(neonMag, neonCyan, bIdx == 0) * beam * 0.34;
        }
    }

    let rx = fc.x + fc.y * 0.11;
    let rainCol = floor(rx * 0.42);
    let rainSpd = 0.9 + hash11(rainCol) * 1.6;
    let rain = pow(max(sin(fc.y * 0.072 + t * 26.0 * rainSpd + rainCol * 13.7), 0.0), 62.0);
    col += mix(neonCyan, vec3<f32>(0.82, 0.90, 1.0), 0.45) * rain * 0.14 * step(0.62, hash11(rainCol + 5.1));

    return vec4<f32>(safeColor(col), 1.0);
}
