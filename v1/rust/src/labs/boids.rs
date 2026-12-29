//! 260-Agent 3D Reynolds Boids Flocking Simulation (Toggle with K).
use crate::math::Rng;
use egui::{Color32, Pos2, Stroke};

struct Boid {
    p: [f32; 3],
    v: [f32; 3],
    hue: f32,
}

pub struct Boids3D {
    boids: Vec<Boid>,
    yaw: f32,
    cohesion: f32,
    align: f32,
    sep: f32,
}

impl Boids3D {
    pub fn new() -> Self {
        let mut rng = Rng::new(0xB01D_2026);
        let mut boids = Vec::with_capacity(260);
        for i in 0..260 {
            boids.push(Boid {
                p: [rng.range(-4.0, 4.0), rng.range(-2.5, 2.5), rng.range(-4.0, 4.0)],
                v: [rng.range(-1.8, 1.8), rng.range(-1.2, 1.2), rng.range(-1.8, 1.8)],
                hue: i as f32 / 260.0,
            });
        }
        Self { boids, yaw: 0.0, cohesion: 0.9, align: 1.15, sep: 1.45 }
    }

    pub fn step(&mut self, dt: f32) {
        let n = self.boids.len();
        let mut dv = vec![[0.0_f32; 3]; n];
        for i in 0..n {
            let (mut cx, mut cy, mut cz) = (0.0, 0.0, 0.0);
            let (mut ax, mut ay, mut az) = (0.0, 0.0, 0.0);
            let (mut sx, mut sy, mut sz) = (0.0, 0.0, 0.0);
            let mut cnt = 0.0_f32;
            let pi = self.boids[i].p;
            for j in 0..n {
                if i == j { continue; }
                let pj = self.boids[j].p;
                let dx = pj[0] - pi[0];
                let dy = pj[1] - pi[1];
                let dz = pj[2] - pi[2];
                let d2 = dx * dx + dy * dy + dz * dz;
                if d2 < 2.25 && d2 > 1e-5 {
                    cx += pj[0]; cy += pj[1]; cz += pj[2];
                    ax += self.boids[j].v[0]; ay += self.boids[j].v[1]; az += self.boids[j].v[2];
                    cnt += 1.0;
                    if d2 < 0.65 {
                        let inv = 1.0 / d2;
                        sx -= dx * inv; sy -= dy * inv; sz -= dz * inv;
                    }
                }
            }
            if cnt > 0.0 {
                dv[i][0] += ((cx / cnt - pi[0]) * self.cohesion + (ax / cnt - self.boids[i].v[0]) * self.align + sx * 0.14 * self.sep) * dt;
                dv[i][1] += ((cy / cnt - pi[1]) * self.cohesion + (ay / cnt - self.boids[i].v[1]) * self.align + sy * 0.14 * self.sep) * dt;
                dv[i][2] += ((cz / cnt - pi[2]) * self.cohesion + (az / cnt - self.boids[i].v[2]) * self.align + sz * 0.14 * self.sep) * dt;
            }
            // Soft spherical boundary return
            for k in 0..3 {
                if pi[k].abs() > 4.2 { dv[i][k] -= pi[k] * 0.45 * dt; }
            }
        }
        for i in 0..n {
            let b = &mut self.boids[i];
            for k in 0..3 { b.v[k] += dv[i][k]; }
            let spd = (b.v[0] * b.v[0] + b.v[1] * b.v[1] + b.v[2] * b.v[2]).sqrt().max(0.01);
            let clamp_s = spd.clamp(1.2, 3.6);
            for k in 0..3 {
                b.v[k] = b.v[k] / spd * clamp_s;
                b.p[k] += b.v[k] * dt;
            }
        }
        self.yaw += dt * 0.22;
    }

    pub fn draw(&mut self, ctx: &egui::Context, close_req: &mut bool) {
        let rect = ctx.content_rect();
        let (cy, sy) = (self.yaw.cos(), self.yaw.sin());
        let proj = |p: [f32; 3]| -> Option<(Pos2, f32)> {
            let rx = p[0] * cy - p[2] * sy;
            let rz = p[0] * sy + p[2] * cy + 10.5;
            if rz <= 0.5 { return None; }
            let sc = rect.height().min(rect.width()) * 0.9 / rz;
            Some((Pos2::new(rect.center().x + rx * sc, rect.center().y - p[1] * sc), rz))
        };

        egui::Area::new(egui::Id::unique("lab_boids_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, _) = ui.allocate_exact_size(rect.size(), egui::Sense::hover());
            let painter = ui.painter_at(r);
            painter.rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(3, 8, 16, 232));

            for b in &self.boids {
                let tail = [b.p[0] - b.v[0] * 0.14, b.p[1] - b.v[1] * 0.14, b.p[2] - b.v[2] * 0.14];
                if let (Some((hp, z)), Some((tp, _))) = (proj(b.p), proj(tail)) {
                    let g = (140.0 + 115.0 * (b.hue * 6.28).sin()).clamp(0.0, 255.0) as u8;
                    let col = Color32::from_rgb(68, g, 255).gamma_multiply((12.0 / z.max(5.0)).clamp(0.25, 1.0));
                    painter.line_segment([tp, hp], Stroke::new(2.2, col));
                    painter.circle_filled(hp, (22.0 / z.max(4.0)).clamp(1.6, 4.2), Color32::from_rgb(200, 248, 255));
                }
            }
        });

        egui::Area::new(egui::Id::unique("lab_boids_bar")).anchor(egui::Align2::CENTER_TOP, [0.0, 14.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            egui::Frame::NONE.fill(Color32::from_rgba_unmultiplied(10, 14, 24, 225)).corner_radius(10.0).inner_margin(10.0).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label(egui::RichText::new("3D BOIDS // 260 AGENTS").strong().color(Color32::from_rgb(80, 240, 220)));
                    ui.add(egui::Slider::new(&mut self.cohesion, 0.0..=2.5).text("COH"));
                    ui.add(egui::Slider::new(&mut self.align, 0.0..=2.5).text("ALI"));
                    ui.add(egui::Slider::new(&mut self.sep, 0.0..=2.5).text("SEP"));
                    if super::lab_chip(ui, "EXIT · K", false) { *close_req = true; }
                });
            });
        });
    }
}
