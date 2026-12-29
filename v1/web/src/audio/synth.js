// 100% Procedural Web Audio Symphony Engine — Cathedral Reverb, Per-World Generative Soundscapes,
// LIGO Gravitational-Wave Chirp, Warp-Jump SFX, Probe Ping, & Live FFT Spectrum Analyzer.
window.HZ_Audio = (function () {
  function create() {
    let ctx = null;
    let master = null;
    let analyser = null;
    let reverb = null;
    let worldBus = null;
    let freqData = null;
    let activeNodes = [];
    let arpTimer = null;
    let enabled = false;
    let currentMood = 'gargantua';
    let currentKey = 'dmin';
    let mainFilter = null;
    let baseCutoff = 360;
    let volume = 0.58;
    let energy = 0, bass = 0, high = 0;

    const KEY_RATIOS = {
      dmin: 1.0,      // D Minor (Interstellar organ)
      clyd: 0.8909,   // C Lydian (bright wonder)
      aaeo: 0.7492,   // A Aeolian (deep cosmic void)
      fshm: 1.2599,   // F# Minor (relic cathedral)
    };

    function buildImpulse(audioCtx, duration = 4.2, decay = 2.6) {
      const rate = audioCtx.sampleRate;
      const len = Math.floor(rate * duration);
      const buf = audioCtx.createBuffer(2, len, rate);
      for (let ch = 0; ch < 2; ch++) {
        const d = buf.getChannelData(ch);
        for (let i = 0; i < len; i++) {
          const env = Math.pow(1 - i / len, decay);
          // Smooth cathedral tail with faint metallic sheen
          d[i] = (Math.random() * 2 - 1) * env * 0.65;
        }
      }
      return buf;
    }

    function createNoiseBuffer(audioCtx, seconds = 3.0) {
      const len = Math.floor(audioCtx.sampleRate * seconds);
      const buf = audioCtx.createBuffer(1, len, audioCtx.sampleRate);
      const d = buf.getChannelData(0);
      let b0 = 0, b1 = 0, b2 = 0;
      for (let i = 0; i < len; i++) {
        const white = Math.random() * 2 - 1;
        b0 = 0.997 * b0 + white * 0.029;
        b1 = 0.985 * b1 + white * 0.032;
        b2 = 0.950 * b2 + white * 0.048;
        d[i] = (b0 + b1 + b2 + white * 0.015) * 0.55;
      }
      return buf;
    }

    function init() {
      if (ctx) return;
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ctx = new AC();

      master = ctx.createGain();
      master.gain.value = volume;

      const comp = ctx.createDynamicsCompressor();
      comp.threshold.value = -16;
      comp.ratio.value = 6;

      analyser = ctx.createAnalyser();
      analyser.fftSize = 128;
      analyser.smoothingTimeConstant = 0.82;
      freqData = new Uint8Array(analyser.frequencyBinCount);

      reverb = ctx.createConvolver();
      reverb.buffer = buildImpulse(ctx, 4.6, 2.8);
      const revGain = ctx.createGain();
      revGain.gain.value = 0.42;

      master.connect(comp);
      comp.connect(analyser);
      analyser.connect(ctx.destination);

      reverb.connect(revGain);
      revGain.connect(master);

      worldBus = ctx.createGain();
      worldBus.gain.value = 0.001;
      worldBus.connect(master);
      worldBus.connect(reverb);
    }

    function clearWorldNodes() {
      if (arpTimer) { clearInterval(arpTimer); arpTimer = null; }
      for (const n of activeNodes) {
        try { if (n.stop) n.stop(); } catch {}
        try { n.disconnect(); } catch {}
      }
      activeNodes = [];
    }

    function track(node) {
      activeNodes.push(node);
      return node;
    }

    function buildMood(mood) {
      if (!ctx || !enabled) return;
      currentMood = mood;
      clearWorldNodes();

      const now = ctx.currentTime;
      worldBus.gain.cancelScheduledValues(now);
      worldBus.gain.setTargetAtTime(0.001, now, 0.08);
      worldBus.gain.setTargetAtTime(0.75, now + 0.14, 0.75);

      const moodConfigs = {
        gargantua: { freqs: [36.71, 55.0, 73.42, 110.0, 146.83], type: 'sawtooth', cutoff: 320, noise: 260, arp: [220, 261.63, 329.63, 392.0, 440, 523.25], arpMs: 2400 },
        pulsar:    { freqs: [43.65, 65.41, 87.31, 130.81], type: 'triangle', cutoff: 620, noise: 520, arp: [261.63, 311.13, 392.0, 466.16, 523.25], arpMs: 1100 },
        hyperion:  { freqs: [41.20, 61.74, 82.41, 123.47, 164.81], type: 'sawtooth', cutoff: 480, noise: 1150, arp: [246.94, 293.66, 369.99, 440.0, 493.88], arpMs: 1350 },
        europa:    { freqs: [49.0, 73.42, 98.0], type: 'sine', cutoff: 340, noise: 190, arp: [293.66, 349.23, 440.0, 523.25, 659.25], arpMs: 2800 },
        quantum:   { freqs: [55.0, 82.41, 110.0, 164.81], type: 'triangle', cutoff: 840, noise: 420, arp: [329.63, 415.30, 493.88, 622.25, 659.25, 830.61], arpMs: 920 },
        corona:    { freqs: [32.70, 49.0, 65.41, 98.0], type: 'sawtooth', cutoff: 260, noise: 380, arp: [196.0, 246.94, 293.66, 392.0], arpMs: 2100 },
        wormhole:  { freqs: [46.25, 69.30, 92.50, 138.59], type: 'sine', cutoff: 680, noise: 640, arp: [277.18, 349.23, 415.30, 554.37, 659.25], arpMs: 1550 },
        oceanus:   { freqs: [38.89, 58.27, 77.78, 116.54], type: 'triangle', cutoff: 390, noise: 460, arp: [233.08, 293.66, 349.23, 466.16, 523.25], arpMs: 2200 },
      };
      const cfg = moodConfigs[mood] || moodConfigs.gargantua;

      // Lush detuned pad oscillators filtered through breathing low-pass filter
      const ratio = KEY_RATIOS[currentKey] || 1.0;
      baseCutoff = cfg.cutoff;
      const filter = track(ctx.createBiquadFilter());
      filter.type = 'lowpass';
      filter.frequency.value = cfg.cutoff;
      filter.Q.value = mood === 'pulsar' ? 4.5 : 2.1;
      filter.connect(worldBus);
      mainFilter = filter;

      const lfo = track(ctx.createOscillator());
      const lfoGain = track(ctx.createGain());
      lfo.frequency.value = mood === 'pulsar' ? 0.55 : 0.085;
      lfoGain.gain.value = cfg.cutoff * 0.55;
      lfo.connect(lfoGain);
      lfoGain.connect(filter.frequency);
      lfo.start();

      cfg.freqs.forEach((f, idx) => {
        const osc = track(ctx.createOscillator());
        const g = track(ctx.createGain());
        osc.type = idx === 0 ? 'sine' : cfg.type;
        osc.frequency.value = f * ratio * (1 + (idx - 1.5) * 0.0022);
        osc.detune.value = (Math.random() - 0.5) * 9;
        g.gain.value = idx === 0 ? 0.14 : 0.048 / Math.sqrt(idx + 1);
        osc.connect(g);
        g.connect(filter);
        osc.start();
      });

      // Ambient pink/plasma hiss (or rain in Hyperion / ocean surf in Oceanus)
      const noiseSrc = track(ctx.createBufferSource());
      noiseSrc.buffer = createNoiseBuffer(ctx, 3.5);
      noiseSrc.loop = true;
      const nFilter = track(ctx.createBiquadFilter());
      nFilter.type = 'bandpass';
      nFilter.frequency.value = cfg.noise;
      nFilter.Q.value = 1.4;
      const nGain = track(ctx.createGain());
      nGain.gain.value = mood === 'hyperion' ? 0.055 : 0.028;
      noiseSrc.connect(nFilter);
      nFilter.connect(nGain);
      nGain.connect(worldBus);
      noiseSrc.start();

      // Generative crystalline FM/sine notes drifting inside cathedral reverb
      let step = 0;
      const playNote = () => {
        if (!ctx || !enabled) return;
        const t = ctx.currentTime;
        const f = cfg.arp[(step + Math.floor(Math.random() * 2)) % cfg.arp.length] * (KEY_RATIOS[currentKey] || 1.0);
        step++;
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = (mood === 'quantum' || mood === 'wormhole') ? 'sine' : 'triangle';
        osc.frequency.setValueAtTime(f, t);
        if (mood === 'pulsar') {
          // Subtle LIGO chirp upward glide!
          osc.frequency.exponentialRampToValueAtTime(f * 1.42, t + 0.55);
        }
        g.gain.setValueAtTime(0.0001, t);
        g.gain.exponentialRampToValueAtTime(0.045, t + 0.08);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 2.2);
        osc.connect(g);
        g.connect(worldBus);
        osc.start(t);
        osc.stop(t + 2.3);
      };
      arpTimer = setInterval(playNote, cfg.arpMs);
    }

    function playWarpJump() {
      if (!ctx || !enabled) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(140, t);
      osc.frequency.exponentialRampToValueAtTime(38, t + 0.95);
      const lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.setValueAtTime(2200, t);
      lp.frequency.exponentialRampToValueAtTime(110, t + 0.9);
      g.gain.setValueAtTime(0.001, t);
      g.gain.exponentialRampToValueAtTime(0.22, t + 0.07);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 1.15);
      osc.connect(lp); lp.connect(g); g.connect(master);
      osc.start(t); osc.stop(t + 1.2);
    }

    function playProbeLaunch() {
      if (!ctx || !enabled) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(880, t);
      osc.frequency.exponentialRampToValueAtTime(240, t + 0.24);
      g.gain.setValueAtTime(0.09, t);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.28);
      osc.connect(g); g.connect(reverb);
      osc.start(t); osc.stop(t + 0.3);
    }

    async function setEnabled(on, mood) {
      enabled = on;
      if (on) {
        init();
        if (!ctx) return false;
        if (ctx.state === 'suspended') await ctx.resume();
        buildMood(mood || currentMood);
        return true;
      } else {
        clearWorldNodes();
        if (ctx && worldBus) {
          worldBus.gain.setTargetAtTime(0.0001, ctx.currentTime, 0.08);
        }
        return false;
      }
    }

    function setVolume(v) {
      volume = v;
      if (master && ctx) master.gain.setTargetAtTime(v, ctx.currentTime, 0.05);
    }

    function switchMood(mood) {
      currentMood = mood;
      if (enabled && ctx) {
        playWarpJump();
        buildMood(mood);
      }
    }

    function sample() {
      if (!analyser || !enabled || !freqData) {
        energy *= 0.92; bass *= 0.92; high *= 0.92;
        return { energy, bass, high, bins: null };
      }
      analyser.getByteFrequencyData(freqData);
      let bSum = 0, hSum = 0, total = 0;
      const n = freqData.length;
      for (let i = 0; i < n; i++) {
        const v = freqData[i] / 255;
        total += v;
        if (i < 10) bSum += v;
        if (i > n * 0.5) hSum += v;
      }
      bass = bass * 0.72 + (bSum / 10) * 0.28;
      high = high * 0.75 + (hSum / Math.max(1, n * 0.5)) * 0.25;
      energy = energy * 0.75 + (total / n) * 0.25;
      return { energy, bass, high, bins: freqData };
    }

    function setKey(k) {
      currentKey = k;
      if (enabled && ctx) buildMood(currentMood);
    }

    // Relativistic gravity audio warp: diving toward the event horizon muffles & slows the filter!
    function setTimeDilation(tau) {
      if (!mainFilter || !ctx || !enabled) return;
      const target = Math.max(95, baseCutoff * Math.pow(Math.max(0.15, Math.min(1.0, tau)), 1.65));
      mainFilter.frequency.setTargetAtTime(target, ctx.currentTime, 0.18);
    }

    return { setEnabled, setVolume, setKey, setTimeDilation, switchMood, playWarpJump, playProbeLaunch, sample, isEnabled: () => enabled };
  }
  return { create };
})();
