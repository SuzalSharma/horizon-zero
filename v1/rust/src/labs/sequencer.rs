//! 16-Step × 6-Track Procedural Step Sequencer (Toggle with J).
use crate::audio::AudioEngine;
use egui::{Color32, Vec2};

const TRACKS: [&str; 6] = ["KICK", "SNARE", "HI-HAT", "BASS", "PLUCK", "PAD"];

pub struct SequencerLab {
    pub playing: bool,
    pub bpm: f32,
    pub pattern: [[bool; 16]; 6],
}

impl SequencerLab {
    pub fn new() -> Self {
        let mut p = [[false; 16]; 6];
        for i in [0, 4, 8, 12] { p[0][i] = true; }
        for i in [4, 12] { p[1][i] = true; }
        for i in (0..16).step_by(2) { p[2][i] = true; }
        for i in [0, 3, 6, 10, 14] { p[3][i] = true; }
        for i in [2, 7, 11, 15] { p[4][i] = true; }
        p[5][0] = true; p[5][8] = true;
        Self { playing: false, bpm: 112.0, pattern: p }
    }

    pub fn sync_audio(&self, audio: &AudioEngine) {
        audio.set_sequencer(self.playing, self.bpm, self.pattern);
    }

    pub fn draw(&mut self, ctx: &egui::Context, audio: &AudioEngine, close_req: &mut bool) {
        let cur_step = audio.seq_step();
        let rect = ctx.content_rect();
        egui::Area::new(egui::Id::unique("lab_seq_bg")).fixed_pos(rect.min).order(egui::Order::Middle).show(ctx, |ui| {
            let (r, _) = ui.allocate_exact_size(rect.size(), egui::Sense::hover());
            ui.painter_at(r).rect_filled(r, 0.0, Color32::from_rgba_unmultiplied(4, 6, 14, 215));
        });

        egui::Window::new("SEQUENCER // 16×6 SYNTH DRUMS")
            .anchor(egui::Align2::CENTER_CENTER, [0.0, 0.0])
            .collapsible(false)
            .resizable(false)
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    if super::lab_chip(ui, if self.playing { "STOP" } else { "PLAY" }, self.playing) {
                        self.playing = !self.playing;
                        self.sync_audio(audio);
                    }
                    ui.add(egui::Slider::new(&mut self.bpm, 60.0..=180.0).text("BPM"));
                    if super::lab_chip(ui, "CLEAR", false) {
                        self.pattern = [[false; 16]; 6];
                        self.sync_audio(audio);
                    }
                    if super::lab_chip(ui, "EXIT · J", false) {
                        self.playing = false;
                        self.sync_audio(audio);
                        *close_req = true;
                    }
                });
                ui.add_space(8.0);
                for (row, name) in TRACKS.iter().enumerate() {
                    ui.horizontal(|ui| {
                        ui.add_sized(Vec2::new(58.0, 24.0), egui::Label::new(egui::RichText::new(*name).strong().size(11.0)));
                        for col in 0..16 {
                            let on = self.pattern[row][col];
                            let is_cur = self.playing && col == cur_step;
                            let fill = if on {
                                if is_cur { Color32::from_rgb(255, 224, 118) } else { Color32::from_rgb(64, 200, 255) }
                            } else if is_cur {
                                Color32::from_rgba_unmultiplied(255, 255, 255, 45)
                            } else if (col / 4) % 2 == 0 {
                                Color32::from_rgb(26, 32, 46)
                            } else {
                                Color32::from_rgb(18, 23, 35)
                            };
                            if ui.add_sized(Vec2::new(28.0, 28.0), egui::Button::new("").fill(fill)).clicked() {
                                self.pattern[row][col] = !on;
                                self.sync_audio(audio);
                            }
                        }
                    });
                }
            });
    }
}
