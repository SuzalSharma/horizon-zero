// Scene 11: EVENT RING — Photorealistic Orbital Niven Ringworld Megastructure (WGSL)
// Complete overhaul: replaces upside-down pasted Earth wall over empty void!
// Features:
//  - Heroic exterior/interior 3/4 view of a gleaming megascale spinning habitat ring around a 4K SDO star
//  - Outer titanium radiation-shield keel hull with structural trusses, radiator fins & rim-wall shadows
//  - Lush inner habitable surface using real 4K Earth continents, swirling clouds & Black Marble night cities
//  - Inner orbiting solar-collector shadow-square ring casting dramatic day/night cycles across the ring!

fn rwCylHit(ro: vec3<f32>, rd: vec3<f32>, R: f32) -> vec2<f32> {
    let a = dot(rd.xz, rd.xz);
    if (a < 1e-6) { return vec2<f32>(-1.0); }
    let b = dot(ro.xz, rd.xz);
    let c = dot(ro.xz, ro.xz) - R * R;
    let d = b * b - a * c;
    if (d <= 0.0) { return vec2<f32>(-1.0); }
    let sq = sqrt(d);
    return vec2<f32>((-b - sq) / a, (-b + sq) / a);
}

fn rwShadeInner(hp: vec3<f32>, rd: vec3<f32>, R: f32, halfH: f32, spin: f32, cloudAmt: f32, sunAng: f32) -> vec3<f32> {
    let phi = atan2(hp.z, hp.x) + spin;
    let u = fract(phi / TAU * 2.0 + 0.5);
    let v = clamp((hp.y / halfH) * 0.5 + 0.5, 0.04, 0.96);
    let uv = vec2<f32>(u, v);

    let dayTex = textureSampleLevel(t_earth_day, s_tex, uv, 0.0).rgb;
    let nightTex = textureSampleLevel(t_earth_night, s_tex, uv, 0.0).rgb;
    let cRaw = textureSampleLevel(t_earth_clouds, s_tex, uv + vec2<f32>(spin * 0.14, 0.0), 0.0).r;
    let cCov = smoothstep(mix(0.62, 0.18, cloudAmt), 0.90, cRaw);

    // Shadow-square ring casts periodic day/night terminator bands across the inner biosphere!
    let sqAng = atan2(hp.z, hp.x) - sunAng;
    let day = smoothstep(-0.22, 0.22, cos(sqAng * 2.0));
    let nIn = normalize(vec3<f32>(-hp.x, 0.0, -hp.z));
    let lDir = normalize(-hp + vec3<f32>(1e-6));
    let rimWall = smoothstep(halfH * 0.88, halfH, abs(hp.y));

    let land = mix(dayTex * 1.15, vec3<f32>(0.94, 0.96, 1.0), cCov * 0.85) * (0.04 + 1.18 * day * max(dot(nIn, lDir), 0.25));
    let cities = nightTex * vec3<f32>(1.9, 1.35, 0.72) * 1.45 * (1.0 - day) * (1.0 - cCov * 0.65);
    let wallCol = vec3<f32>(0.18, 0.22, 0.28) * (0.15 + 0.85 * day);
    // Thin Rayleigh azure atmospheric limb hovering along the inner horizon edge!
    let atmo = vec3<f32>(0.18, 0.58, 1.38) * pow(1.0 - max(dot(nIn, -rd), 0.0), 3.0) * (0.18 + 0.82 * day) * 0.65;
    return mix(land + cities, wallCol, rimWall) + atmo;
}

fn rwShadeOuter(hp: vec3<f32>, rd: vec3<f32>, halfH: f32, spin: f32, sunDir: vec3<f32>) -> vec3<f32> {
    let nOut = normalize(vec3<f32>(hp.x, 0.0, hp.z));
    let phi = atan2(hp.z, hp.x) + spin;
    // Heavy machined titanium keel ribs & dark structural armor plates (authentic sci-fi hull!)
    let rib = smoothstep(0.90, 0.98, abs(sin(phi * 28.0)));
    let panel = noise2(vec2<f32>(phi * 16.0, hp.y * 4.0));
    let keelTrim = smoothstep(halfH * 0.86, halfH * 0.98, abs(hp.y));
    let alb = mix(vec3<f32>(0.08, 0.095, 0.12), vec3<f32>(0.22, 0.25, 0.30), panel * 0.65 + rib * 0.35);
    let lit = pbrDirect(nOut, -rd, sunDir, vec3<f32>(2.4, 2.0, 1.65), alb, 0.78, 0.34);
    let rimLight = vec3<f32>(0.42, 0.68, 1.15) * pow(1.0 - max(dot(nOut, -rd), 0.0), 3.2) * 0.45;
    // Tiny sparse maintenance lights along the structural rim wall
    let win = step(0.84, hash12(vec2<f32>(floor(phi * 48.0), floor(hp.y * 6.0)))) * keelTrim * 0.65;
    return lit + alb * 0.04 + rimLight + vec3<f32>(1.3, 0.88, 0.42) * win * 0.8;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let spin = t * mix(0.02, 0.18, u_paramA());
    let cloudAmt = mix(0.25, 0.85, u_paramB());
    let sunAng = mix(-1.2, 1.2, u_paramC()) + t * 0.04;

    // Tilt ring gracefully in 3/4 view so camera sees BOTH outer armored hull & lush sunlit inner world!
    let tilt = mat3x3<f32>(
        vec3<f32>(1.0, 0.0, 0.0),
        vec3<f32>(0.0, cos(0.24), -sin(0.24)),
        vec3<f32>(0.0, sin(0.24), cos(0.24))
    );
    let lro = tilt * ro;
    let lrd = normalize(tilt * rd);
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.35, sin(sunAng)));

    var col = deepSpaceSky(rd, u_seed() + 0.39) * 1.02;

    let R = 7.4;
    let halfH = 1.65;
    let sunR = 1.55;

    var tBest = 1e6;
    var hitAny = false;
    var pCol = col;

    // 1. Central 4K SDO hub star + golden corona
    let b = dot(lro, lrd);
    let dSun = b * b - (dot(lro, lro) - sunR * sunR);
    if (dSun > 0.0 && (-b - sqrt(dSun)) > 0.05) {
        let th = -b - sqrt(dSun);
        tBest = th; hitAny = true;
        let hp = lro + lrd * th;
        let n = normalize(hp);
        let ndv = max(dot(n, -lrd), 0.0);
        var rn = n; let rr = rot2(t * 0.05) * rn.xz; rn.x = rr.x; rn.z = rr.y;
        pCol = solarPhotosphere(rn, t, 1.25) * mix(vec3<f32>(0.65, 0.25, 0.06), vec3<f32>(1.25, 1.08, 0.88), pow(ndv, 0.55));
    }

    // 2. Cylinder intersections (near outer armored wall + far sunlit inner habitat biosphere!)
    let ch = rwCylHit(lro, lrd, R);
    if (ch.y > 0.05) {
        let pFar = lro + lrd * ch.y;
        if (abs(pFar.y) < halfH && ch.y < tBest) {
            tBest = ch.y; hitAny = true;
            pCol = rwShadeInner(pFar, lrd, R, halfH, spin, cloudAmt, sunAng);
        }
    }
    if (ch.x > 0.05) {
        let pNear = lro + lrd * ch.x;
        if (abs(pNear.y) < halfH && ch.x < tBest) {
            tBest = ch.x; hitAny = true;
            pCol = rwShadeOuter(pNear, lrd, halfH, spin, sunDir);
        }
    }

    // 3. Soft golden hub star atmospheric glow (only if unobstructed or peeking past hull)
    if (!hitAny && -b > 0.0) {
        let hs = max(length(cross(lro, lrd)) - sunR, 0.0);
        col += vec3<f32>(1.85, 0.82, 0.24) * exp(-hs * 1.15) * 0.52;
    } else if (hitAny) {
        col = pCol;
    }

    // Subtle sunlit inner rim corona scatter peeking over top edge of the far biosphere
    if (-b > 0.0) {
        let hs = max(length(cross(lro, lrd)) - sunR, 0.0);
        col += vec3<f32>(1.45, 0.72, 0.24) * exp(-hs * 0.65) * 0.14;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
