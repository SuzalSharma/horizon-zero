// Scene 21: TERRA EXODUS — Universe-Sandbox 8K/4K NASA Blue Marble Earth + LRO Moon + Rayleigh Limb (WGSL)

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    let rotSpd = mix(0.025, 0.18, u_paramA());
    let cloudAmt = clamp(u_paramB(), 0.08, 0.96);
    let sunAng = mix(-0.85, 1.35, u_paramC()) + t * 0.025;
    let sunDir = normalize(vec3<f32>(cos(sunAng), 0.22, sin(sunAng)));

    let pR = 3.1;
    var col = deepSpaceSky(rd, u_seed() + 0.19);
    let sDot = max(dot(rd, sunDir), 0.0);
    col += vec3<f32>(2.4, 1.98, 1.48) * smoothstep(0.9988, 0.9997, sDot) * 2.6;
    col += vec3<f32>(1.25, 0.92, 0.58) * pow(sDot, 48.0) * 0.72;

    // Real LRO-textured orbiting Moon rising behind Earth's azure limb!
    let mOrbitAng = 0.72 + t * 0.022;
    let mCenter = vec3<f32>(cos(mOrbitAng) * 7.8, 1.45, -sin(mOrbitAng) * 7.8 - 1.2);
    let mR = 0.78;
    var tHit = 1e6;
    let mOc = ro - mCenter;
    let mb = dot(mOc, rd);
    let mDisc = mb * mb - (dot(mOc, mOc) - mR * mR);
    if (mDisc > 0.0) {
        let mth = -mb - sqrt(mDisc);
        if (mth > 0.0) {
            tHit = mth;
            let mn = normalize(ro + rd * mth - mCenter);
            var mrn = mn;
            let mrx = rot2(-0.55) * mrn.xz;
            mrn.x = mrx.x; mrn.z = mrx.y;
            col = craterMoon(mrn, sunDir, vec3<f32>(1.05, 1.02, 0.96), vec3<f32>(0.012, 0.016, 0.028), 6.0);
        }
    }

    // Real 4K/8K NASA Blue Marble Earth + clouds + shadows + Black Marble city lights + polar aurora
    let b = dot(ro, rd);
    let c = dot(ro, ro) - pR * pR;
    let disc = b * b - c;
    var hitEarth = false;

    if (disc > 0.0) {
        let th = -b - sqrt(disc);
        if (th > 0.0 && th < tHit) {
            hitEarth = true;
            let p = ro + rd * th;
            let n = normalize(p);
            var rn = n;
            // Start framing showing Europe, Africa, India & Americas nicely as it rotates!
            let rxz = rot2(1.45 + t * rotSpd) * rn.xz;
            rn.x = rxz.x; rn.z = rxz.y;

            var cn = n;
            let cxz = rot2(1.52 + t * rotSpd * 1.18) * cn.xz;
            cn.x = cxz.x; cn.z = cxz.y;

            col = universeEarth(n, rn, cn, rd, sunDir, cloudAmt, t, 1.08);
        }
    }

    // Crisp outer volumetric Rayleigh sky halo hugging Earth's curvature (sunset orange near terminator!)
    if (!hitEarth) {
        let closestDist = length(cross(ro, rd));
        let hAtmo = max(closestDist - pR, 0.0);
        if (hAtmo < 0.72 && b < 0.0) {
            let closestPt = normalize(ro + rd * (-b) + vec3<f32>(1e-6));
            let ndlLimb = dot(closestPt, sunDir);
            let termW = exp(-pow((ndlLimb + 0.02) * 5.2, 2.0));
            let haloCol = mix(vec3<f32>(0.16, 0.56, 1.48), vec3<f32>(1.48, 0.52, 0.16), termW * 0.58);
            let haloVis = smoothstep(-0.34, 0.25, ndlLimb);
            col += haloCol * exp(-hAtmo * 10.5) * (0.08 + 0.92 * haloVis) * 0.92;
        }
    }
    return vec4<f32>(safeColor(col), 1.0);
}
