// Real-Time Hardware-Rasterized Cook-Torrance GGX PBR Mesh Shader (WGSL)
// Renders the Blender 5.3.1 sculpted Endurance ring station directly into the HDR Rgba16Float
// scene buffer with Depth32Float depth testing, Halton TAA jitter, Bloom & AgX Punchy!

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

    // Spin the centrifuge ring gracefully around its forward axis (Z in Horizon Y-up!)
    let spinRate = mix(0.0, 0.65, u_paramA());
    let ang = u_worldTime() * spinRate;
    let c = cos(ang);
    let s = sin(ang);

    let localP = vec3<f32>(
        in.pos.x * c - in.pos.y * s,
        in.pos.x * s + in.pos.y * c,
        in.pos.z
    );
    let localN = vec3<f32>(
        in.normal.x * c - in.normal.y * s,
        in.normal.x * s + in.normal.y * c,
        in.normal.z
    );

    // Subtle zero-g orbital drift bobbing
    let bob = vec3<f32>(0.0, sin(u_worldTime() * 0.45) * 0.12, 0.0);
    let wPos = localP + bob;
    let rel = wPos - u_camPos();

    let camX = dot(rel, u_camRight());
    let camY = dot(rel, u_camUp());
    let camZ = dot(rel, u_camFwd()); // +forward into screen

    let aspect = u_res().x / max(u_res().y, 1.0);
    let tanHalf = tan(radians(u_fov()) * 0.5);
    let near = 0.2;
    let far = 120.0;

    let j = u_jitter() * (2.0 / max(u_res(), vec2<f32>(1.0)));
    let nx = camX / (camZ * aspect * tanHalf) + j.x;
    let ny = camY / (camZ * tanHalf) + j.y;
    // Perspective depth in [0, 1] for wgpu NDC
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
    let rough = clamp(in.mat.y, 0.05, 1.0);
    let emit = in.mat.z;

    let sunAng = mix(-0.95, 0.95, u_paramC());
    let sunDir = normalize(vec3<f32>(cos(sunAng) * 0.85, 0.48, sin(sunAng) * 0.62 + 0.35));
    let earthDir = normalize(vec3<f32>(-0.55, -0.78, -0.30));
    let rimDir = normalize(vec3<f32>(-0.25, 0.42, -0.86));

    // Direct orbital sun key + cobalt earthshine bounce + soft cosmic rim
    var col = pbrDirect(N, V, sunDir, vec3<f32>(3.4, 2.95, 2.40), albedo, metal, rough);
    col += pbrDirect(N, V, earthDir, vec3<f32>(0.42, 0.86, 1.55), albedo, metal, rough);
    col += pbrDirect(N, V, rimDir, vec3<f32>(0.55, 0.72, 1.05), albedo, metal, rough);

    // Metallic brushed IBL reflections (gold Kapton tanks, cupola dome, dark titanium collars!)
    let envS = envReflection(reflect(-V, N), vec3<f32>(0.36, 0.68, 1.18), vec3<f32>(1.15, 0.85, 0.52));
    col += pbrIBL(N, V, albedo, metal, rough, envS * 0.48, vec3<f32>(0.022, 0.032, 0.058), 1.0);

    // Emissive HDR viewports & pulsing cyan ion drive bells (ignites Dual-Kawase bloom + blue flare!)
    if (emit > 0.05) {
        let glowGain = mix(0.45, 1.65, u_paramB());
        let pulse = 0.88 + 0.14 * sin(u_worldTime() * 4.5 + in.w_pos.z * 1.2);
        col += albedo * emit * 0.45 * glowGain * pulse;
    }

    return vec4<f32>(safeColor(col), 1.0);
}
