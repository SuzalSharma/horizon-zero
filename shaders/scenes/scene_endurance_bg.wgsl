// Scene 25/26: ENDURANCE & JWST — Universe-Sandbox Orbital 4K/8K Earth Backdrop (WGSL)
// Renders the real Solar System Scope / NASA Blue Marble Earth (normal-mapped mountains, ocean glint,
// swirling cloud shadows, Black Marble night cities, Rayleigh sunset limb) + Milky Way sky!

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    var col = deepSpaceSky(rd, u_seed() + 0.77) * 0.96;

    // Shared sun direction with mesh_pbr.wgsl
    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.72, 0.44, sin(sunAng) * 0.45 + 0.62));

    let sd = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.8, 2.2, 1.6) * smoothstep(0.9988, 0.9997, sd) * 2.6;
    col += vec3<f32>(1.15, 0.78, 0.44) * pow(sd, 64.0) * 0.34;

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
            let rot = rot2(1.85 + t * 0.008) * rn.xz;
            rn.x = rot.x; rn.z = rot.y;

            var cn = n;
            let crot = rot2(1.92 + t * 0.011) * cn.xz;
            cn.x = crot.x; cn.z = crot.y;

            col = universeEarth(n, rn, cn, rd, sunDir, 0.62, t, 1.12);
        }
    } else {
        let closestDist = length(cross(oc, rd));
        let h = max(closestDist - pR, 0.0);
        let closestPt = normalize(oc + rd * (-b) + vec3<f32>(1e-6));
        let lit = smoothstep(-0.32, 0.30, dot(closestPt, sunDir));
        let halo = (exp(-h * 0.52) * 0.65 + exp(-h * 1.65) * 0.55) * smoothstep(0.0, 0.5, -b);
        let term = exp(-pow(dot(closestPt, sunDir) * 5.2, 2.0));
        let rimHue = mix(vec3<f32>(0.16, 0.58, 1.52), vec3<f32>(1.38, 0.54, 0.18), term * 0.35);
        col += rimHue * halo * (0.12 + 0.88 * lit) * 0.78;
    }

    // Subtle sunlit orbital micro-dust glints drifting in LEO
    let mp = rd * 28.0 + vec3<f32>(t * 0.025, -t * 0.015, t * 0.02);
    let mCell = floor(mp);
    let mRnd = hash33(mCell + 13.7);
    if (mRnd.x > 0.968) {
        let md = length((fract(mp) - 0.5) - (mRnd - 0.5) * 0.55);
        col += vec3<f32>(0.92, 0.94, 1.0) * exp(-md * md * 92.0) * 0.16;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
