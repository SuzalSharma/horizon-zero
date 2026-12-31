//! HORIZON // ZERO v3 — Minimal Smoked-Glass Observatory UI
//! Clean, unobstructed 92%+ viewport layout:
//!   - Top-left:  Minimal exhibit pill (`←  ● 34 · SOLAR SYSTEM  COSMOS  →`)
//!   - Top-right: 4 calm pills (`CATALOG`, `ZOOM`, `INFO`, `≡` Menu)
//!   - Bottom-left: Quiet `FPS` pill (click to expand full telemetry + sparkline)
//!   - Bottom-center: Single sleek planet capsule (only inside `SOLAR SYSTEM`)
//!   - On-demand smoked-glass popovers: Zoom & Recenter, Observatory Menu, Science/Controls Drawer,
//!     Click-to-Inspect Fact Card, and Searchable 33-Exhibit Atlas Modal (`Tab`).

use crate::audio::{AudioEngine, UiSound};
use crate::camera::Camera;
use crate::dossier;
use crate::engine::{EngineInfo, WORLD_SHADERS};
use crate::physics::GeodesicSim;
use crate::solar;
use crate::state::{ActiveLab, AppState, DockRealm, PanelTab};
use crate::worlds::{world_index_by_id, PRESETS, WORLDS};
use egui::{Align2, Color32, FontId, Pos2, Rect, RichText, Stroke, Vec2};

pub struct UiActions {
    pub switch_world: Option<usize>,
    pub apply_preset: Option<usize>,
    pub launch_probe: bool,
    pub clear_probes: bool,
    pub toggle_audio: bool,
    pub capture_png: bool,
    pub capture_4k: bool,
    pub compile_shader: Option<String>,
    pub reset_camera: bool,
    pub reset_res: bool,
    pub focus_part: bool,
    pub set_fov: Option<f32>,
    pub settings_dirty: bool,
    pub audio_dirty: bool,
    pub focus_solar_body: Option<usize>,
    pub zoom_step: Option<f32>,
    pub set_dist: Option<f32>,
    pub recenter_origin: bool,
    pub recenter_fit_selection: bool,
    pub frame_moons: bool,
    pub unlock_pan: bool,
    pub level_horizon: bool,
    pub top_down_map: bool,
    pub toggle_auto_orbit: bool,
    pub update_vsync: bool,
    pub reset_settings: bool,
    pub quit_app: bool,
}

impl Default for UiActions {
    fn default() -> Self {
        Self {
            switch_world: None,
            apply_preset: None,
            launch_probe: false,
            clear_probes: false,
            toggle_audio: false,
            capture_png: false,
            capture_4k: false,
            compile_shader: None,
            reset_camera: false,
            reset_res: false,
            focus_part: false,
            set_fov: None,
            settings_dirty: false,
            audio_dirty: false,
            focus_solar_body: None,
            zoom_step: None,
            set_dist: None,
            recenter_origin: false,
            recenter_fit_selection: false,
            frame_moons: false,
            unlock_pan: false,
            level_horizon: false,
            top_down_map: false,
            toggle_auto_orbit: false,
            update_vsync: false,
            reset_settings: false,
            quit_app: false,
        }
    }
}

const TEXT_PRIMARY: Color32 = Color32::from_rgb(241, 245, 249);
const TEXT_SECONDARY: Color32 = Color32::from_rgb(166, 178, 198);
const TEXT_MUTED: Color32 = Color32::from_rgb(116, 128, 148);
const BORDER_SUBTLE: Color32 = Color32::from_rgba_premultiplied(24, 24, 24, 24);
const SURFACE_PILL: Color32 = Color32::from_rgba_premultiplied(8, 11, 17, 196);
const SURFACE_SHEET: Color32 = Color32::from_rgba_premultiplied(9, 13, 20, 232);
const SURFACE_ROW: Color32 = Color32::from_rgba_premultiplied(10, 10, 10, 10);

fn accent_color(rgb: [u8; 3]) -> Color32 {
    Color32::from_rgb(rgb[0], rgb[1], rgb[2])
}

fn bold_font(size: f32) -> FontId {
    FontId::new(size, egui::FontFamily::Name("bold".into()))
}

fn pill_frame() -> egui::Frame {
    egui::Frame::NONE
        .fill(SURFACE_PILL)
        .stroke(Stroke::new(1.0, BORDER_SUBTLE))
        .corner_radius(14.0)
        .inner_margin(egui::Margin::symmetric(6, 4))
}

fn sheet_frame() -> egui::Frame {
    egui::Frame::NONE
        .fill(SURFACE_SHEET)
        .stroke(Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 30)))
        .corner_radius(14.0)
        .inner_margin(14.0)
}

fn realm_color(realm: &str) -> Color32 {
    match realm {
        "ASTRO" => Color32::from_rgb(248, 200, 96),
        "BIO" => Color32::from_rgb(74, 222, 160),
        "CHEM" => Color32::from_rgb(106, 196, 255),
        _ => Color32::from_rgb(248, 174, 108),
    }
}

fn section_hdr(ui: &mut egui::Ui, label: &str) {
    ui.add_space(6.0);
    ui.label(RichText::new(label).font(bold_font(7.8)).color(TEXT_MUTED));
    ui.add_space(2.0);
}

fn quiet_chip(ui: &mut egui::Ui, label: &str, active: bool, accent: Color32) -> egui::Response {
    let fill = if active { accent.gamma_multiply(0.24) } else { SURFACE_ROW };
    let stroke = if active { Stroke::new(1.0, accent.gamma_multiply(0.75)) } else { Stroke::new(0.8, BORDER_SUBTLE) };
    let fg = if active { TEXT_PRIMARY } else { TEXT_SECONDARY };
    ui.add(
        egui::Button::new(RichText::new(label).font(bold_font(8.4)).color(fg))
            .fill(fill)
            .stroke(stroke)
            .corner_radius(7.0),
    )
}

fn nav_pill(ui: &mut egui::Ui, label: &str, active: bool, accent: Color32) -> egui::Response {
    let fill = if active { accent.gamma_multiply(0.22) } else { Color32::TRANSPARENT };
    let stroke = if active { Stroke::new(1.0, accent.gamma_multiply(0.65)) } else { Stroke::NONE };
    let fg = if active { TEXT_PRIMARY } else { TEXT_SECONDARY };
    ui.add(
        egui::Button::new(RichText::new(label).font(bold_font(9.2)).color(fg))
            .fill(fill)
            .stroke(stroke)
            .corner_radius(10.0),
    )
}

fn menu_row(ui: &mut egui::Ui, label: &str, hint: &str, active: bool, accent: Color32) -> bool {
    let w = ui.available_width();
    let (r, resp) = ui.allocate_exact_size(Vec2::new(w, 25.0), egui::Sense::click());
    if ui.is_rect_visible(r) {
        let fill = if active {
            accent.gamma_multiply(0.18)
        } else if resp.hovered() {
            Color32::from_rgba_unmultiplied(255, 255, 255, 16)
        } else {
            Color32::TRANSPARENT
        };
        ui.painter().rect_filled(r, 7.0, fill);
        let fg = if active || resp.hovered() {
            TEXT_PRIMARY
        } else {
            Color32::from_rgb(214, 222, 236)
        };
        ui.painter().text(
            Pos2::new(r.left() + 9.0, r.center().y),
            Align2::LEFT_CENTER,
            label,
            FontId::proportional(10.4),
            fg,
        );
        if !hint.is_empty() {
            ui.painter().text(
                Pos2::new(r.right() - 9.0, r.center().y),
                Align2::RIGHT_CENTER,
                hint,
                FontId::monospace(8.4),
                if active { accent } else { TEXT_MUTED },
            );
        }
    }
    resp.clicked()
}

fn close_right_sheets(state: &mut AppState) {
    state.zoom_menu_open = false;
    state.menu_open = false;
    state.panel_open = false;
    state.settings_open = false;
}

fn ensure_home_logo(ctx: &egui::Context, state: &mut AppState) -> Option<egui::TextureId> {
    if state.home_logo_tex.is_none() {
        const ICON_PNG: &[u8] = include_bytes!("../assets/icon/icon_256.png");
        if let Ok(img) = image::load_from_memory(ICON_PNG) {
            let rgba = img.into_rgba8();
            let size = [rgba.width() as usize, rgba.height() as usize];
            let ci = egui::ColorImage::from_rgba_unmultiplied(size, rgba.as_raw());
            let tex = ctx.load_texture("hz_home_logo", ci, egui::TextureOptions::LINEAR);
            state.home_logo_tex = Some(tex);
        }
    }
    state.home_logo_tex.as_ref().map(|t| t.id())
}

fn draw_orbital_spinner(painter: &egui::Painter, center: Pos2, radius: f32, elapsed: f32) {
    let segs = 28usize;
    // Amber outer arc
    let a0 = elapsed * 2.2;
    let span = 2.1_f32;
    let mut prev = None;
    for i in 0..=segs {
        let f = i as f32 / segs as f32;
        let ang = a0 + f * span;
        let pt = Pos2::new(center.x + ang.cos() * radius, center.y + ang.sin() * radius);
        if let Some(p0) = prev {
            painter.line_segment([p0, pt], Stroke::new(2.2, Color32::from_rgba_unmultiplied(248, 186, 100, (f * 235.0) as u8)));
        }
        prev = Some(pt);
    }
    // Cyan counter-rotating inner arc
    let b0 = -elapsed * 3.1 + 1.4;
    let r2 = radius - 7.5;
    let mut prev2 = None;
    for i in 0..=segs {
        let f = i as f32 / segs as f32;
        let ang = b0 + f * 1.65;
        let pt = Pos2::new(center.x + ang.cos() * r2, center.y + ang.sin() * r2);
        if let Some(p0) = prev2 {
            painter.line_segment([p0, pt], Stroke::new(1.5, Color32::from_rgba_unmultiplied(88, 232, 255, (f * 210.0) as u8)));
        }
        prev2 = Some(pt);
    }
}

pub fn draw_loading_screen(ctx: &egui::Context, state: &mut AppState, status: &str, elapsed: f32) {
    let rect = ctx.content_rect();
    let logo_id = ensure_home_logo(ctx, state);
    egui::Area::new(egui::Id::unique("hz_splash_bg"))
        .fixed_pos(rect.min)
        .order(egui::Order::Background)
        .show(ctx, |ui| {
            let (full, _) = ui.allocate_exact_size(rect.size(), egui::Sense::hover());
            let p = ui.painter();
            p.rect_filled(full, 0.0, Color32::from_rgb(5, 8, 17));
            let c = full.center();
            p.circle_filled(c, 240.0, Color32::from_rgba_unmultiplied(248, 180, 84, 10));
            p.circle_filled(c, 150.0, Color32::from_rgba_unmultiplied(88, 224, 255, 9));
        });

    egui::Area::new(egui::Id::unique("hz_splash_card"))
        .anchor(Align2::CENTER_CENTER, [0.0, -8.0])
        .order(egui::Order::Foreground)
        .show(ctx, |ui| {
            ui.set_width(380.0);
            ui.vertical_centered(|ui| {
                let (lr, _) = ui.allocate_exact_size(Vec2::new(132.0, 132.0), egui::Sense::hover());
                let lp = ui.painter();
                draw_orbital_spinner(lp, lr.center(), 62.0, elapsed);
                if let Some(tid) = logo_id {
                    let img_r = Rect::from_center_size(lr.center(), Vec2::new(84.0, 84.0));
                    lp.image(tid, img_r, Rect::from_min_max(Pos2::ZERO, Pos2::new(1.0, 1.0)), Color32::WHITE);
                }
                ui.add_space(16.0);
                ui.label(RichText::new("HORIZON  //  ZERO").font(bold_font(22.0)).color(TEXT_PRIMARY));
                ui.add_space(4.0);
                ui.label(RichText::new("v3.0  ·  OBSERVATORY").font(bold_font(8.2)).color(Color32::from_rgb(252, 206, 134)));
                ui.add_space(18.0);
                // Animated shimmer bar (indeterminate during initial GPU/texture startup)
                let (br, _) = ui.allocate_exact_size(Vec2::new(240.0, 4.0), egui::Sense::hover());
                let bp = ui.painter();
                bp.rect_filled(br, 2.0, Color32::from_rgba_unmultiplied(255, 255, 255, 22));
                let phase = (elapsed * 0.72).fract();
                let seg_w = br.width() * 0.36;
                let sx = br.left() - seg_w + phase * (br.width() + seg_w);
                let fill_r = Rect::from_min_max(
                    Pos2::new(sx.max(br.left()), br.top()),
                    Pos2::new((sx + seg_w).min(br.right()), br.bottom()),
                );
                if fill_r.width() > 1.0 {
                    bp.rect_filled(fill_r, 2.0, Color32::from_rgb(248, 186, 100));
                }
                ui.add_space(10.0);
                ui.label(RichText::new(status).font(FontId::monospace(9.0)).color(TEXT_SECONDARY));
                ui.add_space(2.0);
                let api_lbl = if cfg!(target_os = "android") { "Vulkan" } else { "DX12" };
                ui.label(RichText::new(format!("{elapsed:.1}s  ·  Initializing {api_lbl} pipeline")).font(FontId::monospace(7.8)).color(TEXT_MUTED));
            });
        });
}

fn draw_compiling_overlay(ctx: &egui::Context, world_name: &str, done: usize, total: usize, elapsed: f32) {
    let rect = ctx.content_rect();
    egui::Area::new(egui::Id::unique("hz_compile_overlay"))
        .fixed_pos(rect.center() - Vec2::new(145.0, 68.0))
        .order(egui::Order::Middle)
        .show(ctx, |ui| {
            sheet_frame().inner_margin(18.0).show(ui, |ui| {
                ui.set_width(254.0);
                ui.vertical_centered(|ui| {
                    let (sr, _) = ui.allocate_exact_size(Vec2::new(60.0, 60.0), egui::Sense::hover());
                    draw_orbital_spinner(ui.painter(), sr.center(), 26.0, elapsed);
                    ui.add_space(8.0);
                    ui.label(RichText::new(format!("PREPARING  {world_name}")).font(bold_font(9.8)).color(TEXT_PRIMARY));
                    ui.label(RichText::new(format!("Warming shaders  {done}/{total}  ·  fast lane active")).size(8.4).color(TEXT_MUTED));
                });
            });
        });
}

fn draw_home_screen(
    ctx: &egui::Context,
    state: &mut AppState,
    rect: Rect,
    acc: Color32,
    audio: &AudioEngine,
    act: &mut UiActions,
) {
    let logo_id = ensure_home_logo(ctx, state);
    let world = &WORLDS[state.world_idx];

    // Subtle full-screen obsidian vignette scrim letting the live 3D GPU world shine through
    egui::Area::new(egui::Id::unique("hz_home_scrim"))
        .fixed_pos(rect.min)
        .order(egui::Order::Background)
        .show(ctx, |ui| {
            let (full, _) = ui.allocate_exact_size(rect.size(), egui::Sense::hover());
            let p = ui.painter();
            p.rect_filled(full, 0.0, Color32::from_rgba_unmultiplied(4, 7, 14, 152));
            let c = full.center();
            let max_r = full.width().max(full.height()) * 0.56;
            for (rf, a) in [(1.00, 38u8), (0.78, 22u8), (0.58, 12u8)] {
                p.circle_stroke(c, max_r * rf, Stroke::new(max_r * 0.24, Color32::from_rgba_unmultiplied(3, 5, 11, a)));
            }
            // Top & bottom cinematic fade bands
            let band_h = full.height() * 0.24;
            p.rect_filled(Rect::from_min_size(full.min, Vec2::new(full.width(), band_h)), 0.0, Color32::from_rgba_unmultiplied(2, 4, 10, 62));
            p.rect_filled(Rect::from_min_size(Pos2::new(full.left(), full.bottom() - band_h), Vec2::new(full.width(), band_h)), 0.0, Color32::from_rgba_unmultiplied(2, 4, 10, 96));
        });

    if state.atlas_open || state.settings_open {
        return;
    }

    // Center Hero Block
    let content_w = (rect.width() - 80.0).clamp(540.0, 900.0);
    egui::Area::new(egui::Id::unique("hz_home_hero"))
        .anchor(Align2::CENTER_CENTER, [0.0, -18.0])
        .order(egui::Order::Middle)
        .show(ctx, |ui| {
            ui.set_width(content_w);
            ui.vertical_centered(|ui| {
                // Glowing Logo Emblem
                let (lr, _) = ui.allocate_exact_size(Vec2::new(96.0, 96.0), egui::Sense::hover());
                let lp = ui.painter();
                lp.circle_filled(lr.center(), 64.0, Color32::from_rgba_unmultiplied(248, 180, 84, 18));
                lp.circle_filled(lr.center(), 50.0, Color32::from_rgba_unmultiplied(88, 224, 255, 14));
                if let Some(tid) = logo_id {
                    lp.image(tid, lr, Rect::from_min_max(Pos2::ZERO, Pos2::new(1.0, 1.0)), Color32::WHITE);
                }

                ui.add_space(14.0);
                ui.label(RichText::new("HORIZON  //  ZERO").font(bold_font(28.0)).color(TEXT_PRIMARY));
                ui.add_space(6.0);
                egui::Frame::NONE
                    .fill(Color32::from_rgba_unmultiplied(248, 186, 100, 22))
                    .stroke(Stroke::new(0.9, Color32::from_rgba_unmultiplied(248, 186, 100, 88)))
                    .corner_radius(10.0)
                    .inner_margin(egui::Margin::symmetric(10, 3))
                    .show(ui, |ui| {
                        ui.label(RichText::new("v3.0   ·   COSMIC & SCIENCE OBSERVATORY").font(bold_font(8.4)).color(Color32::from_rgb(252, 206, 134)));
                    });
                ui.add_space(10.0);
                ui.label(
                    RichText::new("33 real-time relativistic worlds, spacecraft, proteins & molecules on DX12")
                        .size(11.6)
                        .color(TEXT_SECONDARY),
                );

                ui.add_space(24.0);
                // Primary + Secondary CTA row
                ui.horizontal(|ui| {
                    let total_btn_w = 372.0;
                    let pad = ((ui.available_width() - total_btn_w) * 0.5).max(0.0);
                    ui.add_space(pad);
                    let enter_lbl = format!("▶   ENTER  ·  {}", world.name);
                    let enter_btn = ui.add(
                        egui::Button::new(RichText::new(enter_lbl).font(bold_font(10.8)).color(Color32::from_rgb(9, 13, 22)))
                            .fill(Color32::from_rgb(248, 186, 100))
                            .stroke(Stroke::new(1.0, Color32::from_rgb(255, 224, 168)))
                            .corner_radius(12.0)
                            .min_size(Vec2::new(212.0, 38.0)),
                    );
                    if enter_btn.clicked() {
                        state.home_open = false;
                        audio.play_ui(UiSound::WorldSwitch, 0.0);
                    }
                    ui.add_space(10.0);
                    let cat_btn = ui.add(
                        egui::Button::new(RichText::new("BROWSE CATALOG  (33)").font(bold_font(10.0)).color(TEXT_PRIMARY))
                            .fill(SURFACE_SHEET)
                            .stroke(Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 42)))
                            .corner_radius(12.0)
                            .min_size(Vec2::new(150.0, 38.0)),
                    );
                    if cat_btn.clicked() {
                        state.atlas_open = true;
                        audio.play_ui(UiSound::DrawerOpen, 0.0);
                    }
                });

                ui.add_space(28.0);
                // 5 Smoked-Glass Realm Showcase Cards
                let cards: &[(&str, &str, &str, &str, [u8; 3])] = &[
                    ("COSMOS", "23 EXHIBITS", "Black holes, pulsars & nebulae", "gargantua", [248, 174, 108]),
                    ("SOLAR SYSTEM", "55 BODIES", "Sun, 8 planets & 46 moons", "solar_system", [250, 206, 98]),
                    ("ASTRO · 3D", "2 MESHES", "James Webb & Endurance", "jwst", [122, 196, 255]),
                    ("BIO · PDB", "3 PROTEINS", "GFP, B-DNA & Hemoglobin", "dna", [74, 222, 160]),
                    ("CHEM · 3D", "4 MOLECULES", "ATP, C60, Caffeine & Dopamine", "caffeine", [106, 196, 255]),
                ];
                let gap = 10.0;
                let cw = ((content_w - gap * 4.0) / 5.0).clamp(100.0, 172.0);
                ui.horizontal(|ui| {
                    ui.spacing_mut().item_spacing.x = gap;
                    for &(title, meta, desc, target_id, rgb) in cards {
                        let ccol = Color32::from_rgb(rgb[0], rgb[1], rgb[2]);
                        let (cr, resp) = ui.allocate_exact_size(Vec2::new(cw, 84.0), egui::Sense::click());
                        let fill = if resp.hovered() {
                            Color32::from_rgba_unmultiplied(18, 25, 38, 232)
                        } else {
                            SURFACE_PILL
                        };
                        let stroke = if resp.hovered() {
                            Stroke::new(1.1, ccol.gamma_multiply(0.85))
                        } else {
                            Stroke::new(1.0, BORDER_SUBTLE)
                        };
                        let p = ui.painter();
                        p.rect_filled(cr, 12.0, fill);
                        p.rect_stroke(cr, 12.0, stroke, egui::StrokeKind::Inside);
                        p.circle_filled(Pos2::new(cr.left() + 14.0, cr.top() + 18.0), 3.6, ccol);
                        p.text(Pos2::new(cr.left() + 24.0, cr.top() + 18.0), Align2::LEFT_CENTER, title, bold_font(8.8), TEXT_PRIMARY);
                        p.text(Pos2::new(cr.left() + 12.0, cr.top() + 36.0), Align2::LEFT_CENTER, meta, FontId::monospace(7.6), ccol);
                        let g = p.layout(desc.to_string(), FontId::proportional(9.0), TEXT_SECONDARY, cw - 24.0);
                        p.galley(Pos2::new(cr.left() + 12.0, cr.top() + 48.0), g, TEXT_SECONDARY);
                        if resp.clicked() {
                            act.switch_world = Some(world_index_by_id(target_id));
                            state.home_open = false;
                        }
                    }
                });
            });
        });

    // Quiet Bottom Bar
    egui::Area::new(egui::Id::unique("hz_home_footer"))
        .anchor(Align2::CENTER_BOTTOM, [0.0, -18.0])
        .order(egui::Order::Middle)
        .show(ctx, |ui| {
            ui.vertical_centered(|ui| {
                pill_frame().inner_margin(egui::Margin::symmetric(8, 4)).show(ui, |ui| {
                    ui.spacing_mut().item_spacing.x = 6.0;
                    ui.horizontal(|ui| {
                        let aud_lbl = if state.audio_enabled { "AUDIO: ON" } else { "AUDIO: OFF" };
                        if nav_pill(ui, aud_lbl, state.audio_enabled, acc).clicked() {
                            act.toggle_audio = true;
                        }
                        if nav_pill(ui, "CATALOG", false, acc).clicked() {
                            state.atlas_open = true;
                            audio.play_ui(UiSound::DrawerOpen, 0.0);
                        }
                        if nav_pill(ui, "SETTINGS", false, acc).clicked() {
                            state.settings_open = true;
                            if state.settings_tab == 5 { state.settings_tab = 0; }
                            audio.play_ui(UiSound::DrawerOpen, 0.0);
                        }
                        if nav_pill(ui, "CREDITS", false, acc).clicked() {
                            state.settings_open = true;
                            state.settings_tab = 5;
                            audio.play_ui(UiSound::DrawerOpen, 0.0);
                        }
                        if nav_pill(ui, "QUIT", false, Color32::from_rgb(248, 113, 113)).clicked() {
                            act.quit_app = true;
                        }
                    });
                });
                ui.add_space(6.0);
                ui.label(
                    RichText::new(if cfg!(target_os = "android") {
                        "Pure Rust wgpu Vulkan  ·  Drag to orbit · Pinch to zoom · Tap to inspect  ·  Solar System Scope (CC BY 4.0) · NASA · RCSB PDB · PubChem · arXiv"
                    } else {
                        "Pure Rust wgpu DX12  ·  Enter / Space to start  ·  Solar System Scope (CC BY 4.0) · NASA · RCSB PDB · PubChem · arXiv"
                    })
                        .size(8.2)
                        .color(TEXT_MUTED),
                );
            });
        });

    if state.shaders_done < state.shaders_total {
        egui::Area::new(egui::Id::unique("hz_home_warming"))
            .anchor(Align2::RIGHT_BOTTOM, [-16.0, -16.0])
            .order(egui::Order::Middle)
            .show(ctx, |ui| {
                pill_frame().inner_margin(egui::Margin::symmetric(10, 4)).show(ui, |ui| {
                    ui.label(
                        RichText::new(format!("Warming shaders  {}/{}", state.shaders_done, state.shaders_total))
                            .font(FontId::monospace(8.2))
                            .color(TEXT_SECONDARY),
                    );
                });
            });
    }
}

fn settings_toggle(ui: &mut egui::Ui, label: &str, desc: &str, val: &mut bool, accent: Color32) -> bool {
    let mut changed = false;
    let total_w = ui.available_width();
    let text_w = (total_w - 60.0).max(160.0);
    ui.horizontal(|ui| {
        ui.allocate_ui_with_layout(
            Vec2::new(text_w, 0.0),
            egui::Layout::top_down(egui::Align::Min),
            |ui| {
                ui.set_max_width(text_w);
                ui.spacing_mut().item_spacing.y = 1.5;
                ui.add(egui::Label::new(RichText::new(label).size(10.6).color(TEXT_PRIMARY)).wrap());
                if !desc.is_empty() {
                    ui.add(egui::Label::new(RichText::new(desc).size(8.4).color(TEXT_MUTED)).wrap());
                }
            },
        );
        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
            let lbl = if *val { "ON" } else { "OFF" };
            let fill = if *val { accent.gamma_multiply(0.24) } else { SURFACE_ROW };
            let stroke = if *val {
                Stroke::new(1.0, accent.gamma_multiply(0.75))
            } else {
                Stroke::new(0.8, BORDER_SUBTLE)
            };
            let fg = if *val { TEXT_PRIMARY } else { TEXT_SECONDARY };
            if ui.add(
                egui::Button::new(RichText::new(lbl).font(bold_font(8.4)).color(fg))
                    .min_size(Vec2::new(44.0, 22.0))
                    .fill(fill)
                    .stroke(stroke)
                    .corner_radius(7.0),
            ).clicked() {
                *val = !*val;
                changed = true;
            }
        });
    });
    ui.add_space(6.0);
    changed
}

fn draw_settings_screen(
    ctx: &egui::Context,
    state: &mut AppState,
    info: &EngineInfo,
    audio: &AudioEngine,
    rect: Rect,
    acc: Color32,
    act: &mut UiActions,
) {
    // Clickable dimmed backdrop
    egui::Area::new(egui::Id::unique("hz_settings_backdrop"))
        .fixed_pos(rect.min)
        .order(egui::Order::Middle)
        .show(ctx, |ui| {
            let (bg, resp) = ui.allocate_exact_size(rect.size(), egui::Sense::click());
            ui.painter().rect_filled(bg, 0.0, Color32::from_rgba_unmultiplied(4, 6, 12, 165));
            if resp.clicked() {
                state.settings_open = false;
                audio.play_ui(UiSound::DrawerClose, 0.0);
            }
        });

    let modal_w = (rect.width() - 96.0).clamp(560.0, 740.0);
    let modal_h = (rect.height() - 120.0).clamp(380.0, 500.0);
    let pane_w = (modal_w - 178.0).max(340.0);
    egui::Window::new("OBSERVATORY SETTINGS")
        .title_bar(false)
        .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
        .collapsible(false)
        .resizable(false)
        .fixed_size(Vec2::new(modal_w, modal_h))
        .order(egui::Order::Foreground)
        .frame(sheet_frame().inner_margin(18.0))
        .show(ctx, |ui| {
            ui.set_min_width(modal_w);
            ui.set_max_width(modal_w);
            ui.horizontal(|ui| {
                let hdr = if state.settings_tab == 5 { "CREDITS" } else { "SETTINGS" };
                ui.label(RichText::new(hdr).font(bold_font(13.0)).color(TEXT_PRIMARY));
                ui.label(RichText::new("HORIZON // ZERO v3.0").font(bold_font(8.2)).color(TEXT_MUTED));
                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                    if ui.add(egui::Button::new(RichText::new("ESC").font(bold_font(8.0)).color(TEXT_MUTED)).fill(SURFACE_ROW).stroke(Stroke::NONE).corner_radius(6.0)).clicked() {
                        state.settings_open = false;
                        audio.play_ui(UiSound::DrawerClose, 0.0);
                    }
                });
            });
            ui.add_space(6.0);
            ui.separator();
            ui.add_space(6.0);

            ui.horizontal_top(|ui| {
                // Left Sidebar Tabs
                ui.allocate_ui_with_layout(Vec2::new(138.0, modal_h - 60.0), egui::Layout::top_down(egui::Align::Min), |ui| {
                    ui.spacing_mut().item_spacing.y = 4.0;
                    for (idx, lbl, hint) in [
                        (0u8, "Graphics", "API"),
                        (1u8, "Optics", "AgX"),
                        (2u8, "Audio", "SFX"),
                        (3u8, "Controls", "CAM"),
                        (4u8, "System", "GPU"),
                        (5u8, "Credits", "ACK"),
                    ] {
                        if menu_row(ui, lbl, hint, state.settings_tab == idx, acc) {
                            state.settings_tab = idx;
                            audio.play_ui(UiSound::Tab, -0.2);
                        }
                    }
                });

                let (sep, _) = ui.allocate_exact_size(Vec2::new(1.0, modal_h - 60.0), egui::Sense::hover());
                ui.painter().rect_filled(sep, 0.5, BORDER_SUBTLE);
                ui.add_space(12.0);

                // Right Category Pane (explicit vertical layout so rows never stack horizontally)
                ui.allocate_ui_with_layout(
                    Vec2::new(pane_w, modal_h - 56.0),
                    egui::Layout::top_down(egui::Align::Min),
                    |ui| {
                        ui.set_max_width(pane_w);
                        egui::ScrollArea::vertical()
                            .id_salt("hz_settings_scroll")
                            .auto_shrink([false, false])
                            .max_height(modal_h - 56.0)
                            .show(ui, |ui| {
                                ui.set_min_width(pane_w - 14.0);
                                ui.set_max_width(pane_w - 14.0);
                                match state.settings_tab {
                            0 => {
                                section_hdr(ui, "GRAPHICS API  (APPLIES ON RESTART)");
                                ui.horizontal(|ui| {
                                    let bk_opts: &[(&str, &str)] = if cfg!(target_os = "android") {
                                        &[("vulkan", "Vulkan"), ("gl", "OpenGL ES"), ("auto", "Auto")]
                                    } else {
                                        &[("dx12", "DirectX 12"), ("vulkan", "Vulkan"), ("auto", "Auto")]
                                    };
                                    for &(key, lbl) in bk_opts {
                                        if quiet_chip(ui, lbl, state.settings.graphics_backend == key, acc).clicked() {
                                            state.settings.graphics_backend = key.to_string();
                                            act.settings_dirty = true;
                                            state.toast(format!("API set to {lbl} — restart app to switch"), 2.8);
                                            audio.play_ui(UiSound::Confirm, 0.1);
                                        }
                                    }
                                });
                                ui.add(egui::Label::new(RichText::new(format!(
                                    "Active: {}  ·  {}  ·  {}",
                                    info.backend, info.gpu_profile, info.adapter_name
                                )).font(FontId::monospace(8.2)).color(TEXT_MUTED)).wrap());
                                ui.add(egui::Label::new(RichText::new(
                                    "Supported: Intel iGPU / Arc · AMD Radeon iGPU / RX · NVIDIA GeForce / RTX · Qualcomm Adreno · WARP fallback"
                                ).size(8.0).color(TEXT_MUTED)).wrap());
                                ui.add_space(8.0);

                                section_hdr(ui, &format!("RENDER QUALITY  ({}×{} · {:.0}%)", info.render_w, info.render_h, info.res_scale * 100.0));
                                ui.horizontal(|ui| {
                                    for (q, lbl) in [(0, "Fast"), (1, "Medium"), (2, "High"), (3, "Ultra 4K")] {
                                        if quiet_chip(ui, lbl, state.settings.quality == q, acc).clicked() {
                                            state.settings.quality = q;
                                            act.reset_res = true;
                                            act.settings_dirty = true;
                                            audio.play_ui(UiSound::Tab, 0.1);
                                        }
                                    }
                                });
                                ui.add_space(8.0);

                                section_hdr(ui, "ANTI-ALIASING & DISPLAY");
                                if settings_toggle(ui, "FXAA Edge Smoothing", "Fast screen-space anti-aliasing on planetary limbs & rings", &mut state.settings.fxaa, acc) {
                                    act.settings_dirty = true;
                                }
                                if settings_toggle(ui, "TAA / Accumulation", "Temporal smoothing & path-tracer progressive convergence", &mut state.settings.use_taa, acc) {
                                    act.settings_dirty = true;
                                }
                                if settings_toggle(ui, "VSync", "Sync frame presentation to monitor refresh rate", &mut state.settings.vsync, acc) {
                                    act.update_vsync = true;
                                    act.settings_dirty = true;
                                }
                                if settings_toggle(ui, "Auto-Resolution Scaling", "Dynamically adapts internal scale to keep smooth FPS", &mut state.settings.auto_res, acc) {
                                    act.settings_dirty = true;
                                }
                                if settings_toggle(ui, "Stardust Motes", "Subtle GPU-instanced volumetric background particles", &mut state.settings.show_particles, acc) {
                                    act.settings_dirty = true;
                                }
                                settings_toggle(ui, "2.39:1 Cinema Scope Bars", "Anamorphic letterbox framing", &mut state.cinema_bars, acc);
                            }
                            1 => {
                                section_hdr(ui, "AgX CINEMA POST-PROCESSING");
                                if ui.add(egui::Slider::new(&mut state.settings.exposure, 0.4..=1.8).text("Exposure")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.bloom, 0.0..=1.2).text("Dual-Kawase Bloom")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.chroma, 0.0..=1.2).text("Chromatic Aberration")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.flare, 0.0..=1.4).text("Anamorphic Lens Flare")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.sharpness, 0.0..=1.0).text("CAS Sharpness")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.grain, 0.0..=1.0).text("Film Grain")).changed() { act.settings_dirty = true; }
                                ui.add_space(8.0);
                                if quiet_chip(ui, "Reset Optics to Default", false, acc).clicked() {
                                    let d = crate::state::AppSettings::default();
                                    state.settings.exposure = d.exposure;
                                    state.settings.bloom = d.bloom;
                                    state.settings.chroma = d.chroma;
                                    state.settings.flare = d.flare;
                                    state.settings.sharpness = d.sharpness;
                                    state.settings.grain = d.grain;
                                    act.settings_dirty = true;
                                    audio.play_ui(UiSound::Confirm, 0.0);
                                }
                            }
                            2 => {
                                section_hdr(ui, "SYNTHESIZER & HAPTICS");
                                let mut amb = state.audio_enabled;
                                if settings_toggle(ui, "Ambient Space Synth (M)", "Procedural evolving chord pads, nebula bed & Freeverb", &mut amb, acc) {
                                    act.toggle_audio = true;
                                }
                                if settings_toggle(ui, "UI Glass Haptics", "Subtle tactile hover, tab, toggle & shutter sounds", &mut state.settings.ui_sfx_enabled, acc) {
                                    act.audio_dirty = true;
                                    act.settings_dirty = true;
                                }
                                ui.add_space(4.0);
                                if ui.add(egui::Slider::new(&mut state.settings.volume, 0.0..=1.0).text("Master Volume")).changed() {
                                    act.audio_dirty = true;
                                    act.settings_dirty = true;
                                }
                                section_hdr(ui, "HARMONIC SCALE");
                                ui.horizontal(|ui| {
                                    for (k, lbl) in [("dmin", "D Minor"), ("clyd", "C Lydian"), ("aaeo", "A Aeolian"), ("fshm", "F# Minor")] {
                                        if quiet_chip(ui, lbl, state.settings.audio_key == k, acc).clicked() {
                                            state.settings.audio_key = k.to_string();
                                            act.audio_dirty = true;
                                            act.settings_dirty = true;
                                            audio.play_ui(UiSound::Tab, 0.1);
                                        }
                                    }
                                });
                            }
                            3 => {
                                section_hdr(ui, "CAMERA & NAVIGATION");
                                if ui.add(egui::Slider::new(&mut state.settings.zoom_sensitivity, 0.25..=3.0).text("Wheel Zoom Speed")).changed() {
                                    act.settings_dirty = true;
                                }
                                if settings_toggle(ui, "Zoom Toward Cursor", "Steers camera zoom toward the pointer position", &mut state.settings.zoom_to_cursor, acc) {
                                    act.settings_dirty = true;
                                }
                                settings_toggle(ui, "Pilot Cockpit HUD (V)", "Shows relativistic τ/t clock drift & reticle", &mut state.pilot_mode, acc);
                                settings_toggle(ui, "Geodesic Test Probes (F)", "Opt-in RK4 orbital probe trails (off by default)", &mut state.show_probes, acc);

                                section_hdr(ui, "KEYBOARD SHORTCUTS");
                                egui::Grid::new("sc_grid_v3").num_columns(2).spacing([18.0, 3.0]).show(ui, |ui| {
                                    for (k, d) in [
                                        ("Tab", "Browse all 33 exhibits"),
                                        ("0–8", "Jump to Sun / Planets (Solar System)"),
                                        ("Home / End", "Recenter origin / fit target"),
                                        ("T / R", "Top-down map / reset camera"),
                                        ("Space", "Pause / resume simulation"),
                                        ("M / H / I", "Audio / hide HUD / dossier"),
                                        ("P", "Save PNG screenshot"),
                                        ("Esc", "Close active menu / exit"),
                                    ] {
                                        ui.label(RichText::new(k).font(FontId::monospace(8.8)).color(acc));
                                        ui.label(RichText::new(d).size(9.2).color(TEXT_SECONDARY));
                                        ui.end_row();
                                    }
                                });
                            }
                            4 => {
                                section_hdr(ui, "RUNTIME DIAGNOSTICS");
                                ui.label(RichText::new(format!(
                                    "Version:     HORIZON // ZERO v3.0.1\nBackend:     {} (configured: {})\nGPU Profile: {}\nGPU Adapter: {}\nExhibits:    {} / {} compiled\nMeshes:      {} loaded\nVRAM Maps:   {:.1} MB (4K mipmapped)\nResolution:  {}×{} ({:.0}%)",
                                    info.backend,
                                    state.settings.graphics_backend.to_uppercase(),
                                    info.gpu_profile,
                                    info.adapter_name,
                                    info.compiled_count,
                                    WORLDS.len(),
                                    info.loaded_meshes,
                                    info.tex_vram_mb,
                                    info.render_w,
                                    info.render_h,
                                    info.res_scale * 100.0
                                )).font(FontId::monospace(9.0)).color(TEXT_SECONDARY));
                                ui.add_space(10.0);
                                if quiet_chip(ui, "Restore Default Settings", false, Color32::from_rgb(248, 113, 113)).clicked() {
                                    act.reset_settings = true;
                                    audio.play_ui(UiSound::Confirm, 0.0);
                                }
                            }
                            _ => {
                                section_hdr(ui, "CREATOR & DIRECTION");
                                ui.add(egui::Label::new(RichText::new("SuzalSharma  ·  HORIZON // ZERO v3.0").font(bold_font(11.6)).color(TEXT_PRIMARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("Cosmic, spacecraft, structural-biology & chemistry observatory.").size(9.2).color(TEXT_SECONDARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("github.com/SuzalSharma/horizon-zero").font(FontId::monospace(8.6)).color(acc)).wrap());

                                section_hdr(ui, "ENGINE & PIPELINE");
                                ui.add(egui::Label::new(RichText::new(
                                    "Built in pure Rust with wgpu 30 (DirectX 12 / Vulkan), winit 0.30, egui 0.38, cpal, image, and serde. Includes custom WGSL raytracing, symplectic Velocity Verlet general relativity, AgX Punchy tone mapping, FXAA + CAS, Dual-Kawase bloom, procedural analog synth & Freeverb stereo reverb."
                                ).size(9.0).color(TEXT_SECONDARY)).wrap());
                                ui.add(egui::Label::new(RichText::new(
                                    "3D spacecraft, protein & molecule meshes authored with Blender 5.3.1 (.hzmesh PBR pipeline). Windows installer packaged with Inno Setup 6."
                                ).size(9.0).color(TEXT_MUTED)).wrap());

                                section_hdr(ui, "PLANETARY & COSMIC TEXTURES (CC BY 4.0)");
                                ui.add(egui::Label::new(RichText::new("Solar System Scope (based on NASA imagery & elevation data, mirrored via Wikimedia Commons Category:Solar_System_Scope)").size(9.0).color(TEXT_PRIMARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://www.solarsystemscope.com/textures/").font(FontId::monospace(8.0)).color(acc)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://creativecommons.org/licenses/by/4.0/").font(FontId::monospace(8.0)).color(TEXT_MUTED)).wrap());

                                section_hdr(ui, "SCIENTIFIC SOURCES & DATA");
                                ui.add(egui::Label::new(RichText::new("RCSB Protein Data Bank (PDB) — 1EMA (GFP), 1BNA (B-DNA), 4HHB (Hemoglobin)").size(9.0).color(TEXT_PRIMARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://www.rcsb.org/pages/usage-policy").font(FontId::monospace(8.0)).color(acc)).wrap());
                                ui.add_space(4.0);
                                ui.add(egui::Label::new(RichText::new("PubChem (NCBI) — CID 5957 (ATP), 2519 (Caffeine), 681 (Dopamine), 123591 (C60)").size(9.0).color(TEXT_PRIMARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://pubchem.ncbi.nlm.nih.gov/docs/citation-guidelines").font(FontId::monospace(8.0)).color(acc)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://pubchem.ncbi.nlm.nih.gov/docs/pug-rest").font(FontId::monospace(8.0)).color(TEXT_MUTED)).wrap());
                                ui.add_space(4.0);
                                ui.add(egui::Label::new(RichText::new("arXiv Preprints (7 literature records surfaced in-app)").size(9.0).color(TEXT_PRIMARY)).wrap());
                                ui.add(egui::Label::new(RichText::new("https://info.arxiv.org/help/api/index.html").font(FontId::monospace(8.0)).color(acc)).wrap());
                                for url in [
                                    "https://arxiv.org/pdf/2102.02592v2",
                                    "https://arxiv.org/pdf/2405.04749v1",
                                    "https://arxiv.org/pdf/2612.36652v1",
                                    "https://arxiv.org/pdf/2612.27221v2",
                                    "https://arxiv.org/pdf/2512.09637v1",
                                    "https://arxiv.org/pdf/2612.31951v1",
                                    "https://arxiv.org/pdf/2605.30020v1",
                                ] {
                                    ui.add(egui::Label::new(RichText::new(url).font(FontId::monospace(7.8)).color(TEXT_MUTED)).wrap());
                                }

                                section_hdr(ui, "OPEN-SOURCE TOOLS & LIBRARIES");
                                for src_line in [
                                    "wgpu (DX12 / Vulkan)  ·  https://wgpu.rs",
                                    "egui UI  ·  https://github.com/emilk/egui",
                                    "winit  ·  https://github.com/rust-windowing/winit",
                                    "cpal Audio  ·  https://github.com/RustAudio/cpal",
                                    "Blender 5.3.1  ·  https://www.blender.org",
                                    "Inno Setup 6  ·  https://jrsoftware.org/isinfo.php",
                                ] {
                                    ui.add(egui::Label::new(RichText::new(src_line).font(FontId::monospace(8.0)).color(TEXT_SECONDARY)).wrap());
                                }
                                ui.add_space(6.0);
                                ui.add(egui::Label::new(RichText::new("Full notices: .licenses/ and assets/textures/ATTRIBUTION.md").size(8.2).color(TEXT_MUTED)).wrap());
                                ui.add_space(8.0);
                                ui.add(egui::Label::new(RichText::new("© 2026 SuzalSharma").font(bold_font(8.4)).color(TEXT_MUTED)).wrap());
                            }
                        }
                            });
                    },
                );
            });
        });
}

pub fn draw_overlays(
    ctx: &egui::Context,
    state: &mut AppState,
    cam: &Camera,
    geodesic: &GeodesicSim,
    info: &EngineInfo,
    audio: &AudioEngine,
    fps: f32,
) -> UiActions {
    let mut act = UiActions::default();
    let world = &WORLDS[state.world_idx];
    let acc = accent_color(world.accent);
    let rcol = realm_color(world.realm);
    let rect = ctx.content_rect();
    let prev_hover_id = state.last_hover_id;
    let mut hovered_now: Option<u64> = None;
    let pan_of = |r: &egui::Response| -> f32 {
        (((r.rect.center().x / rect.width().max(1.0)) * 2.0) - 1.0) * 0.52
    };
    let mut track_hover = |r: &egui::Response| {
        if r.hovered() {
            let id = r.id.value();
            hovered_now = Some(id);
            if prev_hover_id != Some(id) {
                audio.play_ui(UiSound::Hover, pan_of(r));
            }
        }
    };

    // 3D RK4 Geodesic Probe Trails
    if state.show_probes && state.active_lab == ActiveLab::None && world.supports_probes && !geodesic.probes.is_empty() {
        let core_r = match world.id { "gargantua" => 1.38, "wormhole" => 1.45, _ => 0.72 };
        let painter = ctx.layer_painter(egui::LayerId::new(egui::Order::Background, egui::Id::unique("probes")));
        for p in &geodesic.probes {
            let col = Color32::from_rgb(p.color[0], p.color[1], p.color[2]);
            let len = p.trail.len();
            for i in 1..len {
                let (a, b) = (p.trail[i - 1], p.trail[i]);
                if GeodesicSim::is_occluded_by_core(b[0], b[1], b[2], cam.pos, core_r) { continue; }
                let (ax, ay, _, av) = cam.project(a[0], a[1], a[2], rect.width(), rect.height());
                let (bx, by, _, bv) = cam.project(b[0], b[1], b[2], rect.width(), rect.height());
                if !av || !bv { continue; }
                let f = i as f32 / len as f32;
                painter.line_segment(
                    [Pos2::new(rect.left() + ax, rect.top() + ay), Pos2::new(rect.left() + bx, rect.top() + by)],
                    Stroke::new((f * 2.4).max(0.8), col.gamma_multiply(f * f * if p.alive { 0.85 } else { 0.32 })),
                );
            }
            if p.alive && !GeodesicSim::is_occluded_by_core(p.x, p.y, p.z, cam.pos, core_r) {
                let (px, py, pz, pv) = cam.project(p.x, p.y, p.z, rect.width(), rect.height());
                if pv {
                    let rad = (24.0 / pz.max(1.8)).clamp(2.2, 6.5);
                    let pos = Pos2::new(rect.left() + px, rect.top() + py);
                    painter.circle_filled(pos, rad * 2.1, col.gamma_multiply(0.32));
                    painter.circle_filled(pos, rad, Color32::WHITE);
                }
            }
        }
    }

    if state.cinema_bars {
        let bh = rect.height() * 0.095;
        let painter = ctx.layer_painter(egui::LayerId::new(egui::Order::Background, egui::Id::unique("cinema")));
        painter.rect_filled(Rect::from_min_size(rect.min, Vec2::new(rect.width(), bh)), 0.0, Color32::BLACK);
        painter.rect_filled(Rect::from_min_size(Pos2::new(rect.left(), rect.bottom() - bh), Vec2::new(rect.width(), bh)), 0.0, Color32::BLACK);
    }

    if state.pilot_mode && !state.hud_hidden && state.active_lab == ActiveLab::None {
        let tel = geodesic.compute_telemetry(cam, world);
        let painter = ctx.layer_painter(egui::LayerId::new(egui::Order::Background, egui::Id::unique("cockpit")));
        let c = rect.center();
        let rad = rect.height().min(rect.width()) * 0.068;
        let st = Stroke::new(1.2, acc.gamma_multiply(0.75));
        painter.line_segment([Pos2::new(c.x - rad, c.y), Pos2::new(c.x - rad * 0.45, c.y)], st);
        painter.line_segment([Pos2::new(c.x + rad * 0.45, c.y), Pos2::new(c.x + rad, c.y)], st);
        painter.line_segment([Pos2::new(c.x, c.y - rad), Pos2::new(c.x, c.y - rad * 0.45)], st);
        painter.line_segment([Pos2::new(c.x, c.y + rad * 0.45), Pos2::new(c.x, c.y + rad)], st);
        let drift = (state.earth_clock - state.ship_clock).max(0.0);
        painter.text(
            Pos2::new(c.x, rect.top() + 56.0),
            Align2::CENTER_CENTER,
            format!("PILOT · {}   |   τ {:05.1}s   t {:05.1}s   DRIFT +{:.2}s   γ {:.2}",
                world.name, state.ship_clock, state.earth_clock, drift, 1.0 / tel.time_dilation.max(0.01)),
            FontId::monospace(10.5),
            acc.gamma_multiply(0.9),
        );
    }

    if state.hud_hidden || state.active_lab != ActiveLab::None {
        return act;
    }

    if state.home_open {
        draw_home_screen(ctx, state, rect, acc, audio, &mut act);
        if state.settings_open {
            draw_settings_screen(ctx, state, info, audio, rect, acc, &mut act);
            if state.sim_time < state.toast_until && !state.toast_msg.is_empty() {
                egui::Area::new(egui::Id::unique("hz_toast_settings"))
                    .anchor(Align2::CENTER_TOP, [0.0, 14.0])
                    .order(egui::Order::Foreground)
                    .show(ctx, |ui| {
                        pill_frame().inner_margin(egui::Margin::symmetric(12, 5)).show(ui, |ui| {
                            ui.label(RichText::new(&state.toast_msg).font(bold_font(9.2)).color(TEXT_PRIMARY));
                        });
                    });
            }
            return act;
        }
        if state.atlas_open {
            // Fall through to section 9 catalog modal below
        } else {
            return act;
        }
    }

    // 0. Live 3D Targeting Reticles & Hover Label (Solar System + ALL .hzmesh / Hero COSMOS Exhibits!)
    if !state.home_open && !state.current_world_ready {
        draw_compiling_overlay(ctx, world.name, state.shaders_done, state.shaders_total, state.sim_time);
    }
    if !state.home_open && state.current_world_ready && world.id != "solar_system" {
        let painter = ctx.layer_painter(egui::LayerId::new(egui::Order::Background, egui::Id::unique("part_reticles")));
        if let Some(ref ip) = state.inspected_part {
            let (sx, sy, _, vis) = cam.project(ip.world_pos[0], ip.world_pos[1], ip.world_pos[2], rect.width(), rect.height());
            if vis {
                let pos = Pos2::new(rect.left() + sx, rect.top() + sy);
                let pc = accent_color(ip.accent);
                let pad = 16.0;
                let arm = 6.5;
                let st = Stroke::new(1.5, pc.gamma_multiply(0.92));
                painter.circle_filled(pos, 3.0, pc);
                painter.circle_stroke(pos, 6.0, Stroke::new(1.0, pc.gamma_multiply(0.55)));
                for (dx, dy) in [(-1.0_f32, -1.0_f32), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
                    let cx = pos.x + dx * pad;
                    let cy = pos.y + dy * pad;
                    painter.line_segment([Pos2::new(cx, cy), Pos2::new(cx - dx * arm, cy)], st);
                    painter.line_segment([Pos2::new(cx, cy), Pos2::new(cx, cy - dy * arm)], st);
                }
                painter.text(Pos2::new(pos.x, pos.y - pad - 6.0), Align2::CENTER_BOTTOM, &ip.name, bold_font(8.2), pc);
            }
        }
        if let Some(ref hp) = state.hovered_part {
            let same_locked = state.inspected_part.as_ref().map(|ip| ip.part_id == hp.part_id).unwrap_or(false);
            if !same_locked {
                let (sx, sy, _, vis) = cam.project(hp.world_pos[0], hp.world_pos[1], hp.world_pos[2], rect.width(), rect.height());
                if vis {
                    let pos = Pos2::new(rect.left() + sx, rect.top() + sy);
                    let hc = accent_color(hp.accent);
                    painter.circle_filled(pos, 2.8, hc);
                    painter.circle_stroke(pos, 8.5, Stroke::new(1.1, hc.gamma_multiply(0.8)));
                    let lbl_pos = Pos2::new(pos.x + 14.0, pos.y);
                    let galley = painter.layout_no_wrap(hp.name.clone(), bold_font(8.4), TEXT_PRIMARY);
                    let bg = Rect::from_min_size(Pos2::new(lbl_pos.x - 6.0, lbl_pos.y - galley.size().y * 0.5 - 3.0), galley.size() + Vec2::new(12.0, 6.0));
                    painter.rect_filled(bg, 6.0, SURFACE_SHEET);
                    painter.rect_stroke(bg, 6.0, Stroke::new(0.8, hc.gamma_multiply(0.5)), egui::StrokeKind::Inside);
                    painter.galley(Pos2::new(lbl_pos.x, lbl_pos.y - galley.size().y * 0.5), galley, TEXT_PRIMARY);
                }
            }
        }
    }
    if !state.home_open && state.current_world_ready && world.id == "solar_system" {
        let painter = ctx.layer_painter(egui::LayerId::new(egui::Order::Background, egui::Id::unique("solar_reticles")));
        if let Some(si) = state.inspected_solar_body.or(state.solar_focus) {
            if si < solar::BODY_COUNT && si != 0 {
                let (bp, br) = solar::body_pos_and_radius(si, state.world_time, state.param_a, state.param_b);
                let (sx, sy, sz, vis) = cam.project(bp[0], bp[1], bp[2], rect.width(), rect.height());
                if vis {
                    let pos = Pos2::new(rect.left() + sx, rect.top() + sy);
                    let tan_h = (cam.fov.to_radians() * 0.5).tan().max(0.05);
                    let px_r = ((br / (sz.max(0.01) * tan_h)) * (rect.height() * 0.5)).clamp(12.0, 210.0);
                    let pad = px_r + 7.0;
                    let arm = (pad * 0.28).clamp(6.0, 16.0);
                    let bc = accent_color(solar::body_accent(si)).gamma_multiply(0.85);
                    let st = Stroke::new(1.3, bc);
                    for (dx, dy) in [(-1.0_f32, -1.0_f32), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
                        let cx = pos.x + dx * pad;
                        let cy = pos.y + dy * pad;
                        painter.line_segment([Pos2::new(cx, cy), Pos2::new(cx - dx * arm, cy)], st);
                        painter.line_segment([Pos2::new(cx, cy), Pos2::new(cx, cy - dy * arm)], st);
                    }
                    let tag = if state.solar_focus == Some(si) {
                        format!("{}", solar::body_name(si))
                    } else {
                        solar::body_name(si).to_string()
                    };
                    painter.text(Pos2::new(pos.x, pos.y - pad - 6.0), Align2::CENTER_BOTTOM, tag, bold_font(8.2), bc);
                }
            }
        }
        if let Some(hi) = state.hovered_solar_body {
            if hi < solar::BODY_COUNT && state.inspected_solar_body != Some(hi) {
                let (bp, br) = solar::body_pos_and_radius(hi, state.world_time, state.param_a, state.param_b);
                let (sx, sy, sz, vis) = cam.project(bp[0], bp[1], bp[2], rect.width(), rect.height());
                if vis {
                    let pos = Pos2::new(rect.left() + sx, rect.top() + sy);
                    let tan_h = (cam.fov.to_radians() * 0.5).tan().max(0.05);
                    let px_r = ((br / (sz.max(0.01) * tan_h)) * (rect.height() * 0.5)).clamp(10.0, 180.0);
                    let hc = accent_color(solar::body_accent(hi));
                    painter.circle_stroke(pos, px_r + 5.0, Stroke::new(1.0, hc.gamma_multiply(0.7)));
                    let hint = format!("{}", solar::body_name(hi));
                    let lbl_pos = Pos2::new(pos.x + px_r + 12.0, pos.y);
                    let galley = painter.layout_no_wrap(hint, bold_font(8.5), TEXT_PRIMARY);
                    let bg = Rect::from_min_size(Pos2::new(lbl_pos.x - 6.0, lbl_pos.y - galley.size().y * 0.5 - 3.0), galley.size() + Vec2::new(12.0, 6.0));
                    painter.rect_filled(bg, 6.0, SURFACE_SHEET);
                    painter.rect_stroke(bg, 6.0, Stroke::new(0.8, BORDER_SUBTLE), egui::StrokeKind::Inside);
                    painter.galley(Pos2::new(lbl_pos.x, lbl_pos.y - galley.size().y * 0.5), galley, TEXT_PRIMARY);
                }
            }
        }
    }

    // 1. Minimal Top-Left Exhibit Pill (with ← / → quick step)
    if !state.home_open {
    egui::Area::new(egui::Id::unique("hz_title_pill"))
        .anchor(Align2::LEFT_TOP, [14.0, 14.0])
        .constrain(true)
        .show(ctx, |ui| {
            pill_frame().inner_margin(egui::Margin::symmetric(8, 5)).show(ui, |ui| {
                ui.spacing_mut().item_spacing.x = 5.0;
                ui.horizontal(|ui| {
                    let prev = ui.add(egui::Button::new(RichText::new("‹").size(12.0).color(TEXT_SECONDARY)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE).min_size(Vec2::new(18.0, 20.0)));
                    track_hover(&prev);
                    if prev.clicked() {
                        act.switch_world = Some((state.world_idx + WORLDS.len() - 1) % WORLDS.len());
                    }

                    let (dot_r, _) = ui.allocate_exact_size(Vec2::new(7.0, 7.0), egui::Sense::hover());
                    ui.painter().circle_filled(dot_r.center(), 3.5, acc);

                    let name_resp = ui.add(
                        egui::Label::new(RichText::new(format!("{}  {}", world.index, world.name)).font(bold_font(10.8)).color(TEXT_PRIMARY))
                            .sense(egui::Sense::click()),
                    ).on_hover_text(format!("{} — {}\nClick to toggle info card", world.sci_badge, world.tagline));
                    if name_resp.clicked() {
                        state.inspect_world_card = !state.inspect_world_card;
                    }

                    egui::Frame::NONE
                        .fill(rcol.gamma_multiply(0.14))
                        .corner_radius(6.0)
                        .inner_margin(egui::Margin::symmetric(5, 1))
                        .show(ui, |ui| {
                            ui.label(RichText::new(world.realm).font(bold_font(7.6)).color(rcol));
                        });

                    let next = ui.add(egui::Button::new(RichText::new("›").size(12.0).color(TEXT_SECONDARY)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE).min_size(Vec2::new(18.0, 20.0)));
                    track_hover(&next);
                    if next.clicked() {
                        act.switch_world = Some((state.world_idx + 1) % WORLDS.len());
                    }
                });
            });
        });

    // 2. Calm Top-Right 4-Pill Action Bar (`CATALOG`, `ZOOM`, `INFO`, `≡`)
    egui::Area::new(egui::Id::unique("hz_top_bar"))
        .anchor(Align2::RIGHT_TOP, [-14.0, 14.0])
        .constrain(true)
        .show(ctx, |ui| {
            pill_frame().inner_margin(egui::Margin::symmetric(5, 4)).show(ui, |ui| {
                ui.spacing_mut().item_spacing.x = 2.0;
                ui.spacing_mut().button_padding = Vec2::new(10.0, 4.0);
                ui.horizontal(|ui| {
                    let r_cat = nav_pill(ui, "CATALOG", state.atlas_open, acc).on_hover_text("Browse all 33 exhibits (Tab)");
                    track_hover(&r_cat);
                    if r_cat.clicked() {
                        state.atlas_open = !state.atlas_open;
                        audio.play_ui(if state.atlas_open { UiSound::DrawerOpen } else { UiSound::DrawerClose }, 0.25);
                    }

                    let r_zoom = nav_pill(ui, "ZOOM", state.zoom_menu_open, acc).on_hover_text("Zoom, lens FOV & recentering controls");
                    track_hover(&r_zoom);
                    if r_zoom.clicked() {
                        let next = !state.zoom_menu_open;
                        close_right_sheets(state);
                        state.zoom_menu_open = next;
                        audio.play_ui(if next { UiSound::DrawerOpen } else { UiSound::DrawerClose }, 0.36);
                    }

                    let info_on = state.panel_open && state.panel_tab == PanelTab::Science;
                    let r_info = nav_pill(ui, "INFO", info_on, acc).on_hover_text("Science dossier, PDB/PubChem & arXiv papers (I)");
                    track_hover(&r_info);
                    if r_info.clicked() {
                        close_right_sheets(state);
                        if !info_on {
                            state.panel_open = true;
                            state.panel_tab = PanelTab::Science;
                        }
                        audio.play_ui(if !info_on { UiSound::DrawerOpen } else { UiSound::DrawerClose }, 0.44);
                    }

                    let r_menu = nav_pill(ui, "≡", state.menu_open, acc).on_hover_text("Controls, presets, labs, capture & audio");
                    track_hover(&r_menu);
                    if r_menu.clicked() {
                        let next = !state.menu_open;
                        close_right_sheets(state);
                        state.menu_open = next;
                        audio.play_ui(if next { UiSound::DrawerOpen } else { UiSound::DrawerClose }, 0.5);
                    }
                });
            });
        });

    // 3. Quiet Bottom-Left FPS Pill (Click to toggle expandable telemetry card!)
    let tel = geodesic.compute_telemetry(cam, world);
    let dos = dossier::get();
    egui::Area::new(egui::Id::unique("hz_fps_pill"))
        .anchor(Align2::LEFT_BOTTOM, [14.0, -14.0])
        .constrain(true)
        .show(ctx, |ui| {
            pill_frame().inner_margin(egui::Margin::symmetric(9, 4)).show(ui, |ui| {
                let ok_col = Color32::from_rgb(86, 224, 166);
                let txt = if world.id == "cycles" {
                    format!("{:.0} FPS · {} SPP", fps, info.spp)
                } else {
                    format!("{:.0} FPS", fps)
                };
                let r = ui.add(
                    egui::Button::new(RichText::new(txt).font(bold_font(8.8)).color(if state.telemetry_open { acc } else { ok_col }))
                        .fill(Color32::TRANSPARENT)
                        .stroke(Stroke::NONE),
                ).on_hover_text("Click to expand live telemetry");
                track_hover(&r);
                if r.clicked() {
                    state.telemetry_open = !state.telemetry_open;
                    audio.play_ui(if state.telemetry_open { UiSound::DrawerOpen } else { UiSound::DrawerClose }, -0.45);
                }
            });
        });

    if state.shaders_done < state.shaders_total {
        egui::Area::new(egui::Id::unique("hz_warming_pill"))
            .anchor(Align2::LEFT_BOTTOM, [88.0, -14.0])
            .constrain(true)
            .show(ctx, |ui| {
                pill_frame().inner_margin(egui::Margin::symmetric(9, 4)).show(ui, |ui| {
                    ui.label(
                        RichText::new(format!("Warming {}/{}", state.shaders_done, state.shaders_total))
                            .font(FontId::monospace(8.2))
                            .color(TEXT_MUTED),
                    );
                });
            });
    }

    if state.telemetry_open {
        egui::Area::new(egui::Id::unique("hz_telemetry_card"))
            .anchor(Align2::LEFT_BOTTOM, [14.0, -48.0])
            .constrain(true)
            .show(ctx, |ui| {
                sheet_frame().inner_margin(11.0).show(ui, |ui| {
                    let card_w = 224.0;
                    ui.set_width(card_w);
                    let hdr_title = match world.realm {
                        "BIO" => "RCSB PDB DATA",
                        "CHEM" => "PUBCHEM DATA",
                        "ASTRO" => "MESH METRICS",
                        _ => "TELEMETRY",
                    };
                    ui.horizontal(|ui| {
                        ui.label(RichText::new(hdr_title).font(bold_font(8.2)).color(rcol));
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            ui.label(RichText::new(format!("{}×{}", info.render_w, info.render_h)).font(FontId::monospace(8.0)).color(TEXT_MUTED));
                        });
                    });
                    ui.add_space(4.0);
                    let rows: [(&str, String, &str, String); 2] = match world.realm {
                        "BIO" => {
                            let pe = dos.pdb.iter().find(|e| e.rcsb_id == world.dossier_id);
                            let res = pe.and_then(|e| e.rcsb_entry_info.resolution_combined.as_ref()?.first().copied()).map(|v| format!("{v:.2} Å")).unwrap_or("—".into());
                            let atoms = pe.and_then(|e| e.rcsb_entry_info.deposited_atom_count).map(|v| format!("{v}")).unwrap_or("—".into());
                            let mw = pe.and_then(|e| e.rcsb_entry_info.molecular_weight).map(|v| format!("{v:.1} kDa")).unwrap_or("—".into());
                            [("PDB ID", world.dossier_id.to_string(), "RES", res), ("ATOMS", atoms, "MASS", mw)]
                        }
                        "CHEM" => {
                            let cid_n: u64 = world.dossier_id.parse().unwrap_or(0);
                            let pc = dos.pubchem.iter().find(|c| c.cid == cid_n);
                            let form = pc.and_then(|c| c.formula.clone()).unwrap_or("—".into());
                            let mw = pc.and_then(|c| c.mw.clone()).map(|v| format!("{v}")).unwrap_or("—".into());
                            let xl = pc.and_then(|c| c.xlogp).map(|v| format!("{v:.1}")).unwrap_or("—".into());
                            let tp = pc.and_then(|c| c.tpsa).map(|v| format!("{v:.1}")).unwrap_or("—".into());
                            [("FORMULA", form, "MW", mw), ("XLogP", xl, "TPSA Å²", tp)]
                        }
                        "ASTRO" => [("TRIANGLES", format!("{}", info.active_mesh_tris), "BACKEND", info.backend.clone()), ("SHADING", "GGX PBR".into(), "DEPTH", "D32F".into())],
                        _ => [("RADIUS r/rₛ", format!("{:.2}", tel.r_ratio), "dτ/dt", format!("{:.3}", tel.time_dilation)), ("v/c ESC", format!("{:.3}", tel.esc_v), "REDSHIFT z", format!("{:.3}", tel.redshift))],
                    };
                    egui::Grid::new("tel_grid_v3").num_columns(2).min_col_width(108.0).spacing([6.0, 2.0]).show(ui, |ui| {
                        for (i, (la, va, lb, vb)) in rows.iter().enumerate() {
                            ui.label(RichText::new(*la).font(bold_font(7.4)).color(TEXT_MUTED));
                            ui.label(RichText::new(*lb).font(bold_font(7.4)).color(TEXT_MUTED));
                            ui.end_row();
                            ui.label(RichText::new(va).font(FontId::monospace(10.8)).color(if i == 0 { acc } else { TEXT_PRIMARY }));
                            ui.label(RichText::new(vb).font(FontId::monospace(10.8)).color(TEXT_PRIMARY));
                            ui.end_row();
                        }
                    });
                    ui.add_space(6.0);
                    let (sr, _) = ui.allocate_exact_size(Vec2::new(card_w, 22.0), egui::Sense::hover());
                    let sp = ui.painter_at(sr);
                    sp.rect_filled(sr, 5.0, Color32::from_rgba_unmultiplied(0, 0, 0, 80));
                    if state.fps_history.len() > 1 {
                        let n = state.fps_history.len() as f32;
                        let pts: Vec<Pos2> = state.fps_history.iter().enumerate().map(|(i, &f)| {
                            Pos2::new(sr.left() + 2.0 + (i as f32 / (n - 1.0)) * (sr.width() - 4.0),
                                      sr.bottom() - 2.0 - (f / 120.0).clamp(0.0, 1.0) * (sr.height() - 4.0))
                        }).collect();
                        for w in pts.windows(2) {
                            sp.line_segment([w[0], w[1]], Stroke::new(1.4, acc.gamma_multiply(0.9)));
                        }
                    }
                    if tel.in_photon_zone && world.realm == "COSMOS" {
                        ui.add_space(3.0);
                        ui.label(RichText::new("PHOTON SPHERE PROXIMITY").font(bold_font(7.6)).color(Color32::from_rgb(255, 118, 88)));
                    }
                });
            });
    }

    // 4. Single Sleek Bottom-Center Context Capsule (ONLY in Solar System — zero bottom clutter elsewhere!)
    if world.id == "solar_system" {
        let active_raw = state.solar_focus.unwrap_or(0);
        let active_primary = solar::BODY_FACTS.get(active_raw).and_then(|b| b.parent).unwrap_or(active_raw);
        egui::Area::new(egui::Id::unique("hz_solar_capsule"))
            .anchor(Align2::CENTER_BOTTOM, [0.0, -14.0])
            .constrain(true)
            .show(ctx, |ui| {
                pill_frame().inner_margin(egui::Margin::symmetric(6, 4)).show(ui, |ui| {
                    ui.spacing_mut().item_spacing.x = 2.0;
                    ui.spacing_mut().button_padding = Vec2::new(8.0, 3.5);
                    ui.horizontal(|ui| {
                        for i in 0..solar::PRIMARY_COUNT {
                            let on = active_primary == i && state.solar_focus.is_some();
                            let bc = accent_color(solar::body_accent(i));
                            let resp = nav_pill(ui, solar::body_short(i), on, bc)
                                .on_hover_text(format!("[{}] {} — {}", i, solar::body_name(i), solar::body_subtitle(i)));
                            track_hover(&resp);
                            if resp.clicked() {
                                act.focus_solar_body = Some(i);
                                state.inspected_solar_body = if i == 0 { None } else { Some(i) };
                            }
                        }
                        let (sep, _) = ui.allocate_exact_size(Vec2::new(1.0, 14.0), egui::Sense::hover());
                        ui.painter().rect_filled(sep, 0.5, BORDER_SUBTLE);
                        let home_r = nav_pill(ui, "⊙", state.solar_focus.is_none(), acc).on_hover_text("Recenter Sun & system overview (Home / R)");
                        track_hover(&home_r);
                        if home_r.clicked() {
                            act.reset_camera = true;
                            audio.play_ui(UiSound::Tab, 0.0);
                        }
                    });
                });
            });
    }

    // 5. Right-Side Sheet A: `≡` Unified Observatory Menu
    if state.menu_open {
        egui::Area::new(egui::Id::unique("hz_menu_sheet"))
            .anchor(Align2::RIGHT_TOP, [-14.0, 52.0])
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                sheet_frame().show(ui, |ui| {
                    ui.set_width(248.0);
                    ui.horizontal(|ui| {
                        ui.label(RichText::new("OBSERVATORY").font(bold_font(10.0)).color(TEXT_PRIMARY));
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                state.menu_open = false;
                            }
                        });
                    });
                    ui.separator();

                    section_hdr(ui, "PANELS");
                    if menu_row(ui, "Main Home Screen", "HOME", false, acc) {
                        close_right_sheets(state); state.home_open = true;
                        audio.play_ui(UiSound::DrawerClose, 0.0);
                    }
                    if menu_row(ui, "Settings", "PREF", false, acc) {
                        close_right_sheets(state); state.settings_open = true;
                        audio.play_ui(UiSound::DrawerOpen, 0.0);
                    }
                    if menu_row(ui, "Parameters & Optics", "CTRL", false, acc) {
                        close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Controls;
                        audio.play_ui(UiSound::Tab, 0.44);
                    }
                    if menu_row(ui, "Exhibit Catalog List", "33", false, acc) {
                        close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Worlds;
                        audio.play_ui(UiSound::Tab, 0.44);
                    }
                    if menu_row(ui, "Cinematic Presets", "7", false, acc) {
                        close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Presets;
                        audio.play_ui(UiSound::Tab, 0.44);
                    }
                    if menu_row(ui, "WGSL Shader Studio", "", false, acc) {
                        close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::ShaderStudio;
                        if state.shader_editor_text.is_empty() {
                            state.shader_editor_text = WORLD_SHADERS[world.bg_shader_idx].to_string();
                        }
                        audio.play_ui(UiSound::Tab, 0.44);
                    }
                    if menu_row(ui, "Engine Diagnostics", "LAB", false, acc) {
                        close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Lab;
                        audio.play_ui(UiSound::Tab, 0.44);
                    }

                    section_hdr(ui, "EXPERIENCE");
                    if menu_row(ui, "Audio Synth", if state.audio_enabled { "ON · M" } else { "OFF · M" }, state.audio_enabled, acc) {
                        act.toggle_audio = true;
                        audio.play_ui(if !state.audio_enabled { UiSound::ToggleOn } else { UiSound::ToggleOff }, 0.44);
                    }
                    if menu_row(ui, "Pilot Cockpit HUD", if state.pilot_mode { "ON · V" } else { "OFF · V" }, state.pilot_mode, acc) {
                        state.pilot_mode = !state.pilot_mode;
                        audio.play_ui(if state.pilot_mode { UiSound::ToggleOn } else { UiSound::ToggleOff }, 0.44);
                    }
                    if menu_row(ui, "Cinema Scope Mode", if state.director_mode { "ON · C" } else { "OFF · C" }, state.director_mode, acc) {
                        state.director_mode = !state.director_mode; state.cinema_bars = state.director_mode;
                        audio.play_ui(if state.director_mode { UiSound::ToggleOn } else { UiSound::ToggleOff }, 0.44);
                    }
                    if world.supports_probes && menu_row(ui, "Geodesic Probes", if state.show_probes { "ON · F" } else { "OFF · F" }, state.show_probes, acc) {
                        state.show_probes = !state.show_probes;
                        if state.show_probes && geodesic.probes.is_empty() {
                            act.launch_probe = true;
                        }
                        audio.play_ui(if state.show_probes { UiSound::ToggleOn } else { UiSound::ToggleOff }, 0.44);
                    }
                    if menu_row(ui, "Live Telemetry Card", if state.telemetry_open { "ON" } else { "OFF" }, state.telemetry_open, acc) {
                        state.telemetry_open = !state.telemetry_open;
                    }
                    if menu_row(ui, "Hide Interface", "H", false, acc) {
                        state.hud_hidden = true; state.menu_open = false;
                        audio.play_ui(UiSound::DrawerClose, 0.44);
                    }

                    section_hdr(ui, "CAPTURE");
                    ui.horizontal(|ui| {
                        if quiet_chip(ui, "SNAPSHOT PNG", false, acc).on_hover_text("Hotkey: P").clicked() {
                            act.capture_png = true; state.menu_open = false;
                        }
                        if quiet_chip(ui, "RENDER 4K", false, acc).clicked() {
                            act.capture_4k = true; state.menu_open = false;
                        }
                    });

                    section_hdr(ui, "INTERACTIVE LABS");
                    ui.horizontal_wrapped(|ui| {
                        for (kind, lbl) in [
                            (ActiveLab::Fluid, "Fluid"),
                            (ActiveLab::Slingshot, "Slingshot"),
                            (ActiveLab::NBody, "N-Body"),
                            (ActiveLab::Turing, "Turing"),
                            (ActiveLab::Physarum, "Physarum"),
                            (ActiveLab::Fractal, "Fractal"),
                            (ActiveLab::Boids, "Boids"),
                            (ActiveLab::Life, "Life"),
                            (ActiveLab::Chaos, "Chaos"),
                            (ActiveLab::Sequencer, "Synth"),
                        ] {
                            if quiet_chip(ui, lbl, state.active_lab == kind, acc).clicked() {
                                state.active_lab = kind;
                                state.menu_open = false;
                                audio.play_ui(UiSound::DrawerOpen, 0.44);
                            }
                        }
                    });
                });
            });
    }

    // 6. Right-Side Sheet B: Dedicated `ZOOM` & Recentering Menu
    if state.zoom_menu_open {
        egui::Area::new(egui::Id::unique("hz_zoom_sheet"))
            .anchor(Align2::RIGHT_TOP, [-14.0, 52.0])
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                sheet_frame().show(ui, |ui| {
                    ui.set_width(268.0);
                    ui.set_max_height((rect.height() - 104.0).max(240.0));
                    ui.horizontal(|ui| {
                        ui.label(RichText::new("ZOOM & RECENTER").font(bold_font(10.0)).color(TEXT_PRIMARY));
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                state.zoom_menu_open = false;
                            }
                        });
                    });
                    ui.separator();

                    egui::ScrollArea::vertical().show(ui, |ui| {
                        let mm_eq = 18.0 / (cam.fov.to_radians() * 0.5).tan().max(0.05);
                        let dist_str = if world.id == "solar_system" {
                            solar::format_scene_dist(cam.dist, state.param_b)
                        } else {
                            format!("{:.3} u", cam.dist)
                        };
                        ui.label(RichText::new(dist_str).font(FontId::monospace(11.0)).color(acc));
                        ui.label(RichText::new(format!("{mm_eq:.0}mm · FOV {:.1}° · Pitch {:.0}°", cam.fov, cam.pitch.to_degrees())).font(FontId::monospace(8.6)).color(TEXT_MUTED));

                        section_hdr(ui, "DISTANCE");
                        let min_log = 0.005_f32.log10();
                        let max_log = 10000.0_f32.log10();
                        let mut log_d = cam.t_dist.max(0.005).log10().clamp(min_log, max_log);
                        if ui.add(egui::Slider::new(&mut log_d, min_log..=max_log).show_value(false)).changed() {
                            act.set_dist = Some(10.0_f32.powf(log_d));
                        }
                        ui.horizontal(|ui| {
                            for (fac, lbl) in [(0.45, "++ IN"), (0.72, "+ IN"), (1.40, "− OUT"), (2.25, "−− OUT")] {
                                if quiet_chip(ui, lbl, false, acc).clicked() {
                                    act.zoom_step = Some(fac);
                                    audio.play_ui(UiSound::Click, 0.38);
                                }
                            }
                        });

                        section_hdr(ui, "SCALE");
                        ui.horizontal_wrapped(|ui| {
                            let presets: &[(f32, &str)] = if world.id == "solar_system" {
                                &[(0.08, "Micro"), (0.75, "Earth"), (8.8, "Giant"), (92.0, "Inner"), (220.0, "All AU"), (460.0, "Deep")]
                            } else {
                                &[(0.25, "Macro"), (2.5, "Close"), (8.0, "Hero"), (18.0, "Wide"), (45.0, "Far")]
                            };
                            for &(pd, pl) in presets {
                                if quiet_chip(ui, pl, (cam.t_dist - pd).abs() < pd * 0.14, acc).clicked() {
                                    act.set_dist = Some(pd);
                                    audio.play_ui(UiSound::Tab, 0.38);
                                }
                            }
                        });

                        section_hdr(ui, "LENS");
                        ui.horizontal_wrapped(|ui| {
                            for (fov, lbl) in [(84.0, "16mm"), (73.0, "24mm"), (54.0, "35mm"), (40.0, "50mm"), (24.0, "85mm"), (15.0, "135mm")] {
                                if quiet_chip(ui, lbl, (cam.t_fov - fov).abs() < 2.2, acc).clicked() {
                                    act.set_fov = Some(fov);
                                    audio.play_ui(UiSound::Tab, 0.38);
                                }
                            }
                        });

                        section_hdr(ui, "BEHAVIOR");
                        if ui.add(egui::Slider::new(&mut state.settings.zoom_sensitivity, 0.25..=3.0).text("Wheel")).changed() {
                            act.settings_dirty = true;
                        }
                        if ui.checkbox(&mut state.settings.zoom_to_cursor, "Zoom toward cursor").changed() {
                            act.settings_dirty = true;
                        }
                        let mut auto_orb = cam.auto_orbit;
                        if ui.checkbox(&mut auto_orb, "Auto-orbit drift").changed() {
                            act.toggle_auto_orbit = true;
                        }
                        if world.id == "solar_system" {
                            ui.add_space(3.0);
                            ui.horizontal(|ui| {
                                if quiet_chip(ui, "1:1 AU", state.param_b > 0.5, acc).clicked() {
                                    state.param_b = 1.0; act.settings_dirty = true;
                                }
                                if quiet_chip(ui, "Compact", state.param_b <= 0.5, acc).clicked() {
                                    state.param_b = 0.0; act.settings_dirty = true;
                                }
                            });
                        }

                        section_hdr(ui, "RECENTER");
                        ui.horizontal_wrapped(|ui| {
                            if quiet_chip(ui, "⊙ Origin", false, acc).on_hover_text("Home").clicked() {
                                act.recenter_origin = true;
                            }
                            if quiet_chip(ui, "◎ Fit Target", false, acc).on_hover_text("End").clicked() {
                                act.recenter_fit_selection = true;
                            }
                            if quiet_chip(ui, "Reset (R)", false, acc).clicked() {
                                act.reset_camera = true;
                            }
                            if world.id == "solar_system" && quiet_chip(ui, "Moons", false, acc).clicked() {
                                act.frame_moons = true;
                            }
                            if world.id == "solar_system" && state.solar_focus.is_some() && quiet_chip(ui, "Unlock Pan", false, acc).clicked() {
                                act.unlock_pan = true;
                            }
                            if quiet_chip(ui, "Level", false, acc).clicked() {
                                act.level_horizon = true;
                            }
                            if quiet_chip(ui, "Top-Down (T)", (cam.t_pitch - 1.32).abs() < 0.08, acc).clicked() {
                                act.top_down_map = true;
                            }
                        });

                        if world.id == "solar_system" {
                            let cur = state.inspected_solar_body.or(state.solar_focus).unwrap_or(0);
                            let parent = solar::BODY_FACTS.get(cur).and_then(|b| b.parent).unwrap_or(cur);
                            let moons = solar::child_moons(parent);
                            if !moons.is_empty() {
                                section_hdr(ui, &format!("{} MOONS ({})", solar::body_name(parent), moons.len()));
                                ui.horizontal_wrapped(|ui| {
                                    for &mi in moons {
                                        if quiet_chip(ui, solar::body_short(mi), state.solar_focus == Some(mi), acc).clicked() {
                                            act.focus_solar_body = Some(mi);
                                            state.inspected_solar_body = Some(mi);
                                        }
                                    }
                                });
                            }
                        }
                    });
                });
            });
    }

    // 7. Right-Side Sheet C: Science / Controls / Catalog / Presets / WGSL / Lab Drawer
    if state.panel_open {
        egui::Area::new(egui::Id::unique("hz_drawer_sheet"))
            .anchor(Align2::RIGHT_TOP, [-14.0, 52.0])
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                sheet_frame().show(ui, |ui| {
                    ui.set_width(304.0);
                    ui.set_max_height((rect.height() - 104.0).max(260.0));
                    ui.horizontal(|ui| {
                        for (tab, lbl) in [
                            (PanelTab::Science, "Info"),
                            (PanelTab::Controls, "Tune"),
                            (PanelTab::Worlds, "Catalog"),
                            (PanelTab::Presets, "Looks"),
                            (PanelTab::ShaderStudio, "WGSL"),
                            (PanelTab::Lab, "Lab"),
                        ] {
                            if quiet_chip(ui, lbl, state.panel_tab == tab, acc).clicked() {
                                state.panel_tab = tab;
                                audio.play_ui(UiSound::Tab, 0.42);
                                if tab == PanelTab::ShaderStudio && state.shader_editor_text.is_empty() {
                                    state.shader_editor_text = WORLD_SHADERS[world.bg_shader_idx].to_string();
                                }
                            }
                        }
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                            if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                state.panel_open = false;
                            }
                        });
                    });
                    ui.separator();

                    egui::ScrollArea::vertical().show(ui, |ui| match state.panel_tab {
                        PanelTab::Science => {
                            ui.label(RichText::new(format!("{} · {}", world.index, world.name)).font(bold_font(12.5)).color(TEXT_PRIMARY));
                            ui.label(RichText::new(world.sci_badge).font(bold_font(8.4)).color(rcol));
                            ui.add_space(5.0);
                            ui.label(RichText::new(world.science_note).size(10.2).color(TEXT_SECONDARY));
                            ui.add_space(8.0);

                            if world.realm == "BIO" {
                                if let Some(pe) = dos.pdb.iter().find(|e| e.rcsb_id == world.dossier_id) {
                                    section_hdr(ui, "RCSB PDB");
                                    ui.label(RichText::new(&pe.struct_info.title).size(9.8).color(TEXT_PRIMARY));
                                    let meth = pe.exptl.first().map(|x| x.method.as_str()).unwrap_or("—");
                                    let res = pe.rcsb_entry_info.resolution_combined.as_ref().and_then(|v| v.first()).copied().unwrap_or(0.0);
                                    let atoms = pe.rcsb_entry_info.deposited_atom_count.unwrap_or(0);
                                    let mw = pe.rcsb_entry_info.molecular_weight.unwrap_or(0.0);
                                    ui.label(RichText::new(format!("{meth} · {res:.2} Å · {atoms} atoms · {mw:.1} kDa")).font(FontId::monospace(8.6)).color(rcol));
                                    if let Some(cit) = &pe.rcsb_primary_citation {
                                        ui.label(RichText::new(format!("{} ({})", cit.rcsb_journal_abbrev.clone().unwrap_or_default(), cit.year.unwrap_or(0))).size(8.8).color(TEXT_MUTED));
                                    }
                                }
                            } else if world.realm == "CHEM" {
                                let cid_n: u64 = world.dossier_id.parse().unwrap_or(0);
                                if let Some(pc) = dos.pubchem.iter().find(|c| c.cid == cid_n) {
                                    section_hdr(ui, &format!("PUBCHEM CID {}", pc.cid));
                                    ui.label(RichText::new(format!(
                                        "{}  ·  {}  ·  MW {} g/mol\nXLogP {}  ·  TPSA {} Å²  ·  HBD/A {}/{}",
                                        pc.title.clone().unwrap_or_default(),
                                        pc.formula.clone().unwrap_or_default(),
                                        pc.mw.clone().unwrap_or_default(),
                                        pc.xlogp.map(|v| format!("{v:.1}")).unwrap_or("—".into()),
                                        pc.tpsa.map(|v| format!("{v:.1}")).unwrap_or("—".into()),
                                        pc.hbd.unwrap_or(0),
                                        pc.hba.unwrap_or(0),
                                    )).font(FontId::monospace(8.6)).color(rcol));
                                }
                            }

                            if let Some(papers) = dos.arxiv.get(world.arxiv_topic) {
                                if !papers.is_empty() {
                                    section_hdr(ui, "LITERATURE (ARXIV)");
                                    for p in papers {
                                        ui.label(RichText::new(&p.title).font(bold_font(9.2)).color(TEXT_PRIMARY));
                                        let auth = p.authors.iter().take(2).cloned().collect::<Vec<_>>().join(", ");
                                        let yr = p.published.chars().take(10).collect::<String>();
                                        ui.label(RichText::new(format!("{auth} · {yr}")).size(8.2).color(TEXT_MUTED));
                                        ui.add_space(4.0);
                                    }
                                }
                            }
                        }
                        PanelTab::Controls => {
                            section_hdr(ui, "PARAMETERS");
                            if ui.add(egui::Slider::new(&mut state.param_a, 0.0..=1.0).text(world.param_labels[0])).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.param_b, 0.0..=1.0).text(world.param_labels[1])).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.param_c, 0.0..=1.0).text(world.param_labels[2])).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.time_scale, 0.0..=10.0).text("Time Speed")).changed() {}
                            ui.horizontal(|ui| {
                                if quiet_chip(ui, if state.paused { "▶ Play" } else { "⏸ Pause" }, state.paused, acc).clicked() {
                                    state.paused = !state.paused;
                                }
                                for (ts, lbl) in [(0.2, "0.2×"), (1.0, "1×"), (3.0, "3×"), (10.0, "10×")] {
                                    if quiet_chip(ui, lbl, !state.paused && (state.time_scale - ts).abs() < 0.05, acc).clicked() {
                                        state.paused = false; state.time_scale = ts;
                                    }
                                }
                            });
                            if ui.add(egui::Slider::new(&mut state.settings.seed, 0.1..=99.0).text("Seed")).changed() {}

                            section_hdr(ui, "OPTICS (AgX)");
                            if ui.add(egui::Slider::new(&mut state.settings.exposure, 0.4..=1.8).text("Exposure")).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.settings.bloom, 0.0..=1.2).text("Bloom")).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.settings.chroma, 0.0..=1.2).text("Chromatic")).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.settings.flare, 0.0..=1.4).text("Flare")).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.settings.sharpness, 0.0..=1.0).text("Sharpness")).changed() { act.settings_dirty = true; }
                            if ui.add(egui::Slider::new(&mut state.settings.grain, 0.0..=1.0).text("Film Grain")).changed() { act.settings_dirty = true; }
                            ui.checkbox(&mut state.cinema_bars, "2.39:1 Scope Bars");

                            section_hdr(ui, &format!("QUALITY  ({}×{})", info.render_w, info.render_h));
                            ui.horizontal(|ui| {
                                for (q, lbl) in [(0, "Fast"), (1, "Med"), (2, "High"), (3, "Ultra")] {
                                    if quiet_chip(ui, lbl, state.settings.quality == q, acc).clicked() {
                                        state.settings.quality = q; act.reset_res = true; act.settings_dirty = true;
                                    }
                                }
                            });
                            if ui.checkbox(&mut state.settings.auto_res, "Auto-Resolution").changed() { act.settings_dirty = true; }
                            if ui.checkbox(&mut state.settings.use_taa, "TAA / Accumulation").changed() { act.settings_dirty = true; }
                            if ui.checkbox(&mut state.settings.show_particles, "Stardust Motes").changed() { act.settings_dirty = true; }
                            if world.supports_probes {
                                ui.horizontal(|ui| {
                                    if quiet_chip(ui, "Launch Probes", false, acc).clicked() { act.launch_probe = true; }
                                    if quiet_chip(ui, "Clear", false, acc).clicked() { act.clear_probes = true; }
                                });
                            }

                            section_hdr(ui, "AUDIO");
                            if ui.checkbox(&mut state.settings.ui_sfx_enabled, "UI Glass Haptics").changed() {
                                act.audio_dirty = true; act.settings_dirty = true;
                            }
                            if ui.add(egui::Slider::new(&mut state.settings.volume, 0.0..=1.0).text("Volume")).changed() {
                                act.audio_dirty = true; act.settings_dirty = true;
                            }
                            ui.horizontal(|ui| {
                                for (k, lbl) in [("dmin", "D Min"), ("clyd", "C Lyd"), ("aaeo", "A Aeo"), ("fshm", "F# Min")] {
                                    if quiet_chip(ui, lbl, state.settings.audio_key == k, acc).clicked() {
                                        state.settings.audio_key = k.to_string(); act.audio_dirty = true; act.settings_dirty = true;
                                    }
                                }
                            });
                        }
                        PanelTab::Worlds => {
                            for (i, w) in WORLDS.iter().enumerate() {
                                let wa = accent_color(w.accent);
                                let sel = i == state.world_idx;
                                let r = ui.add(
                                    egui::Button::new(RichText::new(format!("{}  {}", w.index, w.name)).size(9.8).color(if sel { TEXT_PRIMARY } else { TEXT_SECONDARY }))
                                        .min_size(Vec2::new(268.0, 22.0))
                                        .fill(if sel { wa.gamma_multiply(0.22) } else { Color32::TRANSPARENT })
                                        .stroke(Stroke::NONE)
                                        .corner_radius(6.0),
                                );
                                if r.clicked() { act.switch_world = Some(i); }
                            }
                        }
                        PanelTab::Presets => {
                            for (i, p) in PRESETS.iter().enumerate() {
                                ui.label(RichText::new(p.name).font(bold_font(9.8)).color(TEXT_PRIMARY));
                                ui.label(RichText::new(p.desc).size(8.8).color(TEXT_MUTED));
                                if quiet_chip(ui, "Apply Look", false, acc).clicked() { act.apply_preset = Some(i); }
                                ui.add_space(6.0);
                            }
                        }
                        PanelTab::ShaderStudio => {
                            ui.horizontal(|ui| {
                                if quiet_chip(ui, "Compile Live", false, acc).clicked() { act.compile_shader = Some(state.shader_editor_text.clone()); }
                                if quiet_chip(ui, "Reset", false, acc).clicked() {
                                    state.shader_editor_text = WORLD_SHADERS[world.bg_shader_idx].to_string();
                                    act.compile_shader = Some(state.shader_editor_text.clone());
                                }
                            });
                            if let Some(err) = &state.shader_error {
                                ui.label(RichText::new(err).monospace().size(8.8).color(Color32::from_rgb(255, 118, 96)));
                            }
                            ui.add(egui::TextEdit::multiline(&mut state.shader_editor_text).code_editor().desired_rows(26).desired_width(f32::INFINITY));
                        }
                        PanelTab::Lab => {
                            let mm_eq = 18.0 / (cam.fov.to_radians() * 0.5).tan().max(0.05);
                            ui.label(RichText::new(format!(
                                "Backend: {}\nGPU: {}\nExhibits: {} / {}\nVRAM: {:.1} MB\nLens: {:.0}mm ({:.1}°)\nMeshes: {} ({} tris)\nRender: {}×{} ({:.0}%)\nSPP: {}\nPDB {} · PubChem {} · arXiv {}",
                                info.backend, info.adapter_name, info.compiled_count, WORLDS.len(),
                                info.tex_vram_mb, mm_eq, cam.fov, info.loaded_meshes, info.active_mesh_tris,
                                info.render_w, info.render_h, info.res_scale * 100.0, info.spp,
                                dos.pdb.len(), dos.pubchem.len(), dos.arxiv.values().map(|v| v.len()).sum::<usize>()
                            )).font(FontId::monospace(9.2)).color(TEXT_SECONDARY));
                        }
                    });
                });
            });
    }

    // 8. Click-to-Inspect Observatory Card (moves cleanly opposite any open right sheet)
    let right_busy = state.panel_open || state.zoom_menu_open || state.menu_open;
    let insp_anchor = if right_busy { Align2::LEFT_TOP } else { Align2::RIGHT_BOTTOM };
    let insp_offset = if right_busy { [14.0, 52.0] } else { [-14.0, -56.0] };
    if world.id == "solar_system" {
        if let Some(bi) = state.inspected_solar_body {
            if let Some(fact) = solar::BODY_FACTS.get(bi) {
                let fc = accent_color(fact.accent);
                let (bpos, _) = solar::body_pos_and_radius(bi, state.world_time, state.param_a, state.param_b);
                let cam_dist = ((bpos[0] - cam.pos[0]).powi(2) + (bpos[1] - cam.pos[1]).powi(2) + (bpos[2] - cam.pos[2]).powi(2)).sqrt();
                egui::Area::new(egui::Id::unique("hz_inspector"))
                    .anchor(insp_anchor, insp_offset)
                    .order(egui::Order::Foreground)
                    .show(ctx, |ui| {
                        sheet_frame().inner_margin(12.0).show(ui, |ui| {
                            ui.set_width(268.0);
                            ui.horizontal(|ui| {
                                ui.vertical(|ui| {
                                    ui.spacing_mut().item_spacing.y = 1.0;
                                    ui.label(RichText::new(fact.name).font(bold_font(12.5)).color(fc));
                                    ui.label(RichText::new(fact.category).size(8.4).color(TEXT_MUTED));
                                });
                                ui.with_layout(egui::Layout::right_to_left(egui::Align::TOP), |ui| {
                                    if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                        state.inspected_solar_body = None;
                                    }
                                });
                            });
                            ui.add_space(4.0);
                            egui::Grid::new("insp_grid_v3").num_columns(2).spacing([10.0, 2.5]).show(ui, |ui| {
                                for (k, v) in [
                                    ("DIAMETER", fact.diameter_km),
                                    ("MASS", fact.mass),
                                    ("DISTANCE", fact.distance),
                                    ("ORBIT", fact.orbit_period),
                                    ("SPIN / TILT", fact.spin_tilt),
                                    ("GRAVITY", fact.gravity),
                                    ("TEMP", fact.temperature),
                                ] {
                                    ui.label(RichText::new(k).font(bold_font(7.4)).color(TEXT_MUTED));
                                    ui.label(RichText::new(v).font(FontId::monospace(8.5)).color(TEXT_PRIMARY));
                                    ui.end_row();
                                }
                                ui.label(RichText::new("RANGE").font(bold_font(7.4)).color(TEXT_MUTED));
                                ui.label(RichText::new(solar::format_scene_dist(cam_dist, state.param_b)).font(FontId::monospace(8.5)).color(fc));
                                ui.end_row();
                            });
                            ui.add_space(5.0);
                            ui.label(RichText::new(fact.summary).size(9.0).color(TEXT_SECONDARY));
                            ui.add_space(6.0);
                            ui.horizontal_wrapped(|ui| {
                                let is_locked = state.solar_focus == Some(bi);
                                if quiet_chip(ui, if is_locked { "Refit" } else { "Fly To" }, is_locked, fc).clicked() {
                                    act.focus_solar_body = Some(bi);
                                }
                                if let Some(pi) = fact.parent {
                                    if quiet_chip(ui, &format!("↑ {}", solar::body_short(pi)), false, fc).clicked() {
                                        act.focus_solar_body = Some(pi);
                                        state.inspected_solar_body = Some(pi);
                                    }
                                } else if !solar::child_moons(bi).is_empty() && quiet_chip(ui, "Frame Moons", false, fc).clicked() {
                                    act.frame_moons = true;
                                }
                                if quiet_chip(ui, "Origin", false, fc).clicked() {
                                    act.recenter_origin = true;
                                }
                            });
                            let moons = solar::child_moons(bi);
                            if !moons.is_empty() {
                                section_hdr(ui, &format!("MOONS ({})", moons.len()));
                                egui::ScrollArea::vertical().max_height(78.0).show(ui, |ui| {
                                    ui.horizontal_wrapped(|ui| {
                                        for &mi in moons {
                                            if quiet_chip(ui, solar::body_short(mi), state.solar_focus == Some(mi), fc).clicked() {
                                                state.inspected_solar_body = Some(mi);
                                                act.focus_solar_body = Some(mi);
                                            }
                                        }
                                    });
                                });
                            }
                        });
                    });
            }
        }
    } else if let Some(ip) = state.inspected_part.clone() {
        let pc = accent_color(ip.accent);
        egui::Area::new(egui::Id::unique("hz_part_inspector_v3"))
            .anchor(insp_anchor, insp_offset)
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                sheet_frame().inner_margin(12.0).show(ui, |ui| {
                    ui.set_width(276.0);
                    ui.horizontal(|ui| {
                        ui.vertical(|ui| {
                            ui.spacing_mut().item_spacing.y = 1.5;
                            ui.add(egui::Label::new(RichText::new(&ip.name).font(bold_font(11.6)).color(pc)).wrap());
                            ui.label(RichText::new(format!("{}  ·  {}", ip.category, world.name)).size(7.8).color(TEXT_MUTED));
                        });
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::TOP), |ui| {
                            if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                state.inspected_part = None;
                            }
                        });
                    });
                    if !ip.specs.is_empty() {
                        ui.add_space(5.0);
                        egui::Grid::new("part_grid_v3").num_columns(2).spacing([10.0, 2.5]).show(ui, |ui| {
                            for (k, v) in &ip.specs {
                                ui.label(RichText::new(*k).font(bold_font(7.4)).color(TEXT_MUTED));
                                ui.label(RichText::new(v).font(FontId::monospace(8.4)).color(TEXT_PRIMARY));
                                ui.end_row();
                            }
                        });
                    }
                    ui.add_space(5.0);
                    ui.add(egui::Label::new(RichText::new(ip.summary).size(9.0).color(TEXT_SECONDARY)).wrap());
                    ui.add_space(6.0);
                    ui.horizontal_wrapped(|ui| {
                        if quiet_chip(ui, "Zoom To Part", false, pc).clicked() {
                            act.focus_part = true;
                        }
                        if quiet_chip(ui, "Full Dossier", false, acc).clicked() {
                            close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Science;
                        }
                        if quiet_chip(ui, "Reset View", false, acc).clicked() {
                            act.reset_camera = true;
                        }
                    });
                });
            });
    } else if state.inspect_world_card {
        egui::Area::new(egui::Id::unique("hz_world_inspector_v3"))
            .anchor(insp_anchor, insp_offset)
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                sheet_frame().inner_margin(12.0).show(ui, |ui| {
                    ui.set_width(268.0);
                    ui.horizontal(|ui| {
                        ui.vertical(|ui| {
                            ui.spacing_mut().item_spacing.y = 1.0;
                            ui.label(RichText::new(format!("{} · {}", world.index, world.name)).font(bold_font(11.6)).color(acc));
                            ui.label(RichText::new(world.sci_badge).size(8.0).color(rcol));
                        });
                        ui.with_layout(egui::Layout::right_to_left(egui::Align::TOP), |ui| {
                            if ui.add(egui::Button::new(RichText::new("×").color(TEXT_MUTED)).fill(Color32::TRANSPARENT).stroke(Stroke::NONE)).clicked() {
                                state.inspect_world_card = false;
                            }
                        });
                    });
                    ui.add_space(4.0);
                    ui.label(RichText::new(world.science_note).size(9.2).color(TEXT_SECONDARY));
                    ui.add_space(6.0);
                    ui.horizontal_wrapped(|ui| {
                        if quiet_chip(ui, "Full Dossier", false, acc).clicked() {
                            close_right_sheets(state); state.panel_open = true; state.panel_tab = PanelTab::Science;
                        }
                        if quiet_chip(ui, "Zoom", state.zoom_menu_open, acc).clicked() {
                            close_right_sheets(state); state.zoom_menu_open = true;
                        }
                        if quiet_chip(ui, "Reset View", false, acc).clicked() {
                            act.reset_camera = true;
                        }
                    });
                });
            });
    }

    // 9. Clean Searchable Observatory Catalog Modal (`CATALOG` button or `Tab`)
    } // end if !state.home_open
    if state.atlas_open {
        egui::Area::new(egui::Id::unique("hz_catalog_backdrop"))
            .fixed_pos(rect.min)
            .order(egui::Order::Middle)
            .show(ctx, |ui| {
                let (bg, resp) = ui.allocate_exact_size(rect.size(), egui::Sense::click());
                ui.painter().rect_filled(bg, 0.0, Color32::from_rgba_unmultiplied(4, 6, 12, 145));
                if resp.clicked() {
                    state.atlas_open = false;
                    audio.play_ui(UiSound::DrawerClose, 0.0);
                }
            });

        let modal_w = (rect.width() - 96.0).clamp(520.0, 840.0);
        let card_w = ((modal_w - 24.0) / 4.0).max(118.0);
        egui::Window::new("OBSERVATORY CATALOG")
            .title_bar(false)
            .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
            .collapsible(false)
            .resizable(false)
            .order(egui::Order::Foreground)
            .frame(sheet_frame().inner_margin(16.0))
            .show(ctx, |ui| {
                ui.set_width(modal_w);
                ui.horizontal(|ui| {
                    ui.label(RichText::new("CATALOG").font(bold_font(12.5)).color(TEXT_PRIMARY));
                    ui.label(RichText::new("33 EXHIBITS · 4 REALMS").font(bold_font(8.2)).color(TEXT_MUTED));
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        if ui.add(egui::Button::new(RichText::new("ESC").font(bold_font(8.0)).color(TEXT_MUTED)).fill(SURFACE_ROW).stroke(Stroke::NONE).corner_radius(6.0)).clicked() {
                            state.atlas_open = false;
                            audio.play_ui(UiSound::DrawerClose, 0.0);
                        }
                    });
                });
                ui.add_space(6.0);
                ui.horizontal(|ui| {
                    for r in [DockRealm::All, DockRealm::Featured, DockRealm::Cosmos, DockRealm::Astro, DockRealm::Bio, DockRealm::Chem] {
                        if quiet_chip(ui, r.label(), state.dock_realm == r, acc).clicked() {
                            state.dock_realm = r;
                            audio.play_ui(UiSound::Tab, 0.0);
                        }
                    }
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        if !state.atlas_search.is_empty() && ui.small_button("×").clicked() {
                            state.atlas_search.clear();
                        }
                        ui.add(egui::TextEdit::singleline(&mut state.atlas_search).hint_text("Search sun, saturn, dna, bh...").desired_width(210.0));
                    });
                });
                ui.add_space(8.0);
                let needle = state.atlas_search.trim().to_lowercase();
                egui::ScrollArea::vertical().max_height((rect.height() - 210.0).max(240.0)).show(ui, |ui| {
                    egui::Grid::new("catalog_grid_v3").num_columns(4).spacing([8.0, 8.0]).show(ui, |ui| {
                        let mut shown = 0usize;
                        for (i, w) in WORLDS.iter().enumerate() {
                            let realm_ok = match state.dock_realm {
                                DockRealm::Featured => w.featured,
                                DockRealm::Cosmos => w.realm == "COSMOS",
                                DockRealm::Astro => w.realm == "ASTRO",
                                DockRealm::Bio => w.realm == "BIO",
                                DockRealm::Chem => w.realm == "CHEM",
                                DockRealm::All => true,
                            };
                            if !realm_ok { continue; }
                            if !needle.is_empty()
                                && !w.name.to_lowercase().contains(&needle)
                                && !w.tagline.to_lowercase().contains(&needle)
                                && !w.science_note.to_lowercase().contains(&needle)
                                && !w.realm.to_lowercase().contains(&needle)
                                && !w.id.to_lowercase().contains(&needle)
                            {
                                continue;
                            }
                            let wa = accent_color(w.accent);
                            let active = i == state.world_idx;
                            let btn = egui::Button::new(
                                RichText::new(format!("{} · {}\n{}", w.index, w.name, w.realm))
                                    .size(9.0)
                                    .color(if active { TEXT_PRIMARY } else { Color32::from_rgb(206, 216, 232) }),
                            )
                                .min_size(Vec2::new(card_w, 40.0))
                                .fill(if active { wa.gamma_multiply(0.24) } else { SURFACE_ROW })
                                .stroke(Stroke::new(1.0, if active { wa.gamma_multiply(0.75) } else { BORDER_SUBTLE }))
                                .corner_radius(9.0);
                            if ui.add(btn).on_hover_text(w.tagline).clicked() {
                                act.switch_world = Some(i);
                                state.atlas_open = false;
                                state.home_open = false;
                            }
                            shown += 1;
                            if shown % 4 == 0 { ui.end_row(); }
                        }
                    });
                });
            });
    }

    // 9b. Dedicated Settings Modal (`SETTINGS` on Home Screen or `≡` → Settings)
    if state.settings_open && !state.home_open {
        draw_settings_screen(ctx, state, info, audio, rect, acc, &mut act);
    }

    // 10. Quiet Floating Toast Pill
    if state.sim_time < state.toast_until && !state.toast_msg.is_empty() {
        egui::Area::new(egui::Id::unique("hz_toast_v3"))
            .anchor(Align2::CENTER_TOP, [0.0, 14.0])
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                pill_frame().inner_margin(egui::Margin::symmetric(12, 5)).show(ui, |ui| {
                    ui.label(RichText::new(&state.toast_msg).font(bold_font(9.2)).color(TEXT_PRIMARY));
                });
            });
    }

    state.last_hover_id = hovered_now;
    act
}
