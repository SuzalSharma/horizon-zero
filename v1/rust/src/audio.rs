//! Pure-Rust Procedural Space Symphony & Sequencer Audio Engine (via `cpal` 0.18).
//! Runs lock-free on the OS audio thread: detuned chord pads, breathing low-pass filter,
//! Schroeder cathedral reverb, pink plasma noise, generative arpeggios, warp-jump SFX,
//! probe launch ping, & 6-track step sequencer triggers!
use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use std::sync::{Arc, Mutex};

#[derive(Clone, Copy, Debug)]
pub struct AudioTelemetry {
    pub energy: f32,
    pub bass: f32,
    pub high: f32,
}

#[derive(Clone, Copy, Debug)]
pub struct SeqSnapshot {
    pub playing: bool,
    pub bpm: f32,
    pub step: usize,
    pub pattern: [[bool; 16]; 6],
}

struct SynthShared {
    enabled: bool,
    mood_idx: usize,
    key_ratio: f32,
    volume: f32,
    time_dilation: f32,
    warp_trigger: bool,
    ping_trigger: bool,
    seq: SeqSnapshot,
    energy: f32,
    bass: f32,
    high: f32,
}

struct MoodCfg {
    freqs: &'static [f32],
    cutoff: f32,
    noise_cut: f32,
    arp: &'static [f32],
    arp_secs: f32,
}

fn mood_cfg(idx: usize) -> MoodCfg {
    match idx {
        1 => MoodCfg { freqs: &[43.65, 65.41, 87.31, 130.81], cutoff: 620.0, noise_cut: 520.0, arp: &[261.63, 311.13, 392.0, 466.16, 523.25], arp_secs: 1.1 },
        2 => MoodCfg { freqs: &[41.20, 61.74, 82.41, 123.47, 164.81], cutoff: 480.0, noise_cut: 1150.0, arp: &[246.94, 293.66, 369.99, 440.0, 493.88], arp_secs: 1.35 },
        3 => MoodCfg { freqs: &[49.0, 73.42, 98.0], cutoff: 340.0, noise_cut: 190.0, arp: &[293.66, 349.23, 440.0, 523.25, 659.25], arp_secs: 2.8 },
        4 => MoodCfg { freqs: &[55.0, 82.41, 110.0, 164.81], cutoff: 840.0, noise_cut: 420.0, arp: &[329.63, 415.30, 493.88, 622.25, 659.25, 830.61], arp_secs: 0.92 },
        5 => MoodCfg { freqs: &[32.70, 49.0, 65.41, 98.0], cutoff: 260.0, noise_cut: 380.0, arp: &[196.0, 246.94, 293.66, 392.0], arp_secs: 2.1 },
        6 => MoodCfg { freqs: &[46.25, 69.30, 92.50, 138.59], cutoff: 680.0, noise_cut: 640.0, arp: &[277.18, 349.23, 415.30, 554.37, 659.25], arp_secs: 1.55 },
        7 => MoodCfg { freqs: &[38.89, 58.27, 77.78, 116.54], cutoff: 390.0, noise_cut: 460.0, arp: &[233.08, 293.66, 349.23, 466.16, 523.25], arp_secs: 2.2 },
        _ => MoodCfg { freqs: &[36.71, 55.0, 73.42, 110.0, 146.83], cutoff: 320.0, noise_cut: 260.0, arp: &[220.0, 261.63, 329.63, 392.0, 440.0, 523.25], arp_secs: 2.4 },
    }
}

pub fn mood_index(name: &str) -> usize {
    match name {
        "pulsar" => 1,
        "hyperion" => 2,
        "europa" => 3,
        "quantum" => 4,
        "corona" => 5,
        "wormhole" => 6,
        "oceanus" => 7,
        _ => 0,
    }
}

pub fn key_ratio(k: &str) -> f32 {
    match k {
        "clyd" => 0.8909,
        "aaeo" => 0.7492,
        "fshm" => 1.2599,
        _ => 1.0,
    }
}

pub struct AudioEngine {
    shared: Arc<Mutex<SynthShared>>,
    _stream: Option<cpal::Stream>,
}

struct DspState {
    sr: f32,
    t: f32,
    phases: [f32; 5],
    arp_phase: f32,
    arp_freq: f32,
    arp_env: f32,
    arp_timer: f32,
    arp_step: usize,
    warp_env: f32,
    warp_phase: f32,
    ping_env: f32,
    ping_phase: f32,
    lp_y: f32,
    noise_lp: f32,
    rng: u32,
    reverb_l: Vec<f32>,
    reverb_r: Vec<f32>,
    rev_idx: usize,
    seq_timer: f32,
    kick_env: f32,
    kick_ph: f32,
    snare_env: f32,
    hat_env: f32,
    bass_env: f32,
    bass_ph: f32,
    pluck_env: f32,
    pluck_ph: f32,
    pad_env: f32,
    pad_ph: f32,
    local_e: f32,
    local_b: f32,
    local_h: f32,
    prev_y: f32,
}

impl DspState {
    fn new(sr: f32) -> Self {
        let len_l = ((sr * 0.297) as usize).max(1024);
        let len_r = ((sr * 0.371) as usize).max(1024);
        Self {
            sr,
            t: 0.0,
            phases: [0.0; 5],
            arp_phase: 0.0,
            arp_freq: 220.0,
            arp_env: 0.0,
            arp_timer: 0.0,
            arp_step: 0,
            warp_env: 0.0,
            warp_phase: 0.0,
            ping_env: 0.0,
            ping_phase: 0.0,
            lp_y: 0.0,
            noise_lp: 0.0,
            rng: 0x1357_9BDF,
            reverb_l: vec![0.0; len_l],
            reverb_r: vec![0.0; len_r],
            rev_idx: 0,
            seq_timer: 0.0,
            kick_env: 0.0,
            kick_ph: 0.0,
            snare_env: 0.0,
            hat_env: 0.0,
            bass_env: 0.0,
            bass_ph: 0.0,
            pluck_env: 0.0,
            pluck_ph: 0.0,
            pad_env: 0.0,
            pad_ph: 0.0,
            local_e: 0.0,
            local_b: 0.0,
            local_h: 0.0,
            prev_y: 0.0,
        }
    }

    fn white(&mut self) -> f32 {
        let mut x = self.rng;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.rng = x;
        (x as f32) / (u32::MAX as f32) * 2.0 - 1.0
    }
}

impl AudioEngine {
    pub fn new() -> Self {
        let shared = Arc::new(Mutex::new(SynthShared {
            enabled: false,
            mood_idx: 0,
            key_ratio: 1.0,
            volume: 0.58,
            time_dilation: 1.0,
            warp_trigger: false,
            ping_trigger: false,
            seq: SeqSnapshot {
                playing: false,
                bpm: 112.0,
                step: 0,
                pattern: [[false; 16]; 6],
            },
            energy: 0.0,
            bass: 0.0,
            high: 0.0,
        }));

        let stream = Self::try_open_stream(Arc::clone(&shared));
        Self { shared, _stream: stream }
    }

    fn try_open_stream(shared: Arc<Mutex<SynthShared>>) -> Option<cpal::Stream> {
        let host = cpal::default_host();
        let device = host.default_output_device()?;
        let config = device.default_output_config().ok()?;
        let sr = config.sample_rate() as f32;
        let channels = config.channels() as usize;
        let stream_cfg: cpal::StreamConfig = config.into();
        let mut dsp = DspState::new(sr);

        let stream = device.build_output_stream(
            stream_cfg,
            move |data: &mut [f32], _| {
                let (enabled, mood_idx, key_r, vol, tau, warp, ping, seq_playing, seq_bpm, seq_pat) = {
                    if let Ok(mut s) = shared.try_lock() {
                        let w = s.warp_trigger;
                        let p = s.ping_trigger;
                        s.warp_trigger = false;
                        s.ping_trigger = false;
                        (s.enabled, s.mood_idx, s.key_ratio, s.volume, s.time_dilation, w, p, s.seq.playing, s.seq.bpm, s.seq.pattern)
                    } else {
                        return;
                    }
                };
                if warp { dsp.warp_env = 1.0; }
                if ping { dsp.ping_env = 1.0; }

                let cfg = mood_cfg(mood_idx);
                let dt = 1.0 / dsp.sr;
                let seq_step_dur = 60.0 / seq_bpm.max(40.0) / 4.0;
                let mut cur_step = 0usize;

                for frame in data.chunks_mut(channels) {
                    if !enabled && !seq_playing && dsp.warp_env < 0.001 && dsp.ping_env < 0.001 {
                        for sample in frame.iter_mut() { *sample = 0.0; }
                        continue;
                    }
                    dsp.t += dt;
                    let mut mono = 0.0_f32;

                    if enabled {
                        let lfo = 0.5 + 0.5 * (dsp.t * if mood_idx == 1 { 0.55 } else { 0.085 } * std::f32::consts::TAU).sin();
                        let cut = (cfg.cutoff * (0.55 + 0.9 * lfo) * tau.clamp(0.18, 1.0).powf(1.5)).clamp(80.0, 4200.0);
                        let alpha = (std::f32::consts::TAU * cut * dt).clamp(0.005, 0.45);

                        let mut drone = 0.0_f32;
                        for (i, &f0) in cfg.freqs.iter().enumerate() {
                            let f = f0 * key_r * (1.0 + (i as f32 - 1.5) * 0.0022);
                            dsp.phases[i] = (dsp.phases[i] + f * dt).fract();
                            let w = if i == 0 {
                                (dsp.phases[i] * std::f32::consts::TAU).sin() * 0.16
                            } else {
                                (dsp.phases[i] * 2.0 - 1.0) * (0.055 / ((i + 1) as f32).sqrt())
                            };
                            drone += w;
                        }
                        dsp.lp_y += alpha * (drone - dsp.lp_y);

                        let wn = dsp.white();
                        let n_alpha = (std::f32::consts::TAU * cfg.noise_cut * dt).clamp(0.005, 0.35);
                        dsp.noise_lp += n_alpha * (wn - dsp.noise_lp);
                        mono += dsp.lp_y + dsp.noise_lp * if mood_idx == 2 { 0.06 } else { 0.026 };

                        dsp.arp_timer += dt;
                        if dsp.arp_timer >= cfg.arp_secs {
                            dsp.arp_timer = 0.0;
                            dsp.arp_freq = cfg.arp[dsp.arp_step % cfg.arp.len()] * key_r;
                            dsp.arp_step = dsp.arp_step.wrapping_add(1);
                            dsp.arp_env = 1.0;
                        }
                        if dsp.arp_env > 0.001 {
                            dsp.arp_phase = (dsp.arp_phase + dsp.arp_freq * dt).fract();
                            mono += (dsp.arp_phase * std::f32::consts::TAU).sin() * dsp.arp_env * 0.07;
                            dsp.arp_env *= (-dt * 1.4).exp();
                        }
                    }

                    if seq_playing {
                        dsp.seq_timer += dt;
                        if dsp.seq_timer >= seq_step_dur {
                            dsp.seq_timer -= seq_step_dur;
                            if let Ok(mut s) = shared.try_lock() {
                                let ns = (s.seq.step + 1) % 16;
                                s.seq.step = ns;
                                cur_step = ns;
                            }
                            if seq_pat[0][cur_step] { dsp.kick_env = 1.0; }
                            if seq_pat[1][cur_step] { dsp.snare_env = 1.0; }
                            if seq_pat[2][cur_step] { dsp.hat_env = 1.0; }
                            if seq_pat[3][cur_step] { dsp.bass_env = 1.0; }
                            if seq_pat[4][cur_step] { dsp.pluck_env = 1.0; }
                            if seq_pat[5][cur_step] { dsp.pad_env = 1.0; }
                        }
                        if dsp.kick_env > 0.001 {
                            let kf = 46.0 + 115.0 * dsp.kick_env * dsp.kick_env;
                            dsp.kick_ph = (dsp.kick_ph + kf * dt).fract();
                            mono += (dsp.kick_ph * std::f32::consts::TAU).sin() * dsp.kick_env * 0.34;
                            dsp.kick_env *= (-dt * 10.0).exp();
                        }
                        if dsp.snare_env > 0.001 {
                            mono += dsp.white() * dsp.snare_env * 0.22;
                            dsp.snare_env *= (-dt * 14.0).exp();
                        }
                        if dsp.hat_env > 0.001 {
                            let wn = dsp.white();
                            mono += (wn - dsp.prev_y) * dsp.hat_env * 0.14;
                            dsp.hat_env *= (-dt * 38.0).exp();
                        }
                        if dsp.bass_env > 0.001 {
                            dsp.bass_ph = (dsp.bass_ph + 73.42 * key_r * dt).fract();
                            mono += (dsp.bass_ph * 2.0 - 1.0) * dsp.bass_env * 0.16;
                            dsp.bass_env *= (-dt * 5.0).exp();
                        }
                        if dsp.pluck_env > 0.001 {
                            dsp.pluck_ph = (dsp.pluck_ph + 329.63 * key_r * dt).fract();
                            mono += (dsp.pluck_ph * std::f32::consts::TAU).sin() * dsp.pluck_env * 0.12;
                            dsp.pluck_env *= (-dt * 7.0).exp();
                        }
                        if dsp.pad_env > 0.001 {
                            dsp.pad_ph = (dsp.pad_ph + 220.0 * key_r * dt).fract();
                            mono += (dsp.pad_ph * std::f32::consts::TAU).sin() * dsp.pad_env * 0.10;
                            dsp.pad_env *= (-dt * 1.6).exp();
                        }
                    }

                    if dsp.warp_env > 0.001 {
                        let wf = 42.0 + 130.0 * dsp.warp_env;
                        dsp.warp_phase = (dsp.warp_phase + wf * dt).fract();
                        mono += (dsp.warp_phase * 2.0 - 1.0) * dsp.warp_env * 0.22;
                        dsp.warp_env *= (-dt * 2.6).exp();
                    }
                    if dsp.ping_env > 0.001 {
                        let pf = 240.0 + 640.0 * dsp.ping_env;
                        dsp.ping_phase = (dsp.ping_phase + pf * dt).fract();
                        mono += (dsp.ping_phase * std::f32::consts::TAU).sin() * dsp.ping_env * 0.14;
                        dsp.ping_env *= (-dt * 6.5).exp();
                    }

                    // Cathedral stereo feedback delay reverb
                    let il = dsp.rev_idx % dsp.reverb_l.len();
                    let ir = dsp.rev_idx % dsp.reverb_r.len();
                    let dl = dsp.reverb_l[il];
                    let dr = dsp.reverb_r[ir];
                    dsp.reverb_l[il] = (mono + dr * 0.42).clamp(-1.5, 1.5);
                    dsp.reverb_r[ir] = (mono + dl * 0.42).clamp(-1.5, 1.5);
                    dsp.rev_idx = dsp.rev_idx.wrapping_add(1);

                    let out_l = ((mono * 0.72 + dl * 0.34) * vol).tanh();
                    let out_r = ((mono * 0.72 + dr * 0.34) * vol).tanh();

                    let abs_m = mono.abs();
                    let high_m = (mono - dsp.prev_y).abs();
                    dsp.prev_y = mono;
                    dsp.local_e = dsp.local_e * 0.9992 + abs_m * 0.0008;
                    dsp.local_b = dsp.local_b * 0.999 + dsp.lp_y.abs() * 0.001;
                    dsp.local_h = dsp.local_h * 0.999 + high_m * 0.001;

                    for (ci, sample) in frame.iter_mut().enumerate() {
                        *sample = if ci % 2 == 0 { out_l } else { out_r };
                    }
                }

                if let Ok(mut s) = shared.try_lock() {
                    s.energy = (dsp.local_e * 4.0).clamp(0.0, 1.0);
                    s.bass = (dsp.local_b * 5.0).clamp(0.0, 1.0);
                    s.high = (dsp.local_h * 8.0).clamp(0.0, 1.0);
                }
            },
            |err| eprintln!("[Audio] stream error: {err}"),
            None,
        ).ok()?;
        let _ = stream.play();
        Some(stream)
    }

    pub fn set_enabled(&self, on: bool, mood: &str) {
        if let Ok(mut s) = self.shared.lock() {
            s.enabled = on;
            s.mood_idx = mood_index(mood);
        }
    }

    pub fn switch_mood(&self, mood: &str) {
        if let Ok(mut s) = self.shared.lock() {
            s.mood_idx = mood_index(mood);
            if s.enabled { s.warp_trigger = true; }
        }
    }

    pub fn set_volume(&self, v: f32) {
        if let Ok(mut s) = self.shared.lock() { s.volume = v.clamp(0.0, 1.0); }
    }

    pub fn set_key(&self, k: &str) {
        if let Ok(mut s) = self.shared.lock() { s.key_ratio = key_ratio(k); }
    }

    pub fn set_time_dilation(&self, tau: f32) {
        if let Ok(mut s) = self.shared.lock() { s.time_dilation = tau; }
    }

    pub fn play_probe_ping(&self) {
        if let Ok(mut s) = self.shared.lock() {
            if s.enabled { s.ping_trigger = true; }
        }
    }

    pub fn set_sequencer(&self, playing: bool, bpm: f32, pattern: [[bool; 16]; 6]) {
        if let Ok(mut s) = self.shared.lock() {
            s.seq.playing = playing;
            s.seq.bpm = bpm;
            s.seq.pattern = pattern;
        }
    }

    pub fn seq_step(&self) -> usize {
        self.shared.lock().map(|s| s.seq.step).unwrap_or(0)
    }

    pub fn telemetry(&self) -> AudioTelemetry {
        self.shared
            .lock()
            .map(|s| AudioTelemetry { energy: s.energy, bass: s.bass, high: s.high })
            .unwrap_or(AudioTelemetry { energy: 0.0, bass: 0.0, high: 0.0 })
    }
}
