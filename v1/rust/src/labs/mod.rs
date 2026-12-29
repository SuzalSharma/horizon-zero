//! All 10 Interactive Physics, Simulation, Fractal, GPU & Audio Labs.

pub mod boids;
pub mod chaos;
pub mod nbody;
pub mod sequencer;
pub mod slingshot;
pub mod gpu_labs;

use crate::audio::AudioEngine;
use crate::state::ActiveLab;
use egui::Ui;

pub struct Labs {
    pub slingshot: slingshot::SlingshotGame,
    pub nbody: nbody::NBodySandbox,
    pub boids: boids::Boids3D,
    pub chaos: chaos::ChaosLab,
    pub sequencer: sequencer::SequencerLab,
    pub gpu: gpu_labs::GpuLabsCpu,
}

impl Labs {
    pub fn new() -> Self {
        Self {
            slingshot: slingshot::SlingshotGame::new(),
            nbody: nbody::NBodySandbox::new(),
            boids: boids::Boids3D::new(),
            chaos: chaos::ChaosLab::new(),
            sequencer: sequencer::SequencerLab::new(),
            gpu: gpu_labs::GpuLabsCpu::new(),
        }
    }

    pub fn update(&mut self, active: ActiveLab, dt: f32, audio: &AudioEngine) {
        let cdt = dt.min(0.05);
        match active {
            ActiveLab::Slingshot => self.slingshot.step(cdt),
            ActiveLab::NBody => self.nbody.step(cdt),
            ActiveLab::Boids => self.boids.step(cdt),
            ActiveLab::Chaos => self.chaos.step(cdt),
            ActiveLab::Sequencer => {
                self.sequencer.sync_audio(audio);
            }
            ActiveLab::Fluid | ActiveLab::Turing | ActiveLab::Physarum | ActiveLab::Fractal | ActiveLab::Life => {
                self.gpu.step(active, cdt);
            }
            ActiveLab::None => {}
        }
    }

    pub fn draw_overlay(&mut self, active: ActiveLab, ctx: &egui::Context, audio: &AudioEngine) -> bool {
        let mut close_req = false;
        match active {
            ActiveLab::Slingshot => self.slingshot.draw(ctx, &mut close_req),
            ActiveLab::NBody => self.nbody.draw(ctx, &mut close_req),
            ActiveLab::Boids => self.boids.draw(ctx, &mut close_req),
            ActiveLab::Chaos => self.chaos.draw(ctx, &mut close_req),
            ActiveLab::Sequencer => self.sequencer.draw(ctx, audio, &mut close_req),
            ActiveLab::Fluid | ActiveLab::Turing | ActiveLab::Physarum | ActiveLab::Fractal | ActiveLab::Life => {
                self.gpu.draw(active, ctx, &mut close_req);
            }
            ActiveLab::None => {}
        }
        close_req
    }
}

pub fn lab_chip(ui: &mut Ui, label: &str, active: bool) -> bool {
    let bg = if active {
        egui::Color32::from_rgba_unmultiplied(64, 210, 255, 65)
    } else {
        egui::Color32::from_rgba_unmultiplied(24, 30, 44, 215)
    };
    let stroke = if active {
        egui::Stroke::new(1.0, egui::Color32::from_rgb(90, 224, 255))
    } else {
        egui::Stroke::new(1.0, egui::Color32::from_rgba_unmultiplied(255, 255, 255, 42))
    };
    ui.add(egui::Button::new(egui::RichText::new(label).size(11.0).strong()).fill(bg).stroke(stroke)).clicked()
}
