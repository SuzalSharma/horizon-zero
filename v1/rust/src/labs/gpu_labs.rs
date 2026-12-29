//! Real-Time Interactive Simulation & Fractal Labs:
//!   - FLUID LAB (U): Stable-Fluids Navier-Stokes plasma solver (advection + vorticity + Jacobi Poisson)
//!   - TURING LAB (B): Gray-Scott reaction-diffusion PDE (bump-lit Coral / Mitosis / Solitons / Maze)
//!   - PHYSARUM SWARM (L): 6,000-agent emergent slime-mold / cosmic-web network
//!   - FRACTAL ZOOM (Z): Mandelbrot / Burning Ship / Julia Morph (sapphire & gold palette)
//!   - GPU LIFE (X): 200×200 Conway / HighLife / Seeds cellular automaton with age heatmap

use crate::math::Rng;
use crate::state::ActiveLab;
use egui::{Color32, ColorImage, TextureHandle, TextureOptions};

pub struct GpuLabsCpu {
    tex: Option<TextureHandle>,
    tex_kind: ActiveLab,
    rng: Rng,

    // Fluid (128x72)
    fw: usize,
    fh: usize,
    fu: Vec<f32>,
    fv: Vec<f32>,
    fu0: Vec<f32>,
    fv0: Vec<f32>,
    fp: Vec<f32>,
    fdiv: Vec<f32>,
    fr: Vec<f32>,
    fg: Vec<f32>,
    fb: Vec<f32>,
    f_theme: usize,

    // Turing (144x144)
    tw: usize,
    tu: Vec<f32>,
    tv: Vec<f32>,
    tu0: Vec<f32>,
    tv0: Vec<f32>,
    t_reg: usize,

    // Physarum (220x124 trail + 5000 agents)
    pw: usize,
    ph: usize,
    ptrail: Vec<f32>,
    ptrail0: Vec<f32>,
    pagents: Vec<[f32; 3]>, // x, y, ang
    p_mode: usize,

    // Fractal (320x180)
    zw: usize,
    zh: usize,
    z_cx: f64,
    z_cy: f64,
    z_zoom: f64,
    z_mode: usize,
    z_pal: usize,
    z_dirty: bool,
    z_img: Vec<Color32>,

    // Life (200x120)
    lw: usize,
    lh: usize,
    lgrid: Vec<u8>,
    lgrid0: Vec<u8>,
    lage: Vec<u8>,
    l_rule: usize,
    l_tick: u32,
}

impl GpuLabsCpu {
    pub fn new() -> Self {
        let fw = 112;
        let fh = 64;
        let tw = 128;
        let pw = 200;
        let ph = 116;
        let zw = 320;
        let zh = 180;
        let lw = 192;
        let lh = 112;

        let mut s = Self {
            tex: None,
            tex_kind: ActiveLab::None,
            rng: Rng::new(0x1AB5_2026),
            fw, fh,
            fu: vec![0.0; fw * fh], fv: vec![0.0; fw * fh],
            fu0: vec![0.0; fw * fh], fv0: vec![0.0; fw * fh],
            fp: vec![0.0; fw * fh], fdiv: vec![0.0; fw * fh],
            fr: vec![0.0; fw * fh], fg: vec![0.0; fw * fh], fb: vec![0.0; fw * fh],
            f_theme: 0,
            tw,
            tu: vec![1.0; tw * tw], tv: vec![0.0; tw * tw],
            tu0: vec![1.0; tw * tw], tv0: vec![0.0; tw * tw],
            t_reg: 0,
            pw, ph,
            ptrail: vec![0.0; pw * ph], ptrail0: vec![0.0; pw * ph],
            pagents: Vec::with_capacity(5000),
            p_mode: 0,
            zw, zh,
            z_cx: -0.745, z_cy: 0.115, z_zoom: 1.45, z_mode: 0, z_pal: 0, z_dirty: true,
            z_img: vec![Color32::BLACK; zw * zh],
            lw, lh,
            lgrid: vec![0; lw * lh], lgrid0: vec![0; lw * lh], lage: vec![0; lw * lh],
            l_rule: 0, l_tick: 0,
        };
        s.seed_fluid();
        s.seed_turing();
        s.seed_physarum(0);
        s.seed_life();
        s
    }

    fn seed_fluid(&mut self) {
        self.fu.fill(0.0); self.fv.fill(0.0);
        self.fr.fill(0.0); self.fg.fill(0.0); self.fb.fill(0.0);
        let (fw, fh) = (self.fw, self.fh);
        for y in 0..fh {
            for x in 0..fw {
                let i = y * fw + x;
                let dx = x as f32 - fw as f32 * 0.5;
                let dy = y as f32 - fh as f32 * 0.5;
                let d = (dx * dx + dy * dy).sqrt();
                if d < 18.0 && d > 2.0 {
                    let g = (-(d - 9.0).powi(2) / 28.0).exp();
                    self.fu[i] = -dy / d * g * 18.0;
                    self.fv[i] = dx / d * g * 18.0;
                    self.fr[i] = 0.25 * g;
                    self.fg[i] = 0.85 * g;
                    self.fb[i] = 1.4 * g;
                }
            }
        }
    }

    fn seed_turing(&mut self) {
        let tw = self.tw;
        self.tu.fill(1.0);
        self.tv.fill(0.0);
        for _ in 0..18 {
            let cx = self.rng.range(18.0, (tw - 18) as f32) as usize;
            let cy = self.rng.range(18.0, (tw - 18) as f32) as usize;
            for dy in 0..7 {
                for dx in 0..7 {
                    let x = (cx + dx) % tw;
                    let y = (cy + dy) % tw;
                    self.tv[y * tw + x] = 0.85;
                    self.tu[y * tw + x] = 0.35;
                }
            }
        }
    }

    fn seed_physarum(&mut self, mode: usize) {
        self.p_mode = mode;
        self.ptrail.fill(0.0);
        self.pagents.clear();
        let (pw, ph) = (self.pw as f32, self.ph as f32);
        for _ in 0..5000 {
            let a = self.rng.range(0.0, std::f32::consts::TAU);
            let r = self.rng.f32().sqrt() * ph * 0.38;
            let x = pw * 0.5 + a.cos() * r;
            let y = ph * 0.5 + a.sin() * r;
            self.pagents.push([x, y, a + std::f32::consts::PI]);
        }
    }

    fn seed_life(&mut self) {
        let (lw, lh) = (self.lw, self.lh);
        for i in 0..(lw * lh) {
            let alive = if self.rng.f32() > 0.72 { 1 } else { 0 };
            self.lgrid[i] = alive;
            self.lage[i] = if alive == 1 { 1 } else { 0 };
        }
    }

    pub fn step(&mut self, kind: ActiveLab, dt: f32) {
        match kind {
            ActiveLab::Fluid => self.step_fluid(dt),
            ActiveLab::Turing => self.step_turing(),
            ActiveLab::Physarum => self.step_physarum(),
            ActiveLab::Life => self.step_life(),
            ActiveLab::Fractal => {
                if self.z_dirty { self.render_fractal(); }
            }
            _ => {}
        }
    }

    fn step_fluid(&mut self, dt: f32) {
        let (w, h) = (self.fw, self.fh);
        // Gentle swirling cosmic emitters
        let t = self.rng.0 as f32 * 0.0;
        let _ = t;
        // Continuous advection + dye decay
        for y in 1..(h - 1) {
            for x in 1..(w - 1) {
                let i = y * w + x;
                let sx = (x as f32 - self.fu[i] * dt * 2.2).clamp(1.0, (w - 2) as f32);
                let sy = (y as f32 - self.fv[i] * dt * 2.2).clamp(1.0, (h - 2) as f32);
                let (x0, y0) = (sx.floor() as usize, sy.floor() as usize);
                let (tx, ty) = (sx - x0 as f32, sy - y0 as f32);
                let i00 = y0 * w + x0;
                let i10 = i00 + 1;
                let i01 = i00 + w;
                let i11 = i01 + 1;
                let sample = |arr: &[f32]| {
                    let a = arr[i00] * (1.0 - tx) + arr[i10] * tx;
                    let b = arr[i01] * (1.0 - tx) + arr[i11] * tx;
                    a * (1.0 - ty) + b * ty
                };
                self.fu0[i] = sample(&self.fu) * 0.992;
                self.fv0[i] = sample(&self.fv) * 0.992;
                self.fr[i] *= 0.986;
                self.fg[i] *= 0.986;
                self.fb[i] *= 0.986;
            }
        }
        std::mem::swap(&mut self.fu, &mut self.fu0);
        std::mem::swap(&mut self.fv, &mut self.fv0);

        // Simple dye advection into temp buffers
        let mut r0 = self.fr.clone();
        let mut g0 = self.fg.clone();
        let mut b0 = self.fb.clone();
        for y in 1..(h - 1) {
            for x in 1..(w - 1) {
                let i = y * w + x;
                let sx = (x as f32 - self.fu[i] * dt * 2.2).clamp(1.0, (w - 2) as f32);
                let sy = (y as f32 - self.fv[i] * dt * 2.2).clamp(1.0, (h - 2) as f32);
                let (x0, y0) = (sx.floor() as usize, sy.floor() as usize);
                let (tx, ty) = (sx - x0 as f32, sy - y0 as f32);
                let i00 = y0 * w + x0;
                let smp = |arr: &[f32]| {
                    let a = arr[i00] * (1.0 - tx) + arr[i00 + 1] * tx;
                    let b = arr[i00 + w] * (1.0 - tx) + arr[i00 + w + 1] * tx;
                    a * (1.0 - ty) + b * ty
                };
                r0[i] = smp(&self.fr);
                g0[i] = smp(&self.fg);
                b0[i] = smp(&self.fb);
            }
        }
        self.fr = r0; self.fg = g0; self.fb = b0;

        // Pressure projection (8 Jacobi iterations)
        for y in 1..(h - 1) {
            for x in 1..(w - 1) {
                let i = y * w + x;
                self.fdiv[i] = -0.5 * (self.fu[i + 1] - self.fu[i - 1] + self.fv[i + w] - self.fv[i - w]);
                self.fp[i] = 0.0;
            }
        }
        for _ in 0..8 {
            for y in 1..(h - 1) {
                for x in 1..(w - 1) {
                    let i = y * w + x;
                    self.fp[i] = (self.fdiv[i] + self.fp[i - 1] + self.fp[i + 1] + self.fp[i - w] + self.fp[i + w]) * 0.25;
                }
            }
        }
        for y in 1..(h - 1) {
            for x in 1..(w - 1) {
                let i = y * w + x;
                self.fu[i] -= 0.5 * (self.fp[i + 1] - self.fp[i - 1]);
                self.fv[i] -= 0.5 * (self.fp[i + w] - self.fp[i - w]);
            }
        }
    }

    fn splat_fluid(&mut self, nx: f32, ny: f32, dx: f32, dy: f32) {
        let (w, h) = (self.fw, self.fh);
        let cx = nx * w as f32;
        let cy = ny * h as f32;
        let (cr, cg, cb) = match self.f_theme {
            1 => (1.5, 0.35, 0.95),
            2 => (1.6, 0.95, 0.25),
            _ => (0.18, 1.15, 1.6),
        };
        for y in 1..(h - 1) {
            for x in 1..(w - 1) {
                let d2 = (x as f32 - cx).powi(2) + (y as f32 - cy).powi(2);
                if d2 < 24.0 {
                    let g = (-d2 / 8.0).exp();
                    let i = y * w + x;
                    self.fu[i] += dx * 24.0 * g;
                    self.fv[i] += dy * 24.0 * g;
                    self.fr[i] = (self.fr[i] + cr * g * 0.45).min(2.4);
                    self.fg[i] = (self.fg[i] + cg * g * 0.45).min(2.4);
                    self.fb[i] = (self.fb[i] + cb * g * 0.45).min(2.4);
                }
            }
        }
    }

    fn step_turing(&mut self) {
        let (f, k) = match self.t_reg {
            1 => (0.0367_f32, 0.0649_f32),
            2 => (0.030_f32, 0.060_f32),
            3 => (0.029_f32, 0.057_f32),
            _ => (0.0545_f32, 0.062_f32),
        };
        let n = self.tw;
        for _ in 0..8 {
            for y in 0..n {
                let ym = (y + n - 1) % n;
                let yp = (y + 1) % n;
                for x in 0..n {
                    let xm = (x + n - 1) % n;
                    let xp = (x + 1) % n;
                    let i = y * n + x;
                    let u = self.tu[i];
                    let v = self.tv[i];
                    let lu = 0.2 * (self.tu[y * n + xp] + self.tu[y * n + xm] + self.tu[yp * n + x] + self.tu[ym * n + x])
                           + 0.05 * (self.tu[yp * n + xp] + self.tu[yp * n + xm] + self.tu[ym * n + xp] + self.tu[ym * n + xm])
                           - u;
                    let lv = 0.2 * (self.tv[y * n + xp] + self.tv[y * n + xm] + self.tv[yp * n + x] + self.tv[ym * n + x])
                           + 0.05 * (self.tv[yp * n + xp] + self.tv[yp * n + xm] + self.tv[ym * n + xp] + self.tv[ym * n + xm])
                           - v;
                    let uvv = u * v * v;
                    self.tu0[i] = (u + lu - uvv + f * (1.0 - u)).clamp(0.0, 1.0);
                    self.tv0[i] = (v + 0.5 * lv + uvv - (f + k) * v).clamp(0.0, 1.0);
                }
            }
            std::mem::swap(&mut self.tu, &mut self.tu0);
            std::mem::swap(&mut self.tv, &mut self.tv0);
        }
    }

    fn step_physarum(&mut self) {
        let (pw, ph) = (self.pw, self.ph);
        let (pwf, phf) = (pw as f32, ph as f32);
        let sensor_ang = if self.p_mode == 1 { 0.42 } else { 0.52 };
        let sensor_dist = 4.6_f32;
        let turn = 0.48_f32;
        let step_sz = 1.15_f32;

        let sense = |trail: &[f32], x: f32, y: f32, a: f32| -> f32 {
            let sx = ((x + a.cos() * sensor_dist).rem_euclid(pwf)) as usize;
            let sy = ((y + a.sin() * sensor_dist).rem_euclid(phf)) as usize;
            trail[sy * pw + sx]
        };

        for ag in &mut self.pagents {
            let (x, y, mut a) = (ag[0], ag[1], ag[2]);
            let fc = sense(&self.ptrail, x, y, a);
            let fl = sense(&self.ptrail, x, y, a - sensor_ang);
            let fr = sense(&self.ptrail, x, y, a + sensor_ang);
            if fc > fl && fc > fr {
            } else if fl > fr {
                a -= turn;
            } else if fr > fl {
                a += turn;
            } else {
                a += (self.rng.f32() - 0.5) * turn;
            }
            let nx = (x + a.cos() * step_sz).rem_euclid(pwf);
            let ny = (y + a.sin() * step_sz).rem_euclid(phf);
            ag[0] = nx; ag[1] = ny; ag[2] = a;
            let idx = (ny as usize) * pw + (nx as usize);
            self.ptrail[idx] = (self.ptrail[idx] + 0.42).min(1.6);
        }

        // Diffuse + evaporate
        for y in 0..ph {
            let ym = (y + ph - 1) % ph;
            let yp = (y + 1) % ph;
            for x in 0..pw {
                let xm = (x + pw - 1) % pw;
                let xp = (x + 1) % pw;
                let s = self.ptrail[y * pw + x] * 4.0
                      + self.ptrail[y * pw + xm] + self.ptrail[y * pw + xp]
                      + self.ptrail[ym * pw + x] + self.ptrail[yp * pw + x];
                self.ptrail0[y * pw + x] = s * (1.0 / 8.0) * 0.94;
            }
        }
        std::mem::swap(&mut self.ptrail, &mut self.ptrail0);
    }

    fn render_fractal(&mut self) {
        let (w, h) = (self.zw, self.zh);
        let aspect = w as f64 / h as f64;
        let scale = 2.0 / self.z_zoom;
        let max_iter = 96;
        for py in 0..h {
            let y0 = self.z_cy + ((py as f64 / h as f64) * 2.0 - 1.0) * scale;
            for px in 0..w {
                let x0 = self.z_cx + ((px as f64 / w as f64) * 2.0 - 1.0) * scale * aspect;
                let (mut zx, mut zy, cx, cy) = match self.z_mode {
                    2 => (x0, y0, -0.7454, 0.1130), // Julia
                    _ => (0.0, 0.0, x0, y0),
                };
                let mut it = 0;
                while zx * zx + zy * zy <= 4.0 && it < max_iter {
                    let (ax, ay) = if self.z_mode == 1 { (zx.abs(), zy.abs()) } else { (zx, zy) };
                    let nx = ax * ax - ay * ay + cx;
                    zy = 2.0 * ax * ay + cy;
                    zx = nx;
                    it += 1;
                }
                let col = if it == max_iter {
                    Color32::from_rgb(3, 6, 18)
                } else {
                    let t = ((it as f64 + 1.0 - (zx * zx + zy * zy).ln().max(1e-6).ln() / 2.0_f64.ln()) / max_iter as f64) as f32;
                    let u = (t * 4.2).fract();
                    if self.z_pal == 0 {
                        // Deep sapphire cosmos & molten gold
                        let r = (12.0 + 240.0 * u.powf(1.8)) as u8;
                        let g = (24.0 + 178.0 * (u * 1.15).clamp(0.0, 1.0).powf(1.3)) as u8;
                        let b = (68.0 + 175.0 * (1.0 - (u - 0.35).abs() * 1.8).clamp(0.0, 1.0)) as u8;
                        Color32::from_rgb(r, g, b)
                    } else {
                        let r = (127.0 + 127.0 * (u * 6.283).cos()) as u8;
                        let g = (127.0 + 127.0 * ((u + 0.33) * 6.283).cos()) as u8;
                        let b = (127.0 + 127.0 * ((u + 0.67) * 6.283).cos()) as u8;
                        Color32::from_rgb(r, g, b)
                    }
                };
                self.z_img[py * w + px] = col;
            }
        }
        self.z_dirty = false;
    }

    fn step_life(&mut self) {
        self.l_tick += 1;
        if self.l_tick % 2 != 0 { return; }
        let (w, h) = (self.lw, self.lh);
        for y in 0..h {
            let ym = (y + h - 1) % h;
            let yp = (y + 1) % h;
            for x in 0..w {
                let xm = (x + w - 1) % w;
                let xp = (x + 1) % w;
                let n = self.lgrid[ym * w + xm] + self.lgrid[ym * w + x] + self.lgrid[ym * w + xp]
                      + self.lgrid[y * w + xm] + self.lgrid[y * w + xp]
                      + self.lgrid[yp * w + xm] + self.lgrid[yp * w + x] + self.lgrid[yp * w + xp];
                let i = y * w + x;
                let cur = self.lgrid[i];
                let nxt = match self.l_rule {
                    1 => if cur == 1 { if n == 2 || n == 3 { 1 } else { 0 } } else if n == 3 || n == 6 { 1 } else { 0 }, // HighLife
                    2 => if cur == 0 && n == 2 { 1 } else { 0 }, // Seeds
                    _ => if cur == 1 { if n == 2 || n == 3 { 1 } else { 0 } } else if n == 3 { 1 } else { 0 }, // Conway
                };
                self.lgrid0[i] = nxt;
                self.lage[i] = if nxt == 1 { self.lage[i].saturating_add(1) } else { 0 };
            }
        }
        std::mem::swap(&mut self.lgrid, &mut self.lgrid0);
    }

    fn build_image(&self, kind: ActiveLab) -> ColorImage {
        match kind {
            ActiveLab::Fluid => {
                let mut px = Vec::with_capacity(self.fw * self.fh);
                for i in 0..(self.fw * self.fh) {
                    let tone = |x: f32| ((x / (1.0 + x * 0.6)).powf(0.85).clamp(0.0, 1.0) * 255.0) as u8;
                    px.push(Color32::from_rgb(tone(self.fr[i]), tone(self.fg[i]), tone(self.fb[i])));
                }
                ColorImage::new([self.fw, self.fh], px)
            }
            ActiveLab::Turing => {
                let n = self.tw;
                let mut px = Vec::with_capacity(n * n);
                for y in 0..n {
                    for x in 0..n {
                        let v0 = self.tv[y * n + x];
                        let vx = self.tv[y * n + (x + 1) % n];
                        let vy = self.tv[((y + 1) % n) * n + x];
                        let nx = (v0 - vx) * 14.0;
                        let ny = (v0 - vy) * 14.0;
                        let inv_l = 1.0 / (nx * nx + ny * ny + 1.0).sqrt();
                        let diff = ((nx * 0.55 + ny * 0.65 + 0.72) * inv_l).max(0.0);
                        let ridge = ((v0 - 0.10) / 0.34).clamp(0.0, 1.0);
                        let (r, g, b) = match self.t_reg {
                            1 => (0.08 + ridge * 0.90, 0.04 + ridge * 0.32, 0.14 + ridge * 0.72),
                            2 => (0.06 + ridge * 0.96, 0.05 + ridge * 0.74, 0.03 + ridge * 0.32),
                            _ => (0.04 + ridge * 0.30, 0.12 + ridge * 0.88, 0.22 + ridge * 0.82),
                        };
                        let sh = 0.35 + 0.95 * diff;
                        px.push(Color32::from_rgb(((r * sh).clamp(0.0, 1.0) * 255.0) as u8, ((g * sh).clamp(0.0, 1.0) * 255.0) as u8, ((b * sh).clamp(0.0, 1.0) * 255.0) as u8));
                    }
                }
                ColorImage::new([n, n], px)
            }
            ActiveLab::Physarum => {
                let mut px = Vec::with_capacity(self.pw * self.ph);
                for &v in &self.ptrail {
                    let g = v.clamp(0.0, 1.0);
                    let (r, gr, b) = if self.p_mode == 1 {
                        (g * 255.0, (g * g * 200.0), (g.powf(0.7) * 240.0))
                    } else {
                        ((g.powf(2.0) * 180.0), (g * 242.0), (g.powf(0.65) * 255.0))
                    };
                    px.push(Color32::from_rgb(r as u8, gr as u8, b as u8));
                }
                ColorImage::new([self.pw, self.ph], px)
            }
            ActiveLab::Fractal => {
                ColorImage::new([self.zw, self.zh], self.z_img.clone())
            }
            _ => {
                let mut px = Vec::with_capacity(self.lw * self.lh);
                for &a in &self.lage {
                    if a == 0 {
                        px.push(Color32::from_rgb(4, 8, 18));
                    } else {
                        let t = (a as f32 / 36.0).min(1.0);
                        px.push(Color32::from_rgb(
                            (36.0 + 219.0 * t) as u8,
                            (230.0 - 95.0 * t) as u8,
                            (255.0 - 155.0 * t) as u8,
                        ));
                    }
                }
                ColorImage::new([self.lw, self.lh], px)
            }
        }
    }

    pub fn draw(&mut self, kind: ActiveLab, ctx: &egui::Context, close_req: &mut bool) {
        let img = self.build_image(kind);
        if self.tex_kind != kind || self.tex.is_none() {
            self.tex = Some(ctx.load_texture("hz_lab_tex", img, TextureOptions::LINEAR));
            self.tex_kind = kind;
        } else if let Some(t) = &mut self.tex {
            t.set(img, TextureOptions::LINEAR);
        }

        let rect = ctx.content_rect();
        egui::Area::new(egui::Id::unique("lab_gpu_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, resp) = ui.allocate_exact_size(rect.size(), egui::Sense::click_and_drag());
            if let Some(t) = &self.tex {
                ui.painter().image(t.id(), r, egui::Rect::from_min_max(egui::pos2(0.0, 0.0), egui::pos2(1.0, 1.0)), Color32::WHITE);
            }
            if let Some(p) = resp.interact_pointer_pos() {
                let nx = ((p.x - rect.left()) / rect.width()).clamp(0.0, 1.0);
                let ny = ((p.y - rect.top()) / rect.height()).clamp(0.0, 1.0);
                match kind {
                    ActiveLab::Fluid if resp.dragged() => {
                        let d = resp.drag_delta();
                        self.splat_fluid(nx, ny, d.x * 0.08, d.y * 0.08);
                    }
                    ActiveLab::Turing if resp.dragged() || resp.clicked() => {
                        let cx = (nx * self.tw as f32) as usize;
                        let cy = (ny * self.tw as f32) as usize;
                        for dy in 0..6 {
                            for dx in 0..6 {
                                let idx = ((cy + dy) % self.tw) * self.tw + (cx + dx) % self.tw;
                                self.tv[idx] = 0.88;
                            }
                        }
                    }
                    ActiveLab::Physarum if resp.dragged() || resp.clicked() => {
                        let cx = (nx * self.pw as f32) as usize;
                        let cy = (ny * self.ph as f32) as usize;
                        for dy in 0..5 {
                            for dx in 0..5 {
                                let idx = ((cy + dy) % self.ph) * self.pw + (cx + dx) % self.pw;
                                self.ptrail[idx] = 1.6;
                            }
                        }
                    }
                    ActiveLab::Fractal if resp.clicked() => {
                        let aspect = self.zw as f64 / self.zh as f64;
                        let sc = 2.0 / self.z_zoom;
                        self.z_cx += (nx as f64 * 2.0 - 1.0) * sc * aspect;
                        self.z_cy += (ny as f64 * 2.0 - 1.0) * sc;
                        self.z_zoom *= 1.85;
                        self.z_dirty = true;
                    }
                    ActiveLab::Life if resp.dragged() || resp.clicked() => {
                        let cx = (nx * self.lw as f32) as usize;
                        let cy = (ny * self.lh as f32) as usize;
                        let idx = (cy % self.lh) * self.lw + (cx % self.lw);
                        self.lgrid[idx] = 1;
                        self.lage[idx] = 1;
                    }
                    _ => {}
                }
            }
        });

        egui::Area::new(egui::Id::unique("lab_gpu_bar")).anchor(egui::Align2::CENTER_TOP, [0.0, 14.0]).order(egui::Order::Foreground).show(ctx, |ui| {
            egui::Frame::NONE.fill(Color32::from_rgba_unmultiplied(10, 14, 24, 225)).corner_radius(10.0).inner_margin(10.0).show(ui, |ui| {
                ui.horizontal(|ui| {
                    ui.label(egui::RichText::new(kind.label()).strong().color(Color32::from_rgb(90, 224, 255)));
                    match kind {
                        ActiveLab::Fluid => {
                            for (i, nm) in ["CYAN", "PLASMA", "SOLAR"].iter().enumerate() {
                                if super::lab_chip(ui, nm, self.f_theme == i) { self.f_theme = i; }
                            }
                            if super::lab_chip(ui, "SWIRL", false) { self.seed_fluid(); }
                            if super::lab_chip(ui, "EXIT · U", false) { *close_req = true; }
                        }
                        ActiveLab::Turing => {
                            for (i, nm) in ["CORAL", "MITOSIS", "SOLITONS", "MAZE"].iter().enumerate() {
                                if super::lab_chip(ui, nm, self.t_reg == i) { self.t_reg = i; self.seed_turing(); }
                            }
                            if super::lab_chip(ui, "RESEED", false) { self.seed_turing(); }
                            if super::lab_chip(ui, "EXIT · B", false) { *close_req = true; }
                        }
                        ActiveLab::Physarum => {
                            for (i, nm) in ["COSMIC WEB", "NEURAL"].iter().enumerate() {
                                if super::lab_chip(ui, nm, self.p_mode == i) { self.seed_physarum(i); }
                            }
                            if super::lab_chip(ui, "EXIT · L", false) { *close_req = true; }
                        }
                        ActiveLab::Fractal => {
                            for (i, nm) in ["MANDELBROT", "BURNING SHIP", "JULIA"].iter().enumerate() {
                                if super::lab_chip(ui, nm, self.z_mode == i) {
                                    self.z_mode = i;
                                    self.z_cx = if i == 2 { 0.0 } else { -0.65 };
                                    self.z_cy = 0.0;
                                    self.z_zoom = 1.25;
                                    self.z_dirty = true;
                                }
                            }
                            if super::lab_chip(ui, if self.z_pal == 0 { "GOLD/BLUE" } else { "COSMIC" }, false) {
                                self.z_pal = 1 - self.z_pal;
                                self.z_dirty = true;
                            }
                            if super::lab_chip(ui, "RESET", false) {
                                self.z_cx = -0.745; self.z_cy = 0.115; self.z_zoom = 1.45; self.z_dirty = true;
                            }
                            if super::lab_chip(ui, "EXIT · Z", false) { *close_req = true; }
                        }
                        ActiveLab::Life => {
                            for (i, nm) in ["CONWAY", "HIGHLIFE", "SEEDS"].iter().enumerate() {
                                if super::lab_chip(ui, nm, self.l_rule == i) { self.l_rule = i; }
                            }
                            if super::lab_chip(ui, "RANDOM", false) { self.seed_life(); }
                            if super::lab_chip(ui, "EXIT · X", false) { *close_req = true; }
                        }
                        _ => {}
                    }
                });
            });
        });
    }
}
