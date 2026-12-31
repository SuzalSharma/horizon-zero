//! HORIZON // ZERO — Pure-Rust Native Desktop App (wgpu 30 D3D12/Vulkan + winit 0.30 + egui 0.38 + cpal)
//! Supports:
//!   --probe                Enumerate GPU adapters and exit
//!   --headless-test <dir>  Compile all 24 WGSL worlds & render PNG snapshots directly on GPU
//!   (no args)              Launch interactive native window

mod audio;
mod camera;
mod dossier;
mod engine;
mod labs;
mod math;
mod physics;
mod picker;
mod platform;
mod solar;
mod state;
mod textures;
mod ui;
mod worlds;

use audio::{AudioEngine, UiSound};
use camera::Camera;
use engine::{BgLoadMsg, FrameParams, HorizonEngine, WORLD_SHADERS};
use labs::Labs;
use physics::GeodesicSim;
use state::{ActiveLab, AppSettings, AppState};
use std::collections::VecDeque;
use std::io::Write;
use std::path::PathBuf;
use std::sync::{mpsc, Arc, Mutex};
use std::time::Instant;
use winit::application::ApplicationHandler;
use winit::dpi::LogicalSize;
use winit::event::{ElementState, MouseButton, MouseScrollDelta, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop};
use winit::keyboard::{KeyCode, PhysicalKey};
use winit::window::{Icon, Window, WindowId};
use worlds::{world_index_by_id, PRESETS, WORLDS};

fn make_instance(backend_opt: Option<&str>) -> wgpu::Instance {
    let mut desc = wgpu::InstanceDescriptor::new_without_display_handle();
    #[cfg(target_os = "android")]
    {
        desc.backends = match backend_opt {
            Some("gl") | Some("opengl") => wgpu::Backends::GL,
            Some("auto") => wgpu::Backends::VULKAN | wgpu::Backends::GL,
            _ => wgpu::Backends::VULKAN,
        };
    }
    #[cfg(not(target_os = "android"))]
    {
        desc.backends = match backend_opt {
            Some("dx12") | Some("d3d12") => wgpu::Backends::DX12,
            Some("vulkan") | Some("vk") => wgpu::Backends::VULKAN,
            Some("auto") => wgpu::Backends::DX12 | wgpu::Backends::VULKAN,
            Some("gl") | Some("opengl") => wgpu::Backends::GL,
            // Prefer DX12 on Windows ARM64 (Adreno X1-45): ~14-26% faster & zero Vulkan LLVM stderr spam!
            _ => wgpu::Backends::DX12,
        };
    }
    wgpu::Instance::new(desc)
}

fn pick_present_mode(modes: &[wgpu::PresentMode], vsync: bool) -> wgpu::PresentMode {
    if vsync {
        if modes.contains(&wgpu::PresentMode::AutoVsync) {
            wgpu::PresentMode::AutoVsync
        } else {
            wgpu::PresentMode::Fifo
        }
    } else if modes.contains(&wgpu::PresentMode::AutoNoVsync) {
        wgpu::PresentMode::AutoNoVsync
    } else if modes.contains(&wgpu::PresentMode::Immediate) {
        wgpu::PresentMode::Immediate
    } else if modes.contains(&wgpu::PresentMode::Mailbox) {
        wgpu::PresentMode::Mailbox
    } else {
        wgpu::PresentMode::AutoVsync
    }
}

fn pick_adapter_for_surface(
    window: Arc<Window>,
    preferred_backend: &str,
) -> (wgpu::Instance, wgpu::Surface<'static>, wgpu::Adapter) {
    #[cfg(target_os = "android")]
    let attempts = {
        let alt = if preferred_backend == "gl" { "vulkan" } else { "gl" };
        [
            (preferred_backend, wgpu::PowerPreference::HighPerformance, false),
            (alt, wgpu::PowerPreference::HighPerformance, false),
            (preferred_backend, wgpu::PowerPreference::LowPower, false),
            (alt, wgpu::PowerPreference::LowPower, false),
            ("vulkan", wgpu::PowerPreference::LowPower, true),
            ("gl", wgpu::PowerPreference::LowPower, true),
        ]
    };
    #[cfg(not(target_os = "android"))]
    let attempts = {
        let alt_backend = if preferred_backend == "vulkan" { "dx12" } else { "vulkan" };
        [
            (preferred_backend, wgpu::PowerPreference::HighPerformance, false),
            (alt_backend, wgpu::PowerPreference::HighPerformance, false),
            (preferred_backend, wgpu::PowerPreference::LowPower, false),
            (alt_backend, wgpu::PowerPreference::LowPower, false),
            ("dx12", wgpu::PowerPreference::LowPower, true),
            ("vulkan", wgpu::PowerPreference::LowPower, true),
        ]
    };
    for (bk, pref, fallback) in attempts {
        let instance = make_instance(Some(bk));
        if let Ok(surface) = instance.create_surface(Arc::clone(&window)) {
            if let Ok(adapter) = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
                power_preference: pref,
                compatible_surface: Some(&surface),
                force_fallback_adapter: fallback,
                apply_limit_buckets: false,
            })) {
                return (instance, surface, adapter);
            }
        }
    }
    panic!("No compatible GPU adapter found");
}

fn request_compatible_device(adapter: &wgpu::Adapter) -> (wgpu::Device, wgpu::Queue) {
    let hw = adapter.limits();
    let std_limits = wgpu::Limits::default().using_resolution(hw.clone());
    if let Ok(pair) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
        label: Some("hz_live"),
        required_features: wgpu::Features::empty(),
        required_limits: std_limits,
        memory_hints: wgpu::MemoryHints::Performance,
        trace: wgpu::Trace::Off,
        experimental_features: wgpu::ExperimentalFeatures::disabled(),
    })) {
        return pair;
    }
    let safe_limits = wgpu::Limits::downlevel_defaults().using_resolution(hw);
    pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
        label: Some("hz_live_safe"),
        required_features: wgpu::Features::empty(),
        required_limits: safe_limits,
        memory_hints: wgpu::MemoryHints::MemoryUsage,
        trace: wgpu::Trace::Off,
        experimental_features: wgpu::ExperimentalFeatures::disabled(),
    }))
    .expect("request_device failed even with downlevel compatibility limits")
}

#[cfg(not(target_os = "android"))]
fn run_probe() {
    let instance = make_instance(None);
    let adapters = pollster::block_on(instance.enumerate_adapters(wgpu::Backends::DX12 | wgpu::Backends::VULKAN));
    println!("Found {} GPU adapters:", adapters.len());
    for (i, a) in adapters.iter().enumerate() {
        let info = a.get_info();
        println!("  [{}] {} | {:?} | {:?} | driver={} ({})",
            i, info.name, info.backend, info.device_type, info.driver, info.driver_info);
    }
}

fn install_fonts_and_style(ctx: &egui::Context) {
    let mut fonts = egui::FontDefinitions::default();

    let load_font = |path: &str| -> Option<Arc<egui::FontData>> {
        std::fs::read(path).ok().map(|b| Arc::new(egui::FontData::from_owned(b)))
    };

    #[cfg(target_os = "android")]
    {
        if let Some(fd) = load_font("/system/fonts/Roboto-Regular.ttf") {
            fonts.font_data.insert("roboto".to_owned(), fd);
            fonts.families.entry(egui::FontFamily::Proportional).or_default().insert(0, "roboto".to_owned());
        }
        if let Some(fd) = load_font("/system/fonts/DroidSansMono.ttf") {
            fonts.font_data.insert("droidmono".to_owned(), fd);
            let mono = fonts.families.entry(egui::FontFamily::Monospace).or_default();
            mono.insert(0, "droidmono".to_owned());
            if fonts.font_data.contains_key("roboto") { mono.insert(1, "roboto".to_owned()); }
        }
        let mut bold_chain = Vec::new();
        if let Some(fd) = load_font("/system/fonts/Roboto-Bold.ttf") {
            fonts.font_data.insert("robotob".to_owned(), fd);
            bold_chain.push("robotob".to_owned());
        }
        if let Some(prop) = fonts.families.get(&egui::FontFamily::Proportional) {
            for name in prop { bold_chain.push(name.clone()); }
        }
        fonts.families.insert(egui::FontFamily::Name("bold".into()), bold_chain);
    }

    #[cfg(not(target_os = "android"))]
    {
        if let Some(fd) = load_font(r"C:\Windows\Fonts\segoeui.ttf") {
            fonts.font_data.insert("segoeui".to_owned(), fd);
            fonts.families.entry(egui::FontFamily::Proportional).or_default().insert(0, "segoeui".to_owned());
        }
        if let Some(fd) = load_font(r"C:\Windows\Fonts\consola.ttf") {
            fonts.font_data.insert("consola".to_owned(), fd);
            let mono = fonts.families.entry(egui::FontFamily::Monospace).or_default();
            mono.insert(0, "consola".to_owned());
            if fonts.font_data.contains_key("segoeui") {
                mono.insert(1, "segoeui".to_owned());
            }
        }
        let mut bold_chain = Vec::new();
        if let Some(fd) = load_font(r"C:\Windows\Fonts\segoeuib.ttf") {
            fonts.font_data.insert("segoeuib".to_owned(), fd);
            bold_chain.push("segoeuib".to_owned());
        }
        if let Some(prop) = fonts.families.get(&egui::FontFamily::Proportional) {
            for name in prop {
                bold_chain.push(name.clone());
            }
        }
        fonts.families.insert(egui::FontFamily::Name("bold".into()), bold_chain);
    }
    ctx.set_fonts(fonts);

    let mut visuals = egui::Visuals::dark();
    visuals.window_corner_radius = 12.0.into();
    visuals.menu_corner_radius = 8.0.into();
    visuals.window_fill = egui::Color32::from_rgba_unmultiplied(8, 12, 22, 232);
    visuals.panel_fill = egui::Color32::from_rgba_unmultiplied(8, 12, 22, 220);
    visuals.widgets.noninteractive.bg_stroke = egui::Stroke::new(1.0, egui::Color32::from_rgba_unmultiplied(255, 255, 255, 28));
    visuals.widgets.noninteractive.fg_stroke = egui::Stroke::new(1.0, egui::Color32::from_rgb(220, 228, 242));
    visuals.widgets.inactive.weak_bg_fill = egui::Color32::from_rgba_unmultiplied(18, 24, 40, 210);
    visuals.widgets.inactive.corner_radius = 6.0.into();
    visuals.widgets.inactive.fg_stroke = egui::Stroke::new(1.0, egui::Color32::from_rgb(212, 222, 238));
    visuals.widgets.hovered.weak_bg_fill = egui::Color32::from_rgba_unmultiplied(32, 44, 70, 238);
    visuals.widgets.hovered.corner_radius = 6.0.into();
    visuals.widgets.active.corner_radius = 6.0.into();
    ctx.set_visuals(visuals);

    ctx.all_styles_mut(|style| {
        style.spacing.item_spacing = egui::vec2(6.0, 5.0);
        style.spacing.button_padding = egui::vec2(7.0, 4.0);
        style.spacing.scroll = egui::style::ScrollStyle::floating();
    });
}

#[cfg(not(target_os = "android"))]
fn run_headless_test(out_dir: PathBuf, only: Option<String>, spp_override: Option<u32>, res_override: Option<(u32, u32)>, backend_opt: Option<&str>, frames_override: Option<u32>, pitch_override: Option<f32>, focus_override: Option<usize>, dist_override: Option<f32>, yaw_override: Option<f32>, tag_override: Option<String>) {
    std::fs::create_dir_all(&out_dir).expect("Failed to create output dir");
    let instance = make_instance(backend_opt);
    let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
        power_preference: wgpu::PowerPreference::HighPerformance,
        force_fallback_adapter: false,
        compatible_surface: None,
        apply_limit_buckets: false,
    })).expect("No compatible GPU adapter found");
    let ainfo = adapter.get_info();
    println!("HEADLESS GPU: {} ({:?})", ainfo.name, ainfo.backend);

    let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
        label: Some("hz_headless"),
        required_features: wgpu::Features::empty(),
        required_limits: wgpu::Limits::default(),
        memory_hints: wgpu::MemoryHints::Performance,
        trace: wgpu::Trace::Off,
        experimental_features: wgpu::ExperimentalFeatures::disabled(),
    })).expect("request_device failed");

    let mut engine = HorizonEngine::new(device, queue, &ainfo, wgpu::TextureFormat::Rgba8Unorm);
    let ei = engine.info();
    println!("COMPILED: {} / {} exhibits", ei.compiled_count, WORLDS.len());
    for (idx, e) in &ei.compile_errors {
        println!("  ERROR [{}] {}: {}", WORLDS[*idx].index, WORLDS[*idx].id, e);
    }

    let mut failures = 0usize;
    let (w, h) = res_override.unwrap_or((1280, 720));
    println!("HEADLESS RES: {}x{}", w, h);
    let _ = std::io::stdout().flush();
    for (idx, world) in WORLDS.iter().enumerate() {
        if let Some(ref f) = only {
            if !f.split(',').any(|tok| tok == world.id || tok == world.index) {
                continue;
            }
        }
        let mut cam = Camera::new(world);
        if world.id == "solar_system" {
            if let Some(fi) = focus_override {
                let (pos, rad) = solar::body_pos_and_radius(fi, 4.5, world.params[0], world.params[1]);
                let (fyaw, fpitch) = solar::sunlit_focus_angles(fi, pos);
                cam.target = pos;
                cam.t_target = pos;
                cam.dist = dist_override.unwrap_or_else(|| solar::ideal_focus_dist(fi, rad));
                cam.t_dist = cam.dist;
                cam.yaw = yaw_override.unwrap_or(fyaw);
                cam.t_yaw = cam.yaw;
                cam.pitch = pitch_override.unwrap_or(fpitch);
                cam.t_pitch = cam.pitch;
                cam.recompute_basis();
            }
        }
        if let Some(d) = dist_override {
            cam.dist = d;
            cam.t_dist = d;
        }
        if let Some(y) = yaw_override {
            cam.yaw = y;
            cam.t_yaw = y;
        }
        if let Some(p) = pitch_override {
            cam.pitch = p;
            cam.t_pitch = p;
        }
        if dist_override.is_some() || yaw_override.is_some() || pitch_override.is_some() || focus_override.is_some() {
            cam.recompute_basis();
        }
        let frames = if world.id == "cycles" { spp_override.unwrap_or(128) } else { frames_override.unwrap_or(3) };
        let fp = FrameParams {
            world_idx: idx,
            time: 4.5,
            world_time: 4.5,
            cam: &cam,
            seed: 1.0,
            param_a: world.params[0],
            param_b: world.params[1],
            param_c: world.params[2],
            audio_energy: 0.0,
            audio_bass: 0.0,
            audio_high: 0.0,
            warp: 0.0,
            flash: 0.0,
            quality: if w >= 2560 { 3 } else { 2 },
            auto_res: false,
            use_taa: true,
            fxaa: true,
            show_grid: false,
            show_particles: true,
            exposure: 0.96,
            bloom: 0.42,
            chroma: 0.20,
            grain: 0.16,
            flare: 0.42,
            sharpness: 0.56,
            display_w: w,
            display_h: h,
        };
        let fname = match (&tag_override, focus_override) {
            (Some(t), _) => format!("{}_{}_{}.png", world.index, world.id, t),
            (None, Some(fi)) if world.id == "solar_system" => format!("{}_{}_{}.png", world.index, world.id, solar::body_short(fi).to_lowercase()),
            _ => format!("{}_{}.png", world.index, world.id),
        };
        let path = out_dir.join(fname);
        let t0 = Instant::now();
        match engine.render_to_png(&fp, frames, &path) {
            Ok(px) => {
                let luma = px[0] as u32 + px[1] as u32 + px[2] as u32;
                println!("  OK {} {:14} | {} frames | {:>5.0}ms | center RGBA={:?} | {}",
                    world.index, world.id, frames, t0.elapsed().as_secs_f32() * 1000.0, px, path.display());
                if luma == 0 && world.id != "gargantua" && world.id != "binary_bh" && world.id != "tesseract" {
                    failures += 1;
                }
            }
            Err(e) => {
                println!("  FAIL {} {}: {}", world.index, world.id, e);
                failures += 1;
            }
        }
    }
    if !ei.compile_errors.is_empty() || failures > 0 {
        eprintln!("Completed with {} compile errors and {} render failures", ei.compile_errors.len(), failures);
        std::process::exit(1);
    }
    println!("ALL HEADLESS GPU CHECKS PASSED!");
}

struct LiveGpu {
    window: Arc<Window>,
    instance: wgpu::Instance,
    surface: Option<wgpu::Surface<'static>>,
    device: wgpu::Device,
    queue: wgpu::Queue,
    config: wgpu::SurfaceConfiguration,
    present_modes: Vec<wgpu::PresentMode>,
    needs_reconfigure: bool,
    engine: Option<HorizonEngine>,
    load_rx: Option<mpsc::Receiver<BgLoadMsg>>,
    load_tx: Option<mpsc::Sender<BgLoadMsg>>,
    shader_pq: Arc<Mutex<VecDeque<usize>>>,
    load_status: String,
    initial_world_idx: usize,
    start_time: Instant,
    egui_ctx: egui::Context,
    egui_state: egui_winit::State,
    egui_renderer: egui_wgpu::Renderer,
    last_frame: Instant,
    fps_smooth: f32,
}

struct HorizonApp {
    gpu: Option<LiveGpu>,
    state: AppState,
    cam: Camera,
    geodesic: GeodesicSim,
    audio: AudioEngine,
    labs: Labs,
    last_cursor: Option<(f32, f32)>,
    press_pos: Option<(f32, f32)>,
    last_click: Option<(Instant, (f32, f32), Option<usize>)>,
    picker: Option<picker::PartPicker>,
    picker_rx: Option<mpsc::Receiver<picker::PartPicker>>,
    active_touches: Vec<(u64, f32, f32)>,
    touch_tap_start: Option<(u64, f32, f32)>,
    pinch_prev: Option<(f32, f32, f32)>,
    quit_requested: bool,
}

impl HorizonApp {
    fn new() -> Self {
        let mut settings = AppSettings::load();
        // Gracefully redirect legacy standalone Saturn/Jupiter/Corona saved IDs into unified Solar System
        let legacy_focus = match settings.world_id.as_str() {
            "saturn" => { settings.world_id = "solar_system".to_string(); Some(6) }
            "jupiter" => { settings.world_id = "solar_system".to_string(); Some(5) }
            "corona" => { settings.world_id = "solar_system".to_string(); Some(0) }
            _ => None,
        };
        let widx = world_index_by_id(&settings.world_id);
        let w = &WORLDS[widx];
        let mut cam = Camera::new(w);
        cam.snap_to_world(w);
        let geodesic = GeodesicSim::new();
        let mut state = AppState::new(widx, settings, w.params);
        state.shader_editor_text = WORLD_SHADERS[w.bg_shader_idx].to_string();
        state.toast(format!("HORIZON // ZERO v3 · {} [{}]", w.name, w.realm), 3.0);

        let audio = AudioEngine::new();
        audio.set_volume(state.settings.volume);
        audio.set_ui_sfx_enabled(state.settings.ui_sfx_enabled);
        audio.set_key(&state.settings.audio_key);

        let mut app = Self {
            gpu: None, state, cam, geodesic, audio, labs: Labs::new(),
            last_cursor: None, press_pos: None, last_click: None, picker: None, picker_rx: None,
            active_touches: Vec::new(), touch_tap_start: None, pinch_prev: None, quit_requested: false,
        };
        if let Some(fi) = legacy_focus {
            app.focus_solar(fi, true);
        }
        app
    }

    fn focus_solar(&mut self, body_idx: usize, snap: bool) {
        let bi = body_idx.min(solar::BODY_COUNT - 1);
        let (pos, rad) = solar::body_pos_and_radius(bi, self.state.world_time, self.state.param_a, self.state.param_b);
        let (yaw, pitch) = solar::sunlit_focus_angles(bi, pos);
        let dist = solar::ideal_focus_dist(bi, rad);
        self.state.solar_focus = if bi == 0 { None } else { Some(bi) };
        self.state.inspected_solar_body = if bi == 0 { None } else { Some(bi) };
        self.cam.t_target = pos;
        self.cam.t_dist = dist;
        self.cam.t_yaw = yaw;
        self.cam.t_pitch = pitch;
        self.cam.vel_yaw = 0.0;
        self.cam.vel_pitch = 0.0;
        self.cam.manual_override_timer = 25.0;
        if snap {
            self.cam.target = pos;
            self.cam.dist = dist;
            self.cam.yaw = yaw;
            self.cam.pitch = pitch;
            self.cam.recompute_basis();
        }
        self.audio.play_ui(UiSound::Tab, 0.0);
        if bi == 0 {
            self.state.toast("LOCK · SUN — Active Photosphere & Magnetic Loops (⊙ or R for overview)", 2.6);
        } else {
            self.state.toast(format!("LOCK · {} — {}", solar::body_name(bi), solar::body_subtitle(bi)), 2.8);
        }
    }

    fn handle_canvas_click(&mut self, x: f32, y: f32) {
        let world_id = WORLDS[self.state.world_idx].id;
        if world_id == "solar_system" {
            let (vw, vh) = self.gpu.as_ref().map(|g| (g.config.width as f32, g.config.height as f32)).unwrap_or((1280.0, 720.0));
            let rd = self.cam.ray_from_screen(x, y, vw, vh);
            let picked = solar::pick_body(self.cam.pos, rd, self.state.world_time, self.state.param_a, self.state.param_b).map(|(i, _)| i);
            let now = Instant::now();
            let dbl_tol = if cfg!(target_os = "android") { 28.0 } else { 7.0 };
            let is_dbl = self.last_click.as_ref().map(|(t, (lx, ly), lp)| {
                now.duration_since(*t).as_millis() < 380
                    && ((x - lx).hypot(y - ly)) < dbl_tol
                    && *lp == picked
            }).unwrap_or(false);
            self.last_click = Some((now, (x, y), picked));

            match picked {
                Some(bi) => {
                    self.state.inspected_solar_body = Some(bi);
                    if is_dbl {
                        self.focus_solar(bi, false);
                    } else {
                        self.audio.play_ui(UiSound::Click, 0.0);
                        self.state.toast(format!("INFO · {} — Dbl-click to fly in", solar::body_name(bi)), 1.9);
                    }
                }
                None => {
                    self.state.inspected_solar_body = None;
                }
            }
        } else {
            let (vw, vh) = self.gpu.as_ref().map(|g| (g.config.width as f32, g.config.height as f32)).unwrap_or((1280.0, 720.0));
            let rd = self.cam.ray_from_screen(x, y, vw, vh);
            let w = &WORLDS[self.state.world_idx];
            let picked_part = self.picker.as_ref().and_then(|pk| {
                pk.pick(w.id, w.mesh_key, w.spin_axis, self.cam.pos, rd, self.state.world_time, self.state.param_a)
            });
            let picked_id = picked_part.as_ref().map(|p| p.part_id as usize);
            let now = Instant::now();
            let dbl_tol = if cfg!(target_os = "android") { 28.0 } else { 7.0 };
            let is_dbl = self.last_click.as_ref().map(|(t, (lx, ly), lp)| {
                now.duration_since(*t).as_millis() < 380
                    && ((x - lx).hypot(y - ly)) < dbl_tol
                    && *lp == picked_id
            }).unwrap_or(false);
            self.last_click = Some((now, (x, y), picked_id));

            if let Some(part) = picked_part {
                self.state.inspect_world_card = false;
                if is_dbl {
                    self.cam.t_target = part.world_pos;
                    self.cam.t_dist = (self.cam.t_dist * 0.56).clamp(1.0, 28.0);
                    self.cam.manual_override_timer = 18.0;
                    self.state.toast(format!("FOCUS · {}", part.name), 2.0);
                } else {
                    self.state.toast(format!("INFO · {} — Dbl-click to zoom in", part.name), 1.9);
                }
                self.state.inspected_part = Some(part);
                self.audio.play_ui(UiSound::Click, 0.0);
            } else if self.state.inspected_part.is_some() {
                self.state.inspected_part = None;
            } else {
                self.state.inspect_world_card = !self.state.inspect_world_card;
                self.audio.play_ui(if self.state.inspect_world_card { UiSound::DrawerOpen } else { UiSound::DrawerClose }, 0.0);
            }
        }
    }

    fn switch_world(&mut self, idx: usize) {
        let idx = idx % WORLDS.len();
        self.state.world_idx = idx;
        self.state.home_open = false;
        self.state.solar_focus = None;
        self.state.hovered_solar_body = None;
        self.state.inspected_solar_body = None;
        self.state.hovered_part = None;
        self.state.inspected_part = None;
        self.state.inspect_world_card = false;
        let w = &WORLDS[idx];
        self.state.settings.world_id = w.id.to_string();
        self.state.param_a = w.params[0];
        self.state.param_b = w.params[1];
        self.state.param_c = w.params[2];
        self.state.warp = 0.72;
        self.state.flash = 0.35;
        self.state.shader_editor_text = WORLD_SHADERS[w.bg_shader_idx].to_string();
        self.state.shader_error = None;
        self.cam.snap_to_world(w);
        self.geodesic.clear();
        self.audio.switch_mood(w.audio_mood);
        self.audio.play_ui(UiSound::WorldSwitch, 0.0);
        if let Some(g) = &mut self.gpu {
            if let Some(eng) = &mut g.engine {
                eng.reset_accum();
                eng.reset_res_scale();
                if !eng.has_world_pipeline(idx) {
                    if let Ok(mut q) = g.shader_pq.lock() {
                        q.retain(|&x| x != idx);
                        q.push_front(idx);
                    }
                    self.state.current_world_ready = false;
                } else {
                    self.state.current_world_ready = true;
                }
            }
        }
        self.state.settings.save();
        self.state.toast(format!("{} · {}", w.index, w.name), 2.2);
    }

    fn toggle_lab(&mut self, kind: ActiveLab) {
        self.state.active_lab = if self.state.active_lab == kind { ActiveLab::None } else { kind };
        self.state.atlas_open = false;
        self.state.panel_open = false;
    }

    fn capture_png(&mut self, res_override: Option<(u32, u32)>) {
        let Some(g) = &mut self.gpu else { return; };
        let w = WORLDS[self.state.world_idx];
        let mut dir = platform::captures_dir();
        let _ = std::fs::create_dir_all(&dir);
        let ts = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_secs();
        let (cw, ch) = res_override.unwrap_or((g.config.width.max(1280), g.config.height.max(720)));
        let tag = if res_override.is_some() { "4k" } else { "snap" };
        let path = dir.join(format!("horizon_{}_{}_{}.png", w.id, tag, ts));
        let at = self.audio.telemetry();
        let fp = FrameParams {
            world_idx: self.state.world_idx,
            time: self.state.sim_time,
            world_time: self.state.world_time,
            cam: &self.cam,
            seed: self.state.settings.seed,
            param_a: self.state.param_a,
            param_b: self.state.param_b,
            param_c: self.state.param_c,
            audio_energy: at.energy,
            audio_bass: at.bass,
            audio_high: at.high,
            warp: 0.0,
            flash: 0.0,
            quality: if res_override.is_some() { 3 } else { self.state.settings.quality.max(2) },
            auto_res: false,
            use_taa: self.state.settings.use_taa,
            fxaa: self.state.settings.fxaa,
            show_grid: self.state.show_grid,
            show_particles: self.state.settings.show_particles,
            exposure: self.state.settings.exposure,
            bloom: self.state.settings.bloom,
            chroma: self.state.settings.chroma,
            grain: self.state.settings.grain,
            flare: self.state.settings.flare,
            sharpness: self.state.settings.sharpness,
            display_w: cw,
            display_h: ch,
        };
        let frames = if w.id == "cycles" { 48 } else { 3 };
        let Some(eng) = &mut g.engine else {
            self.state.toast("STILL INITIALIZING SHADERS", 1.8);
            return;
        };
        match eng.render_to_png(&fp, frames, &path) {
            Ok(_) => self.state.toast(format!("SAVED {} ({}×{})", path.file_name().unwrap_or_default().to_string_lossy(), cw, ch), 3.2),
            Err(e) => self.state.toast(format!("CAPTURE ERROR: {e}"), 3.5),
        }
    }
}

fn load_window_icon() -> Option<Icon> {
    #[cfg(target_os = "android")]
    { return None; }
    #[cfg(not(target_os = "android"))]
    {
        const ICON_PNG: &[u8] = include_bytes!("../assets/icon/icon_256.png");
        let img = image::load_from_memory(ICON_PNG).ok()?.into_rgba8();
        let (w, h) = img.dimensions();
        Icon::from_rgba(img.into_raw(), w, h).ok()
    }
}

impl ApplicationHandler for HorizonApp {
    fn suspended(&mut self, _event_loop: &ActiveEventLoop) {
        self.active_touches.clear();
        self.touch_tap_start = None;
        self.pinch_prev = None;
        self.cam.dragging = false;
        self.cam.panning = false;
        #[cfg(target_os = "android")]
        if let Some(g) = &mut self.gpu {
            g.surface = None;
            platform::log_info("ANDROID SURFACE SUSPENDED (pipelines & textures retained)");
        }
    }

    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if let Some(g) = &mut self.gpu {
            if g.surface.is_none() {
                let mut attrs = Window::default_attributes()
                    .with_title("HORIZON // ZERO v3");
                if let Some(icon) = load_window_icon() {
                    attrs = attrs.with_window_icon(Some(icon));
                }
                if let Ok(win) = event_loop.create_window(attrs) {
                    let window = Arc::new(win);
                    if let Ok(surface) = g.instance.create_surface(Arc::clone(&window)) {
                        let sz = window.inner_size();
                        if sz.width > 0 && sz.height > 0 {
                            g.config.width = sz.width;
                            g.config.height = sz.height;
                        }
                        surface.configure(&g.device, &g.config);
                        g.egui_state = egui_winit::State::new(
                            g.egui_ctx.clone(),
                            egui::ViewportId::ROOT,
                            &*window,
                            Some(window.scale_factor() as f32),
                            None,
                            None,
                        );
                        g.window = window;
                        g.surface = Some(surface);
                        g.needs_reconfigure = false;
                        if let Some(eng) = &mut g.engine {
                            eng.reset_accum();
                        }
                        platform::log_info("ANDROID SURFACE RESUMED");
                    }
                }
            }
            return;
        }
        let mut attrs = Window::default_attributes()
            .with_title("HORIZON // ZERO v3 — Universe Sandbox Cinema Observatory")
            .with_inner_size(LogicalSize::new(1280.0, 720.0));
        if let Some(icon) = load_window_icon() {
            attrs = attrs.with_window_icon(Some(icon));
        }
        let window = Arc::new(event_loop.create_window(attrs).expect("create_window failed"));

        let pref_backend = self.state.settings.graphics_backend.clone();
        let (instance, surface, adapter) = pick_adapter_for_surface(Arc::clone(&window), &pref_backend);
        let ainfo = adapter.get_info();
        let (gpu_profile, _, _) = engine::classify_gpu(&ainfo);
        platform::log_info(&format!(
            "LIVE GPU: {} | {} | {:?} | vendor=0x{:04X} | driver={}",
            ainfo.name, gpu_profile, ainfo.backend, ainfo.vendor, ainfo.driver
        ));
        let _ = std::io::stdout().flush();

        let (device, queue) = request_compatible_device(&adapter);

        device.set_device_lost_callback(|reason, msg| {
            let line = format!("[GPU DEVICE LOST] reason={reason:?} msg={msg}\n");
            platform::log_err(&line);
            let _ = std::fs::write(platform::settings_dir().join("horizon_zero_crash.log"), &line);
        });

        let size = window.inner_size();
        let caps = surface.get_capabilities(&adapter);
        // Prefer non-sRGB Bgra8Unorm/Rgba8Unorm because post.wgsl outputs gamma-encoded 1/2.2!
        let format = caps.formats.iter().copied()
            .find(|f| matches!(f, wgpu::TextureFormat::Bgra8Unorm | wgpu::TextureFormat::Rgba8Unorm))
            .unwrap_or(caps.formats[0]);

        let present_modes = caps.present_modes.clone();
        let config = wgpu::SurfaceConfiguration {
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
            format,
            color_space: wgpu::SurfaceColorSpace::Auto,
            width: size.width.max(1),
            height: size.height.max(1),
            present_mode: pick_present_mode(&present_modes, self.state.settings.vsync),
            alpha_mode: caps.alpha_modes[0],
            view_formats: vec![],
            desired_maximum_frame_latency: 2,
        };
        surface.configure(&device, &config);

        let egui_ctx = egui::Context::default();
        install_fonts_and_style(&egui_ctx);
        let egui_state = egui_winit::State::new(
            egui_ctx.clone(),
            egui::ViewportId::ROOT,
            &*window,
            Some(window.scale_factor() as f32),
            None,
            None,
        );
        let egui_renderer = egui_wgpu::Renderer::new(&device, format, egui_wgpu::RendererOptions::default());

        // Load 2-level CPU picking BVHs for all 9 .hzmesh assets off the UI thread (zero startup lag!)
        let (pick_tx, pick_rx) = mpsc::channel::<picker::PartPicker>();
        std::thread::spawn(move || {
            let _ = pick_tx.send(picker::PartPicker::load_all());
        });
        self.picker_rx = Some(pick_rx);

        // Spawn non-blocking background loader: textures + meshes + initial exhibit ONLY so window is 60 FPS immediately!
        let (load_tx, load_rx) = mpsc::channel::<BgLoadMsg>();
        let shader_pq = Arc::new(Mutex::new(VecDeque::new()));
        let initial_world_idx = self.state.world_idx;
        let dev_bg = device.clone();
        let q_bg = queue.clone();
        let ainfo_bg = ainfo.clone();
        let tx_bg = load_tx.clone();
        let wname = WORLDS[initial_world_idx].name;
        std::thread::spawn(move || {
            let _ = tx_bg.send(BgLoadMsg::Status(format!("Loading textures, meshes & {wname}...")));
            let eng = HorizonEngine::new_for_startup(dev_bg, q_bg, &ainfo_bg, format, initial_world_idx);
            let _ = tx_bg.send(BgLoadMsg::EngineReady(Box::new(eng)));
        });

        self.gpu = Some(LiveGpu {
            window,
            instance,
            surface: Some(surface),
            device,
            queue,
            config,
            present_modes,
            needs_reconfigure: false,
            engine: None,
            load_rx: Some(load_rx),
            load_tx: Some(load_tx),
            shader_pq,
            load_status: format!("Loading 4K textures & {wname}..."),
            initial_world_idx,
            start_time: Instant::now(),
            egui_ctx,
            egui_state,
            egui_renderer,
            last_frame: Instant::now(),
            fps_smooth: 60.0,
        });
    }

    fn window_event(&mut self, event_loop: &ActiveEventLoop, _id: WindowId, event: WindowEvent) {
        let consumed = if let Some(g) = &mut self.gpu {
            g.egui_state.on_window_event(&g.window, &event).consumed
        } else {
            false
        };

        match event {
            WindowEvent::CloseRequested => event_loop.exit(),
            WindowEvent::Resized(sz) => {
                if let Some(g) = &mut self.gpu {
                    if sz.width > 0 && sz.height > 0 && (sz.width != g.config.width || sz.height != g.config.height) {
                        g.config.width = sz.width;
                        g.config.height = sz.height;
                        g.needs_reconfigure = true;
                        if let Some(eng) = &mut g.engine {
                            eng.reset_accum();
                        }
                    }
                }
            }
            WindowEvent::CursorMoved { position, .. } => {
                let (x, y) = (position.x as f32, position.y as f32);
                if !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                    if let Some((lx, ly)) = self.last_cursor {
                        let dx = x - lx;
                        let dy = y - ly;
                        if self.cam.panning || (self.cam.dragging && self.cam.key_boost) {
                            if self.state.solar_focus.take().is_some() {
                                self.state.toast("UNLOCKED · FREE PAN (press 0–8 to re-lock)", 1.8);
                            }
                            let vh = self.gpu.as_ref().map(|g| g.config.height as f32).unwrap_or(720.0);
                            self.cam.pan_delta(dx, dy, vh);
                        } else if self.cam.dragging {
                            self.cam.drag_delta(dx, dy);
                        }
                    }
                    if !self.cam.dragging && !self.cam.panning {
                        let (vw, vh) = self.gpu.as_ref().map(|g| (g.config.width as f32, g.config.height as f32)).unwrap_or((1280.0, 720.0));
                        let rd = self.cam.ray_from_screen(x, y, vw, vh);
                        let w = &WORLDS[self.state.world_idx];
                        if w.id == "solar_system" {
                            self.state.hovered_solar_body = solar::pick_body(self.cam.pos, rd, self.state.world_time, self.state.param_a, self.state.param_b).map(|(i, _)| i);
                            self.state.hovered_part = None;
                        } else {
                            self.state.hovered_solar_body = None;
                            self.state.hovered_part = self.picker.as_ref().and_then(|pk| {
                                pk.pick(w.id, w.mesh_key, w.spin_axis, self.cam.pos, rd, self.state.world_time, self.state.param_a)
                            });
                        }
                    } else {
                        self.state.hovered_solar_body = None;
                        self.state.hovered_part = None;
                    }
                } else {
                    self.state.hovered_solar_body = None;
                    self.state.hovered_part = None;
                }
                self.last_cursor = Some((x, y));
            }
            WindowEvent::MouseInput { state: btn_state, button, .. } => {
                let down = btn_state == ElementState::Pressed;
                match button {
                    MouseButton::Left => {
                        if down && !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                            self.cam.dragging = true;
                            self.press_pos = self.last_cursor;
                        } else if !down {
                            let was_drag = self.cam.dragging;
                            self.cam.dragging = false;
                            if was_drag && !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                                if let (Some((px, py)), Some((cx, cy))) = (self.press_pos.take(), self.last_cursor) {
                                    if (cx - px).hypot(cy - py) < 5.0 {
                                        self.handle_canvas_click(cx, cy);
                                    }
                                }
                            } else {
                                self.press_pos = None;
                            }
                        }
                    }
                    MouseButton::Right | MouseButton::Middle => {
                        if !consumed && self.state.active_lab == ActiveLab::None {
                            self.cam.panning = down;
                        } else if !down {
                            self.cam.panning = false;
                        }
                    }
                    _ => {}
                }
            }
            WindowEvent::Touch(touch) => {
                use winit::event::TouchPhase;
                let (x, y) = (touch.location.x as f32, touch.location.y as f32);
                self.last_cursor = Some((x, y));
                match touch.phase {
                    TouchPhase::Started => {
                        if let Some(entry) = self.active_touches.iter_mut().find(|t| t.0 == touch.id) {
                            entry.1 = x; entry.2 = y;
                        } else {
                            self.active_touches.push((touch.id, x, y));
                        }
                        if self.active_touches.len() == 1 && !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                            self.touch_tap_start = Some((touch.id, x, y));
                            self.pinch_prev = None;
                        } else if self.active_touches.len() >= 2 {
                            self.touch_tap_start = None;
                            let a = self.active_touches[0];
                            let b = self.active_touches[1];
                            self.pinch_prev = Some(((a.1 - b.1).hypot(a.2 - b.2).max(1.0), (a.1 + b.1) * 0.5, (a.2 + b.2) * 0.5));
                        }
                    }
                    TouchPhase::Moved => {
                        let prev = self.active_touches.iter().find(|t| t.0 == touch.id).copied();
                        if let Some(entry) = self.active_touches.iter_mut().find(|t| t.0 == touch.id) {
                            entry.1 = x; entry.2 = y;
                        }
                        if !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                            if self.active_touches.len() == 1 {
                                if let Some((_, lx, ly)) = prev {
                                    self.cam.drag_delta(x - lx, y - ly);
                                }
                                if let Some((tid, sx, sy)) = self.touch_tap_start {
                                    if tid == touch.id && (x - sx).hypot(y - sy) > 14.0 {
                                        self.touch_tap_start = None;
                                    }
                                }
                            } else if self.active_touches.len() >= 2 {
                                let a = self.active_touches[0];
                                let b = self.active_touches[1];
                                let cur_d = (a.1 - b.1).hypot(a.2 - b.2).max(1.0);
                                let mx = (a.1 + b.1) * 0.5;
                                let my = (a.2 + b.2) * 0.5;
                                if let Some((prev_d, pmx, pmy)) = self.pinch_prev {
                                    let world_id = WORLDS[self.state.world_idx].id;
                                    let ratio = (prev_d / cur_d).clamp(0.72, 1.38);
                                    self.cam.zoom_step(ratio);
                                    if self.state.solar_focus.is_none() && world_id != "cycles" {
                                        let vh = self.gpu.as_ref().map(|g| g.config.height as f32).unwrap_or(720.0);
                                        self.cam.pan_delta(mx - pmx, my - pmy, vh);
                                    }
                                    self.cam.apply_room_bounds(world_id);
                                }
                                self.pinch_prev = Some((cur_d, mx, my));
                            }
                        }
                    }
                    TouchPhase::Ended | TouchPhase::Cancelled => {
                        self.active_touches.retain(|t| t.0 != touch.id);
                        if self.active_touches.len() < 2 {
                            self.pinch_prev = None;
                        }
                        if touch.phase == TouchPhase::Ended && !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                            if let Some((tid, sx, sy)) = self.touch_tap_start.take() {
                                if tid == touch.id && (x - sx).hypot(y - sy) < 14.0 {
                                    self.handle_canvas_click(x, y);
                                }
                            }
                        } else if self.touch_tap_start.map(|t| t.0) == Some(touch.id) {
                            self.touch_tap_start = None;
                        }
                    }
                }
            }
            WindowEvent::MouseWheel { delta, .. } => {
                if !consumed && !self.state.home_open && self.state.active_lab == ActiveLab::None {
                    let dy = match delta {
                        MouseScrollDelta::LineDelta(_, y) => -y * 1.15,
                        MouseScrollDelta::PixelDelta(p) => -(p.y as f32) * 0.012,
                    };
                    let (vw, vh) = self.gpu.as_ref().map(|g| (g.config.width as f32, g.config.height as f32)).unwrap_or((1280.0, 720.0));
                    let (cx, cy) = self.last_cursor.unwrap_or((vw * 0.5, vh * 0.5));
                    let world_id = WORLDS[self.state.world_idx].id;
                    let shift_target = self.state.solar_focus.is_none() && self.state.settings.zoom_to_cursor && world_id != "cycles";
                    self.cam.zoom_at_cursor(dy, cx, cy, vw, vh, shift_target, self.state.settings.zoom_sensitivity);
                    self.cam.apply_room_bounds(world_id);
                }
            }
            WindowEvent::KeyboardInput { event: ke, .. } => {
                let down = ke.state == ElementState::Pressed;
                if let PhysicalKey::Code(code) = ke.physical_key {
                    match code {
                        KeyCode::KeyA | KeyCode::ArrowLeft => self.cam.key_left = down,
                        KeyCode::KeyD | KeyCode::ArrowRight => self.cam.key_right = down,
                        KeyCode::KeyW | KeyCode::ArrowUp => self.cam.key_fwd = down,
                        KeyCode::KeyS | KeyCode::ArrowDown => self.cam.key_back = down,
                        KeyCode::KeyQ => self.cam.key_down = down,
                        KeyCode::KeyE => self.cam.key_up = down,
                        KeyCode::ShiftLeft | KeyCode::ShiftRight => self.cam.key_boost = down,
                        _ => {}
                    }
                    if down && !consumed {
                        if self.state.home_open {
                            match code {
                                KeyCode::Enter | KeyCode::Space => {
                                    if !self.state.atlas_open {
                                        self.state.home_open = false;
                                        self.audio.play_ui(UiSound::WorldSwitch, 0.0);
                                    }
                                }
                                KeyCode::Tab => self.state.atlas_open = !self.state.atlas_open,
                                KeyCode::KeyM => {
                                    self.state.audio_enabled = !self.state.audio_enabled;
                                    let mood = WORLDS[self.state.world_idx].audio_mood;
                                    self.audio.set_enabled(self.state.audio_enabled, mood);
                                }
                                KeyCode::Escape => {
                                    if self.state.settings_open { self.state.settings_open = false; }
                                    else if self.state.atlas_open { self.state.atlas_open = false; }
                                    else { event_loop.exit(); }
                                }
                                _ => {}
                            }
                        } else {
                            match code {
                            KeyCode::Escape => {
                                if self.state.active_lab != ActiveLab::None { self.state.active_lab = ActiveLab::None; }
                                else if self.state.settings_open { self.state.settings_open = false; }
                                else if self.state.atlas_open { self.state.atlas_open = false; }
                                else if self.state.menu_open { self.state.menu_open = false; }
                                else if self.state.zoom_menu_open { self.state.zoom_menu_open = false; }
                                else if self.state.panel_open { self.state.panel_open = false; }
                                else if self.state.inspected_solar_body.is_some() { self.state.inspected_solar_body = None; }
                                else if self.state.inspected_part.is_some() { self.state.inspected_part = None; }
                                else if self.state.inspect_world_card { self.state.inspect_world_card = false; }
                                else { event_loop.exit(); }
                            }
                            KeyCode::Home => {
                                self.state.solar_focus = None;
                                self.cam.recenter_origin();
                                self.state.toast("RECENTERED · ORIGIN (0,0,0)", 1.6);
                            }
                            KeyCode::End => {
                                if WORLDS[self.state.world_idx].id == "solar_system" {
                                    let bi = self.state.inspected_solar_body.or(self.state.solar_focus).unwrap_or(0);
                                    self.focus_solar(bi, false);
                                } else {
                                    let w = &WORLDS[self.state.world_idx];
                                    self.cam.snap_to_world(w);
                                    self.state.toast("RECENTERED · FIT EXHIBIT", 1.5);
                                }
                            }
                            KeyCode::KeyT => {
                                self.cam.top_down_map();
                                self.state.toast("TOP-DOWN MAP VIEW", 1.5);
                            }
                            KeyCode::Equal | KeyCode::NumpadAdd => self.cam.zoom_step(0.72),
                            KeyCode::Minus | KeyCode::NumpadSubtract => self.cam.zoom_step(1.38),
                            KeyCode::Space => self.state.paused = !self.state.paused,
                            KeyCode::Tab => self.state.atlas_open = !self.state.atlas_open,
                            KeyCode::KeyH => self.state.hud_hidden = !self.state.hud_hidden,
                            KeyCode::KeyI => self.state.panel_open = !self.state.panel_open,
                            KeyCode::KeyV => self.state.pilot_mode = !self.state.pilot_mode,
                            KeyCode::KeyG => self.state.show_grid = !self.state.show_grid,
                            KeyCode::KeyC => {
                                self.state.director_mode = !self.state.director_mode;
                                self.state.cinema_bars = self.state.director_mode;
                            }
                            KeyCode::KeyF => {
                                let w = WORLDS[self.state.world_idx];
                                self.state.show_probes = true;
                                self.geodesic.launch_volley(&self.cam, w.id, "ring");
                                self.audio.play_probe_ping();
                            }
                            KeyCode::KeyM => {
                                self.state.audio_enabled = !self.state.audio_enabled;
                                let mood = WORLDS[self.state.world_idx].audio_mood;
                                self.audio.set_enabled(self.state.audio_enabled, mood);
                                self.state.toast(if self.state.audio_enabled { "AUDIO · SYMPHONY ON" } else { "AUDIO · MUTED" }, 2.0);
                            }
                            KeyCode::KeyR => {
                                let w = &WORLDS[self.state.world_idx];
                                self.state.solar_focus = None;
                                self.state.inspected_solar_body = None;
                                self.cam.snap_to_world(w);
                                self.state.toast("CAMERA RESET", 1.5);
                            }
                            KeyCode::Digit0 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(0, false),
                            KeyCode::Digit1 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(1, false),
                            KeyCode::Digit2 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(2, false),
                            KeyCode::Digit3 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(3, false),
                            KeyCode::Digit4 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(4, false),
                            KeyCode::Digit5 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(5, false),
                            KeyCode::Digit6 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(6, false),
                            KeyCode::Digit7 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(7, false),
                            KeyCode::Digit8 if WORLDS[self.state.world_idx].id == "solar_system" => self.focus_solar(8, false),
                            KeyCode::KeyP => self.capture_png(None),
                            KeyCode::KeyU => self.toggle_lab(ActiveLab::Fluid),
                            KeyCode::KeyO => self.toggle_lab(ActiveLab::Slingshot),
                            KeyCode::KeyN => self.toggle_lab(ActiveLab::NBody),
                            KeyCode::KeyB => self.toggle_lab(ActiveLab::Turing),
                            KeyCode::KeyL => self.toggle_lab(ActiveLab::Physarum),
                            KeyCode::KeyJ => self.toggle_lab(ActiveLab::Sequencer),
                            KeyCode::KeyZ => self.toggle_lab(ActiveLab::Fractal),
                            KeyCode::KeyK => self.toggle_lab(ActiveLab::Boids),
                            KeyCode::KeyX => self.toggle_lab(ActiveLab::Life),
                            KeyCode::KeyY => self.toggle_lab(ActiveLab::Chaos),
                            KeyCode::BracketRight => self.switch_world(self.state.world_idx + 1),
                            KeyCode::BracketLeft => self.switch_world((self.state.world_idx + WORLDS.len() - 1) % WORLDS.len()),
                            _ => {}
                        }
                        }
                    }
                }
            }
            WindowEvent::RedrawRequested => {
                self.render_frame();
                if self.quit_requested {
                    event_loop.exit();
                }
            }
            _ => {}
        }
    }

    fn about_to_wait(&mut self, _event_loop: &ActiveEventLoop) {
        if let Some(g) = &self.gpu {
            g.window.request_redraw();
        }
    }
}

impl HorizonApp {
    fn render_frame(&mut self) {
        let (dt, fps_now) = {
            let Some(g) = &mut self.gpu else { return; };
            let now = Instant::now();
            let raw = (now - g.last_frame).as_secs_f32().clamp(0.001, 0.1);
            g.last_frame = now;
            let f = 1.0 / raw;
            g.fps_smooth = g.fps_smooth * 0.90 + f * 0.10;
            (raw, g.fps_smooth)
        };

        self.state.sim_time += dt;
        if let Some(rx) = &self.picker_rx {
            if let Ok(pk) = rx.try_recv() {
                self.picker = Some(pk);
                self.picker_rx = None;
            }
        }
        if !self.state.paused {
            self.state.world_time += dt * self.state.time_scale;
        }
        {
            let w_cur = &WORLDS[self.state.world_idx];
            if w_cur.mesh_key.is_some() {
                if let Some(ref mut ip) = self.state.inspected_part {
                    ip.world_pos = picker::local_to_world(ip.local_pos, w_cur.spin_axis, self.state.world_time, self.state.param_a);
                }
                if let Some(ref mut hp) = self.state.hovered_part {
                    hp.world_pos = picker::local_to_world(hp.local_pos, w_cur.spin_axis, self.state.world_time, self.state.param_a);
                }
            }
        }
        self.state.warp *= (-dt * 3.8).exp();
        self.state.flash *= (-dt * 5.2).exp();
        self.state.push_fps(fps_now);

        let world = &WORLDS[self.state.world_idx];
        if world.id == "solar_system" {
            if let Some(bi) = self.state.solar_focus {
                let (ppos, prad) = solar::body_pos_and_radius(bi, self.state.world_time, self.state.param_a, self.state.param_b);
                let dx = ppos[0] - self.cam.target[0];
                let dy = ppos[1] - self.cam.target[1];
                let dz = ppos[2] - self.cam.target[2];
                if (dx * dx + dy * dy + dz * dz).sqrt() < prad * 2.0 {
                    self.cam.target = ppos;
                }
                self.cam.t_target = ppos;
                self.cam.manual_override_timer = self.cam.manual_override_timer.max(1.0);
            }
        }
        self.cam.update(dt, world, self.state.director_mode, self.state.paused, self.state.sim_time);
        if !self.state.paused && self.state.show_probes && world.supports_probes {
            self.geodesic.step(dt * self.state.time_scale, world.id);
        }
        let tel = self.geodesic.compute_telemetry(&self.cam, world);
        self.state.earth_clock += dt;
        self.state.ship_clock += dt * tel.time_dilation;
        self.audio.poll_reconnect();
        self.audio.set_time_dilation(tel.time_dilation);
        let at = self.audio.telemetry();
        self.labs.update(self.state.active_lab, dt, &self.audio);

        let mut pending_switch = None;
        let mut pending_preset = None;
        let mut pending_capture = false;
        let mut pending_capture_4k = false;
        let mut pending_compile = None;
        let mut pending_solar_focus = None;
        let mut pending_zoom_step = None;
        let mut pending_set_dist = None;
        let mut pending_recenter_origin = false;
        let mut pending_fit_sel = false;
        let mut pending_frame_moons = false;
        let mut pending_unlock_pan = false;
        let mut pending_level = false;
        let mut pending_topdown = false;
        let mut pending_toggle_orbit = false;

        {
            let Some(g) = &mut self.gpu else { return; };
            if g.surface.is_none() || g.window.is_minimized() == Some(true) || g.config.width == 0 || g.config.height == 0 {
                return;
            }
            if g.needs_reconfigure {
                if let Some(surface) = &g.surface {
                    surface.configure(&g.device, &g.config);
                }
                g.needs_reconfigure = false;
            }

            // Drain async loader & background shader compiler messages (non-blocking!)
            let mut got_all_done = false;
            let mut spawn_bg = false;
            let mut pending_msgs = Vec::new();
            if let Some(rx) = &g.load_rx {
                while let Ok(msg) = rx.try_recv() {
                    pending_msgs.push(msg);
                }
            }
            for msg in pending_msgs {
                match msg {
                    BgLoadMsg::Status(s) => {
                        g.load_status = s.clone();
                        self.state.warming_label = s;
                    }
                    BgLoadMsg::EngineReady(eng) => {
                        let ready = eng.has_world_pipeline(self.state.world_idx);
                        self.state.current_world_ready = ready;
                        self.state.shaders_done = eng.info().compiled_count;
                        self.state.shaders_total = WORLDS.len();
                        let init_idx = g.initial_world_idx;
                        g.engine = Some(*eng);
                        spawn_bg = true;
                        if self.state.world_idx != init_idx {
                            if let Ok(mut q) = g.shader_pq.lock() {
                                q.retain(|&x| x != self.state.world_idx);
                                q.push_front(self.state.world_idx);
                            }
                        }
                    }
                    BgLoadMsg::PipelineDone { idx, res, done, total } => {
                        if let Some(eng) = &mut g.engine {
                            eng.install_world_pipeline(idx, res);
                            if idx == self.state.world_idx {
                                self.state.current_world_ready = eng.has_world_pipeline(idx);
                            }
                        }
                        self.state.shaders_done = done;
                        self.state.shaders_total = total;
                    }
                    BgLoadMsg::AllDone => {
                        got_all_done = true;
                    }
                }
            }
            if spawn_bg {
                if let (Some(eng), Some(tx)) = (&g.engine, &g.load_tx) {
                    eng.spawn_bg_compiler(g.initial_world_idx, Arc::clone(&g.shader_pq), tx.clone());
                    platform::log_info(&format!("LIVE READY ({:.2}s): Home Screen active, warming remaining {} exhibits in background", g.start_time.elapsed().as_secs_f32(), WORLDS.len().saturating_sub(1)));
                    let _ = std::io::stdout().flush();
                }
            }
            if got_all_done {
                if let Some(eng) = &g.engine {
                    let ei = eng.info();
                    self.state.shaders_done = WORLDS.len();
                    self.state.shaders_total = WORLDS.len();
                    self.state.current_world_ready = eng.has_world_pipeline(self.state.world_idx);
                    platform::log_info(&format!("COMPILED {} / {} WGSL exhibits in {:.1}s total", ei.compiled_count, WORLDS.len(), g.start_time.elapsed().as_secs_f32()));
                    let _ = std::io::stdout().flush();
                }
                g.load_rx = None;
                g.load_tx = None;
                self.state.warming_label.clear();
            }

            let Some(surface) = g.surface.as_ref() else { return; };
            let output = match surface.get_current_texture() {
                wgpu::CurrentSurfaceTexture::Success(t) | wgpu::CurrentSurfaceTexture::Suboptimal(t) => t,
                wgpu::CurrentSurfaceTexture::Lost | wgpu::CurrentSurfaceTexture::Outdated => {
                    surface.configure(&g.device, &g.config);
                    return;
                }
                _ => return,
            };
            let view = output.texture.create_view(&wgpu::TextureViewDescriptor::default());
            let mut encoder = g.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("hz_frame") });

            let fp = FrameParams {
                world_idx: self.state.world_idx,
                time: self.state.sim_time,
                world_time: self.state.world_time,
                cam: &self.cam,
                seed: self.state.settings.seed,
                param_a: self.state.param_a,
                param_b: self.state.param_b,
                param_c: self.state.param_c,
                audio_energy: at.energy,
                audio_bass: at.bass,
                audio_high: at.high,
                warp: self.state.warp,
                flash: self.state.flash,
                quality: self.state.settings.quality,
                auto_res: self.state.settings.auto_res,
                use_taa: self.state.settings.use_taa,
                fxaa: self.state.settings.fxaa,
                show_grid: self.state.show_grid,
                show_particles: self.state.settings.show_particles,
                exposure: self.state.settings.exposure,
                bloom: self.state.settings.bloom,
                chroma: self.state.settings.chroma,
                grain: self.state.settings.grain,
                flare: self.state.settings.flare,
                sharpness: self.state.settings.sharpness,
                display_w: g.config.width,
                display_h: g.config.height,
            };
            let raw_input = g.egui_state.take_egui_input(&g.window);
            let full_output = if let Some(eng) = &mut g.engine {
                self.state.current_world_ready = eng.has_world_pipeline(self.state.world_idx);
                eng.encode_frame(&mut encoder, &view, &fp);
                if self.state.settings.auto_res && self.state.current_world_ready {
                    eng.adapt_res(dt * 1000.0, self.state.settings.quality, world.id);
                }
                let e_info = eng.info();
                g.egui_ctx.run_pass(raw_input, |ctx| {
                    if self.state.active_lab != ActiveLab::None {
                        if self.labs.draw_overlay(self.state.active_lab, ctx, &self.audio) {
                            self.state.active_lab = ActiveLab::None;
                        }
                    }
                    let act = ui::draw_overlays(ctx, &mut self.state, &self.cam, &self.geodesic, &e_info, &self.audio, fps_now);
                    pending_switch = act.switch_world;
                    pending_preset = act.apply_preset;
                    pending_capture = act.capture_png;
                    pending_capture_4k = act.capture_4k;
                    pending_compile = act.compile_shader;
                    pending_solar_focus = act.focus_solar_body;
                    pending_zoom_step = act.zoom_step;
                    pending_set_dist = act.set_dist;
                    pending_recenter_origin = act.recenter_origin;
                    pending_fit_sel = act.recenter_fit_selection;
                    pending_frame_moons = act.frame_moons;
                    pending_unlock_pan = act.unlock_pan;
                    pending_level = act.level_horizon;
                    pending_topdown = act.top_down_map;
                    pending_toggle_orbit = act.toggle_auto_orbit;
                    if act.quit_app {
                        self.quit_requested = true;
                    }
                    if let Some(fov) = act.set_fov {
                        self.cam.t_fov = fov;
                        self.cam.manual_override_timer = 15.0;
                    }
                    if act.launch_probe { self.state.show_probes = true; self.geodesic.launch_volley(&self.cam, world.id, "ring"); self.audio.play_probe_ping(); }
                    if act.clear_probes { self.geodesic.clear(); self.state.show_probes = false; }
                    if act.reset_camera {
                        self.state.solar_focus = None;
                        self.cam.snap_to_world(world);
                    }
                    if act.reset_res { eng.reset_res_scale(); }
                    if act.focus_part {
                        if let Some(ref ip) = self.state.inspected_part {
                            self.cam.t_target = ip.world_pos;
                            self.cam.t_dist = (self.cam.t_dist * 0.56).clamp(1.0, 28.0);
                            self.cam.manual_override_timer = 18.0;
                        }
                    }
                    if act.update_vsync {
                        g.config.present_mode = pick_present_mode(&g.present_modes, self.state.settings.vsync);
                        g.needs_reconfigure = true;
                    }
                    if act.reset_settings {
                        let cur_world_id = WORLDS[self.state.world_idx].id.to_string();
                        self.state.settings = AppSettings::default();
                        self.state.settings.world_id = cur_world_id;
                        g.config.present_mode = pick_present_mode(&g.present_modes, self.state.settings.vsync);
                        g.needs_reconfigure = true;
                        eng.reset_res_scale();
                        self.audio.set_volume(self.state.settings.volume);
                        self.audio.set_ui_sfx_enabled(self.state.settings.ui_sfx_enabled);
                        self.audio.set_key(&self.state.settings.audio_key);
                        self.state.settings.save();
                        self.state.toast("SETTINGS RESTORED TO DEFAULTS", 2.2);
                    }
                    if act.toggle_audio {
                        self.state.audio_enabled = !self.state.audio_enabled;
                        self.audio.set_enabled(self.state.audio_enabled, world.audio_mood);
                    }
                    if act.audio_dirty {
                        self.audio.set_volume(self.state.settings.volume);
                        self.audio.set_ui_sfx_enabled(self.state.settings.ui_sfx_enabled);
                        self.audio.set_key(&self.state.settings.audio_key);
                    }
                    if act.settings_dirty { self.state.settings.save(); }
                })
            } else {
                {
                    let _rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                        label: Some("splash_clear"),
                        color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                            view: &view,
                            depth_slice: None,
                            resolve_target: None,
                            ops: wgpu::Operations {
                                load: wgpu::LoadOp::Clear(wgpu::Color { r: 0.019, g: 0.031, b: 0.067, a: 1.0 }),
                                store: wgpu::StoreOp::Store,
                            },
                        })],
                        depth_stencil_attachment: None,
                        ..Default::default()
                    });
                }
                let elapsed = g.start_time.elapsed().as_secs_f32();
                let status = g.load_status.clone();
                g.egui_ctx.run_pass(raw_input, |ctx| {
                    ui::draw_loading_screen(ctx, &mut self.state, &status, elapsed);
                })
            };
            g.egui_state.handle_platform_output(&g.window, full_output.platform_output);
            let tris = g.egui_ctx.tessellate(full_output.shapes, full_output.pixels_per_point);
            let screen = egui_wgpu::ScreenDescriptor {
                size_in_pixels: [g.config.width, g.config.height],
                pixels_per_point: full_output.pixels_per_point,
            };
            for (id, deltas) in &full_output.textures_delta.set {
                for delta in deltas {
                    g.egui_renderer.update_texture(&g.device, &g.queue, *id, delta);
                }
            }
            let extra_cmds = g.egui_renderer.update_buffers(&g.device, &g.queue, &mut encoder, &tris, &screen);
            {
                let rpass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                    label: Some("egui_pass"),
                    color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                        view: &view,
                        depth_slice: None,
                        resolve_target: None,
                        ops: wgpu::Operations { load: wgpu::LoadOp::Load, store: wgpu::StoreOp::Store },
                    })],
                    depth_stencil_attachment: None,
                    ..Default::default()
                });
                g.egui_renderer.render(&mut rpass.forget_lifetime(), &tris, &screen);
            }
            for id in &full_output.textures_delta.free {
                g.egui_renderer.free_texture(id);
            }
            let mut cmds = extra_cmds;
            cmds.push(encoder.finish());
            g.queue.submit(cmds);
            g.queue.present(output);
        }

        if let Some(i) = pending_switch { self.switch_world(i); }
        if let Some(bi) = pending_solar_focus { self.focus_solar(bi, false); }
        if let Some(fac) = pending_zoom_step { self.cam.zoom_step(fac); }
        if let Some(d) = pending_set_dist { self.cam.set_dist(d); }
        if pending_recenter_origin {
            self.state.solar_focus = None;
            self.cam.recenter_origin();
            self.state.toast("RECENTERED · ORIGIN (0,0,0)", 1.6);
        }
        if pending_fit_sel {
            if WORLDS[self.state.world_idx].id == "solar_system" {
                let bi = self.state.inspected_solar_body.or(self.state.solar_focus).unwrap_or(0);
                self.focus_solar(bi, false);
            } else {
                let w = &WORLDS[self.state.world_idx];
                self.cam.snap_to_world(w);
            }
        }
        if pending_frame_moons {
            let cur = self.state.inspected_solar_body.or(self.state.solar_focus).unwrap_or(5);
            let parent = solar::BODY_FACTS.get(cur).and_then(|b| b.parent).unwrap_or(cur);
            if parent != 0 {
                let (pos, _) = solar::body_pos_and_radius(parent, self.state.world_time, self.state.param_a, self.state.param_b);
                let (yaw, _) = solar::sunlit_focus_angles(parent, pos);
                self.state.solar_focus = Some(parent);
                self.state.inspected_solar_body = Some(parent);
                self.cam.t_target = pos;
                self.cam.t_dist = solar::frame_moons_dist(parent, self.state.param_b);
                self.cam.t_yaw = yaw;
                self.cam.t_pitch = 0.36;
                self.cam.manual_override_timer = 25.0;
                self.state.toast(format!("FRAMING · {} MOON SYSTEM", solar::body_name(parent)), 2.2);
            }
        }
        if pending_unlock_pan {
            self.state.solar_focus = None;
            self.state.toast("UNLOCKED · FREE PAN", 1.6);
        }
        if pending_level { self.cam.level_horizon(); }
        if pending_topdown { self.cam.top_down_map(); }
        if pending_toggle_orbit { self.cam.auto_orbit = !self.cam.auto_orbit; }
        if let Some(pi) = pending_preset {
            let p = &PRESETS[pi];
            self.switch_world(world_index_by_id(p.world_id));
            self.state.param_a = p.params[0];
            self.state.param_b = p.params[1];
            self.state.param_c = p.params[2];
            self.state.settings.exposure = p.exposure;
            self.state.settings.bloom = p.bloom;
            self.state.settings.chroma = p.chroma;
            self.state.settings.flare = p.flare;
            self.state.show_grid = p.grid;
            self.cam.t_dist = p.cam_dist;
            self.cam.t_yaw = p.cam_yaw;
            self.cam.t_pitch = p.cam_pitch;
            self.cam.t_fov = p.cam_fov;
            self.state.settings.save();
            self.audio.play_ui(UiSound::Confirm, 0.0);
            self.state.toast(format!("PRESET · {}", p.name), 2.5);
        }
        if let Some(src) = pending_compile {
            if let Some(g) = &mut self.gpu {
                if let Some(eng) = &mut g.engine {
                    match eng.recompile_world(self.state.world_idx, &src) {
                        Ok(()) => {
                            self.state.shader_error = None;
                            self.audio.play_ui(UiSound::Confirm, 0.35);
                            self.state.toast("WGSL COMPILED LIVE", 2.0);
                        }
                        Err(e) => {
                            self.audio.play_ui(UiSound::Error, 0.35);
                            self.state.shader_error = Some(e);
                        }
                    }
                }
            }
        }
        if pending_capture {
            self.audio.play_ui(UiSound::Shutter, 0.40);
            self.capture_png(None);
        }
        if pending_capture_4k {
            self.audio.play_ui(UiSound::Shutter, 0.44);
            self.capture_png(Some((3840, 2160)));
        }
    }
}

#[cfg(not(target_os = "android"))]
pub fn run_desktop() {
    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--probe") {
        run_probe();
        return;
    }
    if let Some(pos) = args.iter().position(|a| a == "--headless-test") {
        let dir = PathBuf::from(args.get(pos + 1).map(|s| s.as_str()).unwrap_or("captures/headless"));
        let only = args.iter().position(|a| a == "--only").and_then(|p| args.get(p + 1).cloned());
        let spp = args.iter().position(|a| a == "--spp").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let res = args.iter().position(|a| a == "--res").and_then(|p| args.get(p + 1)).and_then(|s| {
            let mut it = s.split('x');
            Some((it.next()?.parse().ok()?, it.next()?.parse().ok()?))
        });
        let backend = args.iter().position(|a| a == "--backend").and_then(|p| args.get(p + 1).map(|s| s.as_str()));
        let frames = args.iter().position(|a| a == "--frames").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let pitch = args.iter().position(|a| a == "--pitch").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let focus = args.iter().position(|a| a == "--focus").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let dist = args.iter().position(|a| a == "--dist").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let yaw = args.iter().position(|a| a == "--yaw").and_then(|p| args.get(p + 1).and_then(|s| s.parse().ok()));
        let tag = args.iter().position(|a| a == "--tag").and_then(|p| args.get(p + 1).cloned());
        run_headless_test(dir, only, spp, res, backend, frames, pitch, focus, dist, yaw, tag);
        return;
    }

    let event_loop = EventLoop::new().expect("EventLoop::new failed");
    event_loop.set_control_flow(ControlFlow::Poll);
    let mut app = HorizonApp::new();
    event_loop.run_app(&mut app).expect("run_app failed");
}

#[cfg(target_os = "android")]
#[no_mangle]
pub fn android_main(app: winit::platform::android::activity::AndroidApp) {
    use winit::platform::android::EventLoopBuilderExtAndroid;
    std::panic::set_hook(Box::new(|info| {
        platform::log_err(&format!("RUST PANIC: {info}"));
    }));
    platform::log_info("HORIZON // ZERO v3.0.1 starting on Android...");
    platform::set_android_app(app.clone());
    let event_loop = EventLoop::builder()
        .with_android_app(app)
        .build()
        .expect("Android EventLoop::build failed");
    event_loop.set_control_flow(ControlFlow::Poll);
    let mut horizon = HorizonApp::new();
    event_loop.run_app(&mut horizon).expect("Android run_app failed");
}
