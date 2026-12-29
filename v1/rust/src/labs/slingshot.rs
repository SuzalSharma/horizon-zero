//! 5-Level RK4 Gravity Slingshot Arcade Game (Toggle with O).
use egui::{Color32, Pos2, Stroke};

struct Well {
    x: f32,
    y: f32,
    mass: f32,
    r: f32,
}

struct Level {
    start: [f32; 2],
    goal: [f32; 2],
    goal_r: f32,
    wells: &'static [(f32, f32, f32, f32)],
    par: u32,
}

const LEVELS: &[Level] = &[
    Level { start: [0.14, 0.50], goal: [0.84, 0.48], goal_r: 0.042, wells: &[(0.50, 0.50, 0.0085, 0.036)], par: 1 },
    Level { start: [0.12, 0.72], goal: [0.86, 0.24], goal_r: 0.040, wells: &[(0.42, 0.58, 0.0075, 0.034), (0.60, 0.34, 0.0075, 0.032)], par: 2 },
    Level { start: [0.12, 0.50], goal: [0.88, 0.50], goal_r: 0.038, wells: &[(0.38, 0.36, 0.007, 0.03), (0.38, 0.64, 0.007, 0.03), (0.64, 0.50, 0.009, 0.038)], par: 2 },
    Level { start: [0.12, 0.22], goal: [0.86, 0.78], goal_r: 0.038, wells: &[(0.34, 0.46, 0.0085, 0.034), (0.52, 0.66, -0.006, 0.028), (0.66, 0.36, 0.0085, 0.034)], par: 3 },
    Level { start: [0.10, 0.50], goal: [0.88, 0.22], goal_r: 0.034, wells: &[(0.30, 0.30, 0.0065, 0.026), (0.36, 0.70, 0.0075, 0.028), (0.58, 0.46, -0.0075, 0.03), (0.72, 0.72, 0.008, 0.03)], par: 3 },
];

pub struct SlingshotGame {
    level: usize,
    px: f32,
    py: f32,
    vx: f32,
    vy: f32,
    launched: bool,
    won: bool,
    crashed: bool,
    aiming: bool,
    aim_x: f32,
    aim_y: f32,
    shots: u32,
    trail: Vec<[f32; 2]>,
    wells: Vec<Well>,
}

impl SlingshotGame {
    pub fn new() -> Self {
        let mut g = Self {
            level: 0, px: 0.0, py: 0.0, vx: 0.0, vy: 0.0,
            launched: false, won: false, crashed: false,
            aiming: false, aim_x: 0.0, aim_y: 0.0, shots: 0,
            trail: Vec::new(), wells: Vec::new(),
        };
        g.load_level(0);
        g
    }

    fn load_level(&mut self, idx: usize) {
        self.level = idx % LEVELS.len();
        let lv = &LEVELS[self.level];
        self.px = lv.start[0];
        self.py = lv.start[1];
        self.vx = 0.0;
        self.vy = 0.0;
        self.launched = false;
        self.won = false;
        self.crashed = false;
        self.aiming = false;
        self.trail.clear();
        self.wells = lv.wells.iter().map(|&(x, y, mass, r)| Well { x, y, mass, r }).collect();
    }

    fn accel(&self, x: f32, y: f32) -> (f32, f32) {
        let (mut ax, mut ay) = (0.0, 0.0);
        for w in &self.wells {
            let dx = w.x - x;
            let dy = w.y - y;
            let d2 = (dx * dx + dy * dy).max(0.0014);
            let d = d2.sqrt();
            let f = w.mass / d2;
            ax += f * dx / d;
            ay += f * dy / d;
        }
        (ax, ay)
    }

    pub fn step(&mut self, dt: f32) {
        if !self.launched || self.won || self.crashed { return; }
        let sub = 4;
        let h = dt / (sub as f32);
        let lv = &LEVELS[self.level];
        for _ in 0..sub {
            let (ax1, ay1) = self.accel(self.px, self.py);
            let (ax2, ay2) = self.accel(self.px + 0.5 * h * self.vx, self.py + 0.5 * h * self.vy);
            let (ax3, ay3) = self.accel(self.px + 0.5 * h * (self.vx + 0.5 * h * ax1), self.py + 0.5 * h * (self.vy + 0.5 * h * ay1));
            let (ax4, ay4) = self.accel(self.px + h * (self.vx + 0.5 * h * ax2), self.py + h * (self.vy + 0.5 * h * ay2));
            self.px += self.vx * h + 0.5 * h * h * ax1;
            self.py += self.vy * h + 0.5 * h * h * ay1;
            self.vx += (h / 6.0) * (ax1 + 2.0 * ax2 + 2.0 * ax3 + ax4);
            self.vy += (h / 6.0) * (ay1 + 2.0 * ay2 + 2.0 * ay3 + ay4);

            for w in &self.wells {
                let d = ((self.px - w.x).powi(2) + (self.py - w.y).powi(2)).sqrt();
                if d < w.r { self.crashed = true; return; }
            }
            let dg = ((self.px - lv.goal[0]).powi(2) + (self.py - lv.goal[1]).powi(2)).sqrt();
            if dg < lv.goal_r { self.won = true; return; }
            if self.px < -0.15 || self.px > 1.15 || self.py < -0.15 || self.py > 1.15 {
                self.crashed = true;
                return;
            }
        }
        self.trail.push([self.px, self.py]);
        if self.trail.len() > 260 { self.trail.remove(0); }
    }

    fn preview_pts(&self) -> Vec<[f32; 2]> {
        let mut pts = Vec::with_capacity(90);
        let mut x = self.px;
        let mut y = self.py;
        let mut vx = (self.px - self.aim_x) * 2.8;
        let mut vy = (self.py - self.aim_y) * 2.8;
        let h = 0.025_f32;
        for _ in 0..90 {
            pts.push([x, y]);
            let (ax, ay) = self.accel(x, y);
            vx += ax * h;
            vy += ay * h;
            x += vx * h;
            y += vy * h;
            if x < -0.05 || x > 1.05 || y < -0.05 || y > 1.05 { break; }
        }
        pts
    }

    pub fn draw(&mut self, ctx: &egui::Context, close_req: &mut bool) {
        let rect = ctx.content_rect();
        let to_p = |x: f32, y: f32| Pos2::new(rect.left() + x * rect.width(), rect.top() + y * rect.height());
        let min_dim = rect.width().min(rect.height());

        egui::Area::new(egui::Id::unique("lab_slingshot_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, resp) = ui.allocate_exact_size(rect.size(), egui::Sense::click_and_drag());
            let painter = ui.painter_at(r);
            painter.rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(4, 7, 16, 232));

            let lv = &LEVELS[self.level];
            if !self.launched && !self.won {
                if resp.drag_started() || (resp.dragged() && !self.aiming) {
                    self.aiming = true;
                }
                if self.aiming {
                    if let Some(p) = resp.interact_pointer_pos() {
                        self.aim_x = (p.x - rect.left()) / rect.width();
                        self.aim_y = (p.y - rect.top()) / rect.height();
                    }
                }
                if resp.drag_stopped() && self.aiming {
                    self.aiming = false;
                    self.vx = (self.px - self.aim_x) * 2.8;
                    self.vy = (self.py - self.aim_y) * 2.8;
                    if self.vx.hypot(self.vy) > 0.04 {
                        self.launched = true;
                        self.shots += 1;
                    }
                }
            }

            // Draw gravity wells & repulsors
            for w in &self.wells {
                let c = to_p(w.x, w.y);
                let col = if w.mass >= 0.0 { Color32::from_rgb(255, 148, 64) } else { Color32::from_rgb(72, 224, 255) };
                for ring in 1..=3 {
                    painter.circle_stroke(c, w.r * min_dim * (1.0 + ring as f32 * 0.9), Stroke::new(1.0, col.gamma_multiply(0.28 / ring as f32)));
                }
                painter.circle_filled(c, w.r * min_dim, if w.mass >= 0.0 { Color32::from_rgb(8, 6, 12) } else { Color32::from_rgb(20, 75, 110) });
                painter.circle_stroke(c, w.r * min_dim, Stroke::new(2.0, col));
            }

            // Draw goal portal
            let gp = to_p(lv.goal[0], lv.goal[1]);
            painter.circle_stroke(gp, lv.goal_r * min_dim * 1.25, Stroke::new(1.5, Color32::from_rgba_unmultiplied(64, 255, 198, 120)));
            painter.circle_filled(gp, lv.goal_r * min_dim, Color32::from_rgba_unmultiplied(40, 220, 175, 65));
            painter.circle_stroke(gp, lv.goal_r * min_dim, Stroke::new(2.2, Color32::from_rgb(72, 255, 200)));

            // Preview arc while aiming
            if self.aiming {
                let pts = self.preview_pts();
                for w in pts.windows(2) {
                    painter.line_segment([to_p(w[0][0], w[0][1]), to_p(w[1][0], w[1][1])], Stroke::new(1.6, Color32::from_rgba_unmultiplied(120, 224, 255, 180)));
                }
                painter.line_segment([to_p(self.px, self.py), to_p(self.aim_x, self.aim_y)], Stroke::new(1.5, Color32::from_rgb(255, 205, 92)));
            }

            // Probe trail
            for (i, w) in self.trail.windows(2).enumerate() {
                let a = ((i as f32) / self.trail.len().max(1) as f32) * 0.9;
                painter.line_segment([to_p(w[0][0], w[0][1]), to_p(w[1][0], w[1][1])], Stroke::new(2.2, Color32::from_rgb(90, 232, 255).gamma_multiply(a)));
            }
            painter.circle_filled(to_p(self.px, self.py), 7.5, if self.crashed { Color32::from_rgb(255, 84, 84) } else { Color32::from_rgb(255, 224, 118) });

            if self.won {
                painter.text(to_p(0.5, 0.16), egui::Align2::CENTER_CENTER, "ORBITAL INSERTION COMPLETE!", egui::FontId::proportional(24.0), Color32::from_rgb(80, 255, 198));
            } else if self.crashed {
                painter.text(to_p(0.5, 0.16), egui::Align2::CENTER_CENTER, "PROBE LOST — PRESS RESET", egui::FontId::proportional(20.0), Color32::from_rgb(255, 110, 96));
            }
        });

        egui::Area::new(egui::Id::unique("lab_slingshot_bar")).anchor(egui::Align2::CENTER_TOP, [0.0, 14.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            egui::Frame::NONE.fill(Color32::from_rgba_unmultiplied(10, 14, 24, 225)).corner_radius(10.0).inner_margin(10.0).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label(egui::RichText::new(format!("SLINGSHOT // LV {}/{} (PAR {}) · SHOTS {}", self.level + 1, LEVELS.len(), LEVELS[self.level].par, self.shots)).strong().color(Color32::from_rgb(255, 210, 115)));
                    if super::lab_chip(ui, "RESET", false) { self.load_level(self.level); }
                    if super::lab_chip(ui, "NEXT LV", false) { self.load_level((self.level + 1) % LEVELS.len()); }
                    if super::lab_chip(ui, "EXIT · O", false) { *close_req = true; }
                });
            });
        });
    }
}
