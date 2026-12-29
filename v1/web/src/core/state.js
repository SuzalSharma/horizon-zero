// Shared Reactive State + LocalStorage persistence + URL Hash Seed sharing
(function () {
  const STORAGE_KEY = 'horizon_zero_state_v4';

  const defaults = {
    worldId: 'gargantua',
    seed: 1.0,
    timeScale: 1.0,
    paused: false,
    exposure: 0.96,
    bloom: 0.42,
    chroma: 0.24,
    flare: 0.42,
    sharpness: 0.46,
    grain: 0.30,
    quality: 2, // default HIGH native 1.0× CSS + CAS sharpening (smooth 35–60+ FPS!)
    autoRes: true,
    useTAA: true,
    showGrid: false,
    showParticles: true,
    showProbes: true,
    hudHidden: false,
    cinemaBars: false,
    directorMode: false,
    pilotMode: false,
    audioEnabled: false,
    audioKey: 'dmin',
    volume: 0.58,
    panelOpen: false,
    panelTab: 'controls',
    paramA: 0.62,
    paramB: 0.58,
    paramC: 0.54,
  };

  let saved = {};
  try {
    saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}') || {};
  } catch {
    saved = {};
  }

  // Optional URL hash override: #world=wormhole&seed=4.2
  const hash = {};
  try {
    const raw = (location.hash || '').replace(/^#/, '');
    if (raw) {
      for (const pair of raw.split('&')) {
        const [k, v] = pair.split('=');
        if (k && v !== undefined) hash[decodeURIComponent(k)] = decodeURIComponent(v);
      }
    }
  } catch {}

  const state = Object.assign({}, defaults, saved);
  if (hash.world && window.HZ_WORLDS.some((w) => w.id === hash.world)) {
    state.worldId = hash.world;
  }
  if (hash.seed && Number.isFinite(parseFloat(hash.seed))) {
    state.seed = parseFloat(hash.seed);
  }
  // Audio must start off until user gesture (browser autoplay policy)
  state.audioEnabled = false;
  state.directorMode = false;

  const listeners = new Set();

  function getWorld(id = state.worldId) {
    return window.HZ_WORLDS.find((w) => w.id === id) || window.HZ_WORLDS[0];
  }

  function applyWorldAccent(w) {
    const r = document.documentElement.style;
    r.setProperty('--accent', w.accent);
    r.setProperty('--accent-2', w.accent2);
    r.setProperty('--accent-glow', w.glow);
  }

  function save() {
    try {
      const toSave = {
        worldId: state.worldId,
        seed: state.seed,
        exposure: state.exposure,
        bloom: state.bloom,
        chroma: state.chroma,
        flare: state.flare,
        sharpness: state.sharpness,
        grain: state.grain,
        quality: state.quality,
        autoRes: state.autoRes,
        useTAA: state.useTAA,
        showParticles: state.showParticles,
        volume: state.volume,
      };
      localStorage.setItem(STORAGE_KEY, JSON.stringify(toSave));
    } catch {}
  }

  function notify(key) {
    listeners.forEach((fn) => {
      try { fn(key, state); } catch (e) { console.error(e); }
    });
  }

  function set(patch, silent = false) {
    Object.assign(state, patch);
    save();
    if (!silent) notify(Object.keys(patch).join(','));
  }

  applyWorldAccent(getWorld());

  window.HZ_STATE = {
    state,
    defaults,
    getWorld,
    applyWorldAccent,
    set,
    save,
    on(fn) {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
    syncHash() {
      try {
        history.replaceState(null, '', `#world=${encodeURIComponent(state.worldId)}&seed=${state.seed.toFixed(2)}`);
      } catch {}
    },
  };
})();
