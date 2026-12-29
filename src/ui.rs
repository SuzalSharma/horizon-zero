//! HORIZON // ZERO v2 — Multi-Domain Glassmorphic Observatory HUD
//! Features: Realm-Filtered Dock (FEATURED / COSMOS / ASTRO 3D / BIO PDB / CHEM 3D / ALL 33),
//! Domain-Aware Telemetry Card, Real RCSB PDB + PubChem + arXiv Science Dossier Panel,
//! Pilot Cockpit, 33-World Genesis Atlas, Live WGSL Studio & Diagnostics.

use crate::audio::AudioEngine;
use crate::camera::Camera;
use crate::dossier;
use crate::engine::{EngineInfo, WORLD_SHADERS};
use crate::physics::GeodesicSim;
use crate::state::{ActiveLab, AppState, DockRealm, PanelTab};
use crate::worlds::{PRESETS, WORLDS};
use egui::{Align2, Color32, FontId, Pos2, Rect, RichText, Stroke, Vec2};

pub struct UiActions {
    pub switch_world: Option<usize>,
    pub apply_preset: Option<usize>,
    pub launch_probe: bool,
    pub clear_probes: bool,
    pub toggle_audio: bool,
    pub capture_png: bool,
    pub compile_shader: Option<String>,
    pub reset_camera: bool,
    pub reset_res: bool,
    pub settings_dirty: bool,
    pub audio_dirty: bool,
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
            compile_shader: None,
            reset_camera: false,
            reset_res: false,
            settings_dirty: false,
            audio_dirty: false,
        }
    }
}

fn accent_color(rgb: [u8; 3]) -> Color32 {
    Color32::from_rgb(rgb[0], rgb[1], rgb[2])
}

fn bold_font(size: f32) -> FontId {
    FontId::new(size, egui::FontFamily::Name("bold".into()))
}

fn glass_frame(accent: Color32) -> egui::Frame {
    egui::Frame::NONE
        .fill(Color32::from_rgba_unmultiplied(7, 11, 21, 216))
        .stroke(Stroke::new(1.0, accent.gamma_multiply(0.32)))
        .corner_radius(10.0)
        .inner_margin(10.0)
}

fn realm_color(realm: &str) -> Color32 {
    match realm {
        "ASTRO" => Color32::from_rgb(255, 204, 72),
        "BIO" => Color32::from_rgb(56, 245, 148),
        "CHEM" => Color32::from_rgb(88, 198, 255),
        _ => Color32::from_rgb(255, 157, 74),
    }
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

    // 3D RK4 Geodesic Probe Trails
    if state.show_probes && state.active_lab == ActiveLab::None && world.supports_probes && !geodesic.probes.is_empty() {
        let core_r = match world.id { "corona" => 2.42, "gargantua" => 1.38, "wormhole" => 1.45, _ => 0.72 };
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
        painter.line_segment([Pos2::new(c.x - rad, c.y), Pos2::new(c.x - rad * 0.45, c.y)], Stroke::new(1.5, acc.gamma_multiply(0.8)));
        painter.line_segment([Pos2::new(c.x + rad * 0.45, c.y), Pos2::new(c.x + rad, c.y)], Stroke::new(1.5, acc.gamma_multiply(0.8)));
        painter.line_segment([Pos2::new(c.x, c.y - rad), Pos2::new(c.x, c.y - rad * 0.45)], Stroke::new(1.5, acc.gamma_multiply(0.8)));
        painter.line_segment([Pos2::new(c.x, c.y + rad * 0.45), Pos2::new(c.x, c.y + rad)], Stroke::new(1.5, acc.gamma_multiply(0.8)));
        let drift = (state.earth_clock - state.ship_clock).max(0.0);
        painter.text(
            Pos2::new(c.x, rect.top() + 58.0),
            Align2::CENTER_CENTER,
            format!("PILOT · {}   |   SHIP τ {:05.1}s   |   EARTH t {:05.1}s   |   DRIFT +{:.2}s   |   γ {:.2}",
                world.name, state.ship_clock, state.earth_clock, drift, 1.0 / tel.time_dilation.max(0.01)),
            FontId::monospace(11.5),
            acc,
        );
    }

    if state.hud_hidden || state.active_lab != ActiveLab::None {
        return act;
    }

    // 1. Top-Left Brand + Realm Pill + Active World Badge
    egui::Area::new(egui::Id::unique("hz_brand"))
        .anchor(Align2::LEFT_TOP, [14.0, 14.0])
        .constrain(true)
        .show(ctx, |ui| {
            glass_frame(acc)
                .inner_margin(egui::Margin::symmetric(11, 8))
                .show(ui, |ui| {
                    ui.set_max_width(470.0);
                    ui.horizontal(|ui| {
                        let (bar, _) = ui.allocate_exact_size(Vec2::new(3.0, 31.0), egui::Sense::hover());
                        ui.painter().rect_filled(bar, 2.0, acc);
                        ui.add_space(4.0);
                        ui.vertical(|ui| {
                            ui.spacing_mut().item_spacing.y = 1.0;
                            ui.label(RichText::new("HORIZON // ZERO v2").font(bold_font(12.5)).color(Color32::WHITE));
                            ui.label(RichText::new(world.sci_badge).font(bold_font(8.2)).color(rcol));
                        });
                        ui.add_space(4.0);
                        let (sep, _) = ui.allocate_exact_size(Vec2::new(1.0, 26.0), egui::Sense::hover());
                        ui.painter().rect_filled(sep, 0.5, Color32::from_rgba_unmultiplied(255, 255, 255, 42));
                        ui.add_space(4.0);
                        ui.vertical(|ui| {
                            ui.spacing_mut().item_spacing.y = 1.0;
                            ui.horizontal(|ui| {
                                ui.label(RichText::new(format!("{} · {}", world.index, world.name)).font(bold_font(11.5)).color(acc));
                                egui::Frame::NONE
                                    .fill(rcol.gamma_multiply(0.18))
                                    .stroke(Stroke::new(0.8, rcol.gamma_multiply(0.55)))
                                    .corner_radius(4.0)
                                    .inner_margin(egui::Margin::symmetric(4, 1))
                                    .show(ui, |ui| {
                                        ui.label(RichText::new(world.realm).font(bold_font(7.5)).color(rcol));
                                    });
                            });
                            ui.label(RichText::new(world.tagline).size(9.0).color(Color32::from_rgb(176, 190, 214)));
                        });
                    });
                });
        });

    // 2. Top-Right Action Toolbar
    egui::Area::new(egui::Id::unique("hz_toolbar"))
        .anchor(Align2::RIGHT_TOP, [-14.0, 14.0])
        .constrain(true)
        .show(ctx, |ui| {
            egui::Frame::NONE
                .fill(Color32::from_rgba_unmultiplied(7, 11, 21, 198))
                .stroke(Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 26)))
                .corner_radius(10.0)
                .inner_margin(egui::Margin::symmetric(5, 4))
                .show(ui, |ui| {
                    ui.spacing_mut().item_spacing.x = 3.0;
                    ui.spacing_mut().button_padding = Vec2::new(8.0, 4.0);
                    ui.horizontal(|ui| {
                        let btn = |ui: &mut egui::Ui, label: &str, on: bool| {
                            let fill = if on { acc.gamma_multiply(0.28) } else { Color32::from_rgba_unmultiplied(20, 28, 44, 150) };
                            let strk = if on { Stroke::new(1.0, acc.gamma_multiply(0.9)) } else { Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 20)) };
                            let fg = if on { Color32::WHITE } else { Color32::from_rgb(206, 216, 232) };
                            ui.add(egui::Button::new(RichText::new(label).font(bold_font(9.5)).color(fg)).fill(fill).stroke(strk).corner_radius(6.0)).clicked()
                        };
                        if btn(ui, "ATLAS", state.atlas_open) { state.atlas_open = !state.atlas_open; }
                        if btn(ui, "SCI", state.panel_open && state.panel_tab == PanelTab::Science) {
                            if state.panel_open && state.panel_tab == PanelTab::Science { state.panel_open = false; }
                            else { state.panel_open = true; state.panel_tab = PanelTab::Science; }
                        }
                        if btn(ui, "PILOT", state.pilot_mode) { state.pilot_mode = !state.pilot_mode; }
                        if btn(ui, "FLUID", state.active_lab == ActiveLab::Fluid) { state.active_lab = ActiveLab::Fluid; }
                        if btn(ui, "GAME", state.active_lab == ActiveLab::Slingshot) { state.active_lab = ActiveLab::Slingshot; }
                        if btn(ui, "AUDIO", state.audio_enabled) { act.toggle_audio = true; }
                        if btn(ui, "CINEMA", state.director_mode) { state.director_mode = !state.director_mode; state.cinema_bars = state.director_mode; }
                        if btn(ui, "PNG", false) { act.capture_png = true; }
                        if btn(ui, "CTRL", state.panel_open && state.panel_tab == PanelTab::Controls) {
                            if state.panel_open && state.panel_tab == PanelTab::Controls { state.panel_open = false; }
                            else { state.panel_open = true; state.panel_tab = PanelTab::Controls; }
                        }
                        if btn(ui, "HIDE", false) { state.hud_hidden = true; }
                    });
                });
        });

    // 3. Bottom-Left Domain-Aware Telemetry Card (strictly 232px wide!)
    let tel = geodesic.compute_telemetry(cam, world);
    let dos = dossier::get();
    egui::Area::new(egui::Id::unique("hz_telemetry"))
        .anchor(Align2::LEFT_BOTTOM, [14.0, -90.0])
        .constrain(true)
        .show(ctx, |ui| {
            glass_frame(acc)
                .inner_margin(egui::Margin::symmetric(11, 9))
                .show(ui, |ui| {
                    let card_w = 232.0;
                    ui.set_width(card_w);
                    ui.set_max_width(card_w);

                    let (hdr, _) = ui.allocate_exact_size(Vec2::new(card_w, 18.0), egui::Sense::hover());
                    let hp = ui.painter_at(hdr);
                    let hdr_title = match world.realm {
                        "BIO" => "RCSB PDB TELEMETRY",
                        "CHEM" => "PUBCHEM 3D DATA",
                        "ASTRO" => "BLENDER PBR METRICS",
                        _ => "RELATIVISTIC TELEMETRY",
                    };
                    hp.text(Pos2::new(hdr.left(), hdr.center().y), Align2::LEFT_CENTER, hdr_title, bold_font(8.8), rcol);
                    let stat = if world.id == "cycles" { format!("{:.0} FPS · {} SPP", fps, info.spp) } else { format!("{:.0} FPS", fps) };
                    let pill_w = if world.id == "cycles" { 102.0 } else { 54.0 };
                    let pill_r = Rect::from_min_max(Pos2::new(hdr.right() - pill_w, hdr.top()), Pos2::new(hdr.right(), hdr.bottom()));
                    let ok_col = Color32::from_rgb(76, 240, 172);
                    hp.rect_filled(pill_r, 9.0, Color32::from_rgba_unmultiplied(18, 62, 46, 200));
                    hp.rect_stroke(pill_r, 9.0, Stroke::new(1.0, ok_col.gamma_multiply(0.55)), egui::StrokeKind::Inside);
                    hp.text(pill_r.center(), Align2::CENTER_CENTER, stat, bold_font(8.8), ok_col);

                    ui.add_space(6.0);
                    let lbl_col = Color32::from_rgb(138, 154, 182);
                    let rows: [(&str, String, &str, String); 2] = match world.realm {
                        "BIO" => {
                            let pe = dos.pdb.iter().find(|e| e.rcsb_id == world.dossier_id);
                            let res = pe.and_then(|e| e.rcsb_entry_info.resolution_combined.as_ref()?.first().copied()).map(|v| format!("{v:.2} Å")).unwrap_or("—".into());
                            let atoms = pe.and_then(|e| e.rcsb_entry_info.deposited_atom_count).map(|v| format!("{v}")).unwrap_or("—".into());
                            let mw = pe.and_then(|e| e.rcsb_entry_info.molecular_weight).map(|v| format!("{v:.1} kDa")).unwrap_or("—".into());
                            [("PDB ID", world.dossier_id.to_string(), "RESOLUTION", res),
                             ("ATOMS", atoms, "MASS", mw)]
                        }
                        "CHEM" => {
                            let cid_n: u64 = world.dossier_id.parse().unwrap_or(0);
                            let pc = dos.pubchem.iter().find(|c| c.cid == cid_n);
                            let form = pc.and_then(|c| c.formula.clone()).unwrap_or("—".into());
                            let mw = pc.and_then(|c| c.mw.clone()).map(|v| format!("{v} g/m")).unwrap_or("—".into());
                            let xl = pc.and_then(|c| c.xlogp).map(|v| format!("{v:.1}")).unwrap_or("—".into());
                            let tp = pc.and_then(|c| c.tpsa).map(|v| format!("{v:.1}")).unwrap_or("—".into());
                            [("FORMULA", form, "MOL WEIGHT", mw),
                             ("XLogP", xl, "TPSA (Å²)", tp)]
                        }
                        "ASTRO" => {
                            [("TRIANGLES", format!("{}", info.active_mesh_tris), "BACKEND", info.backend.clone()),
                             ("PIPELINE", "GGX PBR".into(), "DEPTH", "Depth32F".into())]
                        }
                        _ => {
                            [("RADIUS r/rₛ", format!("{:.2}", tel.r_ratio), "TIME dτ/dt", format!("{:.3}", tel.time_dilation)),
                             ("ESCAPE v/c", format!("{:.3}", tel.esc_v), "REDSHIFT z", format!("{:.3}", tel.redshift))]
                        }
                    };

                    egui::Grid::new("tel_grid").num_columns(2).min_col_width(114.0).spacing([6.0, 2.0]).show(ui, |ui| {
                        for (i, (la, va, lb, vb)) in rows.iter().enumerate() {
                            ui.label(RichText::new(*la).size(8.2).color(lbl_col));
                            ui.label(RichText::new(*lb).size(8.2).color(lbl_col));
                            ui.end_row();
                            ui.label(RichText::new(va).font(FontId::monospace(11.5)).color(if i == 0 { acc } else { Color32::WHITE }));
                            ui.label(RichText::new(vb).font(FontId::monospace(11.5)).color(Color32::WHITE));
                            ui.end_row();
                            if i == 0 { ui.add_space(3.0); ui.add_space(3.0); ui.end_row(); }
                        }
                    });

                    ui.add_space(6.0);
                    let (sr, _) = ui.allocate_exact_size(Vec2::new(card_w, 24.0), egui::Sense::hover());
                    let sp = ui.painter_at(sr);
                    sp.rect_filled(sr, 5.0, Color32::from_rgba_unmultiplied(2, 5, 12, 130));
                    sp.rect_stroke(sr, 5.0, Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 16)), egui::StrokeKind::Inside);
                    if state.fps_history.len() > 1 {
                        let n = state.fps_history.len() as f32;
                        let pts: Vec<Pos2> = state.fps_history.iter().enumerate().map(|(i, &f)| {
                            Pos2::new(sr.left() + 2.0 + (i as f32 / (n - 1.0)) * (sr.width() - 4.0),
                                      sr.bottom() - 2.0 - (f / 120.0).clamp(0.0, 1.0) * (sr.height() - 4.0))
                        }).collect();
                        for w in pts.windows(2) {
                            sp.line_segment([w[0], w[1]], Stroke::new(1.5, acc));
                        }
                    }
                    if tel.in_photon_zone && world.realm == "COSMOS" {
                        ui.add_space(2.0);
                        ui.label(RichText::new("⚠ PHOTON SPHERE PROXIMITY").font(bold_font(8.5)).color(Color32::from_rgb(255, 112, 84)));
                    }
                });
        });

    // 4. Bottom Realm-Filtered Dock (Clean Tabs + Spacious World Pills!)
    egui::Area::new(egui::Id::unique("hz_dock"))
        .anchor(Align2::CENTER_BOTTOM, [0.0, -8.0])
        .constrain(true)
        .show(ctx, |ui| {
            ui.vertical_centered(|ui| {
                ui.spacing_mut().item_spacing.y = 4.0;
                // Tiny realm selector strip
                egui::Frame::NONE
                    .fill(Color32::from_rgba_unmultiplied(7, 11, 21, 206))
                    .stroke(Stroke::new(1.0, Color32::from_rgba_unmultiplied(255, 255, 255, 24)))
                    .corner_radius(8.0)
                    .inner_margin(egui::Margin::symmetric(4, 2))
                    .show(ui, |ui| {
                        ui.spacing_mut().item_spacing.x = 3.0;
                        ui.spacing_mut().button_padding = Vec2::new(8.0, 2.0);
                        ui.horizontal(|ui| {
                            for r in [DockRealm::Featured, DockRealm::Astro, DockRealm::Bio, DockRealm::Chem, DockRealm::Cosmos, DockRealm::All] {
                                let on = state.dock_realm == r;
                                let tc = match r {
                                    DockRealm::Astro => Color32::from_rgb(255, 204, 72),
                                    DockRealm::Bio => Color32::from_rgb(56, 245, 148),
                                    DockRealm::Chem => Color32::from_rgb(88, 198, 255),
                                    DockRealm::Cosmos => Color32::from_rgb(255, 157, 74),
                                    _ => acc,
                                };
                                let fill = if on { tc.gamma_multiply(0.24) } else { Color32::TRANSPARENT };
                                let strk = if on { Stroke::new(1.0, tc.gamma_multiply(0.75)) } else { Stroke::NONE };
                                if ui.add(egui::Button::new(RichText::new(r.label()).font(bold_font(8.2)).color(if on { Color32::WHITE } else { Color32::from_rgb(160, 175, 200) })).fill(fill).stroke(strk).corner_radius(5.0)).clicked() {
                                    state.dock_realm = r;
                                }
                            }
                        });
                    });

                // Filtered world pills
                let indices: Vec<usize> = WORLDS.iter().enumerate().filter(|(_, w)| match state.dock_realm {
                    DockRealm::Featured => w.featured,
                    DockRealm::Cosmos => w.realm == "COSMOS",
                    DockRealm::Astro => w.realm == "ASTRO",
                    DockRealm::Bio => w.realm == "BIO",
                    DockRealm::Chem => w.realm == "CHEM",
                    DockRealm::All => true,
                }).map(|(i, _)| i).collect();

                glass_frame(acc)
                    .inner_margin(egui::Margin::symmetric(5, 4))
                    .show(ui, |ui| {
                        egui::ScrollArea::horizontal()
                            .max_width((rect.width() - 28.0).max(420.0))
                            .show(ui, |ui| {
                                ui.spacing_mut().item_spacing.x = 3.5;
                                ui.spacing_mut().button_padding = Vec2::new(6.0, 2.5);
                                let pill_w = if state.dock_realm == DockRealm::All { 40.0 } else if state.dock_realm == DockRealm::Cosmos { 46.0 } else { 64.0 };
                                ui.horizontal(|ui| {
                                    for i in indices {
                                        let w = &WORLDS[i];
                                        let active = i == state.world_idx;
                                        let wa = accent_color(w.accent);
                                        let fill = if active { wa.gamma_multiply(0.28) } else { Color32::from_rgba_unmultiplied(16, 22, 36, 130) };
                                        let strk = if active { Stroke::new(1.1, wa) } else { Stroke::new(0.8, Color32::from_rgba_unmultiplied(255, 255, 255, 14)) };
                                        let label_col = if active { Color32::WHITE } else { Color32::from_rgb(174, 188, 212) };
                                        let max_ch = if pill_w < 50.0 { 6 } else { 9 };
                                        let short: String = w.short_name.chars().take(max_ch).collect();
                                        let txt = format!("{}\n{}", w.index, short);
                                        if ui.add(
                                            egui::Button::new(RichText::new(txt).font(bold_font(8.0)).color(label_col))
                                                .min_size(Vec2::new(pill_w, 28.0))
                                                .fill(fill)
                                                .stroke(strk)
                                                .corner_radius(6.0),
                                        ).on_hover_text(format!("{} · {} [{}] — {}", w.index, w.name, w.sci_badge, w.tagline)).clicked() {
                                            act.switch_world = Some(i);
                                        }
                                    }
                                });
                            });
                    });
            });
        });

    // 5. Right-Side Glassmorphic Control / Worlds / Presets / REAL SCIENCE DOSSIER / WGSL Studio / Lab Drawer
    if state.panel_open {
        egui::Area::new(egui::Id::unique("hz_panel"))
            .anchor(Align2::RIGHT_TOP, [-12.0, 52.0])
            .order(egui::Order::Foreground)
            .show(ctx, |ui| {
                egui::Frame::NONE
                    .fill(Color32::from_rgba_unmultiplied(8, 12, 24, 236))
                    .stroke(Stroke::new(1.0, acc.gamma_multiply(0.32)))
                    .corner_radius(10.0)
                    .inner_margin(12.0)
                    .show(ui, |ui| {
                        ui.set_width(316.0);
                        ui.set_max_height((rect.height() - 140.0).max(260.0));
                        ui.horizontal_wrapped(|ui| {
                            for (tab, lbl) in [
                                (PanelTab::Science, "SCI"),
                                (PanelTab::Controls, "CTRL"),
                                (PanelTab::Worlds, "WORLDS"),
                                (PanelTab::Presets, "PRESETS"),
                                (PanelTab::ShaderStudio, "WGSL"),
                                (PanelTab::Lab, "LAB"),
                            ] {
                                if crate::labs::lab_chip(ui, lbl, state.panel_tab == tab) {
                                    state.panel_tab = tab;
                                    if tab == PanelTab::ShaderStudio && state.shader_editor_text.is_empty() {
                                        state.shader_editor_text = WORLD_SHADERS[world.bg_shader_idx].to_string();
                                    }
                                }
                            }
                        });
                        ui.separator();

                        egui::ScrollArea::vertical().show(ui, |ui| match state.panel_tab {
                            PanelTab::Science => {
                                ui.label(RichText::new(format!("{} · {}", world.index, world.name)).font(bold_font(13.5)).color(acc));
                                ui.label(RichText::new(world.sci_badge).font(bold_font(9.5)).color(rcol));
                                ui.add_space(4.0);
                                ui.label(RichText::new(world.science_note).size(11.0).color(Color32::from_rgb(212, 222, 238)));
                                ui.add_space(8.0);

                                if world.realm == "BIO" {
                                    if let Some(pe) = dos.pdb.iter().find(|e| e.rcsb_id == world.dossier_id) {
                                        glass_frame(rcol).inner_margin(8.0).show(ui, |ui| {
                                            ui.label(RichText::new("RCSB PDB METADATA").font(bold_font(9.5)).color(rcol));
                                            ui.label(RichText::new(&pe.struct_info.title).size(10.0).color(Color32::WHITE));
                                            let meth = pe.exptl.first().map(|x| x.method.as_str()).unwrap_or("—");
                                            let res = pe.rcsb_entry_info.resolution_combined.as_ref().and_then(|v| v.first()).copied().unwrap_or(0.0);
                                            let atoms = pe.rcsb_entry_info.deposited_atom_count.unwrap_or(0);
                                            let mw = pe.rcsb_entry_info.molecular_weight.unwrap_or(0.0);
                                            ui.label(RichText::new(format!("Method: {meth}\nResolution: {res:.2} Å\nAtoms: {atoms}\nWeight: {mw:.2} kDa")).monospace().size(9.5));
                                            if let Some(cit) = &pe.rcsb_primary_citation {
                                                ui.add_space(4.0);
                                                ui.label(RichText::new(format!("Citation: {} ({})", cit.rcsb_journal_abbrev.clone().unwrap_or_default(), cit.year.unwrap_or(0))).size(9.0).color(Color32::from_rgb(170, 188, 214)));
                                            }
                                        });
                                        ui.add_space(6.0);
                                    }
                                } else if world.realm == "CHEM" {
                                    let cid_n: u64 = world.dossier_id.parse().unwrap_or(0);
                                    if let Some(pc) = dos.pubchem.iter().find(|c| c.cid == cid_n) {
                                        glass_frame(rcol).inner_margin(8.0).show(ui, |ui| {
                                            ui.label(RichText::new(format!("PUBCHEM CID {}", pc.cid)).font(bold_font(9.5)).color(rcol));
                                            ui.label(RichText::new(format!(
                                                "Name: {}\nFormula: {}\nMol Weight: {} g/mol\nXLogP: {}\nTPSA: {} Å²\nH-Bond D/A: {} / {}",
                                                pc.title.clone().unwrap_or_default(),
                                                pc.formula.clone().unwrap_or_default(),
                                                pc.mw.clone().unwrap_or_default(),
                                                pc.xlogp.map(|v| format!("{v:.1}")).unwrap_or("—".into()),
                                                pc.tpsa.map(|v| format!("{v:.1}")).unwrap_or("—".into()),
                                                pc.hbd.unwrap_or(0),
                                                pc.hba.unwrap_or(0),
                                            )).monospace().size(9.5));
                                        });
                                        ui.add_space(6.0);
                                    }
                                }

                                if let Some(papers) = dos.arxiv.get(world.arxiv_topic) {
                                    if !papers.is_empty() {
                                        ui.label(RichText::new("ARXIV LITERATURE").font(bold_font(9.5)).color(acc));
                                        for p in papers {
                                            glass_frame(acc).inner_margin(7.0).show(ui, |ui| {
                                                ui.label(RichText::new(&p.title).font(bold_font(9.5)).color(Color32::WHITE));
                                                let auth = p.authors.iter().take(2).cloned().collect::<Vec<_>>().join(", ");
                                                let yr = p.published.chars().take(10).collect::<String>();
                                                ui.label(RichText::new(format!("{auth} · {yr}")).size(8.5).color(Color32::from_rgb(165, 180, 206)));
                                                if let Some(url) = &p.pdf_url {
                                                    ui.label(RichText::new(url).monospace().size(8.0).color(rcol));
                                                }
                                            });
                                            ui.add_space(4.0);
                                        }
                                    }
                                }
                            }
                            PanelTab::Controls => {
                                ui.label(RichText::new("WORLD PARAMETERS").size(10.5).strong().color(acc));
                                if ui.add(egui::Slider::new(&mut state.param_a, 0.0..=1.0).text(world.param_labels[0])).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.param_b, 0.0..=1.0).text(world.param_labels[1])).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.param_c, 0.0..=1.0).text(world.param_labels[2])).changed() { act.settings_dirty = true; }
                                ui.add(egui::Slider::new(&mut state.time_scale, 0.0..=2.5).text("Time Scale"));
                                ui.add(egui::Slider::new(&mut state.settings.seed, 0.1..=99.0).text("Seed"));
                                ui.separator();

                                ui.label(RichText::new("OPTICS & POST (AgX Punchy)").size(10.5).strong().color(acc));
                                if ui.add(egui::Slider::new(&mut state.settings.exposure, 0.4..=1.8).text("Exposure")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.bloom, 0.0..=1.2).text("Bloom")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.chroma, 0.0..=1.2).text("Chromatic Ab.")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.flare, 0.0..=1.4).text("Anamorphic Flare")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.sharpness, 0.0..=1.0).text("CAS Sharpness")).changed() { act.settings_dirty = true; }
                                if ui.add(egui::Slider::new(&mut state.settings.grain, 0.0..=1.0).text("Film Grain")).changed() { act.settings_dirty = true; }
                                ui.separator();

                                ui.label(RichText::new("QUALITY & RENDERING").size(10.5).strong().color(acc));
                                ui.horizontal(|ui| {
                                    for (q, lbl) in [(0, "FAST"), (1, "MED"), (2, "HIGH"), (3, "ULTRA")] {
                                        if crate::labs::lab_chip(ui, lbl, state.settings.quality == q) {
                                            state.settings.quality = q;
                                            act.reset_res = true;
                                            act.settings_dirty = true;
                                        }
                                    }
                                });
                                if ui.checkbox(&mut state.settings.auto_res, "AUTO-RES (hysteresis)").changed() { act.settings_dirty = true; }
                                if ui.checkbox(&mut state.settings.use_taa, "TAA / SPP Accumulation").changed() { act.settings_dirty = true; }
                                if ui.checkbox(&mut state.settings.show_particles, "GPU Stardust Motes").changed() { act.settings_dirty = true; }
                                ui.checkbox(&mut state.show_probes, "RK4 Probes Overlay");
                                ui.checkbox(&mut state.paused, "Pause Simulation");
                                ui.horizontal(|ui| {
                                    if ui.button("LAUNCH RING").clicked() { act.launch_probe = true; }
                                    if ui.button("CLEAR").clicked() { act.clear_probes = true; }
                                    if ui.button("RESET CAM").clicked() { act.reset_camera = true; }
                                });
                                ui.separator();
                                ui.label(RichText::new("AUDIO SYNTH").size(10.5).strong().color(acc));
                                if ui.add(egui::Slider::new(&mut state.settings.volume, 0.0..=1.0).text("Volume")).changed() {
                                    act.audio_dirty = true;
                                    act.settings_dirty = true;
                                }
                                ui.horizontal(|ui| {
                                    for (k, lbl) in [("dmin", "D MIN"), ("clyd", "C LYD"), ("aaeo", "A AEO"), ("fshm", "F# MIN")] {
                                        if crate::labs::lab_chip(ui, lbl, state.settings.audio_key == k) {
                                            state.settings.audio_key = k.to_string();
                                            act.audio_dirty = true;
                                            act.settings_dirty = true;
                                        }
                                    }
                                });
                            }
                            PanelTab::Worlds => {
                                for (i, w) in WORLDS.iter().enumerate() {
                                    if ui.selectable_label(i == state.world_idx, format!("{} · {} [{}]", w.index, w.name, w.realm)).clicked() {
                                        act.switch_world = Some(i);
                                    }
                                }
                            }
                            PanelTab::Presets => {
                                for (i, p) in PRESETS.iter().enumerate() {
                                    glass_frame(acc).inner_margin(8.0).show(ui, |ui| {
                                        ui.label(RichText::new(p.name).strong().color(acc));
                                        ui.label(RichText::new(p.desc).size(10.0).color(Color32::from_rgb(190, 202, 224)));
                                        if ui.button("APPLY PRESET").clicked() { act.apply_preset = Some(i); }
                                    });
                                    ui.add_space(5.0);
                                }
                            }
                            PanelTab::ShaderStudio => {
                                ui.label(RichText::new(format!("LIVE WGSL STUDIO // {}", world.name)).size(11.0).strong().color(acc));
                                ui.horizontal(|ui| {
                                    if ui.button("COMPILE LIVE").clicked() { act.compile_shader = Some(state.shader_editor_text.clone()); }
                                    if ui.button("RELOAD DEFAULT").clicked() {
                                        state.shader_editor_text = WORLD_SHADERS[world.bg_shader_idx].to_string();
                                        act.compile_shader = Some(state.shader_editor_text.clone());
                                    }
                                });
                                if let Some(err) = &state.shader_error {
                                    ui.label(RichText::new(err).monospace().size(9.5).color(Color32::from_rgb(255, 110, 96)));
                                }
                                ui.add(egui::TextEdit::multiline(&mut state.shader_editor_text).code_editor().desired_rows(26).desired_width(f32::INFINITY));
                            }
                            PanelTab::Lab => {
                                ui.label(RichText::new("ENGINE DIAGNOSTICS").size(11.0).strong().color(acc));
                                ui.label(RichText::new(format!(
                                    "BACKEND: {}\nGPU: {}\nHDR: {}\nWORLDS: {} / {} COMPILED\n3D MESHES: {} LOADED\nACTIVE TRIS: {}\nRENDER: {}×{} ({:.0}%)\nSPP ACCUM: {}\nPDB: {} | PUBCHEM: {} | ARXIV: {}",
                                    info.backend, info.adapter_name, info.hdr_format,
                                    info.compiled_count, WORLDS.len(),
                                    info.loaded_meshes, info.active_mesh_tris,
                                    info.render_w, info.render_h, info.res_scale * 100.0,
                                    info.spp,
                                    dos.pdb.len(), dos.pubchem.len(), dos.arxiv.values().map(|v| v.len()).sum::<usize>()
                                )).monospace().size(9.8));
                                ui.separator();
                                for (kind, lbl) in [
                                    (ActiveLab::Fluid, "U · FLUID LAB"),
                                    (ActiveLab::Slingshot, "O · SLINGSHOT GAME"),
                                    (ActiveLab::NBody, "N · 3D N-BODY"),
                                    (ActiveLab::Turing, "B · TURING LAB"),
                                    (ActiveLab::Physarum, "L · PHYSARUM SWARM"),
                                    (ActiveLab::Sequencer, "J · SEQUENCER"),
                                    (ActiveLab::Fractal, "Z · FRACTAL ZOOM"),
                                    (ActiveLab::Boids, "K · 3D BOIDS"),
                                    (ActiveLab::Life, "X · GPU LIFE"),
                                    (ActiveLab::Chaos, "Y · CHAOS LAB"),
                                ] {
                                    if ui.button(lbl).clicked() {
                                        state.active_lab = kind;
                                        state.panel_open = false;
                                    }
                                }
                                let _ = audio;
                            }
                        });
                    });
            });
    }

    // 6. Full-Screen Genesis Atlas Modal v2 (Tab)
    if state.atlas_open {
        egui::Window::new("GENESIS ATLAS v2 // 33 WORLDS · 4 REALMS · 10 LABS")
            .anchor(Align2::CENTER_CENTER, [0.0, 0.0])
            .collapsible(false)
            .resizable(false)
            .default_width(880.0)
            .show(ctx, |ui| {
                egui::ScrollArea::vertical().max_height(460.0).show(ui, |ui| {
                    egui::Grid::new("atlas_worlds").num_columns(4).spacing([7.0, 7.0]).show(ui, |ui| {
                        for (i, w) in WORLDS.iter().enumerate() {
                            let wa = accent_color(w.accent);
                            let label = format!("{} · {} [{}]\n{}", w.index, w.name, w.realm, w.short_name);
                            let btn = egui::Button::new(RichText::new(label).size(9.5).strong().color(if i == state.world_idx { Color32::WHITE } else { wa }))
                                .min_size(Vec2::new(205.0, 38.0))
                                .fill(if i == state.world_idx { wa.gamma_multiply(0.32) } else { Color32::from_rgb(15, 20, 32) })
                                .stroke(Stroke::new(1.0, wa.gamma_multiply(0.5)));
                            if ui.add(btn).clicked() {
                                act.switch_world = Some(i);
                                state.atlas_open = false;
                            }
                            if i % 4 == 3 { ui.end_row(); }
                        }
                    });
                });
                ui.separator();
                ui.horizontal_wrapped(|ui| {
                    for (kind, lbl) in [
                        (ActiveLab::Fluid, "U · FLUID"),
                        (ActiveLab::Slingshot, "O · SLINGSHOT"),
                        (ActiveLab::NBody, "N · N-BODY"),
                        (ActiveLab::Turing, "B · TURING"),
                        (ActiveLab::Physarum, "L · PHYSARUM"),
                        (ActiveLab::Sequencer, "J · SEQUENCER"),
                        (ActiveLab::Fractal, "Z · FRACTAL"),
                        (ActiveLab::Boids, "K · BOIDS"),
                        (ActiveLab::Life, "X · LIFE"),
                        (ActiveLab::Chaos, "Y · CHAOS"),
                    ] {
                        if crate::labs::lab_chip(ui, lbl, false) {
                            state.active_lab = kind;
                            state.atlas_open = false;
                        }
                    }
                    if crate::labs::lab_chip(ui, "CLOSE · Tab", false) { state.atlas_open = false; }
                });
            });
    }

    if state.sim_time < state.toast_until && !state.toast_msg.is_empty() {
        egui::Area::new(egui::Id::unique("hz_toast")).anchor(Align2::CENTER_TOP, [0.0, 58.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            glass_frame(acc).inner_margin(8.0).show(ui, |ui| {
                ui.label(RichText::new(&state.toast_msg).strong().size(11.0).color(Color32::WHITE));
            });
        });
    }

    act
}
