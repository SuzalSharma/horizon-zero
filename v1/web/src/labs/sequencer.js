// Interactive 16-Step × 6-Track Procedural Web Audio Sci-Fi Step Sequencer (Toggle with J)
// Synthesizes Kick, Rim/Snare, Hat, Deep Sub-Bass, Crystal Arp, & FM Lead directly via Web Audio API!
window.HZ_Sequencer = (function () {
  const TRACKS = [
    { name: 'KICK', color: '#ff6b54' },
    { name: 'CLAP', color: '#ffbe5c' },
    { name: 'HAT',  color: '#58e8ff' },
    { name: 'BASS', color: '#a875ff' },
    { name: 'ARP',  color: '#30f0a8' },
    { name: 'BELL', color: '#ff5ea8' },
  ];

  const PATTERNS = {
    interstellar: [
      [1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,1,0],
      [0,0,0,0, 1,0,0,0, 0,0,0,0, 1,0,0,0],
      [0,0,1,0, 0,0,1,0, 0,0,1,0, 0,1,1,0],
      [1,0,0,1, 0,0,1,0, 1,0,0,1, 0,0,1,0],
      [1,0,1,0, 1,0,1,0, 1,0,1,0, 1,1,0,1],
      [1,0,0,0, 0,0,0,0, 0,0,1,0, 0,0,0,0],
    ],
    cyberpunk: [
      [1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,1],
      [0,0,0,0, 1,0,0,1, 0,0,0,0, 1,0,1,0],
      [1,1,1,1, 1,1,1,1, 1,1,1,1, 1,1,1,1],
      [1,1,0,1, 1,0,1,0, 1,1,0,1, 0,1,1,0],
      [0,0,1,0, 0,1,0,1, 0,0,1,0, 1,0,1,0],
      [1,0,0,0, 0,0,1,0, 0,0,0,0, 1,0,0,0],
    ],
    pulsar: [
      [1,0,0,1, 0,0,1,0, 1,0,0,0, 1,0,1,0],
      [0,0,1,0, 0,1,0,0, 0,0,1,0, 0,1,0,1],
      [1,0,1,1, 1,0,1,0, 1,0,1,1, 1,1,1,0],
      [1,0,0,0, 1,0,0,1, 0,0,1,0, 1,0,0,0],
      [1,1,0,1, 0,1,1,0, 1,1,0,1, 0,1,1,1],
      [0,0,0,1, 0,0,0,0, 1,0,0,0, 0,1,0,0],
    ],
  };

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-seq-wrap';
    wrap.className = 'lab-overlay seq-overlay';
    document.body.appendChild(wrap);

    let open = false, playing = false, step = 0, bpm = 114, timer = null, ac = null, master = null;
    let grid = PATTERNS.interstellar.map((r) => r.slice());
    const SCALE_BASS = [55.0, 55.0, 65.41, 73.42, 65.41, 55.0, 49.0, 55.0];
    const SCALE_ARP  = [220, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33];

    function ensureAudio() {
      if (ac) return;
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ac = new AC();
      master = ac.createGain();
      master.gain.value = 0.42;
      master.connect(ac.destination);
    }

    function trig(row, st) {
      if (!ac) return;
      const t = ac.currentTime;
      if (row === 0) {
        const o = ac.createOscillator(), g = ac.createGain();
        o.frequency.setValueAtTime(145, t);
        o.frequency.exponentialRampToValueAtTime(38, t + 0.16);
        g.gain.setValueAtTime(0.85, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + 0.24);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.26);
      } else if (row === 1) {
        const buf = ac.createBuffer(1, ac.sampleRate * 0.12, ac.sampleRate);
        const d = buf.getChannelData(0);
        for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / d.length, 2.2);
        const s = ac.createBufferSource(); s.buffer = buf;
        const f = ac.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1400;
        const g = ac.createGain(); g.gain.value = 0.35;
        s.connect(f); f.connect(g); g.connect(master); s.start(t);
      } else if (row === 2) {
        const buf = ac.createBuffer(1, ac.sampleRate * 0.04, ac.sampleRate);
        const d = buf.getChannelData(0);
        for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / d.length, 2.5);
        const s = ac.createBufferSource(); s.buffer = buf;
        const f = ac.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 6500;
        const g = ac.createGain(); g.gain.value = 0.18;
        s.connect(f); f.connect(g); g.connect(master); s.start(t);
      } else if (row === 3) {
        const o = ac.createOscillator(), f = ac.createBiquadFilter(), g = ac.createGain();
        o.type = 'sawtooth';
        o.frequency.value = SCALE_BASS[Math.floor(st / 2) % SCALE_BASS.length];
        f.type = 'lowpass'; f.frequency.setValueAtTime(520, t); f.frequency.exponentialRampToValueAtTime(140, t + 0.18);
        g.gain.setValueAtTime(0.28, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.2);
        o.connect(f); f.connect(g); g.connect(master); o.start(t); o.stop(t + 0.22);
      } else if (row === 4) {
        const o = ac.createOscillator(), g = ac.createGain();
        o.type = 'triangle';
        o.frequency.value = SCALE_ARP[(st * 3) % SCALE_ARP.length];
        g.gain.setValueAtTime(0.14, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.19);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.2);
      } else {
        const o = ac.createOscillator(), g = ac.createGain();
        o.type = 'sine';
        o.frequency.value = SCALE_ARP[(st + 2) % SCALE_ARP.length] * 2;
        g.gain.setValueAtTime(0.11, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.55);
        o.connect(g); g.connect(master); o.start(t); o.stop(t + 0.58);
      }
    }

    function render() {
      wrap.innerHTML = `
        <div class="atlas-card" style="max-width:940px;">
          <div class="atlas-head">
            <div>
              <div class="atlas-eyebrow">AUDIO // 16-STEP PROCEDURAL SYNTHESIZER</div>
              <div class="atlas-title">COSMIC STEP SEQUENCER · ${bpm} BPM</div>
            </div>
            <div style="display:flex;gap:6px;flex-wrap:wrap;">
              <button class="chip-btn ${playing ? 'active' : ''}" id="sq-play">${playing ? 'STOP' : 'PLAY'}</button>
              <button class="chip-btn" data-pat="interstellar">ORGANS</button>
              <button class="chip-btn" data-pat="cyberpunk">CYBER</button>
              <button class="chip-btn" data-pat="pulsar">PULSAR</button>
              <button class="chip-btn" id="sq-rand">RANDOM</button>
              <button class="chip-btn" id="sq-close">EXIT · J</button>
            </div>
          </div>
          <div style="display:flex;align-items:center;gap:12px;margin-bottom:14px;font-family:var(--font-mono);font-size:10px;color:var(--text-dim);">
            <span>TEMPO</span>
            <input type="range" class="hz-slider" id="sq-bpm" min="70" max="170" value="${bpm}" style="max-width:240px;" />
            <span>${bpm} BPM</span>
          </div>
          <div class="seq-grid">
            ${TRACKS.map((tr, r) => `
              <div class="seq-row">
                <div class="seq-label" style="color:${tr.color}">${tr.name}</div>
                ${grid[r].map((on, c) => `
                  <button class="seq-cell ${on ? 'on' : ''} ${playing && c === step ? 'head' : ''}" data-r="${r}" data-c="${c}" style="--sc:${tr.color}"></button>
                `).join('')}
              </div>
            `).join('')}
          </div>
        </div>
      `;
      wrap.querySelector('#sq-play').addEventListener('click', togglePlay);
      wrap.querySelector('#sq-close').addEventListener('click', () => setOpen(false));
      wrap.querySelector('#sq-rand').addEventListener('click', () => {
        grid = grid.map((r, ri) => r.map(() => (Math.random() < (ri === 2 ? 0.55 : ri === 0 ? 0.3 : 0.34) ? 1 : 0)));
        render();
      });
      wrap.querySelectorAll('[data-pat]').forEach((b) => {
        b.addEventListener('click', () => {
          grid = PATTERNS[b.dataset.pat].map((r) => r.slice());
          render();
        });
      });
      wrap.querySelector('#sq-bpm').addEventListener('input', (e) => {
        bpm = parseInt(e.target.value, 10);
        if (playing) { stopTimer(); startTimer(); }
        render();
      });
      wrap.querySelectorAll('.seq-cell').forEach((cell) => {
        cell.addEventListener('click', () => {
          const r = parseInt(cell.dataset.r, 10), c = parseInt(cell.dataset.c, 10);
          grid[r][c] = grid[r][c] ? 0 : 1;
          cell.classList.toggle('on', !!grid[r][c]);
          if (grid[r][c]) { ensureAudio(); if (ac.state === 'suspended') ac.resume(); trig(r, c); }
        });
      });
    }

    function tick() {
      const cells = wrap.querySelectorAll('.seq-cell');
      cells.forEach((el) => el.classList.toggle('head', parseInt(el.dataset.c, 10) === step));
      for (let r = 0; r < TRACKS.length; r++) {
        if (grid[r][step]) trig(r, step);
      }
      step = (step + 1) % 16;
    }

    function startTimer() {
      const ms = (60 / bpm / 4) * 1000;
      timer = setInterval(tick, ms);
    }
    function stopTimer() {
      if (timer) { clearInterval(timer); timer = null; }
    }
    async function togglePlay() {
      ensureAudio();
      if (ac && ac.state === 'suspended') await ac.resume();
      playing = !playing;
      if (playing) { step = 0; tick(); startTimer(); } else stopTimer();
      render();
    }

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) render();
      else { playing = false; stopTimer(); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
