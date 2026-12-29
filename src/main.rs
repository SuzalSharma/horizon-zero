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
mod state;
mod ui;
mod worlds;

use audio::AudioEngine;
use camera::Camera;
use engine::{FrameParams, HorizonEngine, WORLD_SHADERS};
use labs::Labs;
use physics::GeodesicSim;
use state::{ActiveLab, AppSettings, AppState};
use std::io::Write;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Instant;
use winit::application::ApplicationHandler;
use winit::dpi::LogicalSize;
use winit::event::{ElementState, MouseButton, MouseScrollDelta, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoop};
use winit::keyboard::{KeyCode, PhysicalKey};
use winit::window::{Window, WindowId};
use worlds::{world_index_by_id, PRESETS, WORLDS};

fn make_instance(backend_opt: Option<&str>) -> wgpu::Instance {
    let mut desc = wgpu::InstanceDescriptor::new_without_display_handle();
    desc.backends = match backend_opt {
        Some("dx12") | Some("d3d12") => wgpu::Backends::DX12,
        Some("vulkan") | Some("vk") => wgpu::Backends::VULKAN,
        // Prefer DX12 on Windows ARM64 (Adreno X1-45): ~14-26% faster & zero Vulkan LLVM stderr spam!
        _ => wgpu::Backends::DX12,
    };
    wgpu::Instance::new(desc)
}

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

fn run_headless_test(out_dir: PathBuf, only: Option<String>, spp_override: Option<u32>, res_override: Option<(u32, u32)>, backend_opt: Option<&str>, frames_override: Option<u32>) {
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
    println!("COMPILED: {} / {} worlds", ei.compiled_count, WORLDS.len());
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
        let cam = Camera::new(world);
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
            quality: 2,
            auto_res: false,
            use_taa: true,
            show_grid: false,
            show_particles: true,
            exposure: 0.96,
            bloom: 0.42,
            chroma: 0.24,
            grain: 0.20,
            flare: 0.42,
            sharpness: 0.46,
            display_w: w,
            display_h: h,
        };
        let path = out_dir.join(format!("{}_{}.png", world.index, world.id));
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
    surface: wgpu::Surface<'static>,
    config: wgpu::SurfaceConfiguration,
    engine: HorizonEngine,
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
}

impl HorizonApp {
    fn new() -> Self {
        let settings = AppSettings::load();
        let widx = world_index_by_id(&settings.world_id);
        let w = &WORLDS[widx];
        let mut cam = Camera::new(w);
        cam.snap_to_world(w);
        let mut geodesic = GeodesicSim::new();
        if w.supports_probes {
            geodesic.launch_volley(&cam, w.id, "ring");
        }
        let mut state = AppState::new(widx, settings, w.params);
        state.shader_editor_text = WORLD_SHADERS[w.bg_shader_idx].to_string();
        state.toast(format!("HORIZON // ZERO v2 · {} [{}]", w.name, w.realm), 3.0);

        let audio = AudioEngine::new();
        audio.set_volume(state.settings.volume);
        audio.set_key(&state.settings.audio_key);

        Self { gpu: None, state, cam, geodesic, audio, labs: Labs::new(), last_cursor: None }
    }

    fn switch_world(&mut self, idx: usize) {
        let idx = idx % WORLDS.len();
        self.state.world_idx = idx;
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
        if w.supports_probes {
            self.geodesic.launch_volley(&self.cam, w.id, "ring");
        }
        self.audio.switch_mood(w.audio_mood);
        if let Some(g) = &mut self.gpu {
            g.engine.reset_accum();
            g.engine.reset_res_scale();
        }
        self.state.settings.save();
        self.state.toast(format!("{} · {}", w.index, w.name), 2.2);
    }

    fn toggle_lab(&mut self, kind: ActiveLab) {
        self.state.active_lab = if self.state.active_lab == kind { ActiveLab::None } else { kind };
        self.state.atlas_open = false;
        self.state.panel_open = false;
    }

    fn capture_png(&mut self) {
        let Some(g) = &mut self.gpu else { return; };
        let w = WORLDS[self.state.world_idx];
        let mut dir = std::env::current_exe().unwrap_or_else(|_| PathBuf::from("."));
        dir.pop();
        dir.push("captures");
        let _ = std::fs::create_dir_all(&dir);
        let ts = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_secs();
        let path = dir.join(format!("horizon_{}_{}.png", w.id, ts));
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
            quality: self.state.settings.quality.max(2),
            auto_res: false,
            use_taa: self.state.settings.use_taa,
            show_grid: self.state.show_grid,
            show_particles: self.state.settings.show_particles,
            exposure: self.state.settings.exposure,
            bloom: self.state.settings.bloom,
            chroma: self.state.settings.chroma,
            grain: self.state.settings.grain,
            flare: self.state.settings.flare,
            sharpness: self.state.settings.sharpness,
            display_w: g.config.width.max(1280),
            display_h: g.config.height.max(720),
        };
        let frames = if w.id == "cycles" { 32 } else { 2 };
        match g.engine.render_to_png(&fp, frames, &path) {
            Ok(_) => self.state.toast(format!("SAVED {}", path.file_name().unwrap_or_default().to_string_lossy()), 3.0),
            Err(e) => self.state.toast(format!("CAPTURE ERROR: {e}"), 3.5),
        }
    }
}

impl ApplicationHandler for HorizonApp {
    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.gpu.is_some() { return; }
        let attrs = Window::default_attributes()
            .with_title("HORIZON // ZERO v2 — Cosmic, Blender 3D, PDB & PubChem Observatory")
            .with_inner_size(LogicalSize::new(1280.0, 720.0));
        let window = Arc::new(event_loop.create_window(attrs).expect("create_window failed"));

        let mut instance = make_instance(None);
        let mut surface = instance.create_surface(Arc::clone(&window)).expect("create_surface failed");
        let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            compatible_surface: Some(&surface),
            force_fallback_adapter: false,
            apply_limit_buckets: false,
        })).or_else(|_| {
            instance = make_instance(Some("vulkan"));
            surface = instance.create_surface(Arc::clone(&window)).expect("create_surface failed");
            pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
                power_preference: wgpu::PowerPreference::HighPerformance,
                compatible_surface: Some(&surface),
                force_fallback_adapter: false,
                apply_limit_buckets: false,
            }))
        }).expect("request_adapter failed");
        let ainfo = adapter.get_info();
        println!("LIVE GPU: {} ({:?})", ainfo.name, ainfo.backend);
        let _ = std::io::stdout().flush();

        let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
            label: Some("hz_live"),
            required_features: wgpu::Features::empty(),
            required_limits: wgpu::Limits::default(),
            memory_hints: wgpu::MemoryHints::Performance,
            trace: wgpu::Trace::Off,
            experimental_features: wgpu::ExperimentalFeatures::disabled(),
        })).expect("request_device failed");

        let size = window.inner_size();
        let caps = surface.get_capabilities(&adapter);
        // Prefer non-sRGB Bgra8Unorm/Rgba8Unorm because post.wgsl outputs gamma-encoded 1/2.2!
        let format = caps.formats.iter().copied()
            .find(|f| matches!(f, wgpu::TextureFormat::Bgra8Unorm | wgpu::TextureFormat::Rgba8Unorm))
            .unwrap_or(caps.formats[0]);

        let config = wgpu::SurfaceConfiguration {
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
            format,
            color_space: wgpu::SurfaceColorSpace::Auto,
            width: size.width.max(1),
            height: size.height.max(1),
            present_mode: wgpu::PresentMode::AutoVsync,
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
        let engine = HorizonEngine::new(device, queue, &ainfo, format);
        let ei = engine.info();
        println!("COMPILED {} / {} WGSL worlds", ei.compiled_count, WORLDS.len());
        let _ = std::io::stdout().flush();

        self.gpu = Some(LiveGpu {
            window,
            surface,
            config,
            engine,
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
                    if sz.width > 0 && sz.height > 0 {
                        g.config.width = sz.width;
                        g.config.height = sz.height;
                        g.surface.configure(&g.engine.device, &g.config);
                        g.engine.reset_accum();
                    }
                }
            }
            WindowEvent::CursorMoved { position, .. } => {
                let (x, y) = (position.x as f32, position.y as f32);
                if self.cam.dragging && !consumed && self.state.active_lab == ActiveLab::None {
                    if let Some((lx, ly)) = self.last_cursor {
                        self.cam.drag_delta(x - lx, y - ly);
                    }
                }
                self.last_cursor = Some((x, y));
            }
            WindowEvent::MouseInput { state: btn_state, button: MouseButton::Left, .. } => {
                if !consumed && self.state.active_lab == ActiveLab::None {
                    self.cam.dragging = btn_state == ElementState::Pressed;
                } else if btn_state == ElementState::Released {
                    self.cam.dragging = false;
                }
            }
            WindowEvent::MouseWheel { delta, .. } => {
                if !consumed && self.state.active_lab == ActiveLab::None {
                    let dy = match delta {
                        MouseScrollDelta::LineDelta(_, y) => -y * 1.2,
                        MouseScrollDelta::PixelDelta(p) => -(p.y as f32) * 0.02,
                    };
                    self.cam.zoom(dy);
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
                        match code {
                            KeyCode::Escape => {
                                if self.state.active_lab != ActiveLab::None { self.state.active_lab = ActiveLab::None; }
                                else if self.state.atlas_open { self.state.atlas_open = false; }
                                else if self.state.panel_open { self.state.panel_open = false; }
                                else { event_loop.exit(); }
                            }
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
                                self.geodesic.launch_volley(&self.cam, w.id, "ring");
                                self.audio.play_probe_ping();
                            }
                            KeyCode::KeyM => {
                                self.state.audio_enabled = !self.state.audio_enabled;
                                let mood = WORLDS[self.state.world_idx].audio_mood;
                                self.audio.set_enabled(self.state.audio_enabled, mood);
                                self.state.toast(if self.state.audio_enabled { "AUDIO · SYMPHONY ON" } else { "AUDIO · MUTED" }, 2.0);
                            }
                            KeyCode::KeyP => self.capture_png(),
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
            WindowEvent::RedrawRequested => {
                self.render_frame();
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
        if !self.state.paused {
            self.state.world_time += dt * self.state.time_scale;
        }
        self.state.warp *= (-dt * 3.8).exp();
        self.state.flash *= (-dt * 5.2).exp();
        self.state.push_fps(fps_now);

        let world = &WORLDS[self.state.world_idx];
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
        let mut pending_compile = None;

        {
            let Some(g) = &mut self.gpu else { return; };
            if g.config.width == 0 || g.config.height == 0 { return; }

            let output = match g.surface.get_current_texture() {
                wgpu::CurrentSurfaceTexture::Success(t) | wgpu::CurrentSurfaceTexture::Suboptimal(t) => t,
                wgpu::CurrentSurfaceTexture::Lost | wgpu::CurrentSurfaceTexture::Outdated => {
                    g.surface.configure(&g.engine.device, &g.config);
                    return;
                }
                _ => return,
            };
            let view = output.texture.create_view(&wgpu::TextureViewDescriptor::default());
            let mut encoder = g.engine.device.create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("hz_frame") });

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
            g.engine.encode_frame(&mut encoder, &view, &fp);
            if self.state.settings.auto_res {
                g.engine.adapt_res(dt * 1000.0, self.state.settings.quality, world.id);
            }

            let e_info = g.engine.info();
            let raw_input = g.egui_state.take_egui_input(&g.window);
            let full_output = g.egui_ctx.run_pass(raw_input, |ctx| {
                if self.state.active_lab != ActiveLab::None {
                    if self.labs.draw_overlay(self.state.active_lab, ctx, &self.audio) {
                        self.state.active_lab = ActiveLab::None;
                    }
                }
                let act = ui::draw_overlays(ctx, &mut self.state, &self.cam, &self.geodesic, &e_info, &self.audio, fps_now);
                pending_switch = act.switch_world;
                pending_preset = act.apply_preset;
                pending_capture = act.capture_png;
                pending_compile = act.compile_shader;
                if act.launch_probe { self.geodesic.launch_volley(&self.cam, world.id, "ring"); self.audio.play_probe_ping(); }
                if act.clear_probes { self.geodesic.clear(); }
                if act.reset_camera { self.cam.snap_to_world(world); }
                if act.reset_res { g.engine.reset_res_scale(); }
                if act.toggle_audio {
                    self.state.audio_enabled = !self.state.audio_enabled;
                    self.audio.set_enabled(self.state.audio_enabled, world.audio_mood);
                }
                if act.audio_dirty {
                    self.audio.set_volume(self.state.settings.volume);
                    self.audio.set_key(&self.state.settings.audio_key);
                }
                if act.settings_dirty { self.state.settings.save(); }
            });
            g.egui_state.handle_platform_output(&g.window, full_output.platform_output);
            let tris = g.egui_ctx.tessellate(full_output.shapes, full_output.pixels_per_point);
            let screen = egui_wgpu::ScreenDescriptor {
                size_in_pixels: [g.config.width, g.config.height],
                pixels_per_point: full_output.pixels_per_point,
            };
            for (id, deltas) in &full_output.textures_delta.set {
                for delta in deltas {
                    g.egui_renderer.update_texture(&g.engine.device, &g.engine.queue, *id, delta);
                }
            }
            let extra_cmds = g.egui_renderer.update_buffers(&g.engine.device, &g.engine.queue, &mut encoder, &tris, &screen);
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
            g.engine.queue.submit(cmds);
            g.engine.queue.present(output);
        }

        if let Some(i) = pending_switch { self.switch_world(i); }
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
            self.state.toast(format!("PRESET · {}", p.name), 2.5);
        }
        if let Some(src) = pending_compile {
            if let Some(g) = &mut self.gpu {
                match g.engine.recompile_world(self.state.world_idx, &src) {
                    Ok(()) => {
                        self.state.shader_error = None;
                        self.state.toast("WGSL COMPILED LIVE", 2.0);
                    }
                    Err(e) => self.state.shader_error = Some(e),
                }
            }
        }
        if pending_capture { self.capture_png(); }
    }
}

fn main() {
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
        run_headless_test(dir, only, spp, res, backend, frames);
        return;
    }

    let event_loop = EventLoop::new().expect("EventLoop::new failed");
    event_loop.set_control_flow(ControlFlow::Poll);
    let mut app = HorizonApp::new();
    event_loop.run_app(&mut app).expect("run_app failed");
}
