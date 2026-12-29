// Scene 21: TERRA EXODUS — 8-Octave NASA Blue Marble Exoplanet, City Lights & Rayleigh Halo (WGSL)

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let rotSpd = mix(0.035, 0.24, u_paramA());
    let cloudAmt = clamp(u_paramB(), 0.1, 0.95);
    let sunAng = mix(-0.75, 1.35, u_paramC()) + t * 0.035;
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.20, sin(sunAng)));

    let pR = 3.1;
    var col = deepSpaceSky(rd, u_seed() + 0.19);
    let sDot = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(1.25, 0.92, 0.58) * pow(sDot, 64.0) * 1.15;

    let b = dot(ro, rd);
    let c = dot(ro, ro) - pR * pR;
    let disc = b * b - c;

    if (disc > 0.0) {
        let th = -b - sqrt(disc);
        if (th > 0.0) {
            let p = ro + rd * th;
            let n = normalize(p);
            var rn = n;
            let rxz = rot2(t * rotSpd) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;

            let warp = fbm3Fast(rn * 2.0 + vec3<f32>(u_seed() * 0.4));
            let cont = fbm3(rn * 2.75 + vec3<f32>(warp * 0.88));
            let ridge = ridgedFbm3(rn * 8.4 + vec3<f32>(warp * 0.45));
            let micro = fbm3(rn * 19.0);
            let elev = cont * 0.68 + ridge * 0.18 + micro * 0.18;
            let lat = abs(rn.y);

            let deepSea = vec3<f32>(0.004, 0.022, 0.095);
            let midSea = vec3<f32>(0.008, 0.068, 0.21);
            let reef = vec3<f32>(0.018, 0.34, 0.46);
            var ocean = mix(deepSea, midSea, smoothstep(0.28, 0.46, elev));
            ocean = mix(ocean, reef, smoothstep(0.45, 0.502, elev));

            let arid = smoothstep(0.14, 0.32, lat) * (1.0 - smoothstep(0.46, 0.62, lat));
            let humidity = clamp(fbm3Fast(rn * 5.2 + vec3<f32>(3.4)) - arid * 0.45, 0.0, 1.0);
            let jungle = vec3<f32>(0.022, 0.115, 0.042);
            let tempForest = vec3<f32>(0.055, 0.165, 0.065);
            let sahara = vec3<f32>(0.56, 0.40, 0.22);
            let rock = vec3<f32>(0.32, 0.28, 0.24);
            let snow = vec3<f32>(0.86, 0.90, 0.95);
            var land = mix(sahara, mix(tempForest, jungle, smoothstep(0.0, 0.25, 0.35 - lat)), smoothstep(0.28, 0.58, humidity));
            land = mix(land, rock, smoothstep(0.64, 0.78, elev));
            land = mix(land, snow, smoothstep(0.76, 0.88, elev + ridge * 0.10));

            let isLand = smoothstep(0.496, 0.508, elev);
            var surf = mix(ocean, land, isLand);
            let ice = smoothstep(0.79, 0.89, lat + micro * 0.11);
            surf = mix(surf, snow, ice);

            let tang = normalize(cross(vec3<f32>(0.0, 1.0, 0.01), n));
            let bitg = cross(n, tang);
            let mDx = fbm3Fast((rn + vec3<f32>(0.06, 0.0, 0.0)) * 8.5) - fbm3Fast((rn - vec3<f32>(0.06, 0.0, 0.0)) * 8.5);
            let mDz = fbm3Fast((rn + vec3<f32>(0.0, 0.0, 0.06)) * 8.5) - fbm3Fast((rn - vec3<f32>(0.0, 0.0, 0.06)) * 8.5);
            let litN = normalize(n - (tang * mDx + bitg * mDz) * mix(0.10, 1.85, isLand));

            var cn = n;
            let cxz = rot2(t * rotSpd * 1.25 + 0.5) * cn.xz;
            cn.x = cxz.x; cn.z = cxz.y;
            let cw = fbm3Fast(cn * 2.5);
            let cTex = fbm3(cn * 5.4 + vec3<f32>(cw * 1.4, -cw * 0.85, 0.0));
            let clouds = smoothstep(mix(0.68, 0.40, cloudAmt), 0.90, cTex);
            let cShN = normalize(cn + sunDir * 0.048);
            let cShTex = fbm3Fast(cShN * 5.4 + vec3<f32>(cw * 1.4, -cw * 0.85, 0.0));
            let cloudShadow = 1.0 - 0.58 * smoothstep(mix(0.66, 0.38, cloudAmt), 0.92, cShTex);

            let ndl = dot(n, sunDir);
            let day = smoothstep(-0.08, 0.24, ndl);
            let ndv = clamp(dot(n, -rd), 0.0, 1.0);

            let oceanRough = mix(0.11, 0.28, micro);
            let oceanSpec = pbrDirect(n, -rd, sunDir, vec3<f32>(2.2, 1.65, 1.15), vec3<f32>(0.04), 0.0, oceanRough) * (1.0 - isLand) * (1.0 - clouds) * day * cloudShadow;
            let dayLit = (0.02 + max(dot(litN, sunDir), 0.0) * 1.22) * cloudShadow;
            let dayCol = mix(surf * dayLit, vec3<f32>(0.94, 0.95, 0.99) * (0.06 + max(ndl, 0.0) * 1.06), clouds * 0.84) + oceanSpec;

            let region = smoothstep(0.46, 0.76, fbm3Fast(rn * 6.8));
            let sparks = pow(max(noise3(rn * 88.0), 0.0), 10.5);
            let hubs = pow(max(noise3(rn * 48.0 + vec3<f32>(3.1)), 0.0), 9.0);
            let coast = smoothstep(0.485, 0.515, elev) * (1.0 - smoothstep(0.53, 0.64, elev));
            let cityLights = vec3<f32>(1.55, 0.88, 0.28) * (sparks * 2.4 + hubs * 2.2) * region * (coast * 2.2 + isLand * 0.65) * (1.0 - ice) * (1.0 - clouds * 0.82);

            let aurBand = exp(-pow((lat - 0.82) * 16.0, 2.0));
            let aurWave = pow(max(0.5 + 0.5 * sin(atan2(rn.z, rn.x) * 6.0 + t * 0.85 + warp * 4.0), 0.0), 3.0);
            let aurora = vec3<f32>(0.14, 1.15, 0.78) * aurBand * aurWave * (1.0 - day * 0.85) * 0.75;

            col = mix(cityLights + aurora + surf * 0.008, dayCol + aurora * 0.2, day);

            let limb = pow(1.0 - ndv, 4.2);
            let atmo = mix(vec3<f32>(0.14, 0.58, 1.38), vec3<f32>(1.35, 0.44, 0.14), smoothstep(0.10, -0.06, ndl) * smoothstep(-0.28, -0.04, ndl));
            col += atmo * limb * (0.24 + 1.05 * max(ndl + 0.20, 0.0));
        }
    } else {
        let hAtmo = max(length(cross(ro, rd)) - pR, 0.0);
        if (hAtmo < 0.65) {
            col += vec3<f32>(0.18, 0.64, 1.42) * exp(-hAtmo * 9.5) * 0.78;
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
