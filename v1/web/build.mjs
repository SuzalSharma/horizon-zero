#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const ROOT = path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1'));
const SRC = path.join(ROOT, 'src');
const OUT_HTML = path.join(ROOT, 'HORIZON_ZERO.html');
const TMP_JS = path.join(ROOT, 'dist', '_bundle_check.js');

function read(rel) {
  return fs.readFileSync(path.join(SRC, rel), 'utf8').replace(/\r\n/g, '\n');
}

function listIfExists(rel) {
  const full = path.join(SRC, rel);
  return fs.existsSync(full) ? read(rel) : null;
}

const shaderOrder = [
  'shaders/common.glsl',
  'shaders/post.glsl',
  'shaders/scene_gargantua.glsl',
  'shaders/scene_pulsar.glsl',
  'shaders/scene_hyperion.glsl',
  'shaders/scene_europa.glsl',
  'shaders/scene_quantum.glsl',
  'shaders/scene_corona.glsl',
  'shaders/scene_wormhole.glsl',
  'shaders/scene_oceanus.glsl',
  'shaders/scene_carina.glsl',
  'shaders/scene_orrery.glsl',
  'shaders/scene_ringworld.glsl',
  'shaders/scene_tesseract.glsl',
  'shaders/scene_kilonova.glsl',
  'shaders/scene_crystal.glsl',
  'shaders/scene_exoterrain.glsl',
  'shaders/scene_dyson.glsl',
  'shaders/scene_aurora.glsl',
  'shaders/scene_binary_bh.glsl',
  'shaders/scene_hypertunnel.glsl',
  'shaders/scene_glass_refract.glsl',
  'shaders/scene_cyber_planet.glsl',
  'shaders/scene_quantum_atom.glsl',
  'shaders/scene_biolum_forest.glsl',
  'shaders/scene_cycles_pt.glsl',
];

const jsOrder = [
  'core/worlds.js',
  'core/state.js',
  'core/camera.js',
  'core/gpu_particles.js',
  'physics/geodesic.js',
  'physics/particles.js',
  'audio/synth.js',
  'core/engine.js',
  'core/recorder.js',
  'labs/fluid_sim.js',
  'labs/slingshot_game.js',
  'labs/nbody_sandbox.js',
  'labs/turing_lab.js',
  'labs/physarum_lab.js',
  'labs/sequencer.js',
  'labs/mandelbrot_explorer.js',
  'labs/boids_3d.js',
  'labs/conway_gol.js',
  'labs/double_pendulum.js',
  'ui/cockpit.js',
  'ui/atlas.js',
  'ui/hud.js',
  'main.js',
];

const shaders = {};
for (const s of shaderOrder) {
  const txt = listIfExists(s);
  if (txt !== null) {
    const key = path.basename(s, '.glsl');
    shaders[key] = txt;
  }
}

const css = read('styles.css');
const chunks = [];
chunks.push(`// HORIZON // ZERO — Generated standalone bundle (${new Date().toISOString()})`);
chunks.push(`window.HZ_SHADERS = ${JSON.stringify(shaders, null, 2)};`);
for (const f of jsOrder) {
  const txt = listIfExists(f);
  if (txt !== null) {
    chunks.push(`\n/* ===== ${f} ===== */\n${txt}`);
  } else {
    console.warn(`[build] missing optional module: ${f}`);
  }
}
const bundleJs = chunks.join('\n');

fs.mkdirSync(path.join(ROOT, 'dist'), { recursive: true });
fs.writeFileSync(TMP_JS, bundleJs, 'utf8');

try {
  execFileSync(process.execPath, ['--check', TMP_JS], { stdio: 'inherit' });
} catch (err) {
  console.error('[build] JS syntax check FAILED!');
  process.exit(1);
}

// Escape </script inside inline JS just in case
const safeJs = bundleJs.replace(/<\/script/gi, '<\\/script');

const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
<title>HORIZON // ZERO — Relativistic Cosmic Observatory</title>
<meta name="description" content="Real-time WebGL2 raymarched relativistic black hole, traversable wormhole, megacity, ocean abyss, fractal cathedral, RK4 geodesic probe simulator, GPU nebula particle engine, and procedural Web Audio symphony." />
<style>
${css}
</style>
</head>
<body>
  <canvas id="gl-canvas" aria-label="HORIZON ZERO WebGL2 Cosmic Viewport"></canvas>
  <canvas id="overlay-canvas" aria-label="Geodesic and telemetry overlay"></canvas>
  <div id="hud-root"></div>
  <div id="boot-screen">
    <div class="boot-core">
      <div class="boot-ring"></div>
      <div class="boot-ring r2"></div>
      <div class="boot-title">HORIZON<span>//</span>ZERO</div>
      <div class="boot-sub">INITIALIZING RELATIVISTIC KERNEL &amp; VOLUMETRIC SHADERS</div>
      <div class="boot-bar"><div id="boot-fill"></div></div>
      <div id="boot-status">Compiling GLSL ES 3.00 pipeline…</div>
    </div>
  </div>
  <script>
${safeJs}
  </script>
</body>
</html>
`;

fs.writeFileSync(OUT_HTML, html, 'utf8');
const kb = (Buffer.byteLength(html, 'utf8') / 1024).toFixed(1);
console.log(`[build] OK -> ${OUT_HTML} (${kb} KB, ${Object.keys(shaders).length} shaders, ${jsOrder.filter((f) => listIfExists(f) !== null).length} modules)`);
