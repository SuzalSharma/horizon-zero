//! Pure-Rust Cinema Analog Procedural Audio & Sequencer Engine (via `cpal` 0.18).
//! Architecture:
//!   - Evolving 4-chord harmonic progressions per realm mood (Interstellar / Vangelis warmth)
//!   - Soft bandlimited analog pad voices (sub sine + detuned stereo warm triangle/sine pairs,
//!     ZERO harsh raw digital sawtooth buzzing!) + slow stereo chorus movement
//!   - Resonant 2-pole Chamberlin State-Variable Filter (SVF, 12 dB/oct silky analog sweep)
//!   - Freeverb-style lush stereo cathedral reverb (4 damped comb filters + 2 series allpass diffusers)
//!   - Soft-attack glass-celesta generative arpeggiator with stereo ping-pong delay shimmer
//!   - Filtered pink atmospheric nebula bed, velvety filtered warp whoosh, crystalline probe ping,
//!     and upgraded 6-track step sequencer with DC-blocker & soft `tanh` master limiter.
use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Instant;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum UiSound {
    Hover,
    Click,
    Tab,
    DrawerOpen,
    DrawerClose,
    ToggleOn,
    ToggleOff,
    WorldSwitch,
    Shutter,
    SliderTick,
    Confirm,
    Error,
}

#[derive(Clone, Copy, Debug)]
struct UiVoice {
    active: bool,
    kind: UiSound,
    age: f32,
    ph1: f32,
    ph2: f32,
    ph3: f32,
    pan: f32,
    key_r: f32,
}

impl Default for UiVoice {
    fn default() -> Self {
        Self { active: false, kind: UiSound::Click, age: 0.0, ph1: 0.0, ph2: 0.0, ph3: 0.0, pan: 0.0, key_r: 1.0 }
    }
}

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
    ui_sfx_enabled: bool,
    mood_idx: usize,
    key_ratio: f32,
    volume: f32,
    time_dilation: f32,
    warp_trigger: bool,
    ping_trigger: bool,
    ui_queue: Vec<(UiSound, f32)>,
    seq: SeqSnapshot,
    energy: f32,
    bass: f32,
    high: f32,
}

struct MoodCfg {
    /// 4 evolving lush harmonic chords (Hz at root key = 1.0, [sub, root, 5th/3rd, 7th/9th, top])
    chords: [[f32; 5]; 4],
    chord_secs: f32,
    cutoff: f32,
    resonance: f32,
    noise_level: f32,
    noise_cut: f32,
    arp: &'static [f32],
    arp_secs: f32,
    reverb_mix: f32,
}

fn mood_cfg(idx: usize) -> MoodCfg {
    match idx {
        // 1: Pulsar (C minor cinematic)
        1 => MoodCfg {
            chords: [
                [32.70, 65.41, 98.00, 155.56, 233.08],
                [25.96, 51.91, 77.78, 130.81, 196.00],
                [29.14, 58.27, 87.31, 146.83, 220.00],
                [24.50, 49.00, 73.42, 116.54, 196.00],
            ],
            chord_secs: 9.0, cutoff: 760.0, resonance: 0.24, noise_level: 0.022, noise_cut: 520.0,
            arp: &[261.63, 311.13, 392.00, 466.16, 523.25, 622.25], arp_secs: 1.05, reverb_mix: 0.44,
        },
        // 2: Hyperion (B minor neon Blade-Runner brass pad)
        2 => MoodCfg {
            chords: [
                [30.87, 61.74, 92.50, 146.83, 220.00],
                [24.50, 49.00, 73.42, 123.47, 185.00],
                [27.50, 55.00, 82.41, 130.81, 196.00],
                [23.12, 46.25, 69.30, 110.00, 164.81],
            ],
            chord_secs: 10.5, cutoff: 680.0, resonance: 0.28, noise_level: 0.036, noise_cut: 920.0,
            arp: &[246.94, 293.66, 369.99, 440.00, 493.88, 587.33], arp_secs: 1.28, reverb_mix: 0.48,
        },
        // 3: Europa / Bio (Dorian glass abyss — calm & shimmering)
        3 => MoodCfg {
            chords: [
                [36.71, 73.42, 110.00, 164.81, 261.63],
                [32.70, 65.41, 98.00, 146.83, 220.00],
                [43.65, 87.31, 130.81, 196.00, 261.63],
                [32.70, 65.41, 98.00, 123.47, 196.00],
            ],
            chord_secs: 12.0, cutoff: 540.0, resonance: 0.16, noise_level: 0.018, noise_cut: 340.0,
            arp: &[293.66, 349.23, 440.00, 523.25, 659.25, 880.00], arp_secs: 2.15, reverb_mix: 0.56,
        },
        // 4: Quantum / Chem (E major lydian crystal)
        4 => MoodCfg {
            chords: [
                [41.20, 82.41, 123.47, 164.81, 246.94],
                [34.65, 69.30, 103.83, 164.81, 246.94],
                [30.87, 61.74, 92.50, 146.83, 207.65],
                [36.71, 73.42, 110.00, 164.81, 246.94],
            ],
            chord_secs: 9.5, cutoff: 960.0, resonance: 0.22, noise_level: 0.016, noise_cut: 580.0,
            arp: &[329.63, 415.30, 493.88, 622.25, 659.25, 830.61], arp_secs: 0.88, reverb_mix: 0.50,
        },
        // 5: Corona (Deep solar C power sus2)
        5 => MoodCfg {
            chords: [
                [32.70, 65.41, 98.00, 146.83, 196.00],
                [29.14, 58.27, 87.31, 130.81, 174.61],
                [27.50, 55.00, 82.41, 123.47, 164.81],
                [32.70, 65.41, 98.00, 130.81, 196.00],
            ],
            chord_secs: 11.5, cutoff: 490.0, resonance: 0.20, noise_level: 0.026, noise_cut: 420.0,
            arp: &[196.00, 246.94, 293.66, 392.00, 440.00], arp_secs: 1.95, reverb_mix: 0.50,
        },
        // 6: Wormhole (F# minor ethereal transit)
        6 => MoodCfg {
            chords: [
                [46.25, 92.50, 138.59, 185.00, 277.18],
                [36.71, 73.42, 110.00, 164.81, 220.00],
                [41.20, 82.41, 123.47, 164.81, 246.94],
                [34.65, 69.30, 103.83, 155.56, 207.65],
            ],
            chord_secs: 10.0, cutoff: 780.0, resonance: 0.26, noise_level: 0.024, noise_cut: 620.0,
            arp: &[277.18, 329.63, 415.30, 554.37, 659.25], arp_secs: 1.42, reverb_mix: 0.54,
        },
        // 7: Oceanus / JWST / Endurance (Eb major expansive orchestral)
        7 => MoodCfg {
            chords: [
                [38.89, 77.78, 116.54, 155.56, 233.08],
                [32.70, 65.41, 98.00, 155.56, 233.08],
                [25.96, 51.91, 77.78, 123.47, 196.00],
                [29.14, 58.27, 87.31, 146.83, 233.08],
            ],
            chord_secs: 11.0, cutoff: 620.0, resonance: 0.18, noise_level: 0.024, noise_cut: 460.0,
            arp: &[233.08, 293.66, 349.23, 466.16, 587.33, 698.46], arp_secs: 1.85, reverb_mix: 0.52,
        },
        // 0: Gargantua (Interstellar cathedral organ D minor -> Bbmaj7 -> Csus2 -> A7sus4)
        _ => MoodCfg {
            chords: [
                [36.71, 73.42, 110.00, 174.61, 220.00],
                [29.14, 58.27, 87.31, 146.83, 220.00],
                [32.70, 65.41, 98.00, 146.83, 196.00],
                [27.50, 55.00, 82.41, 146.83, 220.00],
            ],
            chord_secs: 10.5, cutoff: 580.0, resonance: 0.22, noise_level: 0.020, noise_cut: 340.0,
            arp: &[220.00, 261.63, 329.63, 392.00, 440.00, 523.25], arp_secs: 1.85, reverb_mix: 0.54,
        },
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
    needs_reconnect: Arc<AtomicBool>,
    stream: Option<cpal::Stream>,
    last_hover: Mutex<Instant>,
    last_slider: Mutex<Instant>,
}

/// Damped feedback comb filter (Freeverb building block)
struct Comb {
    buf: Vec<f32>,
    idx: usize,
    filter_store: f32,
}

impl Comb {
    fn new(len: usize) -> Self {
        Self { buf: vec![0.0; len.max(32)], idx: 0, filter_store: 0.0 }
    }
    #[inline]
    fn process(&mut self, input: f32, feedback: f32, damp: f32) -> f32 {
        let out = self.buf[self.idx];
        self.filter_store = out * (1.0 - damp) + self.filter_store * damp;
        self.buf[self.idx] = (input + self.filter_store * feedback).clamp(-2.0, 2.0);
        self.idx += 1;
        if self.idx >= self.buf.len() { self.idx = 0; }
        out
    }
}

/// Diffusing allpass filter (Freeverb building block)
struct Allpass {
    buf: Vec<f32>,
    idx: usize,
}

impl Allpass {
    fn new(len: usize) -> Self {
        Self { buf: vec![0.0; len.max(16)], idx: 0 }
    }
    #[inline]
    fn process(&mut self, input: f32) -> f32 {
        let bufout = self.buf[self.idx];
        let out = -input + bufout;
        self.buf[self.idx] = (input + bufout * 0.5).clamp(-2.0, 2.0);
        self.idx += 1;
        if self.idx >= self.buf.len() { self.idx = 0; }
        out
    }
}

/// 2-pole Chamberlin State-Variable Filter (silky 12 dB/oct low-pass & band-pass)
struct Svf {
    low: f32,
    band: f32,
}

impl Svf {
    fn new() -> Self { Self { low: 0.0, band: 0.0 } }
    #[inline]
    fn tick(&mut self, x: f32, cutoff_hz: f32, sr: f32, res: f32) -> (f32, f32) {
        let f = (2.0 * (std::f32::consts::PI * cutoff_hz.clamp(40.0, sr * 0.22) / sr).sin()).clamp(0.001, 0.85);
        let q = (1.0 - res.clamp(0.0, 0.78)).max(0.20);
        self.low += f * self.band;
        let high = x - self.low - q * self.band;
        self.band += f * high;
        // Soft guard against blow-up
        self.low = self.low.clamp(-2.5, 2.5);
        self.band = self.band.clamp(-2.5, 2.5);
        (self.low, self.band)
    }
}

#[inline]
fn soft_tri(p: f32) -> f32 {
    // Pure warm triangle + soft fundamental sine blend (zero aliasing buzz!)
    let tri = 4.0 * (p - (p + 0.5).floor()).abs() - 1.0;
    let s = (p * std::f32::consts::TAU).sin();
    tri * 0.45 + s * 0.55
}

struct DspState {
    sr: f32,
    t: f32,
    /// Smoothly glided frequencies for 5 pad voices (stereo pair L/R detuned phases!)
    pad_cur_f: [f32; 5],
    pad_ph_l: [f32; 5],
    pad_ph_r: [f32; 5],
    chord_idx: usize,
    chord_timer: f32,
    sm_vol: f32,
    sm_cut: f32,
    sm_key: f32,
    sm_en: f32,
    // Soft-attack celesta / shimmer arpeggio + ping-pong delay
    arp_ph: f32,
    arp_ph2: f32,
    arp_freq: f32,
    arp_age: f32,
    arp_active: bool,
    arp_timer: f32,
    arp_step: usize,
    delay_l: Vec<f32>,
    delay_r: Vec<f32>,
    del_idx: usize,
    // Warp & ping
    warp_env: f32,
    warp_age: f32,
    warp_ph: f32,
    warp_svf: Svf,
    ping_age: f32,
    ping_active: bool,
    ping_ph: f32,
    // Filters & Voss pink noise
    svf_l: Svf,
    svf_r: Svf,
    pink_b0: f32,
    pink_b1: f32,
    pink_b2: f32,
    noise_lp: f32,
    rng: u32,
    // Lush Freeverb stereo cathedral (4 combs + 2 allpasses per ear)
    combs_l: [Comb; 4],
    combs_r: [Comb; 4],
    ap_l: [Allpass; 2],
    ap_r: [Allpass; 2],
    // Sequencer
    seq_timer: f32,
    seq_step_local: usize,
    kick_env: f32,
    kick_ph: f32,
    snare_env: f32,
    hat_env: f32,
    bass_env: f32,
    bass_ph: f32,
    bass_lp: f32,
    pluck_env: f32,
    pluck_ph: f32,
    pad_env: f32,
    pad_ph: f32,
    // DC blocker & meters
    dc_xl: f32, dc_yl: f32,
    dc_xr: f32, dc_yr: f32,
    local_e: f32,
    local_b: f32,
    local_h: f32,
    prev_y: f32,
    // Polyphonic glass-haptic UI sound foley pool
    ui_voices: [UiVoice; 10],
    ui_cursor: usize,
    ui_rng: u32,
    ui_bp: Svf,
}

impl DspState {
    fn new(sr: f32) -> Self {
        let s = sr / 44100.0;
        let del_l = ((sr * 0.375) as usize).max(1024);
        let del_r = ((sr * 0.500) as usize).max(1024);
        Self {
            sr,
            t: 0.0,
            pad_cur_f: [36.71, 73.42, 110.00, 174.61, 220.00],
            pad_ph_l: [0.0; 5],
            pad_ph_r: [0.17, 0.41, 0.63, 0.29, 0.81],
            chord_idx: 0,
            chord_timer: 0.0,
            sm_vol: 0.0,
            sm_cut: 580.0,
            sm_key: 1.0,
            sm_en: 0.0,
            arp_ph: 0.0,
            arp_ph2: 0.0,
            arp_freq: 220.0,
            arp_age: 10.0,
            arp_active: false,
            arp_timer: 0.8,
            arp_step: 0,
            delay_l: vec![0.0; del_l],
            delay_r: vec![0.0; del_r],
            del_idx: 0,
            warp_env: 0.0,
            warp_age: 10.0,
            warp_ph: 0.0,
            warp_svf: Svf::new(),
            ping_age: 10.0,
            ping_active: false,
            ping_ph: 0.0,
            svf_l: Svf::new(),
            svf_r: Svf::new(),
            pink_b0: 0.0,
            pink_b1: 0.0,
            pink_b2: 0.0,
            noise_lp: 0.0,
            rng: 0x1357_9BDF,
            combs_l: [
                Comb::new((1557.0 * s) as usize),
                Comb::new((1617.0 * s) as usize),
                Comb::new((1491.0 * s) as usize),
                Comb::new((1422.0 * s) as usize),
            ],
            combs_r: [
                Comb::new((1580.0 * s) as usize),
                Comb::new((1640.0 * s) as usize),
                Comb::new((1514.0 * s) as usize),
                Comb::new((1445.0 * s) as usize),
            ],
            ap_l: [Allpass::new((225.0 * s) as usize), Allpass::new((556.0 * s) as usize)],
            ap_r: [Allpass::new((248.0 * s) as usize), Allpass::new((579.0 * s) as usize)],
            seq_timer: 0.0,
            seq_step_local: 0,
            kick_env: 0.0,
            kick_ph: 0.0,
            snare_env: 0.0,
            hat_env: 0.0,
            bass_env: 0.0,
            bass_ph: 0.0,
            bass_lp: 0.0,
            pluck_env: 0.0,
            pluck_ph: 0.0,
            pad_env: 0.0,
            pad_ph: 0.0,
            dc_xl: 0.0, dc_yl: 0.0,
            dc_xr: 0.0, dc_yr: 0.0,
            local_e: 0.0,
            local_b: 0.0,
            local_h: 0.0,
            prev_y: 0.0,
            ui_voices: [UiVoice::default(); 10],
            ui_cursor: 0,
            ui_rng: 0x9E37_79B9,
            ui_bp: Svf::new(),
        }
    }

    #[inline]
    fn spawn_ui(&mut self, kind: UiSound, pan: f32, key_r: f32) {
        let idx = self.ui_cursor % self.ui_voices.len();
        self.ui_cursor = self.ui_cursor.wrapping_add(1);
        self.ui_voices[idx] = UiVoice {
            active: true,
            kind,
            age: 0.0,
            ph1: 0.0,
            ph2: 0.0,
            ph3: 0.0,
            pan: pan.clamp(-0.75, 0.75),
            key_r,
        };
    }

    #[inline]
    fn ui_noise(&mut self) -> f32 {
        let mut x = self.ui_rng;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.ui_rng = x;
        (x as f32) / (u32::MAX as f32) * 2.0 - 1.0
    }

    fn tick_ui_voices(&mut self, dt: f32) -> (f32, f32, f32) {
        let mut l = 0.0_f32;
        let mut r = 0.0_f32;
        let mut rev = 0.0_f32;
        let tau = std::f32::consts::TAU;
        let sr = self.sr;
        for i in 0..self.ui_voices.len() {
            if !self.ui_voices[i].active { continue; }
            let mut v = self.ui_voices[i];
            v.age += dt;
            let t = v.age;
            let k = v.key_r;
            let mut mono = 0.0_f32;
            let mut r_amt = 0.16_f32;
            let mut done = false;

            match v.kind {
                UiSound::Hover => {
                    if t > 0.026 { done = true; }
                    else {
                        let env = (t / 0.003).min(1.0) * (-t * 165.0).exp();
                        // Warm velvet glass micro-tick (no shrill high-freq zing!)
                        let f = (1160.0 + 180.0 * v.pan) * k.clamp(0.85, 1.18);
                        v.ph1 = (v.ph1 + f * dt).fract();
                        let nz = self.ui_noise();
                        let (_, bp) = self.ui_bp.tick(nz, 1950.0, sr, 0.28);
                        mono = ((v.ph1 * tau).sin() * 0.80 + bp * 0.20) * env * 0.032;
                        r_amt = 0.09;
                    }
                }
                UiSound::SliderTick => {
                    if t > 0.019 { done = true; }
                    else {
                        let env = (t / 0.002).min(1.0) * (-t * 230.0).exp();
                        v.ph1 = (v.ph1 + 780.0 * dt).fract();
                        mono = (v.ph1 * tau).sin() * env * 0.028;
                        r_amt = 0.04;
                    }
                }
                UiSound::Click => {
                    if t > 0.068 { done = true; }
                    else {
                        // Tactile ceramic-glass detent (warm body + delicate muted click)
                        let env = (t / 0.0025).min(1.0) * (-t * 64.0).exp();
                        let f = 340.0 + 280.0 * (-t * 105.0).exp();
                        v.ph1 = (v.ph1 + f * dt).fract();
                        v.ph2 = (v.ph2 + 1680.0 * dt).fract();
                        let spark = (-t * 280.0).exp() * 0.22;
                        mono = ((v.ph1 * tau).sin() * 0.88 + (v.ph2 * tau).sin() * spark) * env * 0.115;
                        r_amt = 0.12;
                    }
                }
                UiSound::Tab => {
                    if t > 0.17 { done = true; }
                    else {
                        let env = (t / 0.005).min(1.0) * (-t * 22.0).exp();
                        v.ph1 = (v.ph1 + 392.0 * k * dt).fract();
                        v.ph2 = (v.ph2 + 587.33 * k * dt).fract();
                        let e2 = (-t * 32.0).exp();
                        mono = ((v.ph1 * tau).sin() * 0.72 + (v.ph2 * tau).sin() * 0.36 * e2) * env * 0.088;
                        r_amt = 0.22;
                    }
                }
                UiSound::DrawerOpen => {
                    if t > 0.22 { done = true; }
                    else {
                        let env = (t / 0.022).min(1.0) * (-t * 15.0).exp();
                        let f = 260.0 + 380.0 * (1.0 - (-t * 15.0).exp());
                        v.ph1 = (v.ph1 + f * dt).fract();
                        let nz = self.ui_noise();
                        let (_, bp) = self.ui_bp.tick(nz, 540.0 + 1350.0 * (t / 0.22), sr, 0.32);
                        mono = (soft_tri(v.ph1) * 0.62 + bp * 0.38) * env * 0.085;
                        r_amt = 0.26;
                    }
                }
                UiSound::DrawerClose => {
                    if t > 0.18 { done = true; }
                    else {
                        let env = (t / 0.014).min(1.0) * (-t * 19.0).exp();
                        let f = 220.0 + 340.0 * (-t * 18.0).exp();
                        v.ph1 = (v.ph1 + f * dt).fract();
                        let nz = self.ui_noise();
                        let (_, bp) = self.ui_bp.tick(nz, 1280.0 - 780.0 * (t / 0.18), sr, 0.28);
                        mono = (soft_tri(v.ph1) * 0.64 + bp * 0.34) * env * 0.080;
                        r_amt = 0.22;
                    }
                }
                UiSound::ToggleOn => {
                    if t > 0.21 { done = true; }
                    else {
                        let e1 = (t / 0.004).min(1.0) * (-t * 26.0).exp();
                        v.ph1 = (v.ph1 + 440.0 * k * dt).fract();
                        let mut s = (v.ph1 * tau).sin() * e1 * 0.62;
                        if t > 0.052 {
                            let t2 = t - 0.052;
                            let e2 = (t2 / 0.004).min(1.0) * (-t2 * 20.0).exp();
                            v.ph2 = (v.ph2 + 659.25 * k * dt).fract();
                            s += (v.ph2 * tau).sin() * e2 * 0.68;
                        }
                        mono = s * 0.095;
                        r_amt = 0.22;
                    }
                }
                UiSound::ToggleOff => {
                    if t > 0.20 { done = true; }
                    else {
                        let e1 = (t / 0.004).min(1.0) * (-t * 28.0).exp();
                        v.ph1 = (v.ph1 + 523.25 * k * dt).fract();
                        let mut s = (v.ph1 * tau).sin() * e1 * 0.58;
                        if t > 0.048 {
                            let t2 = t - 0.048;
                            let e2 = (t2 / 0.004).min(1.0) * (-t2 * 22.0).exp();
                            v.ph2 = (v.ph2 + 349.23 * k * dt).fract();
                            s += (v.ph2 * tau).sin() * e2 * 0.62;
                        }
                        mono = s * 0.088;
                        r_amt = 0.20;
                    }
                }
                UiSound::WorldSwitch => {
                    if t > 0.42 { done = true; }
                    else {
                        let e_sub = (t / 0.018).min(1.0) * (-t * 7.8).exp();
                        let f_sub = 55.0 + 38.0 * (-t * 14.0).exp();
                        v.ph1 = (v.ph1 + f_sub * dt).fract();
                        let e_ch = (t / 0.016).min(1.0) * (-t * 10.5).exp();
                        v.ph2 = (v.ph2 + 293.66 * k * dt).fract();
                        v.ph3 = (v.ph3 + 440.00 * k * dt).fract();
                        let nz = self.ui_noise();
                        let (_, bp) = self.ui_bp.tick(nz, 380.0 + 1320.0 * (-t * 8.0).exp(), sr, 0.36);
                        mono = ((v.ph1 * tau).sin() * e_sub * 0.68
                            + ((v.ph2 * tau).sin() * 0.42 + (v.ph3 * tau).sin() * 0.34) * e_ch
                            + bp * e_ch * 0.22) * 0.12;
                        r_amt = 0.38;
                    }
                }
                UiSound::Shutter => {
                    if t > 0.16 { done = true; }
                    else {
                        let nz = self.ui_noise();
                        let (_, bp) = self.ui_bp.tick(nz, 1850.0, sr, 0.22);
                        let clk = bp * (-t * 125.0).exp() * 0.78;
                        let clk2 = if t > 0.028 { self.ui_noise() * (-(t - 0.028) * 195.0).exp() * 0.26 } else { 0.0 };
                        let ch_e = if t > 0.036 { ((t - 0.036) / 0.005).min(1.0) * (-(t - 0.036) * 24.0).exp() } else { 0.0 };
                        v.ph1 = (v.ph1 + 1318.5 * dt).fract();
                        mono = (clk + clk2 + (v.ph1 * tau).sin() * ch_e * 0.34) * 0.12;
                        r_amt = 0.20;
                    }
                }
                UiSound::Confirm => {
                    if t > 0.36 { done = true; }
                    else {
                        let mut s = 0.0_f32;
                        let e1 = (t / 0.005).min(1.0) * (-t * 15.0).exp();
                        v.ph1 = (v.ph1 + 440.00 * k * dt).fract();
                        s += (v.ph1 * tau).sin() * e1 * 0.52;
                        if t > 0.058 {
                            let t2 = t - 0.058;
                            let e2 = (t2 / 0.005).min(1.0) * (-t2 * 14.0).exp();
                            v.ph2 = (v.ph2 + 554.37 * k * dt).fract();
                            s += (v.ph2 * tau).sin() * e2 * 0.52;
                        }
                        if t > 0.116 {
                            let t3 = t - 0.116;
                            let e3 = (t3 / 0.005).min(1.0) * (-t3 * 11.5).exp();
                            v.ph3 = (v.ph3 + 659.25 * k * dt).fract();
                            s += (v.ph3 * tau).sin() * e3 * 0.58;
                        }
                        mono = s * 0.098;
                        r_amt = 0.30;
                    }
                }
                UiSound::Error => {
                    if t > 0.20 { done = true; }
                    else {
                        let env = (t / 0.005).min(1.0) * (-t * 19.0).exp();
                        let f = 132.0 + 52.0 * (-t * 18.0).exp();
                        v.ph1 = (v.ph1 + f * dt).fract();
                        v.ph2 = (v.ph2 + f * 1.189 * dt).fract();
                        mono = (soft_tri(v.ph1) * 0.68 + (v.ph2 * tau).sin() * 0.30) * env * 0.105;
                        r_amt = 0.16;
                    }
                }
            }

            if done {
                v.active = false;
            } else {
                let ang = (v.pan + 1.0) * std::f32::consts::FRAC_PI_4;
                l += mono * ang.cos();
                r += mono * ang.sin();
                rev += mono * r_amt;
            }
            self.ui_voices[i] = v;
        }
        (l, r, rev)
    }

    #[inline]
    fn white(&mut self) -> f32 {
        let mut x = self.rng;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.rng = x;
        (x as f32) / (u32::MAX as f32) * 2.0 - 1.0
    }

    #[inline]
    fn pink(&mut self) -> f32 {
        let w = self.white();
        self.pink_b0 = 0.997 * self.pink_b0 + w * 0.029;
        self.pink_b1 = 0.985 * self.pink_b1 + w * 0.032;
        self.pink_b2 = 0.950 * self.pink_b2 + w * 0.048;
        (self.pink_b0 + self.pink_b1 + self.pink_b2 + w * 0.04) * 2.2
    }
}

impl AudioEngine {
    pub fn new() -> Self {
        let shared = Arc::new(Mutex::new(SynthShared {
            enabled: false,
            ui_sfx_enabled: true,
            mood_idx: 0,
            key_ratio: 1.0,
            volume: 0.62,
            time_dilation: 1.0,
            warp_trigger: false,
            ping_trigger: false,
            ui_queue: Vec::with_capacity(12),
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

        let needs_reconnect = Arc::new(AtomicBool::new(false));
        let stream = Self::try_open_stream(Arc::clone(&shared), Arc::clone(&needs_reconnect));
        let past = Instant::now() - std::time::Duration::from_secs(1);
        Self { shared, needs_reconnect, stream, last_hover: Mutex::new(past), last_slider: Mutex::new(past) }
    }

    pub fn poll_reconnect(&mut self) {
        if self.needs_reconnect.swap(false, Ordering::SeqCst) {
            self.stream = Self::try_open_stream(Arc::clone(&self.shared), Arc::clone(&self.needs_reconnect));
        }
    }

    fn try_open_stream(shared: Arc<Mutex<SynthShared>>, needs_reconnect: Arc<AtomicBool>) -> Option<cpal::Stream> {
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
                let (enabled, ui_sfx_on, mood_idx, key_r, vol, tau, warp, ping, seq_playing, seq_bpm, seq_pat) = {
                    if let Ok(mut s) = shared.try_lock() {
                        let w = s.warp_trigger;
                        let p = s.ping_trigger;
                        s.warp_trigger = false;
                        s.ping_trigger = false;
                        let kr = s.key_ratio;
                        for (uk, upan) in s.ui_queue.drain(..) {
                            dsp.spawn_ui(uk, upan, kr);
                        }
                        (s.enabled, s.ui_sfx_enabled, s.mood_idx, s.key_ratio, s.volume, s.time_dilation, w, p, s.seq.playing, s.seq.bpm, s.seq.pattern)
                    } else {
                        return;
                    }
                };
                if warp { dsp.warp_env = 1.0; dsp.warp_age = 0.0; }
                if ping { dsp.ping_active = true; dsp.ping_age = 0.0; }

                let cfg = mood_cfg(mood_idx);
                let dt = 1.0 / dsp.sr;
                let seq_step_dur = 60.0 / seq_bpm.max(40.0) / 4.0;
                let glide_k = (dt * 1.4).min(0.01);
                let param_k = (dt * 6.0).min(0.02);

                for frame in data.chunks_mut(channels) {
                    dsp.t += dt;
                    let target_en = if enabled { 1.0 } else { 0.0 };
                    dsp.sm_en += (target_en - dsp.sm_en) * (dt * 3.5).min(0.01);
                    dsp.sm_vol += (vol - dsp.sm_vol) * param_k;
                    dsp.sm_key += (key_r - dsp.sm_key) * (dt * 2.5).min(0.01);

                    let ui_active = dsp.ui_voices.iter().any(|v| v.active);
                    let active_tail = dsp.sm_en > 0.0005 || seq_playing || dsp.warp_env > 0.001 || dsp.ping_active || ui_active;
                    if !active_tail {
                        for sample in frame.iter_mut() { *sample = 0.0; }
                        continue;
                    }

                    // Evolving harmonic chord progression
                    dsp.chord_timer += dt;
                    if dsp.chord_timer >= cfg.chord_secs {
                        dsp.chord_timer -= cfg.chord_secs;
                        dsp.chord_idx = (dsp.chord_idx + 1) % 4;
                    }
                    let chord = &cfg.chords[dsp.chord_idx];

                    let mut dry_l = 0.0_f32;
                    let mut dry_r = 0.0_f32;
                    let mut rev_send = 0.0_f32;

                    if dsp.sm_en > 0.0005 {
                        // Gentle chorus breathing LFO
                        let lfo = 0.5 + 0.5 * (dsp.t * if mood_idx == 1 { 0.34 } else { 0.075 } * std::f32::consts::TAU).sin();
                        let lfo2 = (dsp.t * 0.19 * std::f32::consts::TAU).sin();
                        let target_cut = (cfg.cutoff * (0.58 + 0.88 * lfo) * tau.clamp(0.22, 1.0).powf(1.2)).clamp(110.0, 3200.0);
                        dsp.sm_cut += (target_cut - dsp.sm_cut) * (dt * 8.0).min(0.02);

                        let mut pad_l = 0.0_f32;
                        let mut pad_r = 0.0_f32;
                        let mut sub = 0.0_f32;
                        for i in 0..5 {
                            let target_f = chord[i] * dsp.sm_key;
                            dsp.pad_cur_f[i] += (target_f - dsp.pad_cur_f[i]) * glide_k;
                            // Stereo warm chorus detuning (±3.5 cents + gentle LFO drift)
                            let det_l = 1.0 - 0.0022 - 0.0007 * lfo2;
                            let det_r = 1.0 + 0.0022 + 0.0007 * lfo2;
                            let fl = dsp.pad_cur_f[i] * det_l;
                            let fr = dsp.pad_cur_f[i] * det_r;
                            dsp.pad_ph_l[i] = (dsp.pad_ph_l[i] + fl * dt).fract();
                            dsp.pad_ph_r[i] = (dsp.pad_ph_r[i] + fr * dt).fract();
                            if i == 0 {
                                // Deep velvety pure-sine sub foundation (mono centered!)
                                sub = (dsp.pad_ph_l[i] * std::f32::consts::TAU).sin() * 0.21;
                            } else {
                                let gain = match i { 1 => 0.12, 2 => 0.10, 3 => 0.075, _ => 0.055 };
                                let wl = soft_tri(dsp.pad_ph_l[i]) + 0.14 * (dsp.pad_ph_l[i] * 2.0 * std::f32::consts::TAU).sin();
                                let wr = soft_tri(dsp.pad_ph_r[i]) + 0.14 * (dsp.pad_ph_r[i] * 2.0 * std::f32::consts::TAU).sin();
                                pad_l += wl * gain;
                                pad_r += wr * gain;
                            }
                        }

                        // Resonant 12 dB/oct analog SVF sweep
                        let (fl, _) = dsp.svf_l.tick(pad_l, dsp.sm_cut, dsp.sr, cfg.resonance);
                        let (fr, _) = dsp.svf_r.tick(pad_r, dsp.sm_cut * 1.04, dsp.sr, cfg.resonance);

                        // Whisper-quiet filtered pink nebula ambience
                        let pn = dsp.pink();
                        let n_alpha = (std::f32::consts::TAU * cfg.noise_cut * dt).clamp(0.004, 0.22);
                        dsp.noise_lp += n_alpha * (pn - dsp.noise_lp);
                        let amb = dsp.noise_lp * cfg.noise_level;

                        dry_l += (fl + sub + amb * 0.85) * dsp.sm_en;
                        dry_r += (fr + sub + amb * 1.15) * dsp.sm_en;
                        rev_send += (fl + fr) * 0.42 * dsp.sm_en;

                        // Soft-attack glass-celesta harmonic arpeggio + stereo ping-pong shimmer
                        dsp.arp_timer += dt;
                        if dsp.arp_timer >= cfg.arp_secs {
                            dsp.arp_timer = 0.0;
                            let pat = [0usize, 2, 1, 3, 2, 4, 3, 5];
                            let idx = pat[dsp.arp_step % pat.len()] % cfg.arp.len();
                            dsp.arp_freq = cfg.arp[idx] * dsp.sm_key;
                            dsp.arp_step = dsp.arp_step.wrapping_add(1);
                            dsp.arp_age = 0.0;
                            dsp.arp_active = true;
                        }
                        let mut arp_sig = 0.0_f32;
                        if dsp.arp_active {
                            dsp.arp_age += dt;
                            let atk = (dsp.arp_age / 0.032).min(1.0); // 32 ms click-free velvet attack!
                            let rel = (-dsp.arp_age * 1.55).exp();
                            let env = atk * atk * rel;
                            if env < 0.0008 && dsp.arp_age > 0.1 {
                                dsp.arp_active = false;
                            } else {
                                dsp.arp_ph = (dsp.arp_ph + dsp.arp_freq * dt).fract();
                                dsp.arp_ph2 = (dsp.arp_ph2 + dsp.arp_freq * 2.001 * dt).fract();
                                arp_sig = ((dsp.arp_ph * std::f32::consts::TAU).sin() * 0.78
                                    + (dsp.arp_ph2 * std::f32::consts::TAU).sin() * 0.22 * (-dsp.arp_age * 3.8).exp())
                                    * env * 0.095 * dsp.sm_en;
                            }
                        }
                        let di_l = dsp.del_idx % dsp.delay_l.len();
                        let di_r = dsp.del_idx % dsp.delay_r.len();
                        let dly_l = dsp.delay_l[di_l];
                        let dly_r = dsp.delay_r[di_r];
                        dsp.delay_l[di_l] = (arp_sig * 0.8 + dly_r * 0.44).clamp(-1.0, 1.0);
                        dsp.delay_r[di_r] = (arp_sig * 0.3 + dly_l * 0.44).clamp(-1.0, 1.0);
                        dsp.del_idx = dsp.del_idx.wrapping_add(1);
                        dry_l += arp_sig * 0.58 + dly_l * 0.48;
                        dry_r += arp_sig * 0.42 + dly_r * 0.52;
                        rev_send += (arp_sig + (dly_l + dly_r) * 0.35) * 0.65;
                    }

                    // Upgraded 6-track musical step sequencer
                    let mut seq_mono = 0.0_f32;
                    if seq_playing {
                        dsp.seq_timer += dt;
                        if dsp.seq_timer >= seq_step_dur {
                            dsp.seq_timer -= seq_step_dur;
                            let ns = (dsp.seq_step_local + 1) % 16;
                            dsp.seq_step_local = ns;
                            if let Ok(mut s) = shared.try_lock() { s.seq.step = ns; }
                            if seq_pat[0][ns] { dsp.kick_env = 1.0; }
                            if seq_pat[1][ns] { dsp.snare_env = 1.0; }
                            if seq_pat[2][ns] { dsp.hat_env = 1.0; }
                            if seq_pat[3][ns] { dsp.bass_env = 1.0; }
                            if seq_pat[4][ns] { dsp.pluck_env = 1.0; }
                            if seq_pat[5][ns] { dsp.pad_env = 1.0; }
                        }
                        if dsp.kick_env > 0.001 {
                            let kf = 46.0 + 118.0 * dsp.kick_env * dsp.kick_env;
                            dsp.kick_ph = (dsp.kick_ph + kf * dt).fract();
                            seq_mono += (dsp.kick_ph * std::f32::consts::TAU).sin() * dsp.kick_env * 0.32;
                            dsp.kick_env *= (-dt * 11.5).exp();
                        }
                        if dsp.snare_env > 0.001 {
                            let body = (dsp.t * 185.0 * std::f32::consts::TAU).sin() * 0.35;
                            seq_mono += (dsp.pink() * 0.55 + body) * dsp.snare_env * 0.22;
                            dsp.snare_env *= (-dt * 15.0).exp();
                        }
                        if dsp.hat_env > 0.001 {
                            let wn = dsp.white();
                            seq_mono += (wn - dsp.prev_y) * dsp.hat_env * 0.095;
                            dsp.hat_env *= (-dt * 42.0).exp();
                        }
                        if dsp.bass_env > 0.001 {
                            dsp.bass_ph = (dsp.bass_ph + chord[1] * dsp.sm_key * dt).fract();
                            let raw_b = soft_tri(dsp.bass_ph);
                            dsp.bass_lp += (std::f32::consts::TAU * 420.0 * dt).clamp(0.01, 0.3) * (raw_b - dsp.bass_lp);
                            seq_mono += dsp.bass_lp * dsp.bass_env * 0.22;
                            dsp.bass_env *= (-dt * 5.2).exp();
                        }
                        if dsp.pluck_env > 0.001 {
                            dsp.pluck_ph = (dsp.pluck_ph + chord[4] * 1.5 * dsp.sm_key * dt).fract();
                            seq_mono += soft_tri(dsp.pluck_ph) * dsp.pluck_env * 0.13;
                            dsp.pluck_env *= (-dt * 8.2).exp();
                        }
                        if dsp.pad_env > 0.001 {
                            dsp.pad_ph = (dsp.pad_ph + chord[3] * dsp.sm_key * dt).fract();
                            seq_mono += (dsp.pad_ph * std::f32::consts::TAU).sin() * dsp.pad_env * 0.10;
                            dsp.pad_env *= (-dt * 1.8).exp();
                        }
                        dry_l += seq_mono;
                        dry_r += seq_mono;
                        rev_send += seq_mono * 0.24;
                    }

                    // Velvety filtered warp whoosh (zero harsh sawtooth click!)
                    if dsp.warp_env > 0.001 {
                        dsp.warp_age += dt;
                        let atk = (dsp.warp_age / 0.045).min(1.0);
                        let wenv = atk * dsp.warp_env;
                        let wf = 52.0 + 92.0 * dsp.warp_env * dsp.warp_env;
                        dsp.warp_ph = (dsp.warp_ph + wf * dt).fract();
                        let sub_w = (dsp.warp_ph * std::f32::consts::TAU).sin() * 0.18;
                        let wpink = dsp.pink();
                        let (_, bp) = dsp.warp_svf.tick(wpink, 260.0 + 1450.0 * dsp.warp_env, dsp.sr, 0.42);
                        let wsig = (sub_w + bp * 0.35) * wenv;
                        dry_l += wsig;
                        dry_r += wsig;
                        rev_send += wsig * 0.85;
                        dsp.warp_env *= (-dt * 2.2).exp();
                    }

                    // Crystalline sonar probe ping
                    if dsp.ping_active {
                        dsp.ping_age += dt;
                        let atk = (dsp.ping_age / 0.012).min(1.0);
                        let penv = atk * (-dsp.ping_age * 4.5).exp();
                        if penv < 0.0008 && dsp.ping_age > 0.05 {
                            dsp.ping_active = false;
                        } else {
                            let pf = 660.0 + 330.0 * (-dsp.ping_age * 9.0).exp();
                            dsp.ping_ph = (dsp.ping_ph + pf * dt).fract();
                            let psig = (dsp.ping_ph * std::f32::consts::TAU).sin() * penv * 0.13;
                            dry_l += psig;
                            dry_r += psig;
                            rev_send += psig * 0.90;
                        }
                    }

                    // Polyphonic glass-haptic UI sound foley (works even when ambient drone is off!)
                    if ui_sfx_on {
                        let (ul, ur, urev) = dsp.tick_ui_voices(dt);
                        dry_l += ul;
                        dry_r += ur;
                        rev_send += urev;
                    }

                    // Lush Freeverb-style stereo cathedral reverb (4 damped combs + 2 allpasses per ear)
                    let mut rl = 0.0_f32;
                    let mut rr = 0.0_f32;
                    for k in 0..4 {
                        rl += dsp.combs_l[k].process(rev_send * 0.28, 0.84, 0.28);
                        rr += dsp.combs_r[k].process(rev_send * 0.28, 0.84, 0.28);
                    }
                    for k in 0..2 {
                        rl = dsp.ap_l[k].process(rl);
                        rr = dsp.ap_r[k].process(rr);
                    }

                    let wet = cfg.reverb_mix;
                    let mix_l = (dry_l * (1.0 - wet * 0.25) + rl * wet * 0.62) * dsp.sm_vol * 1.15;
                    let mix_r = (dry_r * (1.0 - wet * 0.25) + rr * wet * 0.62) * dsp.sm_vol * 1.15;

                    // Gentle DC blocker + warm analog soft limiter
                    let bl = mix_l - dsp.dc_xl + 0.995 * dsp.dc_yl;
                    dsp.dc_xl = mix_l; dsp.dc_yl = bl;
                    let br = mix_r - dsp.dc_xr + 0.995 * dsp.dc_yr;
                    dsp.dc_xr = mix_r; dsp.dc_yr = br;
                    let out_l = (bl * 0.92).tanh();
                    let out_r = (br * 0.92).tanh();

                    let mono_m = 0.5 * (out_l + out_r);
                    let high_m = (mono_m - dsp.prev_y).abs();
                    dsp.prev_y = mono_m;
                    dsp.local_e = dsp.local_e * 0.9992 + mono_m.abs() * 0.0008;
                    dsp.local_b = dsp.local_b * 0.9990 + (dsp.svf_l.low.abs() + dsp.svf_r.low.abs()) * 0.0005;
                    dsp.local_h = dsp.local_h * 0.9990 + high_m * 0.001;

                    for (ci, sample) in frame.iter_mut().enumerate() {
                        *sample = if ci % 2 == 0 { out_l } else { out_r };
                    }
                }

                if let Ok(mut s) = shared.try_lock() {
                    s.energy = (dsp.local_e * 3.8).clamp(0.0, 1.0);
                    s.bass = (dsp.local_b * 4.5).clamp(0.0, 1.0);
                    s.high = (dsp.local_h * 9.0).clamp(0.0, 1.0);
                }
            },
            move |err| {
                eprintln!("[Audio] stream error (will auto-reconnect): {err}");
                needs_reconnect.store(true, Ordering::SeqCst);
            },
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
            if s.enabled || s.ui_sfx_enabled { s.ping_trigger = true; }
        }
    }

    pub fn set_ui_sfx_enabled(&self, on: bool) {
        if let Ok(mut s) = self.shared.lock() {
            s.ui_sfx_enabled = on;
        }
    }

    pub fn play_ui(&self, kind: UiSound, pan: f32) {
        // Rate-limit rapid hover / slider detent events so sweeping never buzzes
        if kind == UiSound::Hover {
            if let Ok(mut last) = self.last_hover.lock() {
                if last.elapsed().as_millis() < 48 { return; }
                *last = Instant::now();
            }
        } else if kind == UiSound::SliderTick {
            if let Ok(mut last) = self.last_slider.lock() {
                if last.elapsed().as_millis() < 55 { return; }
                *last = Instant::now();
            }
        }
        if let Ok(mut s) = self.shared.lock() {
            if !s.ui_sfx_enabled { return; }
            if s.ui_queue.len() < 12 {
                s.ui_queue.push((kind, pan));
            }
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
