// Scene 29 BG: HEMO · 4HHB — Dark Velvety Arterial Macro-Photography (WGSL)
// Eliminates bright tomato-red corrugated tube & foreground red balloons:
// deep ruby-obsidian vascular depth, 72 BPM cardiac glow, and subtle distant biconcave RBCs!

fn rbcDist(p: vec3<f32>, R: f32) -> f32 {
    let rho = length(p.xz) / max(R, 0.01);
    let r2 = clamp(rho * rho, 0.0, 1.0);
    let prof = 0.42 * sqrt(max(1.0 - r2 + 0.02, 0.0)) * (0.24 + 1.92 * r2 - 1.06 * r2 * r2);
    let dY = abs(p.y) / max(R, 0.01) - prof;
    let dOut = max(rho - 1.0, 0.0);
    let ext = length(vec2<f32>(dOut, max(dY, 0.0)));
    return (ext + min(max(dOut, dY), 0.0)) * R;
}

fn rbcRot(p: vec3<f32>, a: f32, b: f32) -> vec3<f32> {
    let ca = cos(a); let sa = sin(a);
    let cb = cos(b); let sb = sin(b);
    let q = vec3<f32>(p.x * ca - p.z * sa, p.y, p.x * sa + p.z * ca);
    return vec3<f32>(q.x, q.y * cb - q.z * sb, q.y * sb + q.z * cb);
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let ndc = in.uv * 2.0 - 1.0;
    let ro = u_camPos();
    let rd = getCameraRay(ndc);
    let t = u_worldTime();

    // Subtle 72 BPM cardiac pulse
    let bp = fract(t * 1.20);
    let pulse = clamp(exp(-pow((bp - 0.16) * 9.5, 2.0)) + exp(-pow((bp - 0.42) * 11.0, 2.0)) * 0.35, 0.0, 1.0);

    // Rich velvety obsidian-burgundy vascular macro depth (keeps hemoglobin tetramer razor-pop!)
    let rC = length(ndc * vec2<f32>(1.08, 0.96));
    let edgeObs = vec3<f32>(0.010, 0.001, 0.002);
    let midRuby = vec3<f32>(0.068, 0.006, 0.008);
    let coreScarl = vec3<f32>(0.24, 0.028, 0.020);
    var col = mix(midRuby, edgeObs, smoothstep(0.18, 1.28, rC));
    col += coreScarl * exp(-rC * rC * 3.4) * (0.45 + 0.30 * pulse);

    // Subtle soft distant vascular endothelium texture (zero corrugated pipe rings!)
    let envN = fbm2(vec2<f32>(atan2(ndc.y, ndc.x) * 2.2, rC * 2.8 - t * 0.12));
    col += vec3<f32>(0.09, 0.008, 0.008) * envN * smoothstep(0.25, 1.25, rC) * 0.55;

    // 5 softly backlit biconcave erythrocytes kept strictly in deep midground (never clipping lens!)
    let lightDir = normalize(vec3<f32>(0.62, 0.58, 0.45));
    var tBest = 1e6;
    for (var i = 0; i < 5; i++) {
        let fi = f32(i);
        let zPos = -14.5 - fi * 3.2;
        let xPos = sin(fi * 2.3 + t * 0.18 + 0.8) * 6.8 + select(-4.6, 4.6, (i % 2) == 0);
        let yPos = cos(fi * 1.9 + t * 0.14) * 4.2 + select(-1.5, 1.8, (i % 3) == 0);
        let c = vec3<f32>(xPos, yPos, zPos);
        let rCell = 1.65 + (fi % 2.0) * 0.28;
        let oc = ro - c;
        let bc = dot(oc, rd);
        let disc = bc * bc - (dot(oc, oc) - (rCell * 1.18) * (rCell * 1.18));
        if (disc <= 0.0 || -bc <= 0.0) { continue; }
        let sq = sqrt(disc);
        var s = max(-bc - sq, 1.0);
        let sMax = min(-bc + sq, tBest);
        let aRot = t * (0.36 + fi * 0.08) + fi * 1.4;
        let bRot = t * (0.28 + fi * 0.06) + fi * 2.1;
        var hit = false;
        var cp = ro;
        for (var st = 0; st < 26; st++) {
            if (s >= sMax) { break; }
            cp = ro + rd * s;
            let d = rbcDist(rbcRot(cp - c, aRot, bRot), rCell);
            if (d < 0.02) { hit = true; break; }
            s += max(d * 0.55, 0.04);
        }
        if (hit && s < tBest) {
            tBest = s;
            let e = 0.035;
            let l0 = rbcRot(cp - c, aRot, bRot);
            let d0 = rbcDist(l0, rCell);
            let n = normalize(vec3<f32>(
                rbcDist(rbcRot(cp + vec3<f32>(e, 0.0, 0.0) - c, aRot, bRot), rCell) - d0,
                rbcDist(rbcRot(cp + vec3<f32>(0.0, e, 0.0) - c, aRot, bRot), rCell) - d0,
                rbcDist(rbcRot(cp + vec3<f32>(0.0, 0.0, e) - c, aRot, bRot), rCell) - d0
            ) + vec3<f32>(1e-6));
            let ndl = max(dot(n, lightDir), 0.0);
            let rim = pow(max(1.0 - max(dot(n, -rd), 0.0), 0.0), 2.8);
            let sss = exp(-length(l0.xz) * 0.72) * 0.28;
            // Matte velvety dark crimson (zero shiny red plastic balloon glare!)
            var cellC = vec3<f32>(0.34, 0.018, 0.016) * (0.14 + 0.95 * ndl + sss)
                      + vec3<f32>(0.92, 0.12, 0.08) * rim * (0.35 + 0.25 * pulse);
            let fog = 1.0 - exp(-max(s - 10.0, 0.0) * 0.068);
            col = mix(cellC, midRuby, clamp(fog, 0.0, 0.85));
        }
    }

    // Fine faint dissolved O₂ micro-specks
    let p = rd * 34.0 + vec3<f32>(t * 0.08, t * 0.04, -t * 0.22);
    let rnd = hash33(floor(p) + 11.3);
    if (rnd.x > 0.952) {
        let d = length(fract(p) - 0.5 - (rnd - 0.5) * 0.55);
        col += vec3<f32>(1.15, 0.42, 0.30) * exp(-d * d * 180.0) * 0.18;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
