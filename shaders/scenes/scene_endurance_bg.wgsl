// Scene 25/26: ENDURANCE & JWST — Photoreal Orbital Earth-Like Backdrop (WGSL)
// Features swirling multi-octave cumulus decks, coastlines, specular oceans, night terminator
// city lights, warm sunset Rayleigh scattering, & clean pinpoint stars.

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    var col = deepSpaceSky(rd, u_seed() + 0.77) * 0.92;

    // Shared sun direction with mesh_pbr.wgsl
    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.72, 0.44, sin(sunAng) * 0.45 + 0.62));

    let sd = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.4, 1.98, 1.48) * smoothstep(0.9988, 0.9997, sd) * 2.4;
    col += vec3<f32>(1.15, 0.78, 0.44) * pow(sd, 64.0) * 0.28;

    let pCenter = vec3<f32>(-18.0, -24.5, -34.0);
    let pR = 25.5;
    let ro = u_camPos();
    let oc = ro - pCenter;
    let b = dot(oc, rd);
    let disc = b * b - (dot(oc, oc) - pR * pR);

    if (disc > 0.0) {
        let th = -b - sqrt(disc);
        if (th > 0.0) {
            let hp = ro + rd * th;
            let n = normalize(hp - pCenter);
            var rn = n;
            let rot = rot2(t * 0.008) * rn.xz;
            rn.x = rot.x; rn.z = rot.y;

            let ndl = dot(n, sunDir);
            let ndv = max(dot(n, -rd), 0.0);
            let lit = smoothstep(-0.16, 0.34, ndl);

            // Multi-octave continents + swirling atmospheric weather systems
            let warp = fbm3Fast(rn * 2.4 + vec3<f32>(1.7, 3.1, 0.9));
            let geo = fbm3(rn * 3.8 + vec3<f32>(warp * 0.65, 0.4, -warp * 0.4));
            let landMask = smoothstep(0.50, 0.56, geo);
            let mtn = ridgedFbm3(rn * 9.5 + vec3<f32>(warp * 0.5));
            let oceanAlb = mix(vec3<f32>(0.008, 0.042, 0.145), vec3<f32>(0.018, 0.088, 0.220), smoothstep(0.28, 0.52, geo));
            let landAlb = mix(vec3<f32>(0.055, 0.115, 0.058), vec3<f32>(0.24, 0.20, 0.14), smoothstep(0.35, 0.85, mtn));
            let surfAlb = mix(oceanAlb, landAlb, landMask);

            let cWarp = fbm3Fast(rn * 3.1 + vec3<f32>(t * 0.012, 0.0, -t * 0.009));
            let cloudField = fbm3(rn * 5.8 + vec3<f32>(cWarp * 1.35 + t * 0.006, 0.0, -cWarp * 0.9));
            let fineCloud = noise3(rn * 18.0 + vec3<f32>(cWarp * 2.2));
            let clouds = smoothstep(0.46, 0.78, cloudField * 0.78 + fineCloud * 0.26);

            // Crisp solar glint on open ocean water
            let halfV = normalize(sunDir - rd);
            let spec = pow(max(dot(n, halfV), 0.0), 42.0) * (1.0 - landMask) * (1.0 - clouds * 0.85) * lit;

            var alb = mix(surfAlb, vec3<f32>(0.84, 0.89, 0.96), clouds * 0.82);
            let nightMask = smoothstep(0.08, -0.22, ndl);
            let cityMask = landMask * smoothstep(0.58, 0.74, noise3(rn * 28.0)) * smoothstep(0.48, 0.70, noise3(rn * 72.0)) * (1.0 - clouds * 0.75);
            let cities = vec3<f32>(1.45, 0.92, 0.36) * cityMask * nightMask * 0.65;

            let fres = pow(max(1.0 - ndv, 0.0), 3.4);
            let atmTint = mix(vec3<f32>(0.14, 0.48, 1.28), vec3<f32>(0.42, 0.78, 1.45), fres);
            let term = exp(-pow(ndl * 7.5, 2.0)) * smoothstep(-0.22, 0.06, ndl);

            col = alb * (0.010 + 1.05 * lit)
                + vec3<f32>(1.25, 1.08, 0.88) * spec * 0.65
                + cities
                + atmTint * fres * (0.20 + 0.95 * lit)
                + vec3<f32>(1.35, 0.50, 0.18) * term * 0.38 * fres;
        }
    } else {
        let closestDist = length(cross(oc, rd));
        let h = max(closestDist - pR, 0.0);
        let halo = exp(-h * 0.62) * smoothstep(0.0, 0.5, -b);
        col += vec3<f32>(0.16, 0.58, 1.38) * halo * 0.58;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
