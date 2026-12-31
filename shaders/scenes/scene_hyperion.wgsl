// Scene 03: HYPERION — Blade Runner 2049 Rain-Drenched Arcology Canyon (WGSL)
// Realism overhaul: replaces hollow floating neon boxes & painted highway stripes with solid
// dark-glass mounted vertical lightboxes, recessed architectural ledges/mullions, weathered rain-slick
// obsidian tarmac puddles, subtle amber-vs-teal smog bounce & grounded streetlamp glow!

fn hashCity(p: vec2<f32>) -> f32 {
    return hash12(p + vec2<f32>(u_seed() * 13.7, 7.1));
}

fn hash22c(p: vec2<f32>) -> vec2<f32> {
    let q = vec2<f32>(dot(p, vec2<f32>(127.1, 311.7)), dot(p, vec2<f32>(269.5, 183.3)));
    return fract(sin(q) * 43758.5453123);
}

struct CityHit {
    d: f32,
    cellId: vec2<f32>,
    bHeight: f32,
    kind: i32, // 0=road, 1=tower, 2=bridge, 3=curb/pylon, 4=sign housing, 5=AC/bracket
};

fn canyonCenterX(z: f32) -> f32 {
    return sin(z * 0.014) * 0.55;
}

fn mapCity(p: vec3<f32>) -> CityHit {
    let z = p.z;
    let cx = canyonCenterX(z);
    let lx = p.x - cx;
    let floorY = -3.8;
    let dFloor = p.y - floorY;

    let canyonHalf = 7.4;
    let cellZ = 7.4;
    let cellX = 7.0;
    let iz = floor(z / cellZ);
    let side = select(1.0, -1.0, lx < 0.0);
    let ax = abs(lx) - canyonHalf;
    let ix = floor(max(ax, 0.0) / cellX);
    let cellId = vec2<f32>(side * (ix + 1.0), iz);

    let hSeed = hashCity(cellId);
    let wSeed = hashCity(cellId + vec2<f32>(31.4, 9.7));
    let dSeed = hashCity(cellId + vec2<f32>(14.2, 57.3));
    let bHeight = mix(14.5, 36.0, pow(hSeed, 0.72)) + ix * 6.5;

    var q = p;
    q.z = (fract(z / cellZ) - 0.5) * cellZ;
    q.x = select(ax - 2.6, (fract(ax / cellX) - 0.5) * cellX, ax >= 0.0);

    // Stepped brutalist megatower with deep concrete horizontal cornice ribs & recessed upper shaft
    let bw = mix(2.25, 2.85, wSeed);
    let bd = mix(2.20, 2.95, dSeed);
    let podH = mix(3.4, 5.2, fract(wSeed * 3.1));
    let dPod = sdBox(q - vec3<f32>(0.0, floorY + podH * 0.5, 0.0), vec3<f32>(bw + 0.36, podH * 0.5, bd + 0.34)) - 0.06;
    let dLedge = sdBox(q - vec3<f32>(0.0, floorY + podH + 0.14, 0.0), vec3<f32>(bw + 0.50, 0.16, bd + 0.44)) - 0.04;
    let dMain = sdBox(q - vec3<f32>(0.0, floorY + bHeight * 0.5, 0.0), vec3<f32>(bw * 0.88, bHeight * 0.5, bd * 0.86)) - 0.07;
    // Vertical architectural pilasters giving rich silhouette depth & specular breaks!
    let pilQ = abs(q.z) - bd * 0.58;
    let dPilaster = sdBox(vec3<f32>(abs(q.x) - bw * 0.90, q.y - (floorY + bHeight * 0.5), pilQ), vec3<f32>(0.18, bHeight * 0.48, 0.24));
    let tierH = bHeight + mix(3.5, 7.6, fract(hSeed * 3.3));
    let dTier = sdBox(q - vec3<f32>(0.0, floorY + tierH * 0.5, 0.0), vec3<f32>(bw * 0.56, tierH * 0.5, bd * 0.56)) - 0.05;
    let mastH = tierH + 5.8 * step(0.42, hSeed);
    let dMast = sdBox(q - vec3<f32>(0.0, floorY + mastH * 0.5, 0.0), vec3<f32>(0.07, mastH * 0.5, 0.07));
    let dTower = min(min(min(dPod, dLedge), min(dMain, dPilaster)), min(dTier, dMast));

    // Elevated industrial steel skybridges spanning overhead
    let bridgeZ = modf_pos(z + 24.0, 52.0) - 26.0;
    let bIdx = floor((z + 24.0) / 52.0);
    let bH = 12.6 + sin(bIdx * 2.7) * 3.0;
    let dBridge = sdBox(vec3<f32>(lx, p.y - bH, bridgeZ), vec3<f32>(canyonHalf + 2.8, 0.52, 0.92)) - 0.06;

    // Raised wet concrete sidewalks & slender dark steel lampposts
    let dCurb = max((canyonHalf - 1.35) - abs(lx), p.y - (floorY + 0.22));
    let pylonZ = modf_pos(z + 4.0, 14.8) - 7.4;
    let dPylon = sdBox(vec3<f32>(abs(lx) - (canyonHalf - 1.55), p.y - (floorY + 2.8), pylonZ), vec3<f32>(0.065, 2.8, 0.065));
    let dArm = sdBox(vec3<f32>(abs(lx) - (canyonHalf - 2.05), p.y - (floorY + 5.55), pylonZ), vec3<f32>(0.50, 0.035, 0.08));

    // Solid mounted vertical lightbox signage anchored to building facade by twin steel struts!
    let signH = mix(3.2, 6.2, fract(dSeed * 4.7));
    let signY = floorY + mix(6.8, 11.4, wSeed);
    let signSide = select(1.0, -1.0, lx < 0.0);
    let signX = signSide * (canyonHalf - 0.58);
    let signZOff = (wSeed - 0.5) * 1.4;
    let hasSign = step(0.54, hashCity(cellId + vec2<f32>(7.0, 19.0)));
    let dSign = sdBox(
        vec3<f32>(lx - signX, p.y - signY, q.z - signZOff),
        vec3<f32>(0.09, signH * 0.5, 0.58)
    ) + (1.0 - hasSign) * 100.0;
    let dBracket = sdBox(
        vec3<f32>(lx - (signSide * (canyonHalf - 0.05)), p.y - (signY + signH * 0.34), q.z - signZOff),
        vec3<f32>(0.56, 0.05, 0.05)
    ) + (1.0 - hasSign) * 100.0;
    let dBracket2 = sdBox(
        vec3<f32>(lx - (signSide * (canyonHalf - 0.05)), p.y - (signY - signH * 0.34), q.z - signZOff),
        vec3<f32>(0.56, 0.05, 0.05)
    ) + (1.0 - hasSign) * 100.0;

    var hit = CityHit(dFloor, cellId, bHeight, 0);
    if (dTower < hit.d) { hit = CityHit(dTower, cellId, bHeight, 1); }
    if (dBridge < hit.d) { hit = CityHit(dBridge, cellId, bHeight, 2); }
    let dEdge = min(min(dCurb, dPylon), dArm);
    if (dEdge < hit.d) { hit = CityHit(dEdge, cellId, bHeight, 3); }
    if (dSign < hit.d) { hit = CityHit(dSign, cellId, bHeight, 4); }
    if (min(dBracket, dBracket2) < hit.d) { hit = CityHit(min(dBracket, dBracket2), cellId, bHeight, 5); }
    return hit;
}

fn citySky(rd: vec3<f32>, t: f32, includeFine: bool) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    let amber = vec3<f32>(1.15, 0.48, 0.16);
    let cyan = vec3<f32>(0.10, 0.66, 0.98);
    let slate = vec3<f32>(0.048, 0.068, 0.125);

    var col = mix(vec3<f32>(0.018, 0.014, 0.032), vec3<f32>(0.003, 0.007, 0.018), smoothstep(-0.02, 0.56, d.y));
    let horSmog = exp(-abs(d.y - 0.01) * 7.8);
    col += mix(amber, vec3<f32>(0.52, 0.18, 0.28), 0.28) * horSmog * 0.34;
    if (d.y > 0.02) {
        let cuv = d.xz / (d.y + 0.22) * 0.42 + vec2<f32>(t * 0.008, -t * 0.004);
        let clouds = fbm2(cuv);
        let cMask = smoothstep(0.35, 0.78, clouds) * smoothstep(0.02, 0.18, d.y) * smoothstep(0.78, 0.22, d.y);
        col += mix(slate, amber * 0.26 + cyan * 0.08, exp(-d.y * 4.5)) * cMask * 0.85;
    }

    // Distant monolithic Tyrell arcology pyramid veiled cleanly in smog
    let px = abs(d.x + 0.01);
    let pyrTop = 0.24;
    let pyrSlope = (pyrTop + 0.04 - d.y) * 1.42;
    let pyrMask = smoothstep(0.005, 0.0, d.y - pyrTop) * smoothstep(0.012, 0.0, px - pyrSlope) * smoothstep(-0.04, 0.01, d.y);
    if (pyrMask > 0.001) {
        let pyrBase = vec3<f32>(0.014, 0.011, 0.022);
        let pyrBand = smoothstep(0.74, 0.96, sin(d.y * 135.0)) * 0.18;
        var pyrGlow = amber * pyrBand * 0.38;
        if (includeFine) {
            let pCell = vec2<f32>(floor(d.x * 130.0), floor(d.y * 130.0));
            let pLit = step(0.86, hash12(pCell)) * smoothstep(0.20, 0.36, abs(fract(d.y * 130.0) - 0.5));
            pyrGlow += amber * pLit * 0.28;
            let beacon = exp(-length((d.xy - vec2<f32>(-0.01, pyrTop)) * vec2<f32>(95.0, 95.0)));
            pyrGlow += vec3<f32>(1.8, 0.22, 0.16) * beacon * (0.6 + 0.4 * sin(t * 2.5));
        }
        let pyrCol = mix(pyrBase + pyrGlow, amber * 0.20 + vec3<f32>(0.024, 0.018, 0.036), 0.44);
        col = mix(col, pyrCol, pyrMask * 0.92);
    }

    let archCoord = d.y * 0.90 - abs(d.x) * 0.24;
    let ringBand = exp(-pow((archCoord - 0.52) * 42.0, 2.0));
    col += mix(cyan, amber, 0.22) * ringBand * 0.34 * smoothstep(0.12, 0.30, d.y);
    return col;
}

fn facadeColor(p: vec3<f32>, n: vec3<f32>, rd: vec3<f32>, cellId: vec2<f32>, bHeight: f32, kind: i32, t: f32) -> vec3<f32> {
    let hSeed = hashCity(cellId);
    let wSeed = hashCity(cellId + vec2<f32>(31.4, 9.7));
    let dSeed = hashCity(cellId + vec2<f32>(14.2, 57.3));
    let cyan = vec3<f32>(0.16, 0.80, 1.18);
    let amber = vec3<f32>(1.38, 0.72, 0.26);
    let coral = vec3<f32>(1.18, 0.28, 0.42);
    let accent = select(select(cyan, amber, hSeed > 0.35), coral, hSeed > 0.78);

    if (kind == 2) {
        let under = max(-n.y, 0.0);
        let rail = smoothstep(0.18, 0.02, abs(abs(p.z - (floor((p.z + 24.0) / 52.0) * 52.0 + 2.0)) - 0.55));
        let sideLine = smoothstep(0.08, 0.01, abs(p.y - (12.6 + sin(floor((p.z + 24.0) / 52.0) * 2.7) * 3.0 - 0.34)));
        return vec3<f32>(0.007, 0.009, 0.015) + mix(amber, cyan, 0.30) * (under * rail * 0.55 + sideLine * 0.42);
    }
    if (kind == 3) {
        let isLampHead = smoothstep(5.42, 5.56, p.y - (-3.8));
        let lampGlow = isLampHead * max(-n.y, 0.0) * 1.48;
        return vec3<f32>(0.009, 0.011, 0.016) + vec3<f32>(1.28, 0.88, 0.52) * lampGlow;
    }
    if (kind == 5) {
        return vec3<f32>(0.015, 0.018, 0.024); // dark steel mounting strut
    }
    if (kind == 4) {
        // Solid smoked-glass vertical blade billboard with dark bezel & crisp illuminated graphic bars!
        let sCenterY = -3.8 + mix(6.8, 11.4, wSeed);
        let sHalfH = mix(3.2, 6.2, fract(dSeed * 4.7)) * 0.5;
        let ly = (p.y - sCenterY) / max(sHalfH, 0.5);
        let lz = fract(p.z / 7.4) - 0.5;
        let localZ = (lz * 7.4 - (wSeed - 0.5) * 1.4) / 0.58;
        let bezel = max(smoothstep(0.84, 0.96, abs(ly)), smoothstep(0.80, 0.94, abs(localZ)));
        let isSideEdge = smoothstep(0.75, 0.96, abs(n.x));
        let sCol = select(amber, select(cyan, coral, fract(hSeed * 5.3) > 0.72), fract(hSeed * 3.7) > 0.42);
        // Subtle crisp luminous typographic stripes instead of hollow neon rectangle outlines!
        let barY = smoothstep(0.35, 0.75, sin(ly * 19.0 + hSeed * 8.0));
        let barZ = step(-0.55, localZ) * step(localZ, 0.55) * step(0.18, noise2(vec2<f32>(floor(ly * 6.0), floor(localZ * 3.0) + hSeed * 19.0)));
        let panelWash = (1.0 - bezel) * smoothstep(1.0, -0.4, ly) * 0.16;
        let pulse = 0.88 + 0.12 * sin(t * 2.0 + hSeed * 15.0);
        let litSign = sCol * (panelWash + barY * barZ * (1.0 - bezel) * 0.95) * pulse * (1.0 - isSideEdge * 0.82);
        return vec3<f32>(0.008, 0.010, 0.016) + litSign;
    }

    // Brutalist dark concrete spandrels + deep recessed glass curtain wall (tight realistic windows!)
    let wuv = select(p.xy, p.zy, abs(n.x) > abs(n.z));
    let scale = vec2<f32>(3.8, 5.2);
    let cell = floor(wuv * scale);
    let f = fract(wuv * scale);
    let slab = smoothstep(0.18, 0.28, f.y) * smoothstep(0.92, 0.84, f.y);
    let mullion = smoothstep(0.10, 0.18, f.x) * smoothstep(0.92, 0.84, f.x);
    let paneMask = slab * mullion;
    let mechBand = 1.0 - step(0.86, fract(cell.y * 0.10 + hSeed * 2.1));

    let rnd = hash12(cell + cellId * 17.3);
    let roomCluster = hash12(vec2<f32>(floor(cell.x * 0.30), cell.y) + cellId * 9.1);
    let lit = step(0.74, rnd * 0.48 + roomCluster * 0.52) * paneMask * mechBand;
    let blind = 0.78 + 0.22 * sin(f.y * 32.0 + rnd * 12.0);
    let intGrad = mix(0.28, 1.0, smoothstep(0.22, 0.86, f.y)) * (0.45 + 0.55 * smoothstep(0.0, 0.3, sin(f.x * 3.14159))) * blind;

    let isPodium = smoothstep(0.9, -0.6, p.y - (-3.8 + 2.4));
    let bayId = floor(wuv.x * 0.85);
    let bayOpen = step(0.60, hash12(vec2<f32>(bayId, 1.0) + cellId * 5.3));
    let lobbyLit = isPodium * paneMask * bayOpen * smoothstep(0.75, 0.1, f.y);

    let concreteAlb = vec3<f32>(0.011, 0.013, 0.020) * (0.68 + 0.38 * noise2(wuv * 1.8));
    let glassAlb = vec3<f32>(0.004, 0.006, 0.013);
    let surfAlb = mix(concreteAlb, glassAlb, paneMask);
    let envS = envReflection(reflect(rd, n), cyan * 0.50, amber * 0.48);
    var col = pbrIBL(n, -rd, surfAlb, mix(0.82, 0.12, paneMask), mix(0.05, 0.56, paneMask), envS * mix(0.28, 0.86, paneMask), vec3<f32>(0.004, 0.006, 0.013), 1.0);

    // Authentic moody tungsten/sodium office interior color grading (rare subtle teal & rose accents!)
    let wHue = mix(vec3<f32>(1.45, 0.86, 0.36), vec3<f32>(0.38, 1.02, 1.24), smoothstep(0.80, 0.95, roomCluster));
    let wHue2 = mix(wHue, coral * 0.85, step(0.96, rnd) * 0.38);
    col += wHue2 * lit * intGrad * (0.26 + 0.74 * rnd);
    let shopHue = mix(amber * 0.88, cyan * 0.65, step(0.76, hash12(vec2<f32>(bayId, 7.0) + cellId)));
    col += shopHue * lobbyLit * 0.58;

    let topProx = smoothstep(-3.8 + bHeight - 1.1, -3.8 + bHeight, p.y);
    col += accent * topProx * smoothstep(0.60, 0.95, hSeed) * 0.36 * (1.0 - max(n.y, 0.0) * 0.6);
    if (p.y > -3.8 + bHeight + 0.2 && n.y > 0.55) {
        let blink = smoothstep(0.35, 0.96, sin(t * 3.4 + hSeed * 19.0));
        col += vec3<f32>(1.9, 0.12, 0.15) * blink * 1.2;
    }
    return col;
}

fn rainLayer(uv: vec2<f32>, t: f32, cols: f32, speed: f32, slant: f32, seed: f32, sharpness: f32) -> f32 {
    let p = vec2<f32>(uv.x * cols + uv.y * cols * slant, uv.y * cols * 0.16);
    let id = floor(p);
    let h = hash22c(id + vec2<f32>(seed * 17.3, seed * 41.7));
    if (h.x < 0.80) { return 0.0; }
    let xJit = fract(h.x * 13.7 + h.y * 5.1);
    let sp = speed * (0.72 + 0.56 * h.y);
    let localX = fract(p.x) - (0.16 + 0.68 * xJit);
    let localY = fract(p.y + t * sp + h.y * 13.7);
    let streakLen = 0.22 + 0.34 * fract(h.x * 9.3);
    let body = smoothstep(0.0, 0.07, localY) * smoothstep(streakLen, 0.10, localY);
    let core = exp(-abs(localX) * sharpness);
    return core * body * (0.32 + 0.68 * fract(h.y * 7.1));
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let t = u_worldTime();
    let speed = mix(2.2, 10.5, u_paramA());
    let traffic = mix(0.45, 1.45, u_paramB());
    let hazeAmt = mix(0.012, 0.032, u_paramC());

    let zCam = -t * speed;
    let ro = vec3<f32>(
        canyonCenterX(zCam) + sin(t * 0.22) * 0.85 + u_camPos().x * 0.10,
        clamp(-1.35 + (u_camPos().y - 1.0) * 0.26 + cos(t * 0.19) * 0.20, -2.5, 4.6),
        zCam
    );
    let baseFwd = normalize(vec3<f32>(u_camFwd().x * 0.62, u_camFwd().y * 0.58 + 0.085, -max(abs(u_camFwd().z), 0.65)));
    let right = normalize(cross(baseFwd, vec3<f32>(0.0, 1.0, 0.0)));
    let up = cross(right, baseFwd);
    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let rd = normalize(baseFwd + right * (ndc.x * aspect * tanHalf) + up * (ndc.y * tanHalf));

    let q = u_quality();
    let maxSteps = select(select(select(128, 104, q == 2), 82, q == 1), 62, q == 0);
    var dist = 0.0;
    let maxD = 92.0;
    var hit = false;
    var ch = CityHit(1e6, vec2<f32>(0.0), 10.0, 0);
    var p = ro;

    for (var i = 0; i < 132; i++) {
        if (i >= maxSteps) { break; }
        p = ro + rd * dist;
        ch = mapCity(p);
        if (ch.d < 0.012 * (1.0 + dist * 0.032)) { hit = true; break; }
        dist += max(ch.d * 0.78, 0.05);
        if (dist > maxD) { break; }
    }

    let cyan = vec3<f32>(0.14, 0.78, 1.18);
    let amber = vec3<f32>(1.38, 0.72, 0.26);
    let coral = vec3<f32>(1.18, 0.28, 0.42);
    var col = citySky(rd, t, true);

    if (hit) {
        let eps = 0.028;
        let d0 = ch.d;
        let n = normalize(vec3<f32>(
            mapCity(p + vec3<f32>(eps, 0.0, 0.0)).d - d0,
            mapCity(p + vec3<f32>(0.0, eps, 0.0)).d - d0,
            mapCity(p + vec3<f32>(0.0, 0.0, eps)).d - d0
        ) + vec3<f32>(1e-6));

        var sc = vec3<f32>(0.0);
        if (ch.kind == 0) {
            // Weathered wet dark asphalt with realistic stone aggregate, worn lane paint & mirror puddles!
            let lx = p.x - canyonCenterX(p.z);
            let asphaltGrain = noise2(p.xz * 48.0) * 0.45 + noise2(p.xz * 16.0) * 0.35 + noise2(p.xz * 5.2) * 0.20;
            let puddleNoise = fbm2(p.xz * 0.34 + vec2<f32>(3.1, 7.4));
            let wet = smoothstep(0.38, 0.62, puddleNoise);
            let oil = smoothstep(0.66, 0.84, fbm2(p.xz * 0.92 + vec2<f32>(8.3, 1.7))) * wet;
            let oilHue = 0.5 + 0.5 * cos(6.28318 * (oil * 1.4 + vec3<f32>(0.0, 0.33, 0.67)));
            let rip = (noise2(p.xz * 12.5 + vec2<f32>(t * 0.45, -t * 0.65)) - 0.5) * 0.008 * (1.0 - wet * 0.65);
            let rn = normalize(vec3<f32>(rip + (asphaltGrain - 0.5) * 0.044 * (1.0 - wet), 1.0, rip * 0.9 + (asphaltGrain - 0.5) * 0.040 * (1.0 - wet)));
            let rdir = reflect(rd, rn);

            let baseAsph = mix(vec3<f32>(0.010, 0.012, 0.017), vec3<f32>(0.003, 0.004, 0.008), wet) * (0.62 + 0.72 * asphaltGrain);
            let paintWear = smoothstep(0.34, 0.72, fbm2(p.xz * 1.6) * 0.55 + asphaltGrain * 0.45);
            let dashLine = smoothstep(0.055, 0.014, abs(lx)) * smoothstep(0.60, 0.88, sin(p.z * 1.15)) * paintWear * 0.72;
            let laneGuide = smoothstep(0.048, 0.012, abs(abs(lx) - 3.3)) * paintWear * 0.34;
            let curbGrime = smoothstep(0.065, 0.014, abs(abs(lx) - 5.95)) * 0.22;
            sc = baseAsph + oilHue * oil * 0.022
               + vec3<f32>(1.05, 0.72, 0.26) * dashLine * 0.30
               + vec3<f32>(0.58, 0.62, 0.68) * laneGuide * 0.20
               + mix(amber, cyan, 0.35) * curbGrime * 0.16;

            let leftSpill = exp(-max(lx + 6.4, 0.0) * 0.30) * (0.65 + 0.35 * sin(p.z * 0.21 + 1.1));
            let rightSpill = exp(-max(6.4 - lx, 0.0) * 0.30) * (0.65 + 0.35 * cos(p.z * 0.19));
            let lampPoolZ = exp(-pow(fract((p.z + 4.0) / 14.8) - 0.5, 2.0) * 28.0);
            let lampPool = exp(-pow(abs(lx) - 5.0, 2.0) * 0.26) * lampPoolZ;

            let reflSky = citySky(vec3<f32>(rdir.x, max(abs(rdir.y), 0.025), rdir.z), t, false);
            let streakL = exp(-abs(lx + 2.15) * 1.8) * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(p.z * 0.32 + t * 5.2), 2.0));
            let streakR = exp(-abs(lx - 2.15) * 1.8) * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(p.z * 0.34 - t * 4.8), 2.0));
            let trafRefl = vec3<f32>(0.65, 1.05, 1.25) * 0.32 * streakL + coral * 0.38 * streakR;

            let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.4);
            let reflAmt = clamp(mix(0.18, 0.88, max(wet, fres)), 0.0, 0.90);
            let wallBounce = mix(cyan, amber, 0.38) * leftSpill * 0.28 + mix(amber, coral, 0.32) * rightSpill * 0.28 + amber * lampPool * 0.38;
            sc += (reflSky * 0.78 + wallBounce + trafRefl * 0.62) * reflAmt;
        } else {
            sc = facadeColor(p, n, rd, ch.cellId, ch.bHeight, ch.kind, t);
        }

        let fog = 1.0 - exp(-max(dist - 5.0, 0.0) * hazeAmt);
        let fogTint = mix(vec3<f32>(0.018, 0.012, 0.028), amber * 0.14 + vec3<f32>(0.024, 0.036, 0.068), exp(-max(p.y + 3.0, 0.0) * 0.08));
        col = mix(sc, fogTint, clamp(fog, 0.0, 0.94));
    }

    // Crisp distant flying spinner light trails receding smoothly down the canyon
    let hitCap = select(maxD, dist, hit);
    for (var lane = 0; lane < 6; lane++) {
        let lf = f32(lane);
        let dir = select(-1.0, 1.0, (lane % 2) == 0);
        let lxOff = select(1.0, -1.0, (lane % 2) == 0) * (1.85 + floor(lf * 0.5) * 1.55);
        let ly = -1.7 + lf * 1.85;
        let denom = max(dot(rd.xy, rd.xy), 1e-4);
        let s = dot(vec2<f32>(canyonCenterX(ro.z - 16.0) + lxOff, ly) - ro.xy, rd.xy) / denom;
        if (s > 0.6 && s < hitCap) {
            let cp = ro + rd * s;
            let dLine = length(cp.xy - vec2<f32>(canyonCenterX(cp.z) + lxOff, ly));
            if (dLine < 0.34) {
                let streak = fract(cp.z * 0.085 + t * (1.35 + lf * 0.22) * dir + lf * 0.41);
                let head = pow(smoothstep(0.68, 0.99, streak), 1.8);
                let tCol = select(vec3<f32>(1.45, 0.22, 0.26), vec3<f32>(0.68, 1.18, 1.52), (lane % 2) == 0);
                col += tCol * head * exp(-s * hazeAmt * 0.95) * exp(-dLine * 28.0) * traffic * 0.85;
            }
        }
    }

    // Subtle soft atmospheric searchlights far downrange (zero distracting solid lens cones!)
    for (var bIdx = 0; bIdx < 2; bIdx++) {
        let fb = f32(bIdx);
        let bOrig = vec3<f32>(canyonCenterX(ro.z - 42.0) + select(7.5, -7.5, bIdx == 0), 9.0, ro.z - (42.0 + fb * 18.0));
        let bDir = normalize(vec3<f32>(select(-0.26, 0.26, bIdx == 0) + sin(t * (0.28 + fb * 0.12) + fb * 2.1) * 0.22, 0.95, 0.08));
        let w0 = ro - bOrig;
        let bDot = dot(rd, bDir);
        let denom = max(1.0 - bDot * bDot, 1e-4);
        let sRay = (bDot * dot(bDir, w0) - dot(rd, w0)) / denom;
        let sBeam = (dot(bDir, w0) - bDot * dot(rd, w0)) / denom;
        if (sRay > 10.0 && sRay < hitCap && sBeam > 0.0) {
            let dBeam = length((ro + rd * sRay) - (bOrig + bDir * sBeam));
            let coneW = 0.55 + sBeam * 0.13;
            col += select(amber, cyan, bIdx == 0) * exp(-dBeam * dBeam / (coneW * coneW)) * exp(-sBeam * 0.06) * exp(-sRay * 0.022) * 0.12;
        }
    }

    // Ground steam wisps
    let steamMask = smoothstep(-0.08, -0.45, rd.y) * smoothstep(0.0, 0.25, fbm2(vec2<f32>(ndc.x * 2.4 + t * 0.06, ndc.y * 1.8 - t * 0.04)) - 0.38);
    col += mix(amber, cyan, 0.35) * steamMask * 0.020;

    // 3 parallax layers of crisp organic rain streaks
    let rAspect = vec2<f32>(in.uv.x * aspect, in.uv.y);
    let r1 = rainLayer(rAspect, t, 58.0, 3.2, 0.14, 1.0, 26.0) * 0.10;
    let r2 = rainLayer(rAspect, t, 96.0, 4.4, 0.14, 2.7, 20.0) * 0.065;
    let r3 = rainLayer(rAspect, t, 142.0, 2.6, 0.14, 4.9, 15.0) * 0.045;
    col += mix(vec3<f32>(0.55, 0.78, 0.96), amber * 0.75, 0.25) * (r1 + r2 + r3);

    return vec4<f32>(safeColor(col), 1.0);
}
