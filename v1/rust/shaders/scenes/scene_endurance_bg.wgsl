// Scene 25: ENDURANCE — Deep-Space Backdrop & Curved Exoplanet Limb (WGSL)
// The rotating 13,836-triangle spacecraft sculpted in Blender 5.3.1 is rasterized
// on top of this backdrop in pass 1b with a hardware Depth32Float buffer & GGX PBR!

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    // Rich deep cosmic starfield sky
    var col = deepSpaceSky(rd, u_seed() + 0.77) * 1.15;

    // Dramatic sweeping sun angle driven by paramC (shared with mesh_pbr.wgsl!)
    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.85, 0.48, sin(sunAng) * 0.62 + 0.35));

    // Distant incandescent orbital sun disc + soft halo
    let sd = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.4, 1.92, 1.38) * smoothstep(0.9985, 0.9996, sd) * 2.2;
    col += vec3<f32>(1.15, 0.78, 0.44) * pow(sd, 48.0) * 0.36;

    // Colossal curved exoplanet below & behind the station for monumental orbital scale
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
            let ndl = dot(n, sunDir);
            let lit = smoothstep(-0.14, 0.38, ndl);
            let cloud = fbm3Fast(n * 4.2 + vec3<f32>(t * 0.008, 0.0, t * 0.006));
            let sea = mix(vec3<f32>(0.014, 0.055, 0.165), vec3<f32>(0.042, 0.145, 0.285), cloud);
            let clouds = smoothstep(0.46, 0.82, cloud);
            let alb = mix(sea, vec3<f32>(0.76, 0.82, 0.90), clouds * 0.65);
            let fres = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 3.6);
            col = alb * (0.012 + 0.95 * lit) + vec3<f32>(0.18, 0.56, 1.25) * fres * (0.28 + 0.85 * lit);
            // Warm sunset scattering right along the terminator
            let term = exp(-pow(ndl * 6.5, 2.0)) * smoothstep(-0.2, 0.05, ndl);
            col += vec3<f32>(1.25, 0.52, 0.22) * term * 0.28 * fres;
        }
    } else {
        // Outer Rayleigh atmosphere halo limb outside planet sphere
        let closestDist = length(cross(oc, rd));
        let h = max(closestDist - pR, 0.0);
        let halo = exp(-h * 0.52) * smoothstep(0.0, 0.5, -b);
        col += vec3<f32>(0.16, 0.54, 1.28) * halo * 0.52;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
