//! 3D Symplectic Velocity-Verlet N-Body Sandbox (Toggle with N).
use crate::math::Rng;
use egui::{Color32, Pos2, Stroke};

struct Body {
    x: f32, y: f32, z: f32,
    vx: f32, vy: f32, vz: f32,
    m: f32,
    col: Color32,
    trail: Vec<[f32; 3]>,
}

pub struct NBodySandbox {
    bodies: Vec<Body>,
    preset: usize,
    yaw: f32,
    pitch: f32,
    g: f32,
    paused: bool,
}

impl NBodySandbox {
    pub fn new() -> Self {
        let mut s = Self { bodies: Vec::new(), preset: 2, yaw: 0.4, pitch: 0.45, g: 1.0, paused: false };
        s.load_preset(2);
        s
    }

    pub fn load_preset(&mut self, p: usize) {
        self.preset = p;
        self.bodies.clear();
        let mut rng = Rng::new(0xB0D1_0000 + p as u32);
        match p {
            0 => {
                // Chenciner-Montgomery Figure-8 3-body choreography!
                let (x, y) = (0.97000436_f32, -0.24308753_f32);
                let (vx, vy) = (0.46620368_f32, 0.43236573_f32);
                let cols = [Color32::from_rgb(90, 232, 255), Color32::from_rgb(255, 198, 92), Color32::from_rgb(255, 108, 178)];
                let coords = [(x, y, 0.0, vx, vy, 0.0), (-x, -y, 0.0, vx, vy, 0.0), (0.0, 0.0, 0.0, -2.0 * vx, -2.0 * vy, 0.0)];
                for (i, c) in coords.iter().enumerate() {
                    self.bodies.push(Body { x: c.0 * 2.2, y: c.1 * 2.2, z: c.2, vx: c.3 * 0.67, vy: c.4 * 0.67, vz: c.5, m: 1.0, col: cols[i], trail: Vec::new() });
                }
                self.g = 1.0;
            }
            1 => {
                // Solar System
                self.bodies.push(Body { x: 0.0, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: 0.0, m: 8.0, col: Color32::from_rgb(255, 200, 92), trail: Vec::new() });
                let planets = [(1.6, 0.06, Color32::from_rgb(160, 180, 210)), (2.5, 0.14, Color32::from_rgb(76, 198, 255)), (3.5, 0.12, Color32::from_rgb(255, 128, 72)), (4.8, 0.35, Color32::from_rgb(240, 190, 130))];
                for &(r, m, col) in &planets {
                    let v = (8.0_f32 / r).sqrt();
                    let a = rng.range(0.0, std::f32::consts::TAU);
                    self.bodies.push(Body { x: a.cos() * r, y: rng.range(-0.08, 0.08), z: a.sin() * r, vx: -a.sin() * v, vy: 0.0, vz: a.cos() * v, m, col, trail: Vec::new() });
                }
                self.g = 1.0;
            }
            3 => {
                // Binary star cluster
                self.bodies.push(Body { x: -1.6, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: 0.9, m: 4.5, col: Color32::from_rgb(255, 165, 82), trail: Vec::new() });
                self.bodies.push(Body { x: 1.6, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: -0.9, m: 4.5, col: Color32::from_rgb(88, 198, 255), trail: Vec::new() });
                for i in 0..40 {
                    let a = (i as f32 / 40.0) * std::f32::consts::TAU;
                    let r = rng.range(2.6, 5.2);
                    let v = (9.0 / r).sqrt() * 0.9;
                    self.bodies.push(Body { x: a.cos() * r, y: rng.range(-0.4, 0.4), z: a.sin() * r, vx: -a.sin() * v, vy: 0.0, vz: a.cos() * v, m: 0.02, col: Color32::from_rgb(190, 224, 255), trail: Vec::new() });
                }
                self.g = 1.0;
            }
            _ => {
                // Spiral Galaxy (96 orbiting stars around central SMBH)
                self.bodies.push(Body { x: 0.0, y: 0.0, z: 0.0, vx: 0.0, vy: 0.0, vz: 0.0, m: 12.0, col: Color32::from_rgb(255, 225, 148), trail: Vec::new() });
                for i in 0..95 {
                    let arm = (i % 2) as f32 * std::f32::consts::PI;
                    let r = rng.range(0.85, 5.2);
                    let a = arm + r * 0.72 + rng.range(-0.35, 0.35);
                    let v = (12.0 / r).sqrt() * rng.range(0.92, 1.08);
                    let col = if r < 2.2 { Color32::from_rgb(255, 188, 108) } else { Color32::from_rgb(98, 198, 255) };
                    self.bodies.push(Body { x: a.cos() * r, y: rng.range(-0.18, 0.18), z: a.sin() * r, vx: -a.sin() * v, vy: 0.0, vz: a.cos() * v, m: 0.02, col, trail: Vec::new() });
                }
                self.g = 1.0;
            }
        }
    }

    pub fn step(&mut self, dt: f32) {
        if self.paused { return; }
        let n = self.bodies.len();
        let h = dt * 0.45;
        let eps2 = 0.14_f32;
        let mut ax = vec![0.0_f32; n];
        let mut ay = vec![0.0_f32; n];
        let mut az = vec![0.0_f32; n];

        for i in 0..n {
            for j in (i + 1)..n {
                let dx = self.bodies[j].x - self.bodies[i].x;
                let dy = self.bodies[j].y - self.bodies[i].y;
                let dz = self.bodies[j].z - self.bodies[i].z;
                let d2 = dx * dx + dy * dy + dz * dz + eps2;
                let inv_d3 = self.g / (d2 * d2.sqrt());
                let (mi, mj) = (self.bodies[i].m, self.bodies[j].m);
                ax[i] += dx * inv_d3 * mj; ay[i] += dy * inv_d3 * mj; az[i] += dz * inv_d3 * mj;
                ax[j] -= dx * inv_d3 * mi; ay[j] -= dy * inv_d3 * mi; az[j] -= dz * inv_d3 * mi;
            }
        }
        let max_trail = if n <= 8 { 140 } else { 24 };
        for i in 0..n {
            let b = &mut self.bodies[i];
            b.vx += ax[i] * h; b.vy += ay[i] * h; b.vz += az[i] * h;
            b.x += b.vx * h; b.y += b.vy * h; b.z += b.vz * h;
            b.trail.push([b.x, b.y, b.z]);
            if b.trail.len() > max_trail { b.trail.remove(0); }
        }
        self.yaw += dt * 0.16;
    }

    pub fn draw(&mut self, ctx: &egui::Context, close_req: &mut bool) {
        let rect = ctx.content_rect();
        let (cy, sy, cp, sp) = (self.yaw.cos(), self.yaw.sin(), self.pitch.cos(), self.pitch.sin());
        let proj = |x: f32, y: f32, z: f32| -> Option<Pos2> {
            let rx = x * cy - z * sy;
            let rz = x * sy + z * cy;
            let ry = y * cp - rz * sp;
            let pz = y * sp + rz * cp + 11.5;
            if pz <= 0.5 { return None; }
            let sc = rect.height().min(rect.width()) * 0.85 / pz;
            Some(Pos2::new(rect.center().x + rx * sc, rect.center().y - ry * sc))
        };

        egui::Area::new(egui::Id::unique("lab_nbody_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, resp) = ui.allocate_exact_size(rect.size(), egui::Sense::drag());
            if resp.dragged() {
                self.yaw += resp.drag_delta().x * 0.008;
                self.pitch = (self.pitch + resp.drag_delta().y * 0.008).clamp(-1.3, 1.3);
            }
            let painter = ui.painter_at(r);
            painter.rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(3, 5, 13, 232));

            for b in &self.bodies {
                for (i, w) in b.trail.windows(2).enumerate() {
                    if let (Some(a), Some(c)) = (proj(w[0][0], w[0][1], w[0][2]), proj(w[1][0], w[1][1], w[1][2])) {
                        let alpha = (i as f32 / b.trail.len().max(1) as f32) * 0.62;
                        painter.line_segment([a, c], Stroke::new(1.4, b.col.gamma_multiply(alpha)));
                    }
                }
                if let Some(p) = proj(b.x, b.y, b.z) {
                    let rad = (2.2 + b.m.sqrt() * 2.1).clamp(2.2, 11.0);
                    painter.circle_filled(p, rad * 1.8, b.col.gamma_multiply(0.22));
                    painter.circle_filled(p, rad, b.col);
                }
            }
        });

        egui::Area::new(egui::Id::unique("lab_nbody_bar")).anchor(egui::Align2::CENTER_TOP, [0.0, 14.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            egui::Frame::NONE.fill(Color32::from_rgba_unmultiplied(10, 14, 24, 225)).corner_radius(10.0).inner_margin(10.0).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label(egui::RichText::new("3D N-BODY // SYMPLECTIC GRAVITY").strong().color(Color32::from_rgb(90, 224, 255)));
                    for (i, lbl) in ["FIGURE-8", "SOLAR", "GALAXY", "BINARY"].iter().enumerate() {
                        if super::lab_chip(ui, lbl, self.preset == i) { self.load_preset(i); }
                    }
                    if super::lab_chip(ui, if self.paused { "PLAY" } else { "PAUSE" }, self.paused) { self.paused = !self.paused; }
                    if super::lab_chip(ui, "EXIT · N", false) { *close_req = true; }
                });
            });
        });
    }
}
