// Real-Time Hardware-Rasterized Cook-Torrance GGX PBR Mesh Shader (WGSL)
// Renders BOTH live Blender 5.3.1 spacecraft (Endurance, JWST) AND real RCSB PDB / PubChem 3D
// biomolecules & molecules with Depth32Float testing, Halton TAA jitter, Bloom & AgX Punchy!

struct VsIn {
    @location(0) pos: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) color: vec3<f32>,
    @location(3) mat: vec3<f32>, // x=metallic, y=roughness, z=emissive
};

struct MeshOut {
    @builtin(position) clip_pos: vec4<f32>,
    @location(0) w_pos: vec3<f32>,
    @location(1) w_norm: vec3<f32>,
    @location(2) color: vec3<f32>,
    @location(3) mat: vec3<f32>,
};

@vertex
fn vs_mesh(in: VsIn) -> MeshOut {
    var out: MeshOut;

    let mode = U.flags.w; // 1 = Endurance Z-roll, 2 = Y-turntable (JWST, Bio, Chem)
    let spinRate = mix(0.0, 0.65, u_paramA());
    let ang = u_worldTime() * spinRate;
    let c = cos(ang);
    let s = sin(ang);

    var localP = in.pos;
    var localN = in.normal;
    if (mode == 1u) {
        localP = vec3<f32>(in.pos.x * c - in.pos.y * s, in.pos.x * s + in.pos.y * c, in.pos.z);
        localN = vec3<f32>(in.normal.x * c - in.normal.y * s, in.normal.x * s + in.normal.y * c, in.normal.z);
    } else {
        localP = vec3<f32>(in.pos.x * c + in.pos.z * s, in.pos.y, -in.pos.x * s + in.pos.z * c);
        localN = vec3<f32>(in.normal.x * c + in.normal.z * s, in.normal.y, -in.normal.x * s + in.normal.z * c);
    }

    let bob = vec3<f32>(0.0, sin(u_worldTime() * 0.55) * 0.14, 0.0);
    let wPos = localP + bob;
    let rel = wPos - u_camPos();

    let camX = dot(rel, u_camRight());
    let camY = dot(rel, u_camUp());
    let camZ = dot(rel, u_camFwd());

    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let near = 0.2;
    let far = 120.0;

    let j = u_jitter() * (2.0 / max(u_res(), vec2<f32>(1.0)));
    let nx = camX / (camZ * aspect * tanHalf) + j.x;
    let ny = camY / (camZ * tanHalf) + j.y;
    let ndcZ = (far * (camZ - near)) / (camZ * (far - near));

    out.clip_pos = vec4<f32>(nx * camZ, ny * camZ, ndcZ * camZ, camZ);
    out.w_pos = wPos;
    out.w_norm = normalize(localN + vec3<f32>(1e-6));
    out.color = in.color;
    out.mat = in.mat;
    return out;
}

@fragment
fn fs_mesh(in: MeshOut) -> @location(0) vec4<f32> {
    let N = normalize(in.w_norm + vec3<f32>(1e-6));
    let V = normalize(u_camPos() - in.w_pos + vec3<f32>(1e-6));
    let albedo = in.color;
    let metal = clamp(in.mat.x, 0.0, 1.0);
    let rough = clamp(in.mat.y, 0.14, 1.0);
    let emit = in.mat.z;

    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.72, 0.44, sin(sunAng) * 0.45 + 0.62));
    let keyFront = normalize(vec3<f32>(-0.34, 0.36, 0.87));
    let fillDir = normalize(vec3<f32>(-0.55, -0.68, -0.35));
    let rimDir = normalize(vec3<f32>(-0.22, 0.48, -0.84));

    var col = pbrDirect(N, V, sunDir, vec3<f32>(3.8, 3.28, 2.55), albedo, metal, rough);
    col += pbrDirect(N, V, keyFront, vec3<f32>(1.65, 1.50, 1.28), albedo, metal, max(rough, 0.24));
    col += pbrDirect(N, V, fillDir, vec3<f32>(0.52, 0.96, 1.65), albedo, metal, rough);
    col += pbrDirect(N, V, rimDir, vec3<f32>(0.68, 0.84, 1.22), albedo, metal, rough);

    let envS = envReflection(reflect(-V, N), vec3<f32>(0.48, 0.82, 1.32), vec3<f32>(1.65, 1.18, 0.62));
    let iblBoost = mix(0.62, 1.45, metal);
    col += pbrIBL(N, V, albedo, metal, rough, envS * iblBoost, vec3<f32>(0.045, 0.058, 0.095), 1.0);

    // Subtle crisp Fresnel edge rim makes translucent biological ribbons & golden mirrors POP!
    let fres = pow(max(1.0 - max(dot(N, V), 0.0), 0.0), 3.4);
    col += albedo * fres * 0.24;

    if (emit > 0.05) {
        let glowGain = mix(0.45, 1.75, u_paramB());
        let pulse = 0.88 + 0.14 * sin(u_worldTime() * 3.8 + in.w_pos.z * 0.9 + in.w_pos.y * 0.6);
        col += albedo * emit * 0.44 * glowGain * pulse;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
