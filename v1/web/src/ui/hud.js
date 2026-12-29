// Aerospace-Observatory Glassmorphism HUD & Live Telemetry Renderer
window.HZ_HUD = (function () {
  function create(root, callbacks) {
    // Letterbox bars
    const lbTop = document.createElement('div'); lbTop.className = 'letterbox top';
    const lbBot = document.createElement('div'); lbBot.className = 'letterbox bottom';
    document.body.appendChild(lbTop);
    document.body.appendChild(lbBot);

    const toastEl = document.createElement('div');
    toastEl.id = 'hz-toast';
    document.body.appendChild(toastEl);
    let toastTimer = null;

    function toast(msg, ms = 2200) {
      toastEl.textContent = msg;
      toastEl.classList.add('show');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toastEl.classList.remove('show'), ms);
    }

    root.innerHTML = `
      <button class="hud-restore-pill" id="btn-restore-hud" title="Show HUD (H)">SHOW HUD · H</button>

      <div class="top-bar">
        <div class="brand-card">
          <div class="brand-logo">HORIZON<span>//</span>ZERO</div>
          <div class="brand-divider"></div>
          <div class="world-meta">
            <div class="world-name" id="hud-world-name">GARGANTUA</div>
            <div class="world-tagline" id="hud-world-tagline"></div>
          </div>
        </div>
        <div class="top-actions">
          <button class="chip-btn" id="btn-atlas" title="24-World Sector Atlas (Tab)">ATLAS</button>
          <button class="chip-btn" id="btn-pilot" title="Pilot Spacecraft Cockpit (V)"><span class="chip-dot"></span>PILOT</button>
          <button class="chip-btn" id="btn-fluid" title="GPU Navier-Stokes Plasma Fluid Lab (U)">FLUID</button>
          <button class="chip-btn" id="btn-game" title="Gravity Slingshot Game (O)">GAME</button>
          <button class="chip-btn" id="btn-audio" title="Procedural Symphony (M)"><span class="chip-dot"></span>AUDIO</button>
          <button class="chip-btn" id="btn-grid" title="Spacetime Curvature Grid (G)"><span class="chip-dot"></span>GRID</button>
          <button class="chip-btn" id="btn-director" title="Director's Cut Cinema Tour (C)"><span class="chip-dot"></span>CINEMA</button>
          <button class="chip-btn" id="btn-photo" title="Capture High-Res PNG (P)">PNG</button>
          <button class="chip-btn" id="btn-panel" title="Inspector Console / GLSL Studio / Probes (I)">CTRL</button>
          <button class="chip-btn" id="btn-hide" title="Zen Mode (H)">HIDE</button>
        </div>
      </div>

      <div id="cinema-banner">
        <div class="cb-eyebrow" id="cb-eyebrow">SECTOR 01</div>
        <div class="cb-title" id="cb-title">GARGANTUA</div>
        <div class="cb-note" id="cb-note"></div>
      </div>

      <div class="telemetry-strip">
        <div class="tel-header">
          <span>TELEMETRY</span>
          <span class="tel-live" id="tel-fps">60 FPS</span>
        </div>
        <div class="tel-grid">
          <div class="tel-cell"><span class="tel-k">RADIUS r / r<span style="text-transform:none;font-size:0.85em">s</span></span><span class="tel-v accent" id="tel-r">15.80</span></div>
          <div class="tel-cell"><span class="tel-k">TIME dτ / dt</span><span class="tel-v" id="tel-tau">0.968</span></div>
          <div class="tel-cell"><span class="tel-k">v_esc / c</span><span class="tel-v" id="tel-esc">0.252</span></div>
          <div class="tel-cell"><span class="tel-k">REDSHIFT z</span><span class="tel-v" id="tel-z">0.033</span></div>
          <div class="tel-cell"><span class="tel-k">PROBES LIVE</span><span class="tel-v" id="tel-probes">0</span></div>
          <div class="tel-cell"><span class="tel-k">SEED</span><span class="tel-v" id="tel-seed">1.00</span></div>
        </div>
        <canvas id="fps-spark" width="220" height="30"></canvas>
        <canvas id="audio-spark" width="220" height="22"></canvas>
      </div>

      <div class="world-dock" id="world-dock"></div>

      <aside class="hud-panel collapsed" id="hud-panel">
        <div class="panel-tabs">
          <button class="panel-tab active" data-tab="controls">CTRL</button>
          <button class="panel-tab" data-tab="presets">SHOTS</button>
          <button class="panel-tab" data-tab="lab">LAB</button>
          <button class="panel-tab" data-tab="shader">GLSL</button>
        </div>
        <div class="panel-body" id="panel-body"></div>
      </aside>
    `;

    const dock = root.querySelector('#world-dock');
    const worldButtons = {};
    for (const w of window.HZ_WORLDS) {
      const btn = document.createElement('button');
      btn.className = 'world-pill';
      btn.dataset.id = w.id;
      btn.innerHTML = `<span class="world-pill-idx">${w.index}</span><span class="world-pill-name">${w.shortName}</span>`;
      btn.addEventListener('click', () => callbacks.selectWorld(w.id));
      dock.appendChild(btn);
      worldButtons[w.id] = btn;
    }

    const $ = (id) => root.querySelector(`#${id}`);
    $('btn-atlas').addEventListener('click', () => callbacks.toggleAtlas());
    $('btn-pilot').addEventListener('click', () => callbacks.togglePilot());
    $('btn-fluid').addEventListener('click', () => callbacks.toggleFluid());
    $('btn-game').addEventListener('click', () => callbacks.toggleGame());
    $('btn-audio').addEventListener('click', () => callbacks.toggleAudio());
    $('btn-grid').addEventListener('click', () => callbacks.toggleGrid());
    $('btn-director').addEventListener('click', () => callbacks.toggleDirector());
    $('btn-photo').addEventListener('click', () => callbacks.capturePNG());
    $('btn-panel').addEventListener('click', () => callbacks.togglePanel());
    $('btn-hide').addEventListener('click', () => callbacks.toggleHud());
    $('btn-restore-hud').addEventListener('click', () => callbacks.toggleHud());

    const tabButtons = root.querySelectorAll('.panel-tab');
    tabButtons.forEach((tb) => {
      tb.addEventListener('click', () => {
        tabButtons.forEach((x) => x.classList.remove('active'));
        tb.classList.add('active');
        window.HZ_STATE.set({ panelTab: tb.dataset.tab });
        renderPanelBody();
      });
    });

    function sliderHTML(id, label, min, max, step, val, fmt = (v) => v.toFixed(2)) {
      return `
        <div class="slider-row">
          <div class="slider-meta"><span>${label}</span><span class="slider-val" id="val-${id}">${fmt(val)}</span></div>
          <input class="hz-slider" type="range" id="sld-${id}" min="${min}" max="${max}" step="${step}" value="${val}" />
        </div>
      `;
    }

    function bindSlider(id, onChange, fmt = (v) => v.toFixed(2)) {
      const sld = root.querySelector(`#sld-${id}`);
      const valEl = root.querySelector(`#val-${id}`);
      if (!sld) return;
      sld.addEventListener('input', () => {
        const v = parseFloat(sld.value);
        if (valEl) valEl.textContent = fmt(v);
        onChange(v);
      });
    }

    function renderPanelBody() {
      const { state, getWorld } = window.HZ_STATE;
      const world = getWorld();
      const body = $('panel-body');

      if (state.panelTab === 'controls') {
        const labels = world.paramLabels || ['Param A', 'Param B', 'Param C'];
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">${world.name} PARAMETERS</div>
            ${sliderHTML('pA', labels[0], 0, 1, 0.01, state.paramA)}
            ${sliderHTML('pB', labels[1], 0, 1, 0.01, state.paramB)}
            ${sliderHTML('pC', labels[2], 0, 1, 0.01, state.paramC)}
            ${sliderHTML('time', 'Time Scale', 0, 2.5, 0.05, state.timeScale, (v) => `${v.toFixed(2)}×`)}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">CINEMATIC POST-PROCESSING</div>
            ${sliderHTML('exp', 'Exposure', 0.4, 2.0, 0.02, state.exposure)}
            ${sliderHTML('bloom', 'Bloom Pyramid', 0, 1.4, 0.02, state.bloom)}
            ${sliderHTML('flare', 'Anamorphic Flare', 0, 1.5, 0.02, state.flare)}
            ${sliderHTML('sharp', 'CAS Sharpness', 0, 1.0, 0.02, state.sharpness !== undefined ? state.sharpness : 0.46)}
            ${sliderHTML('chroma', 'Chromatic Aberration', 0, 1.2, 0.02, state.chroma)}
            ${sliderHTML('grain', 'Film Grain', 0, 1.2, 0.02, state.grain)}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">AUDIO &amp; QUALITY</div>
            ${sliderHTML('vol', 'Master Audio Volume', 0, 1, 0.02, state.volume, (v) => `${Math.round(v * 100)}%`)}
            <div class="btn-grid">
              ${[['dmin','D MIN'], ['clyd','C LYD'], ['aaeo','A VOID'], ['fshm','F# MIN']].map(([k, lbl]) => `
                <button class="action-btn ${state.audioKey === k ? 'active' : ''}" data-key="${k}">${lbl}</button>
              `).join('')}
            </div>
            <div class="btn-grid">
              ${['FAST', 'BALANCED', 'HIGH', 'ULTRA'].map((name, i) => `
                <button class="action-btn ${state.quality === i ? 'active' : ''}" data-q="${i}">${name}</button>
              `).join('')}
            </div>
            <div class="btn-grid">
              <button class="action-btn ${state.showParticles ? 'active' : ''}" id="act-particles">DUST FIELD</button>
              <button class="action-btn ${state.autoRes ? 'active' : ''}" id="act-autores">AUTO-RES</button>
              <button class="action-btn ${state.useTAA !== false ? 'active' : ''}" id="act-taa">TAA / SPP</button>
              <button class="action-btn ${state.cinemaBars ? 'active' : ''}" id="act-bars">LETTERBOX</button>
              <button class="action-btn ${state.paused ? 'active' : ''}" id="act-pause">${state.paused ? 'RESUME' : 'PAUSE'}</button>
              <button class="action-btn" id="act-reset">RESET CAM</button>
            </div>
          </div>
        `;
        bindSlider('pA', (v) => window.HZ_STATE.set({ paramA: v }));
        bindSlider('pB', (v) => window.HZ_STATE.set({ paramB: v }));
        bindSlider('pC', (v) => window.HZ_STATE.set({ paramC: v }));
        bindSlider('time', (v) => window.HZ_STATE.set({ timeScale: v }), (v) => `${v.toFixed(2)}×`);
        bindSlider('exp', (v) => window.HZ_STATE.set({ exposure: v }));
        bindSlider('bloom', (v) => window.HZ_STATE.set({ bloom: v }));
        bindSlider('flare', (v) => window.HZ_STATE.set({ flare: v }));
        bindSlider('sharp', (v) => window.HZ_STATE.set({ sharpness: v }));
        bindSlider('chroma', (v) => window.HZ_STATE.set({ chroma: v }));
        bindSlider('grain', (v) => window.HZ_STATE.set({ grain: v }));
        bindSlider('vol', (v) => callbacks.setVolume(v), (v) => `${Math.round(v * 100)}%`);

        body.querySelectorAll('[data-key]').forEach((b) => {
          b.addEventListener('click', () => {
            callbacks.setAudioKey(b.dataset.key);
            renderPanelBody();
          });
        });
        body.querySelectorAll('[data-q]').forEach((b) => {
          b.addEventListener('click', () => {
            window.HZ_STATE.set({ quality: parseInt(b.dataset.q, 10) });
            renderPanelBody();
            toast(`QUALITY · ${b.textContent}`);
          });
        });
        body.querySelector('#act-particles').addEventListener('click', () => {
          window.HZ_STATE.set({ showParticles: !window.HZ_STATE.state.showParticles });
          renderPanelBody();
        });
        body.querySelector('#act-autores').addEventListener('click', () => {
          const next = !window.HZ_STATE.state.autoRes;
          window.HZ_STATE.set({ autoRes: next });
          if (callbacks.resetRes) callbacks.resetRes();
          renderPanelBody();
          toast(next ? 'AUTO-RES · ADAPTIVE' : 'AUTO-RES · LOCKED NATIVE');
        });
        body.querySelector('#act-taa').addEventListener('click', () => {
          const next = window.HZ_STATE.state.useTAA === false;
          window.HZ_STATE.set({ useTAA: next });
          renderPanelBody();
          toast(next ? 'TAA / SPP ACCUM · ON' : 'TAA / SPP ACCUM · OFF');
        });
        body.querySelector('#act-bars').addEventListener('click', () => {
          callbacks.toggleCinemaBars();
          renderPanelBody();
        });
        body.querySelector('#act-pause').addEventListener('click', () => {
          callbacks.togglePause();
          renderPanelBody();
        });
        body.querySelector('#act-reset').addEventListener('click', () => callbacks.resetCamera());
      } else if (state.panelTab === 'presets') {
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">CURATED SHOTS</div>
            ${window.HZ_PRESETS.map((p, idx) => `
              <button class="preset-card" data-preset="${idx}">
                <span class="preset-name">${p.name}</span>
                <span class="preset-desc">${p.desc}</span>
              </button>
            `).join('')}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">SHAREABLE COSMIC SEED</div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-rand-seed">NEW SEED</button>
              <button class="action-btn" id="act-copy-link">COPY LINK</button>
            </div>
          </div>
        `;
        body.querySelectorAll('[data-preset]').forEach((b) => {
          b.addEventListener('click', () => callbacks.applyPreset(window.HZ_PRESETS[parseInt(b.dataset.preset, 10)]));
        });
        body.querySelector('#act-rand-seed').addEventListener('click', () => callbacks.randomizeSeed());
        body.querySelector('#act-copy-link').addEventListener('click', () => {
          window.HZ_STATE.syncHash();
          if (navigator.clipboard) navigator.clipboard.writeText(location.href).catch(() => {});
          toast('SEED URL COPIED');
        });
      } else if (state.panelTab === 'shader') {
        const w = getWorld();
        const rawSrc = (window.HZ_SHADERS && window.HZ_SHADERS[w.shader]) || '// unavailable';
        const esc = rawSrc.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">LIVE GLSL STUDIO · ${w.shader}.glsl</div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-compile-glsl">COMPILE · ⌃↵</button>
              <button class="action-btn" id="act-reset-glsl">RESET SRC</button>
            </div>
            <div id="glsl-status" class="glsl-status ok">READY · Edit math below &amp; compile live</div>
            <textarea id="glsl-editor" class="glsl-editor" spellcheck="false">${esc}</textarea>
            <button class="action-btn" id="act-copy-glsl">COPY SHADER SOURCE</button>
          </div>
        `;
        const ed = body.querySelector('#glsl-editor');
        const st = body.querySelector('#glsl-status');
        const runCompile = () => {
          const res = callbacks.compileWorldShader(w.id, ed.value);
          if (res.ok) {
            st.className = 'glsl-status ok';
            st.textContent = `COMPILED OK · ${w.name} hot-swapped live!`;
            toast('GLSL HOT-RELOADED');
          } else {
            st.className = 'glsl-status err';
            st.textContent = (res.error || 'Compile error').slice(0, 420);
          }
        };
        body.querySelector('#act-compile-glsl').addEventListener('click', runCompile);
        ed.addEventListener('keydown', (e) => {
          if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') { e.preventDefault(); runCompile(); }
        });
        body.querySelector('#act-reset-glsl').addEventListener('click', () => {
          ed.value = rawSrc;
          runCompile();
        });
        body.querySelector('#act-copy-glsl').addEventListener('click', () => {
          if (navigator.clipboard) navigator.clipboard.writeText(ed.value).catch(() => {});
          toast('GLSL SOURCE COPIED');
        });
      } else {
        const info = callbacks.getEngineInfo();
        const stats = callbacks.getProbeStats ? callbacks.getProbeStats() : { captured: 0, escaped: 0, peakSpeed: 0 };
        body.innerHTML = `
          <div class="ctrl-group">
            <div class="ctrl-title">SLINGSHOT &amp; RK4 LAB</div>
            <div style="font-family:var(--font-mono);font-size:10px;color:var(--text-dim);display:grid;grid-template-columns:1fr 1fr 1fr;gap:4px;text-align:center;background:rgba(255,255,255,0.04);padding:7px;border-radius:8px;">
              <div><div style="color:var(--danger);font-size:13px;font-weight:700;">${stats.captured}</div>CAP</div>
              <div><div style="color:var(--ok);font-size:13px;font-weight:700;">${stats.escaped}</div>ESC</div>
              <div><div style="color:var(--accent);font-size:13px;font-weight:700;">${stats.peakSpeed.toFixed(2)}</div>VMAX</div>
            </div>
            <div class="btn-grid">
              <button class="action-btn primary" id="act-volley-ring">24-PROBE RING</button>
              <button class="action-btn" id="act-volley-stream">TIDAL STREAM</button>
              <button class="action-btn" id="act-volley-one">SINGLE PROBE</button>
              <button class="action-btn" id="act-clear-probes">CLEAR ALL</button>
              <button class="action-btn" id="act-rec-webm">REC WEBM · R</button>
              <button class="action-btn" id="act-rand-seed2">NEW SEED · T</button>
            </div>
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">KEYBOARD SHORTCUTS</div>
            ${[
              ['Tab', '23-World Genesis Atlas'],
              ['V', 'Pilot Spacecraft Cockpit'],
              ['U / O', 'Fluid Lab / Slingshot Game'],
              ['N / B', '3D N-Body / Turing Lab'],
              ['L / J', 'Physarum Swarm / Synth Seq'],
              ['Z / K', 'Fractal Zoom / 3D Boids'],
              ['X / Y', 'GPU Life / Chaos Pendulums'],
              ['1–9, 0', 'Warp jump worlds 1–10'],
              ['WASD / QE', 'Fly / pitch (Shift boost)'],
              ['F', 'Fire 24-probe geodesic ring'],
              ['G', 'Spacetime curvature grid'],
              ['C', "Director's Cut Cinema Mode"],
              ['M', 'Procedural Web Audio synth'],
              ['T', 'Randomize cosmic seed'],
              ['P / R', 'PNG Photo / WebM Video'],
              ['Space / H', 'Pause / Zen Mode'],
            ].map(([k, d]) => `<div class="key-row"><span>${d}</span><span class="kbd">${k}</span></div>`).join('')}
          </div>
          <div class="ctrl-group">
            <div class="ctrl-title">ENGINE DIAGNOSTICS</div>
            <div style="font-family:var(--font-mono);font-size:10px;color:var(--text-dim);line-height:1.6;word-break:break-word;">
              PIPELINE: ${info.isHDR ? 'RGBA16F HDR' : 'RGBA8'} · DUAL-KAWASE 5-MIP<br/>
              SHADERS: ${info.compiledCount} / ${window.HZ_WORLDS.length} COMPILED<br/>
              GPU PARTICLES: ${(info.gpuParticleCount || 0).toLocaleString()}<br/>
              RENDER: ${info.renderW}×${info.renderH}${info.isSoftware ? ' (SW)' : ''}<br/>
              GPU: ${info.renderer || 'WebGL2'}
            </div>
          </div>
        `;
        body.querySelector('#act-volley-ring').addEventListener('click', () => callbacks.fireProbes('ring'));
        body.querySelector('#act-volley-stream').addEventListener('click', () => callbacks.fireProbes('stream'));
        body.querySelector('#act-volley-one').addEventListener('click', () => callbacks.fireProbes('single'));
        body.querySelector('#act-clear-probes').addEventListener('click', () => callbacks.clearProbes());
        body.querySelector('#act-rec-webm').addEventListener('click', () => callbacks.toggleRecord());
        body.querySelector('#act-rand-seed2').addEventListener('click', () => callbacks.randomizeSeed());
      }
    }

    function sync(state, world) {
      $('hud-world-name').textContent = `${world.index} · ${world.name}`;
      $('hud-world-tagline').textContent = world.tagline;
      Object.entries(worldButtons).forEach(([id, btn]) => {
        btn.classList.toggle('active', id === world.id);
      });
      $('btn-pilot').classList.toggle('active', state.pilotMode);
      $('btn-audio').classList.toggle('active', state.audioEnabled);
      $('btn-grid').classList.toggle('active', state.showGrid);
      $('btn-director').classList.toggle('active', state.directorMode);
      $('btn-panel').classList.toggle('active', state.panelOpen);
      $('hud-panel').classList.toggle('collapsed', !state.panelOpen);
      root.classList.toggle('hud-hidden', state.hudHidden);
      document.body.classList.toggle('cinema-bars', state.cinemaBars || state.directorMode);
      $('tel-seed').textContent = state.seed.toFixed(2);
    }

    let bannerTimer = null;
    function showBanner(world, duration = 4400) {
      const el = $('cinema-banner');
      $('cb-eyebrow').textContent = `SECTOR ${world.index} · ${world.shortName}`;
      $('cb-title').textContent = world.name;
      $('cb-note').textContent = world.scienceNote;
      el.classList.add('visible');
      clearTimeout(bannerTimer);
      bannerTimer = setTimeout(() => el.classList.remove('visible'), duration);
    }

    const fpsSpark = $('fps-spark').getContext('2d');
    const audioSpark = $('audio-spark').getContext('2d');
    const fpsHist = new Array(55).fill(60);

    function updateTelemetry(fps, tel, audio, accent, spp = 0, isPT = false) {
      $('tel-fps').textContent = isPT ? `${Math.round(fps)} FPS · ${spp} SPP` : `${Math.round(fps)} FPS`;
      $('tel-r').textContent = tel.r.toFixed(2);
      $('tel-tau').textContent = tel.timeDilation.toFixed(3);
      $('tel-esc').textContent = tel.escV.toFixed(3);
      $('tel-z').textContent = tel.redshift.toFixed(3);
      $('tel-probes').textContent = `${tel.probeCount}`;

      fpsHist.push(Math.min(120, Math.max(1, fps)));
      if (fpsHist.length > 55) fpsHist.shift();

      const fw = 220, fh = 30;
      fpsSpark.clearRect(0, 0, fw, fh);
      fpsSpark.strokeStyle = accent;
      fpsSpark.lineWidth = 1.5;
      fpsSpark.beginPath();
      fpsHist.forEach((v, i) => {
        const x = (i / (fpsHist.length - 1)) * fw;
        const y = fh - (Math.min(v, 75) / 75) * (fh - 4) - 2;
        if (i === 0) fpsSpark.moveTo(x, y);
        else fpsSpark.lineTo(x, y);
      });
      fpsSpark.stroke();

      const aw = 220, ah = 22;
      audioSpark.clearRect(0, 0, aw, ah);
      audioSpark.fillStyle = accent;
      if (audio.bins) {
        const count = 40;
        const bw = aw / count;
        for (let i = 0; i < count; i++) {
          const val = audio.bins[i] / 255;
          const bh = Math.max(2, val * (ah - 3));
          audioSpark.globalAlpha = 0.35 + val * 0.65;
          audioSpark.fillRect(i * bw + 1, ah - bh, bw - 2, bh);
        }
        audioSpark.globalAlpha = 1;
      } else {
        audioSpark.globalAlpha = 0.25;
        audioSpark.fillRect(8, ah * 0.5 - 0.5, aw - 16, 1);
        audioSpark.globalAlpha = 1;
      }
    }

    function setRecActive(on) {
      const btn = $('btn-rec');
      if (btn) btn.classList.toggle('active', on);
    }

    return { sync, renderPanelBody, showBanner, updateTelemetry, toast, setRecActive };
  }
  return { create };
})();
