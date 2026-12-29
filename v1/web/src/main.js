// HORIZON // ZERO — Master Orchestrator
(function () {
  const glCanvas = document.getElementById('gl-canvas');
  const overlayCanvas = document.getElementById('overlay-canvas');
  const overlayCtx = overlayCanvas.getContext('2d');
  const hudRoot = document.getElementById('hud-root');
  const bootScreen = document.getElementById('boot-screen');
  const bootFill = document.getElementById('boot-fill');
  const bootStatus = document.getElementById('boot-status');

  function setBoot(pct, msg) {
    if (bootFill) bootFill.style.width = `${pct}%`;
    if (bootStatus) bootStatus.textContent = msg;
  }

  let hud;
  let engine;
  try {
    setBoot(12, 'Initializing WebGL2 HDR context…');
    engine = window.HZ_Engine.create(glCanvas, setBoot, (st) => {
      if (!hud) return;
      if (st === 'lost') hud.toast('GPU CONTEXT LOST · AUTO-RECOVERING…', 4500);
      else if (st === 'restored') hud.toast('GPU CONTEXT RESTORED · SHADERS REBUILT', 3200);
      else hud.toast('GPU RECOVERY FAILED · REFRESH PAGE', 6000);
    });
  } catch (err) {
    setBoot(100, String(err.message || err));
    console.error(err);
    return;
  }

  const camera = window.HZ_Camera.create();
  const geodesic = window.HZ_Geodesic.create();
  const particles = window.HZ_Particles.create(420);
  const audio = window.HZ_Audio.create();
  const cockpit = window.HZ_Cockpit.create();

  // Exact finite-duration warp-jump curve (guaranteed zero lingering starburst rays!)
  let warpActive = false;
  let warpStartTs = 0;
  let warpSwapped = false;
  const WARP_DUR_MS = 650;
  let warpVal = 0;
  let flashVal = 0;
  let pendingWorld = null;
  let pendingPreset = null;
  let directorClock = 0;
  let lastWorldTime = 0;
  let worldTime = 0;
  let globalTime = 0;
  let smoothFps = 60;
  let telAccum = 0;

  const { state, getWorld, applyWorldAccent, set } = window.HZ_STATE;

  const fluidLab = window.HZ_FluidLab.create();
  const gameLab = window.HZ_SlingshotGame.create((m) => hud && hud.toast(m), () => audio.playProbeLaunch());
  const nbodyLab = window.HZ_NBody.create();
  const turingLab = window.HZ_TuringLab.create();
  const physarumLab = window.HZ_Physarum.create();
  const seqLab = window.HZ_Sequencer.create();
  const zoomLab = window.HZ_FractalZoom.create();
  const boidsLab = window.HZ_Boids.create();
  const lifeLab = window.HZ_LifeLab.create();
  const chaosLab = window.HZ_ChaosLab.create();
  function closeLabs(except) {
    if (except !== 'fluid') fluidLab.setOpen(false);
    if (except !== 'game') gameLab.setOpen(false);
    if (except !== 'nbody') nbodyLab.setOpen(false);
    if (except !== 'turing') turingLab.setOpen(false);
    if (except !== 'physarum') physarumLab.setOpen(false);
    if (except !== 'seq') seqLab.setOpen(false);
    if (except !== 'zoom') zoomLab.setOpen(false);
    if (except !== 'boids') boidsLab.setOpen(false);
    if (except !== 'life') lifeLab.setOpen(false);
    if (except !== 'chaos') chaosLab.setOpen(false);
  }
  function openLab(which) {
    closeLabs(which);
    if (which === 'fluid') fluidLab.toggle();
    else if (which === 'game') gameLab.toggle();
    else if (which === 'nbody') nbodyLab.toggle();
    else if (which === 'turing') turingLab.toggle();
    else if (which === 'physarum') physarumLab.toggle();
    else if (which === 'seq') seqLab.toggle();
    else if (which === 'zoom') zoomLab.toggle();
    else if (which === 'boids') boidsLab.toggle();
    else if (which === 'life') lifeLab.toggle();
    else if (which === 'chaos') chaosLab.toggle();
  }
  const atlas = window.HZ_Atlas.create((id) => warpToWorld(id), null, (which) => openLab(which));
  const recorder = window.HZ_Recorder.create(glCanvas, overlayCanvas, (m) => hud && hud.toast(m));

  function syncOverlaySize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const w = Math.floor(window.innerWidth * dpr);
    const h = Math.floor(window.innerHeight * dpr);
    if (overlayCanvas.width !== w || overlayCanvas.height !== h) {
      overlayCanvas.width = w;
      overlayCanvas.height = h;
    }
  }

  function applyWorldImmediate(worldId, preset = null) {
    const world = getWorld(worldId);
    const params = preset?.params || world.params;
    set({
      worldId: world.id,
      paramA: params.a,
      paramB: params.b,
      paramC: params.c,
      ...(preset?.post ? {
        exposure: preset.post.exposure,
        bloom: preset.post.bloom,
        chroma: preset.post.chroma,
        flare: preset.post.flare,
      } : {}),
      ...(preset?.grid !== undefined ? { showGrid: preset.grid } : {}),
    });
    applyWorldAccent(world);
    if (engine.resetResScale) engine.resetResScale();
    if (engine.resetAccum) engine.resetAccum();
    camera.snapToWorld(world);
    if (preset?.cam) camera.setTarget(preset.cam);
    geodesic.clear();
    if (world.id === 'gargantua') {
      geodesic.launchVolley(camera.cam, world.id, 'ring');
    }
    worldTime = 0;
    audio.switchMood(world.audioMood);
    hud.sync(state, world);
    hud.renderPanelBody();
    hud.showBanner(world);
    window.HZ_STATE.syncHash();
  }

  function warpToWorld(worldId, preset = null) {
    if (worldId === state.worldId && !preset) {
      hud.showBanner(getWorld(worldId), 3200);
      return;
    }
    pendingWorld = worldId;
    pendingPreset = preset;
    warpActive = true;
    warpStartTs = performance.now();
    warpSwapped = false;
    audio.playWarpJump();
  }

  const callbacks = {
    selectWorld: (id) => warpToWorld(id),
    toggleAtlas: () => atlas.toggle(state.worldId),
    toggleFluid: () => openLab('fluid'),
    toggleGame: () => openLab('game'),
    toggleNBody: () => openLab('nbody'),
    toggleTuring: () => openLab('turing'),
    togglePhysarum: () => openLab('physarum'),
    toggleSeq: () => openLab('seq'),
    toggleZoom: () => openLab('zoom'),
    toggleBoids: () => openLab('boids'),
    toggleLife: () => openLab('life'),
    toggleChaos: () => openLab('chaos'),
    togglePilot: () => {
      const next = !state.pilotMode;
      set({ pilotMode: next });
      if (next) cockpit.resetClocks();
      hud.sync(state, getWorld());
      hud.toast(next ? 'PILOT COCKPIT · ENGAGED' : 'PILOT COCKPIT · OFF');
    },
    toggleAudio: async () => {
      const next = !state.audioEnabled;
      const ok = await audio.setEnabled(next, getWorld().audioMood);
      set({ audioEnabled: ok });
      hud.sync(state, getWorld());
      hud.toast(ok ? 'SYMPHONY ENGINE · ON' : 'AUDIO MUTED');
    },
    setVolume: (v) => {
      set({ volume: v });
      audio.setVolume(v);
    },
    setAudioKey: (k) => {
      set({ audioKey: k });
      audio.setKey(k);
      hud.toast(`HARMONIC KEY · ${k.toUpperCase()}`);
    },
    compileWorldShader: (worldId, src) => engine.recompileWorldShader(worldId, src),
    resetRes: () => engine.resetResScale && engine.resetResScale(),
    getProbeStats: () => geodesic.stats,
    fireProbes: (mode = 'ring') => {
      const w = getWorld();
      geodesic.launchVolley(camera.cam, w.id, mode);
      cockpit.triggerRecoil();
      audio.playProbeLaunch();
      hud.toast(mode === 'ring' ? '24 GEODESIC PROBES LAUNCHED' : mode === 'stream' ? 'TIDAL STREAM RELEASED' : 'PROBE LAUNCHED');
    },
    clearProbes: () => {
      geodesic.clear();
      hud.toast('PROBES CLEARED');
    },
    toggleGrid: () => {
      set({ showGrid: !state.showGrid });
      hud.sync(state, getWorld());
      hud.toast(state.showGrid ? 'CURVATURE GRID · ON' : 'CURVATURE GRID · OFF');
    },
    toggleDirector: () => {
      const next = !state.directorMode;
      directorClock = 0;
      set({ directorMode: next, cinemaBars: next });
      hud.sync(state, getWorld());
      if (next) {
        hud.showBanner(getWorld(), 4600);
        hud.toast("DIRECTOR'S CUT · ACTIVE");
      } else {
        hud.toast("DIRECTOR'S CUT · OFF");
      }
    },
    toggleCinemaBars: () => {
      set({ cinemaBars: !state.cinemaBars });
      hud.sync(state, getWorld());
    },
    togglePause: () => {
      set({ paused: !state.paused });
      hud.toast(state.paused ? 'PAUSED' : 'RESUMED');
    },
    togglePanel: () => {
      set({ panelOpen: !state.panelOpen });
      hud.sync(state, getWorld());
      if (state.panelOpen) hud.renderPanelBody();
    },
    toggleHud: () => {
      set({ hudHidden: !state.hudHidden });
      hud.sync(state, getWorld());
    },
    randomizeSeed: () => {
      const nextSeed = +(1 + Math.random() * 98).toFixed(2);
      set({ seed: nextSeed });
      window.HZ_STATE.syncHash();
      hud.sync(state, getWorld());
      hud.toast(`COSMIC SEED · ${nextSeed.toFixed(2)}`);
    },
    resetCamera: () => {
      camera.snapToWorld(getWorld());
      hud.toast('CAMERA RESET');
    },
    capturePNG: () => recorder.capturePNG(state.worldId),
    toggleRecord: () => {
      const on = recorder.toggleVideo(state.worldId);
      hud.setRecActive(on);
    },
    applyPreset: (preset) => {
      warpToWorld(preset.world, preset);
      hud.toast(`PRESET · ${preset.name.toUpperCase()}`);
    },
    getEngineInfo: () => engine.getInfo(),
  };

  hud = window.HZ_HUD.create(hudRoot, callbacks);
  camera.bindCanvas(glCanvas);

  // Keyboard shortcuts
  window.addEventListener('keydown', (e) => {
    if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
    if (e.code === 'Tab') { e.preventDefault(); callbacks.toggleAtlas(); return; }
    if (e.code === 'KeyU') { callbacks.toggleFluid(); return; }
    if (e.code === 'KeyO') { callbacks.toggleGame(); return; }
    if (e.code === 'KeyN') { callbacks.toggleNBody(); return; }
    if (e.code === 'KeyB') { callbacks.toggleTuring(); return; }
    if (e.code === 'KeyL') { callbacks.togglePhysarum(); return; }
    if (e.code === 'KeyJ') { callbacks.toggleSeq(); return; }
    if (e.code === 'KeyZ') { callbacks.toggleZoom(); return; }
    if (e.code === 'KeyK') { callbacks.toggleBoids(); return; }
    if (e.code === 'KeyX') { callbacks.toggleLife(); return; }
    if (e.code === 'KeyY') { callbacks.toggleChaos(); return; }
    if (e.code === 'KeyV') { callbacks.togglePilot(); return; }
    if (e.key >= '1' && e.key <= '9') {
      const w = window.HZ_WORLDS[parseInt(e.key, 10) - 1];
      if (w) callbacks.selectWorld(w.id);
    } else if (e.key === '0') {
      const w = window.HZ_WORLDS[9];
      if (w) callbacks.selectWorld(w.id);
    } else if (e.code === 'KeyF') callbacks.fireProbes('ring');
    else if (e.code === 'KeyG') callbacks.toggleGrid();
    else if (e.code === 'KeyH') callbacks.toggleHud();
    else if (e.code === 'KeyC') callbacks.toggleDirector();
    else if (e.code === 'KeyM') callbacks.toggleAudio();
    else if (e.code === 'KeyP') callbacks.capturePNG();
    else if (e.code === 'KeyR') callbacks.toggleRecord();
    else if (e.code === 'KeyI') callbacks.togglePanel();
    else if (e.code === 'Space') { e.preventDefault(); callbacks.togglePause(); }
    else if (e.code === 'KeyT') callbacks.randomizeSeed();
  });

  // Boot into starting world immediately with dramatic probe ring already orbiting!
  applyWorldImmediate(state.worldId);
  syncOverlaySize();
  window.addEventListener('resize', syncOverlaySize);

  const info = engine.getInfo();
  if (Object.keys(info.compileErrors).length > 0) {
    console.warn('[HORIZON // ZERO] Shader compile errors:', info.compileErrors);
  }
  // Expose tiny inspection handle for diagnostics / automated testing
  window.HZ_APP = {
    selectWorld: (id) => applyWorldImmediate(id),
    warpToWorld,
    fireProbes: (m) => callbacks.fireProbes(m),
    setState: (p) => { set(p); hud.sync(state, getWorld()); hud.renderPanelBody(); },
    getInfo: () => engine.getInfo(),
    probeCenterPixel: () => engine.probeCenterPixel(),
    getState: () => ({ ...state }),
  };

  setBoot(100, `Ready · ${info.compiledCount}/${window.HZ_WORLDS.length} worlds compiled`);
  setTimeout(() => {
    if (bootScreen) bootScreen.classList.add('done');
  }, 420);

  let prevTs = performance.now();
  function frame(ts) {
    const rawDt = Math.max(0.001, (ts - prevTs) / 1000);
    prevTs = ts;
    const dt = Math.min(rawDt, 0.05);
    const frameMs = rawDt * 1000;
    smoothFps = smoothFps * 0.9 + (1 / rawDt) * 0.1;

    const world = getWorld();
    globalTime += dt;
    if (!state.paused) {
      worldTime += dt * state.timeScale;
    }

    // Exact real-wall-clock warp-jump transition (never lingers in slow-mo!)
    if (warpActive) {
      const u = Math.min(1, (ts - warpStartTs) / WARP_DUR_MS);
      warpVal = Math.sin(u * Math.PI);
      warpVal = warpVal * warpVal;
      if (u >= 0.46 && !warpSwapped) {
        warpSwapped = true;
        if (pendingWorld) {
          applyWorldImmediate(pendingWorld, pendingPreset);
          pendingWorld = null;
          pendingPreset = null;
          flashVal = 0.55;
        }
      }
      if (u >= 1) {
        warpActive = false;
        warpVal = 0;
      }
    } else {
      warpVal = 0;
    }
    flashVal *= Math.exp(-dt * 6.5);
    if (flashVal < 0.004) flashVal = 0;

    // Director's Cut auto-progression across all 8 worlds
    if (state.directorMode && !state.paused) {
      directorClock += dt;
      if (directorClock > 16.5) {
        directorClock = 0;
        const idx = window.HZ_WORLDS.findIndex((w) => w.id === world.id);
        const nextW = window.HZ_WORLDS[(idx + 1) % window.HZ_WORLDS.length];
        warpToWorld(nextW.id);
      } else if (Math.abs(directorClock - 5.5) < dt && world.supportsProbes) {
        geodesic.launchVolley(camera.cam, world.id, 'ring');
      }
    }

    const aud = audio.sample();
    const boosting = state.pilotMode && (camera.cam.keys.has('ShiftLeft') || camera.cam.keys.has('ShiftRight'));
    if (boosting) camera.cam.tFov = Math.min(82, camera.cam.tFov + dt * 28);
    camera.update(dt, world, state.directorMode, state.paused);

    const liveTel = geodesic.computeTelemetry(camera, world);
    audio.setTimeDilation(liveTel.timeDilation);
    if (state.pilotMode && !state.paused) cockpit.update(dt, liveTel, camera, boosting);

    if (!state.paused) {
      geodesic.step(dt * state.timeScale, world.id);
      if (state.showParticles) particles.update(dt * state.timeScale, world, aud.bass);
    }

    if (fluidLab.isOpen() || gameLab.isOpen() || nbodyLab.isOpen() || turingLab.isOpen() || physarumLab.isOpen() || seqLab.isOpen() || zoomLab.isOpen() || boidsLab.isOpen() || lifeLab.isOpen() || chaosLab.isOpen()) {
      requestAnimationFrame(frame);
      return;
    }

    // Primary WebGL2 HDR Raymarching + Dual-Kawase Bloom Composite (crash-guarded!)
    try {
      engine.render({
        worldId: world.id,
        time: globalTime,
        worldTime,
        cam: camera.cam,
        seed: state.seed,
        paramA: state.paramA,
        paramB: state.paramB,
        paramC: state.paramC,
        audio: aud,
        warp: warpVal,
        flash: flashVal,
        quality: state.quality,
        autoRes: state.autoRes,
        useTAA: state.useTAA,
        showGrid: state.showGrid,
        showParticles: state.showParticles,
        exposure: state.exposure,
        bloom: state.bloom,
        chroma: state.chroma,
        grain: state.grain,
        flare: state.flare,
        sharpness: state.sharpness,
        displayW: window.innerWidth,
        displayH: window.innerHeight,
      });
      if (state.autoRes) engine.adaptRes(frameMs, state.quality, world.id);
    } catch (renderErr) {
      console.error('[HORIZON // ZERO] Render frame error:', renderErr);
    }

    // Crisp 2D Canvas Physics Overlay (Geodesic Probe Ribbon Trails + Ambient Dust)
    const ow = overlayCanvas.width;
    const oh = overlayCanvas.height;
    overlayCtx.clearRect(0, 0, ow, oh);
    if (state.showParticles) {
      particles.draw(overlayCtx, ow, oh, camera, world, warpVal);
    }
    if (state.showProbes) {
      geodesic.draw(overlayCtx, ow, oh, camera, world.id);
    }
    if (state.pilotMode) {
      cockpit.draw(overlayCtx, ow, oh, camera, world, liveTel);
    }

    telAccum += dt;
    if (telAccum > 0.1) {
      telAccum = 0;
      const ei = engine.getInfo();
      hud.updateTelemetry(smoothFps, liveTel, aud, world.accent, ei.spp || 0, world.id === 'cycles');
    }

    requestAnimationFrame(frame);
  }

  requestAnimationFrame(frame);
})();
