// Pure-GPU Micro-Stardust & Orbital Ember Field (WGSL)

struct ParticleUniforms {
    cam_pos: vec4<f32>,    // xyz=pos, w=fov
    cam_fwd: vec4<f32>,    // xyz=fwd, w=aspect
    cam_right: vec4<f32>,  // xyz=right, w=resY
    cam_up: vec4<f32>,     // xyz=up, w=time
    misc: vec4<f32>,       // x=audioBass, y=warp, z=mode, w=resX
};

@group(0) @binding(0) var<uniform> PU: ParticleUniforms;

struct VsIn {
    @location(0) orb: vec4<f32>,   // r, ang0, yOff, spd
    @location(1) p_meta: vec4<f32>,  // size, hueSeed, ecc, unused
    @builtin(vertex_index) vid: u32,
};

struct VsOut {
    @builtin(position) pos: vec4<f32>,
    @location(0) col: vec3<f32>,
    @location(1) alpha: f32,
    @location(2) quad: vec2<f32>,
};

@vertex
fn vs_main(in: VsIn) -> VsOut {
    var out: VsOut;
    // 6-vertex billboard quad triangle list
    let corners = array<vec2<f32>, 6>(
        vec2<f32>(-1.0, -1.0), vec2<f32>(1.0, -1.0), vec2<f32>(1.0, 1.0),
        vec2<f32>(-1.0, -1.0), vec2<f32>(1.0, 1.0),  vec2<f32>(-1.0, 1.0)
    );
    let q = corners[in.vid % 6u];
    out.quad = q;

    let r = in.orb.x;
    let time = PU.cam_up.w;
    let bass = PU.misc.x;
    let mode = i32(PU.misc.z);
    let ang = in.orb.y + time * in.orb.w * (1.0 + bass * 0.22);
    var wp = vec3<f32>(0.0);

    if (mode == 0) {
        let e = 1.0 + in.p_meta.z * 0.14 * sin(ang * 2.0);
        wp = vec3<f32>(cos(ang) * r * e, in.orb.z * 0.65 + sin(ang * 3.0 + time * 0.35) * 0.12, sin(ang) * r * e);
        let tang = normalize(vec3<f32>(-sin(ang), 0.0, cos(ang)));
        let doppler = dot(tang, normalize(PU.cam_pos.xyz - wp + vec3<f32>(1e-5)));
        out.col = mix(vec3<f32>(1.0, 0.58, 0.24), vec3<f32>(0.45, 0.80, 1.15), smoothstep(-0.6, 0.8, doppler) * 0.6);
    } else if (mode == 1) {
        let elev = in.orb.z * 0.26;
        wp = vec3<f32>(cos(ang) * cos(elev), sin(elev), sin(ang) * cos(elev)) * (r * 0.92 + 2.5);
        out.col = mix(vec3<f32>(0.42, 0.86, 1.15), vec3<f32>(1.0, 0.62, 0.72), in.p_meta.y);
    } else {
        let y = (in.orb.z + time * (0.35 + in.p_meta.z * 0.45) + 6.0) - 12.0 * floor((in.orb.z + time * (0.35 + in.p_meta.z * 0.45) + 6.0) / 12.0) - 6.0;
        wp = vec3<f32>(cos(ang * 0.35) * r * 0.85, y, sin(ang * 0.35) * r * 0.85);
        out.col = mix(vec3<f32>(0.22, 0.92, 0.85), vec3<f32>(0.42, 0.75, 1.15), in.p_meta.y);
    }

    let rel = wp - PU.cam_pos.xyz;
    let z = dot(rel, PU.cam_fwd.xyz);
    if (z < 1.2) {
        out.pos = vec4<f32>(2.0, 2.0, 2.0, 1.0);
        out.alpha = 0.0;
        return out;
    }
    if (mode == 0 && z > length(PU.cam_pos.xyz)) {
        let b = length(cross(PU.cam_pos.xyz, normalize(rel)));
        if (b < 2.65) {
            out.pos = vec4<f32>(2.0, 2.0, 2.0, 1.0);
            out.alpha = 0.0;
            return out;
        }
    }

    let tanHalf = tan(radians(PU.cam_pos.w) * 0.5);
    let aspect = PU.cam_fwd.w;
    let resY = max(PU.cam_right.w, 1.0);
    let resX = max(PU.misc.w, 1.0);
    let x = dot(rel, PU.cam_right.xyz) / (z * tanHalf * aspect);
    let y = dot(rel, PU.cam_up.xyz) / (z * tanHalf);

    let px = clamp((in.p_meta.x * resY * 0.0068) / max(z * 0.42, 0.75), 1.0, 3.6);
    out.pos = vec4<f32>(x + q.x * px / resX, y + q.y * px / resY, 0.0, 1.0);
    out.alpha = clamp((0.08 + 0.24 * in.p_meta.y) * smoothstep(32.0, 7.0, z) * smoothstep(1.2, 4.5, z), 0.0, 0.30);
    return out;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let d2 = dot(in.quad, in.quad);
    if (d2 > 1.0) { discard; }
    let core = exp(-d2 * 5.5);
    let a = core * in.alpha;
    return vec4<f32>(in.col * a, a);
}
