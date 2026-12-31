//! Persistent observatory settings & active runtime state (HORIZON // ZERO v2).
use serde::{Deserialize, Serialize};
use std::path::PathBuf;

fn default_true() -> bool { true }
fn default_backend() -> String {
    if cfg!(target_os = "android") { "vulkan".to_string() } else { "dx12".to_string() }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct AppSettings {
    pub world_id: String,
    pub seed: f32,
    pub exposure: f32,
    pub bloom: f32,
    pub chroma: f32,
    pub flare: f32,
    pub sharpness: f32,
    pub grain: f32,
    pub quality: u32,
    pub auto_res: bool,
    pub use_taa: bool,
    #[serde(default = "default_true")]
    pub fxaa: bool,
    #[serde(default = "default_true")]
    pub vsync: bool,
    #[serde(default = "default_backend")]
    pub graphics_backend: String,
    pub show_particles: bool,
    pub volume: f32,
    #[serde(default = "default_true")]
    pub ui_sfx_enabled: bool,
    pub audio_key: String,
    #[serde(default = "default_one")]
    pub zoom_sensitivity: f32,
    #[serde(default = "default_true")]
    pub zoom_to_cursor: bool,
}

fn default_one() -> f32 { 1.0 }

impl Default for AppSettings {
    fn default() -> Self {
        Self {
            world_id: "jwst".to_string(),
            seed: 1.0,
            exposure: 0.96,
            bloom: 0.44,
            chroma: 0.22,
            flare: 0.38,
            sharpness: 0.46,
            grain: 0.24,
            quality: if cfg!(target_os = "android") { 1 } else { 2 },
            auto_res: true,
            use_taa: true,
            fxaa: true,
            vsync: true,
            graphics_backend: default_backend(),
            show_particles: true,
            volume: 0.58,
            ui_sfx_enabled: true,
            audio_key: "dmin".to_string(),
            zoom_sensitivity: 1.0,
            zoom_to_cursor: true,
        }
    }
}

impl AppSettings {
    fn path() -> PathBuf {
        let mut p = crate::platform::settings_dir();
        p.push("horizon_zero_v3_settings.json");
        p
    }

    fn legacy_path() -> PathBuf {
        let mut p = crate::platform::settings_dir();
        p.push("horizon_zero_v2_settings.json");
        p
    }

    pub fn load() -> Self {
        std::fs::read_to_string(Self::path())
            .or_else(|_| std::fs::read_to_string(Self::legacy_path()))
            .ok()
            .and_then(|s| serde_json::from_str(&s).ok())
            .unwrap_or_default()
    }

    pub fn save(&self) {
        if let Ok(json) = serde_json::to_string_pretty(self) {
            let _ = std::fs::write(Self::path(), json);
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ActiveLab {
    None,
    Fluid,
    Slingshot,
    NBody,
    Turing,
    Physarum,
    Sequencer,
    Fractal,
    Boids,
    Life,
    Chaos,
}

impl ActiveLab {
    pub fn label(self) -> &'static str {
        match self {
            Self::None => "NONE",
            Self::Fluid => "FLUID LAB",
            Self::Slingshot => "SLINGSHOT GAME",
            Self::NBody => "3D N-BODY",
            Self::Turing => "TURING LAB",
            Self::Physarum => "PHYSARUM SWARM",
            Self::Sequencer => "SEQUENCER",
            Self::Fractal => "FRACTAL ZOOM",
            Self::Boids => "3D BOIDS",
            Self::Life => "GPU LIFE",
            Self::Chaos => "CHAOS LAB",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PanelTab {
    Controls,
    Worlds,
    Presets,
    Science,
    ShaderStudio,
    Lab,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DockRealm {
    Featured,
    Cosmos,
    Astro,
    Bio,
    Chem,
    All,
}

impl DockRealm {
    pub fn label(self) -> &'static str {
        match self {
            Self::Featured => "FEATURED",
            Self::Cosmos => "COSMOS",
            Self::Astro => "ASTRO · 3D",
            Self::Bio => "BIO · PDB",
            Self::Chem => "CHEM · 3D",
            Self::All => "ALL 33",
        }
    }
}

pub struct AppState {
    pub settings: AppSettings,
    pub world_idx: usize,
    pub dock_realm: DockRealm,
    pub time_scale: f32,
    pub paused: bool,
    pub show_grid: bool,
    pub show_probes: bool,
    pub hud_hidden: bool,
    pub cinema_bars: bool,
    pub director_mode: bool,
    pub pilot_mode: bool,
    pub audio_enabled: bool,
    pub atlas_open: bool,
    pub panel_open: bool,
    pub panel_tab: PanelTab,
    pub active_lab: ActiveLab,
    pub param_a: f32,
    pub param_b: f32,
    pub param_c: f32,
    pub warp: f32,
    pub flash: f32,
    pub sim_time: f32,
    pub world_time: f32,
    pub earth_clock: f32,
    pub ship_clock: f32,
    pub toast_msg: String,
    pub toast_until: f32,
    pub shader_editor_text: String,
    pub shader_error: Option<String>,
    pub fps_history: Vec<f32>,
    pub last_hover_id: Option<u64>,
    pub atlas_search: String,
    pub solar_focus: Option<usize>,
    pub zoom_menu_open: bool,
    pub menu_open: bool,
    pub telemetry_open: bool,
    pub hovered_solar_body: Option<usize>,
    pub inspected_solar_body: Option<usize>,
    pub hovered_part: Option<crate::picker::PartInfo>,
    pub inspected_part: Option<crate::picker::PartInfo>,
    pub inspect_world_card: bool,
    pub home_open: bool,
    pub settings_open: bool,
    pub settings_tab: u8,
    pub home_logo_tex: Option<egui::TextureHandle>,
    pub shaders_done: usize,
    pub shaders_total: usize,
    pub current_world_ready: bool,
    pub warming_label: String,
}

impl AppState {
    pub fn new(world_idx: usize, settings: AppSettings, params: [f32; 3]) -> Self {
        Self {
            settings,
            world_idx,
            dock_realm: DockRealm::Featured,
            time_scale: 1.0,
            paused: false,
            show_grid: false,
            show_probes: false,
            hud_hidden: false,
            cinema_bars: false,
            director_mode: false,
            pilot_mode: false,
            audio_enabled: false,
            atlas_open: false,
            panel_open: false,
            panel_tab: PanelTab::Science,
            active_lab: ActiveLab::None,
            param_a: params[0],
            param_b: params[1],
            param_c: params[2],
            warp: 0.0,
            flash: 0.0,
            sim_time: 0.0,
            world_time: 0.0,
            earth_clock: 0.0,
            ship_clock: 0.0,
            toast_msg: String::new(),
            toast_until: 0.0,
            shader_editor_text: String::new(),
            shader_error: None,
            fps_history: Vec::with_capacity(64),
            last_hover_id: None,
            atlas_search: String::new(),
            solar_focus: None,
            zoom_menu_open: false,
            menu_open: false,
            telemetry_open: false,
            hovered_solar_body: None,
            inspected_solar_body: None,
            hovered_part: None,
            inspected_part: None,
            inspect_world_card: false,
            home_open: true,
            settings_open: false,
            settings_tab: 0,
            home_logo_tex: None,
            shaders_done: 0,
            shaders_total: 33,
            current_world_ready: false,
            warming_label: String::new(),
        }
    }

    pub fn toast(&mut self, msg: impl Into<String>, secs: f32) {
        self.toast_msg = msg.into();
        self.toast_until = self.sim_time + secs;
    }

    pub fn push_fps(&mut self, fps: f32) {
        if self.fps_history.len() >= 64 {
            self.fps_history.remove(0);
        }
        self.fps_history.push(fps);
    }
}
