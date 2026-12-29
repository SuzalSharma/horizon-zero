//! 4th-Order Runge-Kutta (RK4) Relativistic Geodesic Probe Simulator.
//! Integrates d²x/dt² = -GM/r³·x - 1.5·rs·h²/r⁵·x.
use crate::camera::Camera;
use crate::math::Rng;
use crate::worlds::WorldDef;

pub struct Probe {
    pub x: f32,
    pub y: f32,
    pub z: f32,
    pub vx: f32,
    pub vy: f32,
    pub vz: f32,
    pub color: [u8; 3],
    pub alive: bool,
    pub age: f32,
    pub captured: bool,
    pub escaped: bool,
    pub trail: Vec<[f32; 3]>,
}

pub struct Telemetry {
    pub r_ratio: f32,
    pub time_dilation: f32,
    pub esc_v: f32,
    pub redshift: f32,
    pub tidal: f32,
    pub probe_count: usize,
    pub in_photon_zone: bool,
}

pub struct GeodesicSim {
    pub probes: Vec<Probe>,
    pub captured_total: u32,
    pub escaped_total: u32,
    pub peak_speed: f32,
    rng: Rng,
}

impl GeodesicSim {
    pub fn new() -> Self {
        Self {
            probes: Vec::new(),
            captured_total: 0,
            escaped_total: 0,
            peak_speed: 0.0,
            rng: Rng::new(0x5A17_C0DE),
        }
    }

    pub fn clear(&mut self) {
        self.probes.clear();
    }

    pub fn reset_stats(&mut self) {
        self.captured_total = 0;
        self.escaped_total = 0;
        self.peak_speed = 0.0;
    }

    fn spawn(&mut self, pos: [f32; 3], vel: [f32; 3], color: [u8; 3]) {
        if self.probes.len() >= 96 {
            self.probes.remove(0);
        }
        self.probes.push(Probe {
            x: pos[0], y: pos[1], z: pos[2],
            vx: vel[0], vy: vel[1], vz: vel[2],
            color,
            alive: true,
            age: 0.0,
            captured: false,
            escaped: false,
            trail: vec![pos],
        });
    }

    pub fn launch_volley(&mut self, cam: &Camera, world_id: &str, mode: &str) {
        let rs = match world_id {
            "corona" => 2.45,
            "wormhole" => 1.85,
            _ => 1.0,
        };
        let dist = (cam.dist * 0.85).clamp(8.5, 13.5);
        match mode {
            "single" => {
                let b = rs * self.rng.range(2.35, 3.5);
                let side = if self.rng.f32() > 0.5 { 1.0 } else { -1.0 };
                let px = cam.pos[0] * 0.82 + cam.right[0] * side * b * 0.9;
                let py = cam.pos[1] * 0.82 + self.rng.range(-0.6, 0.6);
                let pz = cam.pos[2] * 0.82 + cam.right[2] * side * b * 0.9;
                let sp = self.rng.range(0.72, 0.88) * 2.4;
                self.spawn([px, py, pz], [cam.fwd[0] * sp, cam.fwd[1] * sp, cam.fwd[2] * sp], [88, 232, 255]);
            }
            "stream" => {
                for i in 0..14 {
                    let fi = i as f32;
                    let spread = (fi - 6.5) * 0.38;
                    let x = 10.5 + fi * 0.18;
                    let y = (fi * 0.45).sin() * 0.65;
                    let z = -2.2 + spread * 0.85;
                    let col = if i % 2 == 1 { [255, 157, 74] } else { [255, 221, 119] };
                    self.spawn([x, y, z], [-2.15, 0.08 * fi.cos(), 0.72 + spread * 0.06], col);
                }
            }
            _ => {
                let count = 24;
                for i in 0..count {
                    let a = (i as f32 / count as f32) * std::f32::consts::TAU;
                    let r = dist * 0.78;
                    let x = a.cos() * r;
                    let z = a.sin() * r;
                    let y = (a * 3.0).sin() * 0.75;
                    let speed = (1.35 + ((i % 4) as f32) * 0.16) * if world_id == "corona" { 1.35 } else { 1.0 };
                    let vx = -a.sin() * speed - a.cos() * 0.34;
                    let vz = a.cos() * speed - a.sin() * 0.34;
                    let vy = (a * 2.0).cos() * 0.22;
                    let col = match i % 3 {
                        0 => [255, 207, 92],
                        1 => [88, 232, 255],
                        _ => [255, 111, 168],
                    };
                    self.spawn([x, y, z], [vx, vy, vz], col);
                }
            }
        }
    }

    #[inline]
    fn accel(x: f32, y: f32, z: f32, vx: f32, vy: f32, vz: f32, rs: f32, gm: f32) -> [f32; 3] {
        let r2 = (x * x + y * y + z * z).max(0.09);
        let r = r2.sqrt();
        let inv_r3 = 1.0 / (r2 * r);
        let inv_r5 = inv_r3 / r2;
        let hx = y * vz - z * vy;
        let hy = z * vx - x * vz;
        let hz = x * vy - y * vx;
        let h2 = hx * hx + hy * hy + hz * hz;
        let k = -gm * inv_r3 - 1.5 * rs * h2 * inv_r5;
        [k * x, k * y, k * z]
    }

    pub fn step(&mut self, dt: f32, world_id: &str) {
        let rs = match world_id {
            "corona" => 2.45,
            "wormhole" => 1.85,
            _ => 1.0,
        };
        let gm = match world_id {
            "corona" => 6.5,
            "pulsar" => 4.8,
            "wormhole" => 2.6,
            _ => 3.2,
        };
        let sub = 3;
        let h = dt.min(0.05) / (sub as f32);
        let capture_r = rs * if world_id == "corona" { 1.02 } else { 1.05 };

        let mut i = self.probes.len();
        while i > 0 {
            i -= 1;
            let p = &mut self.probes[i];
            p.age += dt;
            if !p.alive {
                if p.age > 14.0 {
                    self.probes.remove(i);
                }
                continue;
            }
            for _ in 0..sub {
                let k1 = Self::accel(p.x, p.y, p.z, p.vx, p.vy, p.vz, rs, gm);
                let x2 = p.x + 0.5 * h * p.vx;
                let y2 = p.y + 0.5 * h * p.vy;
                let z2 = p.z + 0.5 * h * p.vz;
                let vx2 = p.vx + 0.5 * h * k1[0];
                let vy2 = p.vy + 0.5 * h * k1[1];
                let vz2 = p.vz + 0.5 * h * k1[2];
                let k2 = Self::accel(x2, y2, z2, vx2, vy2, vz2, rs, gm);

                let x3 = p.x + 0.5 * h * vx2;
                let y3 = p.y + 0.5 * h * vy2;
                let z3 = p.z + 0.5 * h * vz2;
                let vx3 = p.vx + 0.5 * h * k2[0];
                let vy3 = p.vy + 0.5 * h * k2[1];
                let vz3 = p.vz + 0.5 * h * k2[2];
                let k3 = Self::accel(x3, y3, z3, vx3, vy3, vz3, rs, gm);

                let x4 = p.x + h * vx3;
                let y4 = p.y + h * vy3;
                let z4 = p.z + h * vz3;
                let vx4 = p.vx + h * k3[0];
                let vy4 = p.vy + h * k3[1];
                let vz4 = p.vz + h * k3[2];
                let k4 = Self::accel(x4, y4, z4, vx4, vy4, vz4, rs, gm);

                let h6 = h / 6.0;
                p.x += h6 * (p.vx + 2.0 * vx2 + 2.0 * vx3 + vx4);
                p.y += h6 * (p.vy + 2.0 * vy2 + 2.0 * vy3 + vy4);
                p.z += h6 * (p.vz + 2.0 * vz2 + 2.0 * vz3 + vz4);
                p.vx += h6 * (k1[0] + 2.0 * k2[0] + 2.0 * k3[0] + k4[0]);
                p.vy += h6 * (k1[1] + 2.0 * k2[1] + 2.0 * k3[1] + k4[1]);
                p.vz += h6 * (k1[2] + 2.0 * k2[2] + 2.0 * k3[2] + k4[2]);

                let r = (p.x * p.x + p.y * p.y + p.z * p.z).sqrt();
                let spd = (p.vx * p.vx + p.vy * p.vy + p.vz * p.vz).sqrt();
                if spd > self.peak_speed {
                    self.peak_speed = spd;
                }
                if r < capture_r {
                    p.alive = false;
                    p.captured = true;
                    self.captured_total += 1;
                    break;
                }
                if r > 36.0 {
                    p.alive = false;
                    p.escaped = true;
                    self.escaped_total += 1;
                    break;
                }
            }
            p.trail.push([p.x, p.y, p.z]);
            if p.trail.len() > 46 {
                p.trail.remove(0);
            }
            if p.age > 24.0 {
                self.probes.remove(i);
            }
        }
    }

    pub fn is_occluded_by_core(wx: f32, wy: f32, wz: f32, cam_pos: [f32; 3], core_r: f32) -> bool {
        let rx = wx - cam_pos[0];
        let ry = wy - cam_pos[1];
        let rz = wz - cam_pos[2];
        let len = (rx * rx + ry * ry + rz * rz).sqrt().max(1e-6);
        let (dx, dy, dz) = (rx / len, ry / len, rz / len);
        let b = cam_pos[0] * dx + cam_pos[1] * dy + cam_pos[2] * dz;
        if b >= 0.0 {
            return false;
        }
        let hit_t = -b;
        if hit_t >= len {
            return false;
        }
        let px = cam_pos[0] + dx * hit_t;
        let py = cam_pos[1] + dy * hit_t;
        let pz = cam_pos[2] + dz * hit_t;
        px * px + py * py + pz * pz < core_r * core_r
    }

    pub fn compute_telemetry(&self, cam: &Camera, world: &WorldDef) -> Telemetry {
        let r = (cam.pos[0] * cam.pos[0] + cam.pos[1] * cam.pos[1] + cam.pos[2] * cam.pos[2]).sqrt();
        let rs = match world.id {
            "corona" => 2.45,
            "wormhole" => 1.8,
            _ => 1.0,
        };
        let r_ratio = (r / rs).max(1.01);
        let time_dilation = (1.0 - 1.0 / r_ratio).max(0.001).sqrt();
        let esc_v = (1.0 / r_ratio).sqrt().min(0.999);
        let redshift = (1.0 / time_dilation) - 1.0;
        let tidal = 2.0 / r_ratio.powi(3);
        Telemetry {
            r_ratio,
            time_dilation,
            esc_v,
            redshift,
            tidal,
            probe_count: self.probes.len(),
            in_photon_zone: r_ratio < 2.2,
        }
    }
}
