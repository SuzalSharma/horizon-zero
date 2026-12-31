//! Orbital + Free-Fly + Autopilot Director Spline Camera Controller.
use crate::worlds::WorldDef;

#[derive(Clone, Debug)]
pub struct Camera {
    pub dist: f32,
    pub yaw: f32,
    pub pitch: f32,
    pub fov: f32,
    pub target: [f32; 3],

    pub t_dist: f32,
    pub t_yaw: f32,
    pub t_pitch: f32,
    pub t_fov: f32,
    pub t_target: [f32; 3],

    pub pos: [f32; 3],
    pub fwd: [f32; 3],
    pub right: [f32; 3],
    pub up: [f32; 3],

    pub dragging: bool,
    pub panning: bool,
    pub vel_yaw: f32,
    pub vel_pitch: f32,
    pub auto_orbit: bool,
    pub director_t: f32,
    pub manual_override_timer: f32,

    pub key_left: bool,
    pub key_right: bool,
    pub key_fwd: bool,
    pub key_back: bool,
    pub key_down: bool,
    pub key_up: bool,
    pub key_boost: bool,
}

impl Camera {
    pub fn new(world: &WorldDef) -> Self {
        let mut cam = Self {
            dist: world.cam_dist,
            yaw: world.cam_yaw,
            pitch: world.cam_pitch,
            fov: world.cam_fov,
            target: world.cam_target,
            t_dist: world.cam_dist,
            t_yaw: world.cam_yaw,
            t_pitch: world.cam_pitch,
            t_fov: world.cam_fov,
            t_target: world.cam_target,
            pos: [0.0, 2.0, 15.0],
            fwd: [0.0, 0.0, -1.0],
            right: [1.0, 0.0, 0.0],
            up: [0.0, 1.0, 0.0],
            dragging: false,
            panning: false,
            vel_yaw: 0.0,
            vel_pitch: 0.0,
            auto_orbit: true,
            director_t: 0.0,
            manual_override_timer: 0.0,
            key_left: false,
            key_right: false,
            key_fwd: false,
            key_back: false,
            key_down: false,
            key_up: false,
            key_boost: false,
        };
        cam.recompute_basis();
        cam
    }

    pub fn snap_to_world(&mut self, world: &WorldDef) {
        self.dist = world.cam_dist;
        self.t_dist = world.cam_dist;
        self.yaw = world.cam_yaw;
        self.t_yaw = world.cam_yaw;
        self.pitch = world.cam_pitch;
        self.t_pitch = world.cam_pitch;
        self.fov = world.cam_fov;
        self.t_fov = world.cam_fov;
        self.target = world.cam_target;
        self.t_target = world.cam_target;
        self.vel_yaw = 0.0;
        self.vel_pitch = 0.0;
        self.director_t = 0.0;
        self.manual_override_timer = 0.0;
        self.recompute_basis();
    }

    pub fn drag_delta(&mut self, dx: f32, dy: f32) {
        self.t_yaw -= dx * 0.0055;
        self.t_pitch = (self.t_pitch + dy * 0.0048).clamp(-1.38, 1.38);
        self.vel_yaw = -dx * 0.16;
        self.vel_pitch = dy * 0.13;
        self.manual_override_timer = 10.0;
    }

    pub fn pan_delta(&mut self, dx: f32, dy: f32, view_h: f32) {
        let tan_half = (self.t_fov * std::f32::consts::PI / 360.0).tan();
        let scale = (self.t_dist * 2.0 * tan_half) / view_h.max(1.0);
        for k in 0..3 {
            let next = self.t_target[k] + (-dx * self.right[k] + dy * self.up[k]) * scale;
            self.t_target[k] = next.clamp(-5000.0, 5000.0);
        }
        self.vel_yaw = 0.0;
        self.vel_pitch = 0.0;
        self.manual_override_timer = 15.0;
    }

    /// Exact maximum orbit distance along `(yaw, pitch)` before leaving an enclosed interior room.
    pub fn max_dist_for_world(&self, world_id: &str, target: [f32; 3], yaw: f32, pitch: f32) -> f32 {
        if world_id != "cycles" {
            return 10000.0;
        }
        // Enclosed Cornell studio in `scene_cycles_pt.wgsl`:
        // x in [-3.4, 3.4], y in [-2.0, 3.2], z in [-3.6, 6.6] (keep >=0.28 wall clearance).
        let bmin = [-3.12_f32, -1.72, -3.32];
        let bmax = [3.12_f32, 2.92, 6.28];
        let cp = pitch.cos();
        let dir = [cp * yaw.sin(), pitch.sin(), cp * yaw.cos()];
        let mut t_max = 10000.0_f32;
        for i in 0..3 {
            if dir[i] > 1e-5 {
                t_max = t_max.min((bmax[i] - target[i]) / dir[i]);
            } else if dir[i] < -1e-5 {
                t_max = t_max.min((bmin[i] - target[i]) / dir[i]);
            }
        }
        t_max.max(1.0)
    }

    pub fn apply_room_bounds(&mut self, world_id: &str) {
        if world_id != "cycles" {
            return;
        }
        let tmin = [-2.35_f32, -1.45, -2.55];
        let tmax = [2.35_f32, 2.15, 2.20];
        for i in 0..3 {
            self.t_target[i] = self.t_target[i].clamp(tmin[i], tmax[i]);
            self.target[i] = self.target[i].clamp(tmin[i], tmax[i]);
        }
        let max_t = self.max_dist_for_world(world_id, self.t_target, self.t_yaw, self.t_pitch);
        self.t_dist = self.t_dist.clamp(1.0, max_t);
        let max_c = self.max_dist_for_world(world_id, self.target, self.yaw, self.pitch);
        self.dist = self.dist.clamp(1.0, max_c);
    }

    pub fn zoom_at_cursor(&mut self, delta_y: f32, cx: f32, cy: f32, view_w: f32, view_h: f32, shift_target: bool, sensitivity: f32) {
        let old_d = self.t_dist.max(0.005);
        let factor = (delta_y * 0.16 * sensitivity.clamp(0.25, 3.0)).clamp(-0.68, 0.68).exp();
        let new_d = (old_d * factor).clamp(0.005, 10000.0);
        let ratio = new_d / old_d;

        // Exact perspective zoom-to-cursor when unlocked; keeps locked planet centered when focused!
        if shift_target && view_w > 1.0 && view_h > 1.0 && (ratio - 1.0).abs() > 1e-5 {
            let ndc_x = (cx / view_w) * 2.0 - 1.0;
            let ndc_y = 1.0 - (cy / view_h) * 2.0;
            let aspect = view_w / view_h;
            let tan_half = (self.t_fov * std::f32::consts::PI / 360.0).tan();
            let shift_x = old_d * tan_half * aspect * ndc_x;
            let shift_y = old_d * tan_half * ndc_y;
            let k = if ratio < 1.0 { 1.0 - ratio } else { (1.0 - ratio) * 0.35 };
            for i in 0..3 {
                let offset = self.right[i] * shift_x + self.up[i] * shift_y;
                self.t_target[i] = (self.t_target[i] + offset * k).clamp(-5000.0, 5000.0);
            }
        }
        self.t_dist = new_d;
        self.manual_override_timer = 15.0;
    }

    pub fn zoom_step(&mut self, factor: f32) {
        self.t_dist = (self.t_dist * factor).clamp(0.005, 10000.0);
        self.manual_override_timer = 15.0;
    }

    pub fn set_dist(&mut self, dist: f32) {
        self.t_dist = dist.clamp(0.005, 10000.0);
        self.manual_override_timer = 15.0;
    }

    pub fn recenter_origin(&mut self) {
        self.t_target = [0.0, 0.0, 0.0];
        self.vel_yaw = 0.0;
        self.vel_pitch = 0.0;
        self.manual_override_timer = 15.0;
    }

    pub fn level_horizon(&mut self) {
        self.t_pitch = 0.16;
        self.vel_pitch = 0.0;
        self.manual_override_timer = 15.0;
    }

    pub fn top_down_map(&mut self) {
        self.t_pitch = 1.32;
        self.vel_pitch = 0.0;
        self.manual_override_timer = 15.0;
    }

    /// World-space ray matching WGSL `getCameraRay()` for exact 3D click-picking.
    pub fn ray_from_screen(&self, cx: f32, cy: f32, view_w: f32, view_h: f32) -> [f32; 3] {
        let ndc_x = (cx / view_w.max(1.0)) * 2.0 - 1.0;
        let ndc_y = 1.0 - (cy / view_h.max(1.0)) * 2.0;
        let aspect = view_w / view_h.max(1.0);
        let tan_half = (self.fov * std::f32::consts::PI / 360.0).tan();
        let dx = self.fwd[0] + self.right[0] * (ndc_x * aspect * tan_half) + self.up[0] * (ndc_y * tan_half);
        let dy = self.fwd[1] + self.right[1] * (ndc_x * aspect * tan_half) + self.up[1] * (ndc_y * tan_half);
        let dz = self.fwd[2] + self.right[2] * (ndc_x * aspect * tan_half) + self.up[2] * (ndc_y * tan_half);
        let l = (dx * dx + dy * dy + dz * dz).sqrt().max(1e-6);
        [dx / l, dy / l, dz / l]
    }

    pub fn recompute_basis(&mut self) {
        let cp = self.pitch.cos();
        let sp = self.pitch.sin();
        let cy = self.yaw.cos();
        let sy = self.yaw.sin();

        let ox = self.dist * cp * sy;
        let oy = self.dist * sp;
        let oz = self.dist * cp * cy;
        self.pos = [self.target[0] + ox, self.target[1] + oy, self.target[2] + oz];

        let mut fx = self.target[0] - self.pos[0];
        let mut fy = self.target[1] - self.pos[1];
        let mut fz = self.target[2] - self.pos[2];
        let fl = (fx * fx + fy * fy + fz * fz).sqrt().max(1e-6);
        fx /= fl; fy /= fl; fz /= fl;
        self.fwd = [fx, fy, fz];

        let mut rx = -fz;
        let ry = 0.0_f32;
        let mut rz = fx;
        let rl = (rx * rx + rz * rz).sqrt().max(1e-6);
        rx /= rl; rz /= rl;
        self.right = [rx, ry, rz];

        self.up = [
            ry * fz - rz * fy,
            rz * fx - rx * fz,
            rx * fy - ry * fx,
        ];
    }

    pub fn update(&mut self, dt: f32, world: &WorldDef, director_mode: bool, paused: bool, clock_secs: f32) {
        let cdt = dt.min(0.05);
        if self.manual_override_timer > 0.0 {
            self.manual_override_timer = (self.manual_override_timer - cdt).max(0.0);
        }

        let speed = if self.key_boost { 2.4 } else { 1.0 };
        let move_d = (self.t_dist * 0.72).max(0.01) * speed;
        if self.key_left { self.t_yaw -= cdt * 1.1 * speed; self.manual_override_timer = 10.0; }
        if self.key_right { self.t_yaw += cdt * 1.1 * speed; self.manual_override_timer = 10.0; }
        if self.key_fwd { self.t_dist = (self.t_dist - cdt * move_d).max(0.005); self.manual_override_timer = 10.0; }
        if self.key_back { self.t_dist = (self.t_dist + cdt * move_d).min(10000.0); self.manual_override_timer = 10.0; }
        if self.key_down { self.t_pitch = (self.t_pitch - cdt * 0.8 * speed).max(-1.35); self.manual_override_timer = 10.0; }
        if self.key_up { self.t_pitch = (self.t_pitch + cdt * 0.8 * speed).min(1.35); self.manual_override_timer = 10.0; }

        if director_mode && world.director_path.len() >= 2 {
            self.director_t += cdt * 0.068;
            let pts = world.director_path;
            let n = pts.len();
            let u = self.director_t % (n as f32);
            let i0 = u.floor() as usize % n;
            let i1 = (i0 + 1) % n;
            let f = u - u.floor();
            let ease = f * f * (3.0 - 2.0 * f);
            let a = &pts[i0];
            let b = &pts[i1];
            self.t_dist = a.dist + (b.dist - a.dist) * ease;
            self.t_yaw = a.yaw + (b.yaw - a.yaw) * ease;
            self.t_pitch = a.pitch + (b.pitch - a.pitch) * ease;
            self.t_fov = a.fov + (b.fov - a.fov) * ease;
            for k in 0..3 {
                self.t_target[k] = a.target[k] + (b.target[k] - a.target[k]) * ease;
            }
        } else if !self.dragging && self.auto_orbit && !paused && self.manual_override_timer <= 0.0 {
            let rate = if world.id == "hyperion" || world.id == "cycles" {
                0.0
            } else if world.id == "oceanus" {
                0.025
            } else {
                0.055
            };
            self.t_yaw += cdt * rate;
            if world.id == "gargantua" {
                self.t_pitch = self.t_pitch * 0.996 + (0.145 + (clock_secs * 0.18).sin() * 0.05) * 0.004;
            }
        }

        if !self.dragging && !self.panning {
            self.t_yaw += self.vel_yaw * cdt;
            self.t_pitch = (self.t_pitch + self.vel_pitch * cdt).clamp(-1.38, 1.38);
            let damp = 0.06_f32.powf(cdt);
            self.vel_yaw *= damp;
            self.vel_pitch *= damp;
        }

        if !director_mode && !self.key_boost && self.manual_override_timer <= 0.0 {
            self.t_fov += (world.cam_fov - self.t_fov) * (cdt * 2.2).min(1.0);
        }

        self.t_pitch = self.t_pitch.clamp(-1.38, 1.38);
        self.t_dist = self.t_dist.clamp(0.005, 10000.0);
        self.t_fov = self.t_fov.clamp(12.0, 105.0);
        self.apply_room_bounds(world.id);

        let k = 1.0 - (-cdt * 9.5).exp();
        self.dist += (self.t_dist - self.dist) * k;
        self.yaw += (self.t_yaw - self.yaw) * k;
        self.pitch += (self.t_pitch - self.pitch) * k;
        self.fov += (self.t_fov - self.fov) * k;
        for i in 0..3 {
            self.target[i] += (self.t_target[i] - self.target[i]) * k;
        }
        self.apply_room_bounds(world.id);
        self.recompute_basis();
        if world.id == "cycles" {
            self.pos[0] = self.pos[0].clamp(-3.12, 3.12);
            self.pos[1] = self.pos[1].clamp(-1.72, 2.92);
            self.pos[2] = self.pos[2].clamp(-3.32, 6.28);
        }
    }

    /// Project a 3D world point to screen pixels (x, y, depth, visible).
    pub fn project(&self, wx: f32, wy: f32, wz: f32, width: f32, height: f32) -> (f32, f32, f32, bool) {
        let rx = wx - self.pos[0];
        let ry = wy - self.pos[1];
        let rz = wz - self.pos[2];
        let z = rx * self.fwd[0] + ry * self.fwd[1] + rz * self.fwd[2];
        if z <= 0.005 {
            return (0.0, 0.0, z, false);
        }
        let x = rx * self.right[0] + ry * self.right[1] + rz * self.right[2];
        let y = rx * self.up[0] + ry * self.up[1] + rz * self.up[2];
        let tan_half = (self.fov * std::f32::consts::PI / 360.0).tan();
        let aspect = width / height.max(1.0);
        let ndc_x = x / (z * tan_half * aspect);
        let ndc_y = y / (z * tan_half);
        (
            (ndc_x * 0.5 + 0.5) * width,
            (0.5 - ndc_y * 0.5) * height,
            z,
            ndc_x.abs() < 1.35 && ndc_y.abs() < 1.35,
        )
    }
}
