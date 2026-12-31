//! Pure-Rust wgpu 30 HDR Multi-Pass Engine
//! Pipeline:
//!   1. Primary Raymarch / 6-Bounce Monte Carlo Path Trace -> scene_tex (Rgba16Float)
//!   2. Ping-Pong Halton (2,3) TAA / Progressive SPP Accumulation -> accum[0/1] (Rgba16Float)
//!   3. Bright Extract + 5-Mip Dual-Kawase Downsample / Additive Upsample -> bloom[0..5]
//!   4. Final Composite (FXAA-lite + CAS + Chromatic Aberration + Anamorphic Flare + AgX) -> Target
//!   5. Pure-GPU Micro-Stardust Billboard Overlay -> Target
//! Supports both live windowed rendering (with egui overlay) and headless GPU PNG verification!

use crate::camera::Camera;
use crate::math::{halton, Rng};
use crate::worlds::WORLDS;
use bytemuck::{Pod, Zeroable};
use wgpu::util::DeviceExt;

pub const COMMON_WGSL: &str = include_str!("../shaders/common.wgsl");
pub const POST_WGSL: &str = include_str!("../shaders/post.wgsl");
pub const PARTICLES_WGSL: &str = include_str!("../shaders/particles.wgsl");

pub const WORLD_SHADERS: &[&str] = &[
    include_str!("../shaders/scenes/scene_gargantua.wgsl"),
    include_str!("../shaders/scenes/scene_pulsar.wgsl"),
    include_str!("../shaders/scenes/scene_hyperion.wgsl"),
    include_str!("../shaders/scenes/scene_europa.wgsl"),
    include_str!("../shaders/scenes/scene_quantum.wgsl"),
    include_str!("../shaders/scenes/scene_corona.wgsl"),
    include_str!("../shaders/scenes/scene_wormhole.wgsl"),
    include_str!("../shaders/scenes/scene_oceanus.wgsl"),
    include_str!("../shaders/scenes/scene_carina.wgsl"),
    include_str!("../shaders/scenes/scene_orrery.wgsl"),
    include_str!("../shaders/scenes/scene_ringworld.wgsl"),
    include_str!("../shaders/scenes/scene_tesseract.wgsl"),
    include_str!("../shaders/scenes/scene_kilonova.wgsl"),
    include_str!("../shaders/scenes/scene_crystal.wgsl"),
    include_str!("../shaders/scenes/scene_exoterrain.wgsl"),
    include_str!("../shaders/scenes/scene_dyson.wgsl"),
    include_str!("../shaders/scenes/scene_aurora.wgsl"),
    include_str!("../shaders/scenes/scene_binary_bh.wgsl"),
    include_str!("../shaders/scenes/scene_hypertunnel.wgsl"),
    include_str!("../shaders/scenes/scene_glass_refract.wgsl"),
    include_str!("../shaders/scenes/scene_cyber_planet.wgsl"),
    include_str!("../shaders/scenes/scene_quantum_atom.wgsl"),
    include_str!("../shaders/scenes/scene_biolum_forest.wgsl"),
    include_str!("../shaders/scenes/scene_cycles_pt.wgsl"),
    include_str!("../shaders/scenes/scene_endurance_bg.wgsl"),
    include_str!("../shaders/scenes/scene_science_bg.wgsl"),
    include_str!("../shaders/scenes/scene_solar_system.wgsl"),
    include_str!("../shaders/scenes/scene_saturn.wgsl"),
    include_str!("../shaders/scenes/scene_jupiter.wgsl"),
    include_str!("../shaders/scenes/scene_bio_gfp.wgsl"),
    include_str!("../shaders/scenes/scene_bio_dna.wgsl"),
    include_str!("../shaders/scenes/scene_bio_hhb.wgsl"),
    include_str!("../shaders/scenes/scene_chem_atp.wgsl"),
    include_str!("../shaders/scenes/scene_chem_c60.wgsl"),
    include_str!("../shaders/scenes/scene_chem_caffeine.wgsl"),
    include_str!("../shaders/scenes/scene_chem_dopamine.wgsl"),
];

pub const MESH_PBR_WGSL: &str = include_str!("../shaders/mesh_pbr.wgsl");

fn find_asset_path(filename: &str) -> Option<std::path::PathBuf> {
    let mut candidates = Vec::new();
    if let Ok(mut exe) = std::env::current_exe() {
        exe.pop();
        candidates.push(exe.join("assets").join(filename));
        if let Some(p1) = exe.parent() {
            if let Some(p2) = p1.parent() {
                candidates.push(p2.join("assets").join(filename));
            }
        }
    }
    candidates.push(std::path::PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("assets").join(filename));
    candidates.into_iter().find(|p| p.exists())
}

fn load_hzmesh(device: &wgpu::Device, key: &str, filename: &str) -> Option<(wgpu::Buffer, u32)> {
    let path = find_asset_path(filename)?;
    let bytes = std::fs::read(&path).ok()?;
    if bytes.len() < 8 || &bytes[0..4] != b"HZMS" { return None; }
    let vcount = u32::from_le_bytes([bytes[4], bytes[5], bytes[6], bytes[7]]);
    if vcount == 0 || bytes.len() < 8 + (vcount as usize) * 48 { return None; }
    let buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: Some(key),
        contents: &bytes[8..8 + (vcount as usize) * 48],
        usage: wgpu::BufferUsages::VERTEX,
    });
    println!("  LOADED MESH {:10} | {:>6} tris | {}", key, vcount / 3, path.display());
    Some((buf, vcount))
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
pub struct SceneUniforms {
    pub res_time: [f32; 4],
    pub cam_pos: [f32; 4],
    pub cam_fwd: [f32; 4],
    pub cam_right: [f32; 4],
    pub cam_up: [f32; 4],
    pub misc: [f32; 4],
    pub extra: [f32; 4],
    pub flags: [u32; 4],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct PostUniforms {
    res_time: [f32; 4],
    params0: [f32; 4],
    params1: [f32; 4],
    params2: [f32; 4],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct ParticleUniforms {
    cam_pos: [f32; 4],
    cam_fwd: [f32; 4],
    cam_right: [f32; 4],
    cam_up: [f32; 4],
    misc: [f32; 4],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct ParticleVertex {
    orb: [f32; 4],
    meta: [f32; 4],
}

pub struct FrameParams<'a> {
    pub world_idx: usize,
    pub time: f32,
    pub world_time: f32,
    pub cam: &'a Camera,
    pub seed: f32,
    pub param_a: f32,
    pub param_b: f32,
    pub param_c: f32,
    pub audio_energy: f32,
    pub audio_bass: f32,
    pub audio_high: f32,
    pub warp: f32,
    pub flash: f32,
    pub quality: u32,
    pub auto_res: bool,
    pub use_taa: bool,
    pub fxaa: bool,
    pub show_grid: bool,
    pub show_particles: bool,
    pub exposure: f32,
    pub bloom: f32,
    pub chroma: f32,
    pub grain: f32,
    pub flare: f32,
    pub sharpness: f32,
    pub display_w: u32,
    pub display_h: u32,
}

struct TargetTex {
    _tex: wgpu::Texture,
    view: wgpu::TextureView,
    w: u32,
    h: u32,
}

impl TargetTex {
    fn new(device: &wgpu::Device, label: &str, w: u32, h: u32, format: wgpu::TextureFormat) -> Self {
        let tex = device.create_texture(&wgpu::TextureDescriptor {
            label: Some(label),
            size: wgpu::Extent3d { width: w.max(1), height: h.max(1), depth_or_array_layers: 1 },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_SRC,
            view_formats: &[],
        });
        let view = tex.create_view(&wgpu::TextureViewDescriptor::default());
        Self { _tex: tex, view, w: w.max(1), h: h.max(1) }
    }
}

pub struct EngineInfo {
    pub adapter_name: String,
    pub backend: String,
    pub gpu_profile: String,
    pub is_mobile_gpu: bool,
    pub render_w: u32,
    pub render_h: u32,
    pub compiled_count: usize,
    pub compile_errors: Vec<(usize, String)>,
    pub spp: u32,
    pub res_scale: f32,
    pub hdr_format: &'static str,
    pub loaded_meshes: usize,
    pub active_mesh_tris: u32,
    pub tex_vram_mb: f32,
}

struct PostBindGroups {
    accum: [wgpu::BindGroup; 2],
    bright_accum: [wgpu::BindGroup; 2],
    bright_scene: wgpu::BindGroup,
    down: [wgpu::BindGroup; 4],
    up: [wgpu::BindGroup; 4],
    comp_accum: [wgpu::BindGroup; 2],
    comp_scene: wgpu::BindGroup,
}

pub struct HorizonEngine {
    pub device: wgpu::Device,
    pub queue: wgpu::Queue,
    pub target_format: wgpu::TextureFormat,
    hdr_format: wgpu::TextureFormat,
    pub adapter_name: String,
    pub backend: String,
    pub gpu_profile: String,
    pub is_mobile_gpu: bool,
    pub is_software: bool,

    scene_bgl: wgpu::BindGroupLayout,
    scene_pl: wgpu::PipelineLayout,
    scene_ub: wgpu::Buffer,
    scene_bg: wgpu::BindGroup,
    cosmic_tex: crate::textures::CosmicTextures,
    world_pipelines: Vec<Option<wgpu::RenderPipeline>>,
    compile_errors: Vec<(usize, String)>,

    post_bgl: wgpu::BindGroupLayout,
    post_sampler: wgpu::Sampler,
    accum_pl: wgpu::RenderPipeline,
    bright_pl: wgpu::RenderPipeline,
    down_pl: wgpu::RenderPipeline,
    up_pl: wgpu::RenderPipeline,
    comp_pl: wgpu::RenderPipeline,
    accum_ub: wgpu::Buffer,
    bright_ub: wgpu::Buffer,
    down_ubs: [wgpu::Buffer; 4],
    up_ubs: [wgpu::Buffer; 4],
    comp_ub: wgpu::Buffer,

    part_pl: wgpu::RenderPipeline,
    part_ub: wgpu::Buffer,
    part_bg: wgpu::BindGroup,
    part_vb: wgpu::Buffer,
    part_count: u32,

    mesh_pl: wgpu::RenderPipeline,
    mesh_bufs: std::collections::HashMap<&'static str, (wgpu::Buffer, u32)>,
    depth_tex: Option<TargetTex>,
    active_mesh_tris: u32,

    scene_tex: Option<TargetTex>,
    accum_tex: [Option<TargetTex>; 2],
    bloom_tex: Vec<TargetTex>,
    post_bgs: Option<PostBindGroups>,
    accum_idx: usize,
    frame_idx: u32,
    accum_count: u32,
    last_world_idx: usize,
    last_sig: String,
    render_w: u32,
    render_h: u32,
    res_scale: f32,
    last_adapt: std::time::Instant,
}

pub enum BgLoadMsg {
    Status(String),
    EngineReady(Box<HorizonEngine>),
    PipelineDone {
        idx: usize,
        res: Result<wgpu::RenderPipeline, String>,
        done: usize,
        total: usize,
    },
    AllDone,
}

/// Classifies Intel iGPU/Arc, AMD Radeon iGPU/dGPU, NVIDIA GeForce/RTX, Qualcomm Adreno,
/// ARM Mali, Apple Silicon, and software rasterizers via PCI vendor ID, DeviceType, and name.
pub fn classify_gpu(info: &wgpu::AdapterInfo) -> (&'static str, bool, bool) {
    let lower = info.name.to_lowercase();
    let is_sw = info.device_type == wgpu::DeviceType::Cpu
        || lower.contains("warp")
        || lower.contains("swiftshader")
        || lower.contains("llvmpipe")
        || lower.contains("microsoft basic render");
    if is_sw {
        return ("Software Rasterizer", true, true);
    }

    let is_discrete = info.device_type == wgpu::DeviceType::DiscreteGpu;
    let is_integrated = info.device_type == wgpu::DeviceType::IntegratedGpu;

    match info.vendor {
        0x10DE => {
            if is_integrated || lower.contains("tegra") {
                ("NVIDIA Integrated", true, false)
            } else {
                ("NVIDIA GeForce / RTX dGPU", false, false)
            }
        }
        0x1002 | 0x1022 => {
            if is_integrated
                || (!is_discrete && (lower.contains("graphics") || lower.contains("vega") || lower.contains("780m") || lower.contains("680m") || lower.contains("890m") || lower.contains("880m")))
            {
                ("AMD Radeon iGPU", true, false)
            } else {
                ("AMD Radeon dGPU", false, false)
            }
        }
        0x8086 => {
            if is_discrete && lower.contains("arc") {
                ("Intel Arc dGPU", false, false)
            } else {
                ("Intel iGPU", true, false)
            }
        }
        0x5143 | 0x4D4F_4351 => ("Qualcomm Adreno", true, false),
        0x13B5 => ("ARM Mali", true, false),
        0x106B => ("Apple Silicon GPU", false, false),
        _ => {
            if lower.contains("nvidia") || lower.contains("geforce") || lower.contains("rtx") || lower.contains("gtx") || lower.contains("quadro") {
                if is_integrated { ("NVIDIA Integrated", true, false) } else { ("NVIDIA GeForce / RTX dGPU", false, false) }
            } else if lower.contains("radeon") || lower.contains("amd") {
                if is_integrated { ("AMD Radeon iGPU", true, false) } else { ("AMD Radeon dGPU", false, false) }
            } else if lower.contains("intel") || lower.contains("iris") || lower.contains("uhd") || lower.contains("hd graphics") {
                if is_discrete && lower.contains("arc") { ("Intel Arc dGPU", false, false) } else { ("Intel iGPU", true, false) }
            } else if lower.contains("adreno") {
                ("Qualcomm Adreno", true, false)
            } else if lower.contains("mali") {
                ("ARM Mali", true, false)
            } else if is_discrete {
                ("Discrete GPU", false, false)
            } else {
                ("Integrated GPU", true, false)
            }
        }
    }
}

impl HorizonEngine {
    pub fn new(
        device: wgpu::Device,
        queue: wgpu::Queue,
        adapter_info: &wgpu::AdapterInfo,
        target_format: wgpu::TextureFormat,
    ) -> Self {
        Self::new_with_mode(device, queue, adapter_info, target_format, None)
    }

    pub fn new_for_startup(
        device: wgpu::Device,
        queue: wgpu::Queue,
        adapter_info: &wgpu::AdapterInfo,
        target_format: wgpu::TextureFormat,
        initial_idx: usize,
    ) -> Self {
        Self::new_with_mode(device, queue, adapter_info, target_format, Some(initial_idx))
    }

    fn new_with_mode(
        device: wgpu::Device,
        queue: wgpu::Queue,
        adapter_info: &wgpu::AdapterInfo,
        target_format: wgpu::TextureFormat,
        only_world_idx: Option<usize>,
    ) -> Self {
        let adapter_name = adapter_info.name.clone();
        let backend = format!("{:?}", adapter_info.backend);
        let (gpu_tier, is_mobile_gpu, is_software) = classify_gpu(adapter_info);
        let gpu_profile = gpu_tier.to_string();
        let hdr_format = wgpu::TextureFormat::Rgba16Float;

        let scene_bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("scene_bgl"),
            entries: &[wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            }],
        });
        let cosmic_tex = crate::textures::CosmicTextures::load(&device, &queue, is_mobile_gpu, is_software);
        let scene_pl = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("scene_pl"),
            bind_group_layouts: &[Some(&scene_bgl), Some(&cosmic_tex.bgl)],
            immediate_size: 0,
        });
        let scene_ub = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("scene_ub"),
            size: std::mem::size_of::<SceneUniforms>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let scene_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("scene_bg"),
            layout: &scene_bgl,
            entries: &[wgpu::BindGroupEntry { binding: 0, resource: scene_ub.as_entire_binding() }],
        });

        let mut world_pipelines = Vec::with_capacity(WORLDS.len());
        let mut compile_errors = Vec::new();
        for (idx, w) in WORLDS.iter().enumerate() {
            let should_compile = match only_world_idx {
                None => true,
                Some(only) => idx == only,
            };
            if should_compile && w.bg_shader_idx < WORLD_SHADERS.len() {
                match Self::compile_world_pipeline(&device, &scene_pl, hdr_format, w.id, WORLD_SHADERS[w.bg_shader_idx]) {
                    Ok(p) => world_pipelines.push(Some(p)),
                    Err(e) => {
                        eprintln!("[WGSL ERROR] {} ({}): {}", w.index, w.id, e);
                        compile_errors.push((idx, e));
                        world_pipelines.push(None);
                    }
                }
            } else {
                world_pipelines.push(None);
            }
        }

        // Post pipeline
        let post_mod = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("post_wgsl"),
            source: wgpu::ShaderSource::Wgsl(POST_WGSL.into()),
        });
        let post_bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("post_bgl"),
            entries: &[
                wgpu::BindGroupLayoutEntry {
                    binding: 0,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Buffer { ty: wgpu::BufferBindingType::Uniform, has_dynamic_offset: false, min_binding_size: None },
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 1,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 2,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Texture { sample_type: wgpu::TextureSampleType::Float { filterable: true }, view_dimension: wgpu::TextureViewDimension::D2, multisampled: false },
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 3,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Texture { sample_type: wgpu::TextureSampleType::Float { filterable: true }, view_dimension: wgpu::TextureViewDimension::D2, multisampled: false },
                    count: None,
                },
            ],
        });
        let post_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("post_pl"),
            bind_group_layouts: &[Some(&post_bgl)],
            immediate_size: 0,
        });
        let post_sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            label: Some("post_lin"),
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            address_mode_u: wgpu::AddressMode::ClampToEdge,
            address_mode_v: wgpu::AddressMode::ClampToEdge,
            ..Default::default()
        });

        let mk_post = |label: &str, entry: &str, fmt: wgpu::TextureFormat, additive: bool| {
            let blend = if additive {
                Some(wgpu::BlendState {
                    color: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::One, dst_factor: wgpu::BlendFactor::One, operation: wgpu::BlendOperation::Add },
                    alpha: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::One, dst_factor: wgpu::BlendFactor::One, operation: wgpu::BlendOperation::Add },
                })
            } else {
                None
            };
            device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
                label: Some(label),
                layout: Some(&post_layout),
                vertex: wgpu::VertexState { module: &post_mod, entry_point: Some("vs_main"), buffers: &[], compilation_options: Default::default() },
                fragment: Some(wgpu::FragmentState {
                    module: &post_mod,
                    entry_point: Some(entry),
                    targets: &[Some(wgpu::ColorTargetState { format: fmt, blend, write_mask: wgpu::ColorWrites::ALL })],
                    compilation_options: Default::default(),
                }),
                primitive: wgpu::PrimitiveState::default(),
                depth_stencil: None,
                multisample: wgpu::MultisampleState::default(),
                multiview_mask: None,
                cache: None,
            })
        };

        let accum_pl = mk_post("accum", "fs_accum", hdr_format, false);
        let bright_pl = mk_post("bright", "fs_bright", hdr_format, false);
        let down_pl = mk_post("down", "fs_downsample", hdr_format, false);
        let up_pl = mk_post("up", "fs_upsample", hdr_format, true);
        let comp_pl = mk_post("comp", "fs_composite", target_format, false);

        let mk_pub = |label: &str| device.create_buffer(&wgpu::BufferDescriptor {
            label: Some(label),
            size: std::mem::size_of::<PostUniforms>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let accum_ub = mk_pub("accum_ub");
        let bright_ub = mk_pub("bright_ub");
        let down_ubs = [mk_pub("down0"), mk_pub("down1"), mk_pub("down2"), mk_pub("down3")];
        let up_ubs = [mk_pub("up0"), mk_pub("up1"), mk_pub("up2"), mk_pub("up3")];
        let comp_ub = mk_pub("comp_ub");

        // GPU Stardust Particles (instanced 6-vertex billboards)
        let part_mod = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("particles_wgsl"),
            source: wgpu::ShaderSource::Wgsl(PARTICLES_WGSL.into()),
        });
        let part_bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("part_bgl"),
            entries: &[wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX,
                ty: wgpu::BindingType::Buffer { ty: wgpu::BufferBindingType::Uniform, has_dynamic_offset: false, min_binding_size: None },
                count: None,
            }],
        });
        let part_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("part_pl"),
            bind_group_layouts: &[Some(&part_bgl)],
            immediate_size: 0,
        });
        let part_ub = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("part_ub"),
            size: std::mem::size_of::<ParticleUniforms>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let part_bg = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("part_bg"),
            layout: &part_bgl,
            entries: &[wgpu::BindGroupEntry { binding: 0, resource: part_ub.as_entire_binding() }],
        });
        let part_pl = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("part_pipeline"),
            layout: Some(&part_layout),
            vertex: wgpu::VertexState {
                module: &part_mod,
                entry_point: Some("vs_main"),
                buffers: &[Some(wgpu::VertexBufferLayout {
                    array_stride: std::mem::size_of::<ParticleVertex>() as u64,
                    step_mode: wgpu::VertexStepMode::Instance,
                    attributes: &[
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x4, offset: 0, shader_location: 0 },
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x4, offset: 16, shader_location: 1 },
                    ],
                })],
                compilation_options: Default::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &part_mod,
                entry_point: Some("fs_main"),
                targets: &[Some(wgpu::ColorTargetState {
                    format: target_format,
                    blend: Some(wgpu::BlendState {
                        color: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::One, dst_factor: wgpu::BlendFactor::One, operation: wgpu::BlendOperation::Add },
                        alpha: wgpu::BlendComponent { src_factor: wgpu::BlendFactor::One, dst_factor: wgpu::BlendFactor::One, operation: wgpu::BlendOperation::Add },
                    }),
                    write_mask: wgpu::ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });

        let part_count = 8400u32;
        let mut rng = Rng::new(0xC051_C051);
        let mut verts = Vec::with_capacity(part_count as usize);
        for _ in 0..part_count {
            let r_pow = rng.f32().powf(0.72);
            let r = 3.2 + r_pow * 14.5;
            let ang0 = rng.range(0.0, std::f32::consts::TAU);
            let y_off = (rng.f32() - 0.5) * (0.35 + r_pow * 4.2);
            let spd = (0.72 / r.powf(1.15)) * rng.range(0.85, 1.2);
            verts.push(ParticleVertex {
                orb: [r, ang0, y_off, spd],
                meta: [0.65 + rng.f32().powf(2.4) * 2.1, rng.f32(), rng.f32(), 0.0],
            });
        }
        let part_vb = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("part_vb"),
            contents: bytemuck::cast_slice(&verts),
            usage: wgpu::BufferUsages::VERTEX,
        });

        // Real hardware-rasterized Depth32Float GGX PBR pipeline for Blender-sculpted 3D meshes!
        let mesh_src = format!("{COMMON_WGSL}\n{MESH_PBR_WGSL}");
        let mesh_mod = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("mesh_pbr_wgsl"),
            source: wgpu::ShaderSource::Wgsl(mesh_src.into()),
        });
        let mesh_pl = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("mesh_pbr_pl"),
            layout: Some(&scene_pl),
            vertex: wgpu::VertexState {
                module: &mesh_mod,
                entry_point: Some("vs_mesh"),
                buffers: &[Some(wgpu::VertexBufferLayout {
                    array_stride: 48,
                    step_mode: wgpu::VertexStepMode::Vertex,
                    attributes: &[
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x3, offset: 0, shader_location: 0 },
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x3, offset: 12, shader_location: 1 },
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x3, offset: 24, shader_location: 2 },
                        wgpu::VertexAttribute { format: wgpu::VertexFormat::Float32x3, offset: 36, shader_location: 3 },
                    ],
                })],
                compilation_options: Default::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &mesh_mod,
                entry_point: Some("fs_mesh"),
                targets: &[Some(wgpu::ColorTargetState { format: hdr_format, blend: None, write_mask: wgpu::ColorWrites::ALL })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState {
                cull_mode: None,
                ..Default::default()
            },
            depth_stencil: Some(wgpu::DepthStencilState {
                format: wgpu::TextureFormat::Depth32Float,
                depth_write_enabled: Some(true),
                depth_compare: Some(wgpu::CompareFunction::Less),
                stencil: wgpu::StencilState::default(),
                bias: wgpu::DepthBiasState::default(),
            }),
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });
        let mut mesh_bufs = std::collections::HashMap::new();
        for &(key, fname) in &[
            ("endurance", "endurance.hzmesh"),
            ("jwst", "jwst.hzmesh"),
            ("gfp", "bio_gfp.hzmesh"),
            ("dna", "bio_dna.hzmesh"),
            ("hhb", "bio_hhb.hzmesh"),
            ("atp", "mol_atp.hzmesh"),
            ("c60", "mol_c60.hzmesh"),
            ("caffeine", "mol_caffeine.hzmesh"),
            ("dopamine", "mol_dopamine.hzmesh"),
        ] {
            if let Some(m) = load_hzmesh(&device, key, fname) {
                mesh_bufs.insert(key, m);
            }
        }

        let res_scale = if is_software { 0.65 } else if is_mobile_gpu { 0.78 } else { 1.0 };

        Self {
            device,
            queue,
            target_format,
            hdr_format,
            adapter_name,
            backend,
            gpu_profile,
            is_mobile_gpu,
            is_software,
            scene_bgl,
            scene_pl,
            scene_ub,
            scene_bg,
            cosmic_tex,
            world_pipelines,
            compile_errors,
            post_bgl,
            post_sampler,
            accum_pl,
            bright_pl,
            down_pl,
            up_pl,
            comp_pl,
            accum_ub,
            bright_ub,
            down_ubs,
            up_ubs,
            comp_ub,
            part_pl,
            part_ub,
            part_bg,
            part_vb,
            part_count,
            mesh_pl,
            mesh_bufs,
            depth_tex: None,
            active_mesh_tris: 0,
            scene_tex: None,
            accum_tex: [None, None],
            bloom_tex: Vec::new(),
            post_bgs: None,
            accum_idx: 0,
            frame_idx: 0,
            accum_count: 0,
            last_world_idx: usize::MAX,
            last_sig: String::new(),
            render_w: 0,
            render_h: 0,
            res_scale,
            last_adapt: std::time::Instant::now(),
        }
    }

    fn compile_world_pipeline(
        device: &wgpu::Device,
        layout: &wgpu::PipelineLayout,
        hdr_format: wgpu::TextureFormat,
        id: &str,
        body: &str,
    ) -> Result<wgpu::RenderPipeline, String> {
        let src = format!("{COMMON_WGSL}\n{body}");
        let scope = device.push_error_scope(wgpu::ErrorFilter::Validation);
        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(id),
            source: wgpu::ShaderSource::Wgsl(src.into()),
        });
        let pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some(id),
            layout: Some(layout),
            vertex: wgpu::VertexState { module: &module, entry_point: Some("vs_fullscreen"), buffers: &[], compilation_options: Default::default() },
            fragment: Some(wgpu::FragmentState {
                module: &module,
                entry_point: Some("fs_main"),
                targets: &[Some(wgpu::ColorTargetState { format: hdr_format, blend: None, write_mask: wgpu::ColorWrites::ALL })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });
        if let Some(err) = pollster::block_on(scope.pop()) {
            return Err(format!("{err}"));
        }
        Ok(pipeline)
    }

    pub fn has_world_pipeline(&self, idx: usize) -> bool {
        self.world_pipelines.get(idx).and_then(|p| p.as_ref()).is_some()
    }

    pub fn install_world_pipeline(&mut self, idx: usize, res: Result<wgpu::RenderPipeline, String>) {
        if idx >= self.world_pipelines.len() {
            return;
        }
        match res {
            Ok(p) => {
                self.world_pipelines[idx] = Some(p);
                self.compile_errors.retain(|(i, _)| *i != idx);
            }
            Err(e) => {
                eprintln!("[WGSL ERROR] {} ({}): {}", WORLDS[idx].index, WORLDS[idx].id, e);
                self.compile_errors.push((idx, e));
            }
        }
        if let Some(p) = self.world_pipelines.get(idx).and_then(|p| p.as_ref()).cloned() {
            let shader_idx = WORLDS[idx].bg_shader_idx;
            for (other_i, ow) in WORLDS.iter().enumerate() {
                if ow.bg_shader_idx == shader_idx && self.world_pipelines[other_i].is_none() {
                    self.world_pipelines[other_i] = Some(p.clone());
                }
            }
        }
        if idx == self.last_world_idx {
            self.accum_count = 0;
        }
    }

    pub fn spawn_bg_compiler(
        &self,
        initial_idx: usize,
        priority_q: std::sync::Arc<std::sync::Mutex<std::collections::VecDeque<usize>>>,
        tx: std::sync::mpsc::Sender<BgLoadMsg>,
    ) {
        use std::sync::{
            atomic::{AtomicUsize, Ordering},
            Arc, Mutex,
        };
        let total = WORLDS.len();
        let initial_done = usize::from(self.has_world_pipeline(initial_idx));
        let done_counter = Arc::new(AtomicUsize::new(initial_done));
        let started = Arc::new(Mutex::new(vec![false; total]));
        let shader_cache: Arc<Mutex<Vec<Option<wgpu::RenderPipeline>>>> =
            Arc::new(Mutex::new(vec![None; WORLD_SHADERS.len()]));
        if initial_idx < total {
            started.lock().unwrap()[initial_idx] = true;
            if let Some(p) = self.world_pipelines[initial_idx].as_ref() {
                shader_cache.lock().unwrap()[WORLDS[initial_idx].bg_shader_idx] = Some(p.clone());
            }
        }

        // Fast-first ordering: put lightweight Home Screen heroes first, isolate 51 KB solar_system on its own lane!
        let solar_idx = WORLDS.iter().position(|w| w.id == "solar_system");
        {
            let mut q = priority_q.lock().unwrap();
            let fast_preferred = ["dna", "jwst", "caffeine", "gfp", "hhb", "endurance", "gargantua", "atp", "c60", "dopamine"];
            for pid in fast_preferred {
                if let Some(i) = WORLDS.iter().position(|w| w.id == pid) {
                    if i != initial_idx && !q.contains(&i) {
                        q.push_back(i);
                    }
                }
            }
            for i in 0..total {
                if i != initial_idx && Some(i) != solar_idx && !q.contains(&i) {
                    q.push_back(i);
                }
            }
        }

        let worker_count = std::thread::available_parallelism()
            .map(|n| n.get().saturating_sub(2).clamp(2, 4))
            .unwrap_or(3);
        let active_workers = Arc::new(AtomicUsize::new(0));

        // 1. Dedicated lane for heavy 51 KB solar_system so it NEVER blocks fast exhibits like B-DNA / JWST!
        if let Some(sidx) = solar_idx {
            if sidx != initial_idx {
                let device = self.device.clone();
                let layout = self.scene_pl.clone();
                let hdr_format = self.hdr_format;
                let tx_s = tx.clone();
                let done_c = Arc::clone(&done_counter);
                let started_s = Arc::clone(&started);
                let sc_s = Arc::clone(&shader_cache);
                let aw_s = Arc::clone(&active_workers);
                aw_s.fetch_add(1, Ordering::SeqCst);
                std::thread::spawn(move || {
                    {
                        let mut st = started_s.lock().unwrap();
                        if !st[sidx] { st[sidx] = true; } else {
                            if aw_s.fetch_sub(1, Ordering::SeqCst) == 1 { let _ = tx_s.send(BgLoadMsg::AllDone); }
                            return;
                        }
                    }
                    let w = &WORLDS[sidx];
                    let t0 = std::time::Instant::now();
                    let res = Self::compile_world_pipeline_fast(&device, &layout, hdr_format, w.id, WORLD_SHADERS[w.bg_shader_idx]);
                    if let Ok(ref p) = res {
                        sc_s.lock().unwrap()[w.bg_shader_idx] = Some(p.clone());
                    }
                    let ms = t0.elapsed().as_millis();
                    if ms >= 1500 {
                        println!("  [SHADER] {:<14} compiled in {:.2}s (dedicated lane)", w.id, ms as f32 / 1000.0);
                    }
                    let done = done_c.fetch_add(1, Ordering::SeqCst) + 1;
                    let _ = tx_s.send(BgLoadMsg::PipelineDone { idx: sidx, res, done, total });
                    if aw_s.fetch_sub(1, Ordering::SeqCst) == 1 {
                        let _ = tx_s.send(BgLoadMsg::AllDone);
                    }
                });
            }
        }

        // 2. Parallel fast worker pool for the remaining 31 exhibits (deduping shared bg_shader_idx!)
        for _ in 0..worker_count {
            let device = self.device.clone();
            let layout = self.scene_pl.clone();
            let hdr_format = self.hdr_format;
            let tx_w = tx.clone();
            let pq_w = Arc::clone(&priority_q);
            let done_c = Arc::clone(&done_counter);
            let started_w = Arc::clone(&started);
            let sc_w = Arc::clone(&shader_cache);
            let aw_w = Arc::clone(&active_workers);
            aw_w.fetch_add(1, Ordering::SeqCst);
            std::thread::spawn(move || {
                loop {
                    let next_idx = {
                        let mut q = pq_w.lock().unwrap();
                        let mut st = started_w.lock().unwrap();
                        let mut pick = None;
                        while let Some(cand) = q.pop_front() {
                            if cand < total && !st[cand] {
                                st[cand] = true;
                                pick = Some(cand);
                                break;
                            }
                        }
                        pick
                    };
                    let Some(idx) = next_idx else { break; };
                    let w = &WORLDS[idx];
                    let _ = tx_w.send(BgLoadMsg::Status(format!("{} · {}", w.index, w.name)));
                    let cached = sc_w.lock().unwrap()[w.bg_shader_idx].clone();
                    let res = if let Some(p) = cached {
                        Ok(p)
                    } else if w.bg_shader_idx < WORLD_SHADERS.len() {
                        let t0 = std::time::Instant::now();
                        let r = Self::compile_world_pipeline_fast(&device, &layout, hdr_format, w.id, WORLD_SHADERS[w.bg_shader_idx]);
                        let ms = t0.elapsed().as_millis();
                        if ms >= 1500 {
                            println!("  [SHADER] {:<14} compiled in {:.2}s", w.id, ms as f32 / 1000.0);
                        }
                        if let Ok(ref p) = r {
                            sc_w.lock().unwrap()[w.bg_shader_idx] = Some(p.clone());
                        }
                        r
                    } else {
                        Err("Missing shader index".to_string())
                    };
                    let done = done_c.fetch_add(1, Ordering::SeqCst) + 1;
                    if tx_w.send(BgLoadMsg::PipelineDone { idx, res, done, total }).is_err() {
                        break;
                    }
                }
                if aw_w.fetch_sub(1, Ordering::SeqCst) == 1 {
                    let _ = tx_w.send(BgLoadMsg::AllDone);
                }
            });
        }
    }

    /// Lock-free pipeline compile for pre-verified built-in WGSL shaders (avoids cross-thread
    /// error-scope serialization in wgpu-core during parallel warming).
    fn compile_world_pipeline_fast(
        device: &wgpu::Device,
        layout: &wgpu::PipelineLayout,
        hdr_format: wgpu::TextureFormat,
        id: &str,
        body: &str,
    ) -> Result<wgpu::RenderPipeline, String> {
        let src = format!("{COMMON_WGSL}\n{body}");
        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(id),
            source: wgpu::ShaderSource::Wgsl(src.into()),
        });
        let pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some(id),
            layout: Some(layout),
            vertex: wgpu::VertexState { module: &module, entry_point: Some("vs_fullscreen"), buffers: &[], compilation_options: Default::default() },
            fragment: Some(wgpu::FragmentState {
                module: &module,
                entry_point: Some("fs_main"),
                targets: &[Some(wgpu::ColorTargetState { format: hdr_format, blend: None, write_mask: wgpu::ColorWrites::ALL })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });
        Ok(pipeline)
    }

    pub fn recompile_world(&mut self, world_idx: usize, body: &str) -> Result<(), String> {
        let id = WORLDS[world_idx].id;
        let p = Self::compile_world_pipeline(&self.device, &self.scene_pl, self.hdr_format, id, body)?;
        self.world_pipelines[world_idx] = Some(p);
        self.accum_count = 0;
        self.compile_errors.retain(|(i, _)| *i != world_idx);
        Ok(())
    }

    pub fn reset_accum(&mut self) {
        self.accum_count = 0;
        self.last_sig.clear();
        self.last_world_idx = usize::MAX;
    }

    pub fn reset_res_scale(&mut self) {
        self.res_scale = if self.is_software { 0.65 } else if self.is_mobile_gpu { 0.78 } else { 1.0 };
        self.last_adapt = std::time::Instant::now();
    }

    pub fn adapt_res(&mut self, frame_ms: f32, quality: u32, world_id: &str) {
        if self.is_software || world_id == "cycles" {
            return;
        }
        if self.last_adapt.elapsed().as_millis() < 1400 {
            return;
        }
        let max_s = if self.is_mobile_gpu {
            [0.58, 0.70, 0.82, 0.94][quality.min(3) as usize]
        } else {
            [0.68, 0.84, 1.0, 1.0][quality.min(3) as usize]
        };
        let min_s = if self.is_mobile_gpu {
            [0.45, 0.52, 0.58, 0.65][quality.min(3) as usize]
        } else {
            [0.58, 0.70, 0.80, 0.86][quality.min(3) as usize]
        };
        let mut next = self.res_scale;
        if frame_ms > 21.0 {
            next = (self.res_scale - 0.08).max(min_s);
        } else if frame_ms < 14.0 {
            next = (self.res_scale + 0.04).min(max_s);
        }
        if (next - self.res_scale).abs() >= 0.04 {
            self.res_scale = next;
            self.last_adapt = std::time::Instant::now();
        }
    }

    fn ensure_targets(&mut self, display_w: u32, display_h: u32, quality: u32, auto_res: bool) {
        let q_target = if self.is_software {
            [0.5, 0.64, 0.76, 0.88][quality.min(3) as usize]
        } else if !auto_res && quality == 3 {
            // True pixel-native 4K ULTRA when user turns off auto-res or clicks 4K export!
            1.0
        } else if self.is_mobile_gpu {
            [0.58, 0.72, 0.86, 1.0][quality.min(3) as usize]
        } else {
            [0.68, 0.84, 1.0, 1.0][quality.min(3) as usize]
        };
        let scale = if auto_res { self.res_scale.min(q_target) } else { q_target };
        let mut rw = ((display_w as f32) * scale).floor().max(240.0) as u32;
        let mut rh = ((display_h as f32) * scale).floor().max(135.0) as u32;
        let max_px = if self.is_software {
            960 * 540
        } else if !auto_res && quality == 3 {
            3840 * 2160
        } else if !auto_res && quality == 2 {
            2560 * 1440
        } else if self.is_mobile_gpu {
            1920 * 1080
        } else {
            3840 * 2160
        };
        if rw * rh > max_px {
            let s = (max_px as f32 / (rw * rh) as f32).sqrt();
            rw = ((rw as f32 * s).floor() as u32).max(240);
            rh = ((rh as f32 * s).floor() as u32).max(135);
        }
        if rw == self.render_w && rh == self.render_h && self.scene_tex.is_some() && self.bloom_tex.len() == 5 && self.post_bgs.is_some() {
            return;
        }
        self.render_w = rw;
        self.render_h = rh;
        let scene_tex = TargetTex::new(&self.device, "scene_fbo", rw, rh, self.hdr_format);
        let depth_tex = TargetTex::new(&self.device, "depth_buf", rw, rh, wgpu::TextureFormat::Depth32Float);
        let accum0 = TargetTex::new(&self.device, "accum_0", rw, rh, self.hdr_format);
        let accum1 = TargetTex::new(&self.device, "accum_1", rw, rh, self.hdr_format);
        self.bloom_tex.clear();
        let (mut bw, mut bh) = ((rw >> 1).max(16), (rh >> 1).max(16));
        for i in 0..5 {
            self.bloom_tex.push(TargetTex::new(&self.device, &format!("bloom_{i}"), bw, bh, self.hdr_format));
            bw = (bw >> 1).max(8);
            bh = (bh >> 1).max(8);
        }

        // Pre-build & cache ALL 14 post-processing bind groups once per resize (eliminates per-frame driver stalls!)
        let mk_bg = |label: &str, ub: &wgpu::Buffer, ta: &wgpu::TextureView, tb: &wgpu::TextureView| {
            self.device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some(label),
                layout: &self.post_bgl,
                entries: &[
                    wgpu::BindGroupEntry { binding: 0, resource: ub.as_entire_binding() },
                    wgpu::BindGroupEntry { binding: 1, resource: wgpu::BindingResource::Sampler(&self.post_sampler) },
                    wgpu::BindGroupEntry { binding: 2, resource: wgpu::BindingResource::TextureView(ta) },
                    wgpu::BindGroupEntry { binding: 3, resource: wgpu::BindingResource::TextureView(tb) },
                ],
            })
        };
        let b0 = &self.bloom_tex[0].view;
        let post_bgs = PostBindGroups {
            accum: [
                mk_bg("accum_bg0", &self.accum_ub, &scene_tex.view, &accum0.view),
                mk_bg("accum_bg1", &self.accum_ub, &scene_tex.view, &accum1.view),
            ],
            bright_accum: [
                mk_bg("bright_a0", &self.bright_ub, &accum0.view, &accum0.view),
                mk_bg("bright_a1", &self.bright_ub, &accum1.view, &accum1.view),
            ],
            bright_scene: mk_bg("bright_sc", &self.bright_ub, &scene_tex.view, &scene_tex.view),
            down: [
                mk_bg("down_0", &self.down_ubs[0], &self.bloom_tex[0].view, &self.bloom_tex[0].view),
                mk_bg("down_1", &self.down_ubs[1], &self.bloom_tex[1].view, &self.bloom_tex[1].view),
                mk_bg("down_2", &self.down_ubs[2], &self.bloom_tex[2].view, &self.bloom_tex[2].view),
                mk_bg("down_3", &self.down_ubs[3], &self.bloom_tex[3].view, &self.bloom_tex[3].view),
            ],
            up: [
                mk_bg("up_0", &self.up_ubs[0], &self.bloom_tex[1].view, &self.bloom_tex[1].view),
                mk_bg("up_1", &self.up_ubs[1], &self.bloom_tex[2].view, &self.bloom_tex[2].view),
                mk_bg("up_2", &self.up_ubs[2], &self.bloom_tex[3].view, &self.bloom_tex[3].view),
                mk_bg("up_3", &self.up_ubs[3], &self.bloom_tex[4].view, &self.bloom_tex[4].view),
            ],
            comp_accum: [
                mk_bg("comp_a0", &self.comp_ub, &accum0.view, b0),
                mk_bg("comp_a1", &self.comp_ub, &accum1.view, b0),
            ],
            comp_scene: mk_bg("comp_sc", &self.comp_ub, &scene_tex.view, b0),
        };
        self.scene_tex = Some(scene_tex);
        self.depth_tex = Some(depth_tex);
        self.accum_tex = [Some(accum0), Some(accum1)];
        self.post_bgs = Some(post_bgs);
        self.accum_count = 0;
    }

    pub fn info(&self) -> EngineInfo {
        EngineInfo {
            adapter_name: self.adapter_name.clone(),
            backend: self.backend.clone(),
            gpu_profile: self.gpu_profile.clone(),
            is_mobile_gpu: self.is_mobile_gpu,
            render_w: self.render_w,
            render_h: self.render_h,
            compiled_count: self.world_pipelines.iter().filter(|p| p.is_some()).count(),
            compile_errors: self.compile_errors.clone(),
            spp: self.accum_count,
            res_scale: self.res_scale,
            hdr_format: "Rgba16Float",
            loaded_meshes: self.mesh_bufs.len(),
            active_mesh_tris: self.active_mesh_tris,
            tex_vram_mb: self.cosmic_tex.total_mb,
        }
    }

    pub fn encode_frame(&mut self, encoder: &mut wgpu::CommandEncoder, out_view: &wgpu::TextureView, fp: &FrameParams) {
        self.ensure_targets(fp.display_w, fp.display_h, fp.quality, fp.auto_res);
        let world = &WORLDS[fp.world_idx];
        let world_id = world.id;
        let mesh_info = world.mesh_key.and_then(|k| self.mesh_bufs.get(k));
        self.active_mesh_tris = mesh_info.map(|(_, vc)| *vc / 3).unwrap_or(0);
        let Some(world_pl) = self.world_pipelines[fp.world_idx].as_ref() else {
            let _rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("pending_clear"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: out_view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations {
                        load: wgpu::LoadOp::Clear(wgpu::Color { r: 0.012, g: 0.020, b: 0.042, a: 1.0 }),
                        store: wgpu::StoreOp::Store,
                    },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            return;
        };

        let world_changed = self.last_world_idx != fp.world_idx || self.accum_count == 0;
        self.last_world_idx = fp.world_idx;
        let is_pt = world_id == "cycles";
        let sig = format!(
            "{}|{:.3}|{:.3}|{:.3}|{:.3}|{:.3},{:.3},{:.3}|{:.4},{:.4},{:.4}|{:.2}|{}",
            world_id, fp.seed, fp.param_a, fp.param_b, fp.param_c,
            fp.cam.pos[0], fp.cam.pos[1], fp.cam.pos[2],
            fp.cam.fwd[0], fp.cam.fwd[1], fp.cam.fwd[2],
            fp.cam.fov, if fp.show_grid { 1 } else { 0 }
        );
        let cam_static = !world_changed && sig == self.last_sig;
        if !cam_static {
            self.last_sig = sig;
            if is_pt {
                self.accum_count = 0;
            }
        }
        self.frame_idx = (self.frame_idx + 1) & 0x3fff;
        let jx = halton((self.frame_idx % 16) + 1, 2) - 0.5;
        let jy = halton((self.frame_idx % 16) + 1, 3) - 0.5;

        let is_fly = world_id == "hyperion" || world_id == "hypertunnel" || world_id == "exoterrain";
        let blend = if world_changed {
            self.accum_count = 1;
            1.0
        } else if is_pt {
            self.accum_count = (self.accum_count + 1).min(1024);
            1.0 / (self.accum_count as f32)
        } else if is_fly {
            self.accum_count = 1;
            0.86
        } else {
            self.accum_count = if cam_static { (self.accum_count + 1).min(16) } else { 1 };
            if cam_static { (1.0 / self.accum_count as f32).max(0.28) } else { 0.72 }
        };

        let safe_q = if self.is_software { fp.quality.min(1) } else { fp.quality.min(3) };

        let su = SceneUniforms {
            res_time: [self.render_w as f32, self.render_h as f32, fp.time, fp.world_time],
            cam_pos: [fp.cam.pos[0], fp.cam.pos[1], fp.cam.pos[2], fp.cam.fov],
            cam_fwd: [fp.cam.fwd[0], fp.cam.fwd[1], fp.cam.fwd[2], fp.seed],
            cam_right: [fp.cam.right[0], fp.cam.right[1], fp.cam.right[2], fp.param_a],
            cam_up: [fp.cam.up[0], fp.cam.up[1], fp.cam.up[2], fp.param_b],
            misc: [fp.param_c, fp.audio_energy, fp.audio_bass, fp.audio_high],
            extra: [fp.warp, if fp.show_grid { 1.0 } else { 0.0 }, jx, jy],
            flags: [safe_q, self.frame_idx, fp.world_idx as u32, world.spin_axis],
        };
        self.queue.write_buffer(&self.scene_ub, 0, bytemuck::bytes_of(&su));

        let scene_tex = self.scene_tex.as_ref().unwrap();
        // 1. Primary pass -> scene_tex
        {
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("scene_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &scene_tex.view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(world_pl);
            rpass.set_bind_group(0, &self.scene_bg, &[]);
            rpass.set_bind_group(1, &self.cosmic_tex.bg, &[]);
            rpass.draw(0..3, 0..1);
        }

        // 1b. Hardware Depth-Tested 3D PBR Mesh Pass for Blender Spacecraft & PDB/PubChem Molecules!
        if let Some((vbuf, vcount)) = mesh_info {
            if *vcount > 0 {
                let depth_view = &self.depth_tex.as_ref().unwrap().view;
                let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: Some("mesh_pbr_pass"),
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &scene_tex.view,
                        depth_slice: None,
                        resolve_target: None,
                        ops: wgpu::Operations { load: wgpu::LoadOp::Load, store: wgpu::StoreOp::Store },
                    })],
                    depth_stencil_attachment: Some(wgpu::RenderPassDepthStencilAttachment {
                        view: depth_view,
                        depth_ops: Some(wgpu::Operations { load: wgpu::LoadOp::Clear(1.0), store: wgpu::StoreOp::Discard }),
                        stencil_ops: None,
                    }),
                    ..Default::default()
                });
                rpass.set_pipeline(&self.mesh_pl);
                rpass.set_bind_group(0, &self.scene_bg, &[]);
                rpass.set_bind_group(1, &self.cosmic_tex.bg, &[]);
                rpass.set_vertex_buffer(0, vbuf.slice(..));
                rpass.draw(0..*vcount, 0..1);
            }
        }

        let post_bgs = self.post_bgs.as_ref().unwrap();

        // 2. Accumulation pass (cached bind group!)
        let prev_i = self.accum_idx;
        let next_i = 1 - self.accum_idx;
        let use_accum = fp.use_taa && fp.warp < 0.02;
        if use_accum {
            let pu = PostUniforms {
                res_time: [self.render_w as f32, self.render_h as f32, fp.time, blend],
                params0: [0.0; 4],
                params1: [0.0; 4],
                params2: [0.0; 4],
            };
            self.queue.write_buffer(&self.accum_ub, 0, bytemuck::bytes_of(&pu));
            let next_view = &self.accum_tex[next_i].as_ref().unwrap().view;
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("accum_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: next_view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(&self.accum_pl);
            rpass.set_bind_group(0, &post_bgs.accum[prev_i], &[]);
            rpass.draw(0..3, 0..1);
            self.accum_idx = next_i;
        } else {
            self.accum_count = 0;
        }

        // 3. Bright extract -> bloom[0] (cached bind group!)
        let br_u = PostUniforms {
            res_time: [self.render_w as f32, self.render_h as f32, fp.time, 0.0],
            params0: [0.0; 4],
            params1: [0.0; 4],
            params2: [0.0, 0.0, 1.05, 0.38],
        };
        self.queue.write_buffer(&self.bright_ub, 0, bytemuck::bytes_of(&br_u));
        let br_bg = if use_accum { &post_bgs.bright_accum[self.accum_idx] } else { &post_bgs.bright_scene };
        {
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("bright_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &self.bloom_tex[0].view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(&self.bright_pl);
            rpass.set_bind_group(0, br_bg, &[]);
            rpass.draw(0..3, 0..1);
        }

        // 4. Dual-Kawase downsample (0->1->2->3->4, cached bind groups!)
        for i in 0..4 {
            let src = &self.bloom_tex[i];
            let dst = &self.bloom_tex[i + 1];
            let du = PostUniforms {
                res_time: [dst.w as f32, dst.h as f32, fp.time, 0.0],
                params0: [0.0; 4],
                params1: [0.0; 4],
                params2: [1.0 / src.w as f32, 1.0 / src.h as f32, 0.0, 0.0],
            };
            self.queue.write_buffer(&self.down_ubs[i], 0, bytemuck::bytes_of(&du));
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("down_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &dst.view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(&self.down_pl);
            rpass.set_bind_group(0, &post_bgs.down[i], &[]);
            rpass.draw(0..3, 0..1);
        }

        // 5. Dual-Kawase additive upsample (4->3->2->1->0, cached bind groups!)
        for i in (0..4).rev() {
            let src = &self.bloom_tex[i + 1];
            let dst = &self.bloom_tex[i];
            let uu = PostUniforms {
                res_time: [dst.w as f32, dst.h as f32, fp.time, 0.0],
                params0: [0.0; 4],
                params1: [0.0; 4],
                params2: [1.0 / src.w as f32, 1.0 / src.h as f32, 0.0, 0.0],
            };
            self.queue.write_buffer(&self.up_ubs[i], 0, bytemuck::bytes_of(&uu));
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("up_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &dst.view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Load, store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(&self.up_pl);
            rpass.set_bind_group(0, &post_bgs.up[i], &[]);
            rpass.draw(0..3, 0..1);
        }

        // 6. Final AgX / FXAA-lite / CAS Composite -> out_view (cached bind group!)
        let cu = PostUniforms {
            res_time: [fp.display_w as f32, fp.display_h as f32, fp.time, 0.0],
            params0: [fp.exposure, fp.bloom, fp.chroma, fp.grain],
            params1: [fp.warp, fp.flare, fp.sharpness, fp.flash],
            params2: [0.0, 0.0, if fp.fxaa { 1.0 } else { 0.0 }, 0.0],
        };
        self.queue.write_buffer(&self.comp_ub, 0, bytemuck::bytes_of(&cu));
        let comp_bg = if use_accum { &post_bgs.comp_accum[self.accum_idx] } else { &post_bgs.comp_scene };
        {
            let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("composite_pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: out_view,
                    depth_slice: None,
                    resolve_target: None,
                    ops: wgpu::Operations { load: wgpu::LoadOp::Clear(wgpu::Color::BLACK), store: wgpu::StoreOp::Store },
                })],
                depth_stencil_attachment: None,
                ..Default::default()
            });
            rpass.set_pipeline(&self.comp_pl);
            rpass.set_bind_group(0, comp_bg, &[]);
            rpass.draw(0..3, 0..1);
        }

        // 7. Pure-GPU Micro-Stardust Billboard Overlay
        if fp.show_particles {
            let mode = match world_id {
                "europa" => 3.0,
                "carina" => 1.0,
                "gargantua" | "pulsar" | "corona" | "endurance" | "jwst" => 0.0,
                _ => -1.0,
            };
            if mode >= 0.0 {
                let pu = ParticleUniforms {
                    cam_pos: [fp.cam.pos[0], fp.cam.pos[1], fp.cam.pos[2], fp.cam.fov],
                    cam_fwd: [fp.cam.fwd[0], fp.cam.fwd[1], fp.cam.fwd[2], (fp.display_w as f32) / (fp.display_h.max(1) as f32)],
                    cam_right: [fp.cam.right[0], fp.cam.right[1], fp.cam.right[2], fp.display_h as f32],
                    cam_up: [fp.cam.up[0], fp.cam.up[1], fp.cam.up[2], fp.world_time],
                    misc: [fp.audio_bass, fp.warp, mode, fp.display_w as f32],
                };
                self.queue.write_buffer(&self.part_ub, 0, bytemuck::bytes_of(&pu));
                let draw_n = if fp.quality == 3 && !fp.auto_res {
                    self.part_count
                } else if self.is_mobile_gpu {
                    if world_id == "gargantua" || world_id == "corona" { 2000 } else { 3200 }
                } else if world_id == "gargantua" || world_id == "corona" {
                    3200
                } else if self.is_software {
                    2000
                } else {
                    self.part_count
                };
                let mut rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: Some("particles_pass"),
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: out_view,
                        depth_slice: None,
                        resolve_target: None,
                        ops: wgpu::Operations { load: wgpu::LoadOp::Load, store: wgpu::StoreOp::Store },
                    })],
                    depth_stencil_attachment: None,
                    ..Default::default()
                });
                rpass.set_pipeline(&self.part_pl);
                rpass.set_bind_group(0, &self.part_bg, &[]);
                rpass.set_vertex_buffer(0, self.part_vb.slice(..));
                rpass.draw(0..6, 0..draw_n);
            }
        }
    }

    /// Render a single frame to an offscreen Rgba8Unorm texture and save as PNG.
    pub fn render_to_png(&mut self, fp: &FrameParams, frames: u32, path: &std::path::Path) -> Result<[u8; 4], String> {
        let w = fp.display_w;
        let h = fp.display_h;
        let tex = self.device.create_texture(&wgpu::TextureDescriptor {
            label: Some("capture_tex"),
            size: wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
            mip_level_count: 1,
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: self.target_format,
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT | wgpu::TextureUsages::COPY_SRC,
            view_formats: &[],
        });
        let view = tex.create_view(&wgpu::TextureViewDescriptor::default());

        self.reset_accum();
        for _ in 0..frames.max(1) {
            let mut enc = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("cap_enc") });
            self.encode_frame(&mut enc, &view, fp);
            self.queue.submit([enc.finish()]);
        }

        let bpp = 4u32;
        let unpadded = w * bpp;
        let align = wgpu::COPY_BYTES_PER_ROW_ALIGNMENT;
        let padded = ((unpadded + align - 1) / align) * align;
        let buf = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("readback_buf"),
            size: (padded * h) as u64,
            usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        let mut enc = self.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("copy_enc") });
        enc.copy_texture_to_buffer(
            wgpu::TexelCopyTextureInfo { texture: &tex, mip_level: 0, origin: wgpu::Origin3d::ZERO, aspect: wgpu::TextureAspect::All },
            wgpu::TexelCopyBufferInfo { buffer: &buf, layout: wgpu::TexelCopyBufferLayout { offset: 0, bytes_per_row: Some(padded), rows_per_image: Some(h) } },
            wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
        );
        self.queue.submit([enc.finish()]);

        let slice = buf.slice(..);
        let (tx, rx) = std::sync::mpsc::channel();
        slice.map_async(wgpu::MapMode::Read, move |res| { let _ = tx.send(res); });
        let _ = self.device.poll(wgpu::PollType::wait_indefinitely());
        rx.recv().map_err(|e| e.to_string())?.map_err(|e| e.to_string())?;

        let data = slice.get_mapped_range().map_err(|e| format!("{e:?}"))?;
        let mut rgba = vec![0u8; (w * h * 4) as usize];
        let is_bgra = matches!(self.target_format, wgpu::TextureFormat::Bgra8Unorm | wgpu::TextureFormat::Bgra8UnormSrgb);
        for y in 0..h {
            let src_row = &data[(y * padded) as usize..(y * padded + unpadded) as usize];
            let dst_row = &mut rgba[(y * unpadded) as usize..((y + 1) * unpadded) as usize];
            if is_bgra {
                for x in 0..(w as usize) {
                    dst_row[x * 4] = src_row[x * 4 + 2];
                    dst_row[x * 4 + 1] = src_row[x * 4 + 1];
                    dst_row[x * 4 + 2] = src_row[x * 4];
                    dst_row[x * 4 + 3] = 255;
                }
            } else {
                dst_row.copy_from_slice(src_row);
                for x in 0..(w as usize) { dst_row[x * 4 + 3] = 255; }
            }
        }
        drop(data);
        buf.unmap();

        let center_off = (((h / 2) * w + (w / 2)) * 4) as usize;
        let center_px = [rgba[center_off], rgba[center_off + 1], rgba[center_off + 2], rgba[center_off + 3]];

        image::save_buffer(path, &rgba, w, h, image::ColorType::Rgba8).map_err(|e| e.to_string())?;
        Ok(center_px)
    }
}
