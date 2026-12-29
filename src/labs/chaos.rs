//! 28x RK4 Lagrangian Double Pendulum Chaos Lab (Toggle with Y).
use egui::{Color32, Pos2, Stroke};

struct Pend {
    t1: f32, t2: f32,
    w1: f32, w2: f32,
    col: Color32,
    trail: Vec<[f32; 2]>,
}

fn hsv(h: f32) -> Color32 {
    let f = h.fract() * 6.0;
    let i = f.floor() as i32;
    let q = f - f.floor();
    let (r, g, b) = match i % 6 {
        0 => (1.0, q, 0.0),
        1 => (1.0 - q, 1.0, 0.0),
        2 => (0.0, 1.0, q),
        3 => (0.0, 1.0 - q, 1.0),
        4 => (q, 0.0, 1.0),
        _ => (1.0, 0.0, 1.0 - q),
    };
    Color32::from_rgb((r * 255.0) as u8, (g * 255.0) as u8, (b * 255.0) as u8)
}

pub struct ChaosLab {
    pends: Vec<Pend>,
    gravity: f32,
    paused: bool,
}

impl ChaosLab {
    pub fn new() -> Self {
        let mut s = Self { pends: Vec::new(), gravity: 9.81, paused: false };
        s.reset(2.15, 2.35);
        s
    }

    pub fn reset(&mut self, base1: f32, base2: f32) {
        self.pends.clear();
        for i in 0..28 {
            self.pends.push(Pend {
                t1: base1 + (i as f32) * 0.0005,
                t2: base2,
                w1: 0.0,
                w2: 0.0,
                col: hsv(i as f32 / 28.0),
                trail: Vec::with_capacity(64),
            });
        }
    }

    fn deriv(&self, t1: f32, t2: f32, w1: f32, w2: f32) -> (f32, f32, f32, f32) {
        let g = self.gravity;
        let d = t1 - t2;
        let den = 2.0 - (2.0 * d).cos();
        let a1 = (-g * 3.0 * t1.sin() - g * (t1 - 2.0 * t2).sin() - 2.0 * d.sin() * (w2 * w2 + w1 * w1 * d.cos())) / den;
        let a2 = (2.0 * d.sin() * (w1 * w1 * 2.0 + g * 2.0 * t1.cos() + w2 * w2 * d.cos())) / den;
        (w1, w2, a1, a2)
    }

    pub fn step(&mut self, dt: f32) {
        if self.paused { return; }
        let sub = 4;
        let h = dt / (sub as f32);
        for i in 0..self.pends.len() {
            let (mut t1, mut t2, mut w1, mut w2) = (self.pends[i].t1, self.pends[i].t2, self.pends[i].w1, self.pends[i].w2);
            for _ in 0..sub {
                let k1 = self.deriv(t1, t2, w1, w2);
                let k2 = self.deriv(t1 + 0.5 * h * k1.0, t2 + 0.5 * h * k1.1, w1 + 0.5 * h * k1.2, w2 + 0.5 * h * k1.3);
                let k3 = self.deriv(t1 + 0.5 * h * k2.0, t2 + 0.5 * h * k2.1, w1 + 0.5 * h * k2.2, w2 + 0.5 * h * k2.3);
                let k4 = self.deriv(t1 + h * k3.0, t2 + h * k3.1, w1 + h * k3.2, w2 + h * k3.3);
                t1 += (h / 6.0) * (k1.0 + 2.0 * k2.0 + 2.0 * k3.0 + k4.0);
                t2 += (h / 6.0) * (k1.1 + 2.0 * k2.1 + 2.0 * k3.1 + k4.1);
                w1 += (h / 6.0) * (k1.2 + 2.0 * k2.2 + 2.0 * k3.2 + k4.2);
                w2 += (h / 6.0) * (k1.3 + 2.0 * k2.3 + 2.0 * k3.3 + k4.3);
            }
            let p = &mut self.pends[i];
            p.t1 = t1; p.t2 = t2; p.w1 = w1; p.w2 = w2;
            let x2 = t1.sin() + t2.sin();
            let y2 = t1.cos() + t2.cos();
            p.trail.push([x2, y2]);
            if p.trail.len() > 64 { p.trail.remove(0); }
        }
    }

    pub fn draw(&mut self, ctx: &egui::Context, close_req: &mut bool) {
        let rect = ctx.content_rect();
        let l = rect.height().min(rect.width()) * 0.21;
        let orig = Pos2::new(rect.center().x, rect.center().y - l * 0.1);

        egui::Area::new(egui::Id::unique("lab_chaos_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, _) = ui.allocate_exact_size(rect.size(), egui::Sense::hover());
            let painter = ui.painter_at(r);
            painter.rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(4, 4, 12, 232));

            for p in &self.pends {
                for (i, w) in p.trail.windows(2).enumerate() {
                    let a = (i as f32 / p.trail.len().max(1) as f32) * 0.65;
                    painter.line_segment(
                        [Pos2::new(orig.x + w[0][0] * l, orig.y + w[0][1] * l), Pos2::new(orig.x + w[1][0] * l, orig.y + w[1][1] * l)],
                        Stroke::new(1.5, p.col.gamma_multiply(a)),
                    );
                }
                let p1 = Pos2::new(orig.x + p.t1.sin() * l, orig.y + p.t1.cos() * l);
                let p2 = Pos2::new(p1.x + p.t2.sin() * l, p1.y + p.t2.cos() * l);
                painter.line_segment([orig, p1], Stroke::new(1.0, p.col.gamma_multiply(0.35)));
                painter.line_segment([p1, p2], Stroke::new(1.1, p.col.gamma_multiply(0.55)));
                painter.circle_filled(p2, 3.0, p.col);
            }
            painter.circle_filled(orig, 4.0, Color32::WHITE);
        });

        egui::Area::new(egui::Id::unique("lab_chaos_bar")).anchor(egui::Align2::CENTER_TOP, [0.0, 14.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            egui::Frame::NONE.fill(Color32::from_rgba_unmultiplied(10, 14, 24, 225)).corner_radius(10.0).inner_margin(10.0).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label(egui::RichText::new("CHAOS LAB // 28× RK4 DOUBLE PENDULUMS (Δθ₀ = 0.0005 rad)").strong().color(Color32::from_rgb(255, 198, 108)));
                    if super::lab_chip(ui, "RESET HIGH", false) { self.reset(2.15, 2.35); }
                    if super::lab_chip(ui, "INVERTED", false) { self.reset(3.05, 3.08); }
                    if super::lab_chip(ui, if self.paused { "PLAY" } else { "PAUSE" }, self.paused) { self.paused = !self.paused; }
                    if super::lab_chip(ui, "EXIT · Y", false) { *close_req = true; }
                });
            });
        });
    }
}
