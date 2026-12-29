// Scene 23: SPORE GROVE — Bioluminescent Alien Fungi & Mirror Rain Puddles (WGSL)

fn floorHeight(xz: vec2<f32>) -> f32 {
    return -2.2 + 0.34 * sin(xz.x * 0.42) * cos(xz.y * 0.38) + 0.16 * sin(length(xz) * 0.65);
}

fn mapSingleMushroom(q: vec3<f32>, h: f32, capR: f32) -> vec2<f32> {
    var sq = q;
    sq.x -= sin(sq.y * 1.25) * 0.14;
    let stemR = mix(0.14, 0.068, clamp(sq.y / max(h, 0.2), 0.0, 1.0));
    let stem = max(length(sq.xz) - stemR, max(-sq.y, sq.y - h));
    let cq = q - vec3<f32>(sin(h * 1.25) * 0.14, h, 0.0);
    var cap = length(cq * vec3<f32>(1.0, 2.15, 1.0)) - capR;
    cap = max(cap, -(cq.y + 0.12));
    if (cap < stem) { return vec2<f32>(cap, 1.0); }
    return vec2<f32>(stem, 0.0);
}

fn mapGrove(p: vec3<f32>) -> vec2<f32> {
    let fy = floorHeight(p.xz);
    var res = vec2<f32>(p.y - fy, 0.0);

    let hero = mapSingleMushroom(p - vec3<f32>(0.0, floorHeight(vec2<f32>(0.0)), 0.0), 2.55, 1.38);
    if (hero.x < res.x) { res = vec2<f32>(hero.x, select(3.0, 1.0, hero.y > 0.5)); }

    let rXZ = length(p.xz);
    let ang = select(0.0, atan2(p.z, p.x), rXZ > 1e-4);
    let sec = TAU / 6.0;
    let id = floor(ang / sec + 0.5);
    let a = ang - id * sec;
    let rad = 3.25;
    let fp = vec3<f32>(cos(a) * rXZ, p.y, sin(a) * rXZ);
    let mp = vec3<f32>(rad, floorHeight(vec2<f32>(cos(id * sec) * rad, sin(id * sec) * rad)), 0.0);
    let mh = 1.68 + 0.36 * cos(id * 1.7 + u_seed() * 0.6);
    let mcr = 0.86 + 0.14 * sin(id * 2.9);
    let ring = mapSingleMushroom(fp - mp, mh, mcr);
    if (ring.x < res.x) {
        let capMat = select(1.0, 2.0, modf_pos(abs(id), 2.0) < 0.5);
        res = vec2<f32>(ring.x, select(3.0, capMat, ring.y > 0.5));
    }
    return res;
}

fn groveSky(rd: vec3<f32>) -> vec3<f32> {
    let d = normalize(rd + vec3<f32>(1e-6));
    var col = mix(vec3<f32>(0.018, 0.072, 0.135), vec3<f32>(0.006, 0.014, 0.042), smoothstep(-0.08, 0.62, d.y));
    col += deepSpaceSky(d, u_seed() + 0.63) * smoothstep(0.04, 0.52, d.y) * 0.58;

    let mDir = normalize(vec3<f32>(-0.34, 0.06, -1.0));
    let mPos = mDir * 14.0;
    let mR = 1.42;
    let b = dot(mPos, d);
    let disc = b * b - (dot(mPos, mPos) - mR * mR);
    if (disc > 0.0 && b > 0.0 && d.y > 0.05) {
        let th = b - sqrt(disc);
        let mn = normalize(d * th - mPos);
        let mCol = craterMoon(mn, normalize(vec3<f32>(-0.78, 0.35, 0.35)), vec3<f32>(0.86, 0.96, 1.08), vec3<f32>(0.012, 0.028, 0.062), 6.0);
        let edgeAA = smoothstep(0.0, 0.10, disc / (mR * mR));
        col = mix(col, mCol, smoothstep(0.05, 0.14, d.y) * 0.94 * edgeAA);
    }
    return col;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();
    let bio = mix(0.62, 1.48, u_paramA());
    let mist = mix(0.025, 0.082, u_paramB());

    let bg = groveSky(rd);
    let cCyan = vec3<f32>(0.10, 1.18, 0.98);
    let cViolet = vec3<f32>(1.08, 0.28, 1.24);
    let cAmber = vec3<f32>(1.25, 0.82, 0.32);

    let q = u_quality();
    let steps = select(select(76, 62, q == 1), 46, q == 0);
    var dist = 0.0;
    var mat = 0.0;
    var hit = false;
    var p = ro;
    var glow = vec3<f32>(0.0);

    for (var i = 0; i < 78; i++) {
        if (i >= steps) { break; }
        p = ro + rd * dist;
        let m = mapGrove(p);
        let dHeroGlow = length(p - vec3<f32>(0.0, 0.4, 0.0));
        glow += cCyan * exp(-dHeroGlow * 0.95) * 0.012 * bio;
        if (m.x < 0.018 * (1.0 + dist * 0.04)) { hit = true; mat = m.y; break; }
        dist += max(m.x * 0.78, 0.045);
        if (dist > 34.0) { break; }
    }

    var col = bg;
    if (hit) {
        let e = 0.024;
        let d0 = mapGrove(p).x;
        let n = normalize(vec3<f32>(
            mapGrove(p + vec3<f32>(e, 0.0, 0.0)).x - d0,
            mapGrove(p + vec3<f32>(0.0, e, 0.0)).x - d0,
            mapGrove(p + vec3<f32>(0.0, 0.0, e)).x - d0
        ) + vec3<f32>(1e-6));
        let ndv = clamp(dot(n, -rd), 0.0, 1.0);
        let fres = pow(max(1.0 - ndv, 0.0), 2.5);
        var ao = 0.0;
        var wAO = 1.0;
        for (var j = 1; j <= 4; j++) {
            let h = 0.16 * f32(j);
            ao += (h - mapGrove(p + n * h).x) * wAO;
            wAO *= 0.62;
        }
        ao = clamp(1.0 - ao * 1.15, 0.22, 1.0);
        let lMoon = normalize(vec3<f32>(0.22, 0.38, -1.0));
        let env = envReflection(reflect(rd, n), cCyan * 0.45, cViolet * 0.45);

        if (mat > 0.5 && mat < 2.5) {
            let gCol = select(cViolet, cCyan, mat < 1.5);
            let radAng = atan2(p.z, p.x + 1e-5);
            let ribs = 0.45 + 0.55 * pow(max(0.5 + 0.5 * sin(radAng * 32.0), 0.0), 2.5);
            let pin = pow(max(noise3(p * 34.0 + vec3<f32>(0.0, t * 0.04, 0.0)), 0.0), 9.0) * 3.8;
            let gill = smoothstep(0.18, -0.45, n.y) * (0.45 + 0.55 * sin(radAng * 36.0));
            let capBase = gCol * (0.08 + 0.16 * ribs);
            col = pbrDirect(n, -rd, lMoon, vec3<f32>(0.55, 0.78, 1.05), capBase, 0.0, 0.22) * ao;
            col += pbrIBL(n, -rd, capBase, 0.04, 0.20, env * 0.48, capBase * 0.28, ao);
            col += gCol * (0.72 * fres + 0.34 * ribs * (0.25 + 0.75 * fres) + 0.65 * pin + 0.96 * gill) * bio * ao;
        } else if (mat > 2.5) {
            let fiber = 0.72 + 0.28 * sin(atan2(p.z, p.x + 1e-5) * 18.0 + p.y * 4.0);
            let stemC = vec3<f32>(0.06, 0.14, 0.20) * fiber;
            col = pbrDirect(n, -rd, lMoon, vec3<f32>(0.45, 0.68, 0.92), stemC, 0.0, 0.68) * ao;
            col += mix(cCyan, cViolet, 0.32) * (0.18 + 0.48 * fres) * bio * 0.52 * ao;
        } else {
            let moss = noise2(p.xz * 2.2) * 0.62 + noise2(p.xz * 5.8) * 0.38;
            let puddle = smoothstep(0.58, 0.80, noise2(p.xz * 0.85 + vec2<f32>(2.4)));
            let fn_n = normalize(n + vec3<f32>((moss - 0.5) * 0.18 * (1.0 - puddle), 0.0, (moss - 0.5) * 0.18 * (1.0 - puddle)));
            let underHero = exp(-length(p.xz) * 0.68);
            let underRing = exp(-abs(length(p.xz) - 3.25) * 1.15);
            let mAlb = mix(vec3<f32>(0.010, 0.032, 0.042), vec3<f32>(0.022, 0.048, 0.038), moss);
            var poolEnv = env;
            if (puddle > 0.12) {
                let rDir = reflect(rd, fn_n);
                var rDist = 0.1;
                for (var k = 0; k < 16; k++) {
                    let rp = p + fn_n * 0.06 + rDir * rDist;
                    let rm = mapGrove(rp);
                    if (rm.x < 0.04) {
                        poolEnv = select(select(poolEnv * 0.3, cViolet * 1.15, rm.y > 1.5 && rm.y < 2.5), cCyan * 1.15, rm.y > 0.5 && rm.y < 1.5);
                        break;
                    }
                    rDist += max(rm.x * 0.85, 0.12);
                    if (rDist > 9.0) { break; }
                }
            }
            col = pbrDirect(fn_n, -rd, lMoon, vec3<f32>(0.42, 0.65, 0.95), mAlb, 0.0, mix(0.84, 0.05, puddle)) * ao;
            col += pbrIBL(fn_n, -rd, mAlb, 0.04, mix(0.80, 0.05, puddle), poolEnv * (0.18 + 0.95 * puddle), mAlb * 0.4, ao);
            col += mix(cCyan, cViolet, moss) * (underHero * 0.46 + underRing * 0.34) * bio * ao;
        }
        col = mix(col, bg + cCyan * 0.05, 1.0 - exp(-dist * mist));
    }

    for (var l = 0; l < 2; l++) {
        let sp = rd * select(28.0, 16.0, l == 0) + vec3<f32>(sin(t * 0.22) * 0.8, -t * 0.28, cos(t * 0.18) * 0.6);
        let id = floor(sp);
        let f = fract(sp) - 0.5;
        let rnd = hash33(id + vec3<f32>(f32(l) * 23.1));
        if (rnd.x > 0.94) {
            let dd = length(f - (rnd - 0.5) * 0.55);
            let tw = 0.5 + 0.5 * sin(t * 3.4 + rnd.y * 18.0);
            col += mix(cAmber, cCyan, rnd.z) * exp(-dd * dd * 115.0) * tw * 0.95;
        }
    }
    return vec4<f32>(safeColor(col + glow), 1.0);
}
