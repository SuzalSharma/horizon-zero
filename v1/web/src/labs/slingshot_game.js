// Playable Relativistic Gravity Slingshot Arcade Game (Toggle with O / GAME)
// Aim & pull back anywhere to preview the LIVE RK4 curved trajectory bending around black holes & repulsors!
// Thread the spinning cyan Orbital Gate & skim event horizons for GRAVITY ASSIST ×2 combos!
window.HZ_SlingshotGame = (function () {
  const LEVELS = [
    {
      name: 'SINGULARITY PASS',
      spawn: [0.16, 0.52],
      gate: { x: 0.84, y: 0.50, r: 42 },
      wells: [{ x: 0.50, y: 0.50, m: 46000, rs: 26, sign: 1 }],
    },
    {
      name: 'BINARY LOCK',
      spawn: [0.14, 0.68],
      gate: { x: 0.86, y: 0.30, r: 38 },
      wells: [
        { x: 0.44, y: 0.36, m: 26000, rs: 24, sign: 1 },
        { x: 0.58, y: 0.66, m: 26000, rs: 24, sign: 1 },
      ],
    },
    {
      name: 'EXOTIC REPULSOR',
      spawn: [0.15, 0.50],
      gate: { x: 0.85, y: 0.52, r: 36 },
      wells: [
        { x: 0.42, y: 0.50, m: 28000, rs: 22, sign: -1 }, // negative-mass exotic matter!
        { x: 0.64, y: 0.36, m: 24000, rs: 22, sign: 1 },
        { x: 0.64, y: 0.66, m: 24000, rs: 22, sign: 1 },
      ],
    },
    {
      name: 'LAGRANGE GAUNTLET',
      spawn: [0.13, 0.24],
      gate: { x: 0.86, y: 0.78, r: 34 },
      wells: [
        { x: 0.36, y: 0.40, m: 26000, rs: 22, sign: 1 },
        { x: 0.52, y: 0.54, m: 32000, rs: 26, sign: 1 },
        { x: 0.68, y: 0.38, m: 22000, rs: 20, sign: -1 },
      ],
    },
    {
      name: 'SUPERMASSIVE CORE',
      spawn: [0.15, 0.78],
      gate: { x: 0.84, y: 0.22, r: 32 },
      wells: [
        { x: 0.50, y: 0.50, m: 48000, rs: 34, sign: 1 },
        { x: 0.30, y: 0.34, m: 18000, rs: 18, sign: -1 },
        { x: 0.72, y: 0.68, m: 18000, rs: 18, sign: 1 },
      ],
    },
  ];

  function create(onToast, onSfx, onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-game-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="game-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">SLINGSHOT <span>//</span> <span id="gm-lvl">LVL 1 · SINGULARITY PASS</span></div>
        <div class="chip-btn" id="gm-score">SCORE 0</div>
        <div class="chip-btn" id="gm-best">BEST 0</div>
        <button class="chip-btn" id="gm-next">NEXT LVL</button>
        <button class="chip-btn" id="gm-reset">RESET</button>
        <button class="chip-btn" id="gm-close">EXIT · O</button>
      </div>
      <div class="lab-hint" id="gm-hint">Pull back &amp; drag from anywhere to aim your probe · Skim black holes for GRAVITY ASSIST bonus!</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#game-canvas');
    const ctx = canvas.getContext('2d');
    let open = false, raf = 0, lvlIdx = 0, score = 0, best = 0;
    try { best = parseInt(localStorage.getItem('hz_slingshot_best') || '0', 10) || 0; } catch {}

    let probe = null;
    let aim = { active: false, sx: 0, sy: 0, cx: 0, cy: 0 };
    let msg = '';
    let msgT = 0;
    let stars = Array.from({ length: 140 }, () => ({ x: Math.random(), y: Math.random(), r: 0.5 + Math.random() * 1.4, a: 0.25 + Math.random() * 0.6 }));

    function syncHUD() {
      wrap.querySelector('#gm-lvl').textContent = `LVL ${lvlIdx + 1}/${LEVELS.length} · ${LEVELS[lvlIdx].name}`;
      wrap.querySelector('#gm-score').textContent = `SCORE ${score}`;
      wrap.querySelector('#gm-best').textContent = `BEST ${best}`;
    }

    function getLevelGeom() {
      const w = canvas.width, h = canvas.height;
      const lv = LEVELS[lvlIdx];
      return {
        spawn: { x: lv.spawn[0] * w, y: lv.spawn[1] * h },
        gate: { x: lv.gate.x * w, y: lv.gate.y * h, r: lv.gate.r },
        wells: lv.wells.map((wl) => ({ x: wl.x * w, y: wl.y * h, m: wl.m, rs: wl.rs, sign: wl.sign })),
      };
    }

    function accel(x, y, wells) {
      let ax = 0, ay = 0;
      for (const wl of wells) {
        const dx = wl.x - x, dy = wl.y - y;
        const r2 = Math.max(dx * dx + dy * dy, wl.rs * wl.rs * 0.5);
        const r = Math.sqrt(r2);
        const f = wl.sign * wl.m / (r2 * r);
        ax += f * dx; ay += f * dy;
      }
      return [ax, ay];
    }

    function integrateRK4(state, dt, wells) {
      const [ax1, ay1] = accel(state.x, state.y, wells);
      const x2 = state.x + 0.5 * dt * state.vx, y2 = state.y + 0.5 * dt * state.vy;
      const vx2 = state.vx + 0.5 * dt * ax1, vy2 = state.vy + 0.5 * dt * ay1;
      const [ax2, ay2] = accel(x2, y2, wells);
      const x3 = state.x + 0.5 * dt * vx2, y3 = state.y + 0.5 * dt * vy2;
      const vx3 = state.vx + 0.5 * dt * ax2, vy3 = state.vy + 0.5 * dt * ay2;
      const [ax3, ay3] = accel(x3, y3, wells);
      const x4 = state.x + dt * vx3, y4 = state.y + dt * vy3;
      const vx4 = state.vx + dt * ax3, vy4 = state.vy + dt * ay3;
      const [ax4, ay4] = accel(x4, y4, wells);
      state.x += (dt / 6) * (state.vx + 2 * vx2 + 2 * vx3 + vx4);
      state.y += (dt / 6) * (state.vy + 2 * vy2 + 2 * vy3 + vy4);
      state.vx += (dt / 6) * (ax1 + 2 * ax2 + 2 * ax3 + ax4);
      state.vy += (dt / 6) * (ay1 + 2 * ay2 + 2 * ay3 + ay4);
    }

    function showMsg(txt, dur = 1.6) { msg = txt; msgT = dur; }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      const g = getLevelGeom();
      const now = performance.now() * 0.001;

      // Deep space background
      ctx.fillStyle = '#04060d';
      ctx.fillRect(0, 0, w, h);
      for (const s of stars) {
        ctx.fillStyle = `rgba(220,235,255,${s.a * (0.75 + 0.25 * Math.sin(now * 2 + s.x * 20))})`;
        ctx.beginPath(); ctx.arc(s.x * w, s.y * h, s.r, 0, Math.PI * 2); ctx.fill();
      }

      // Gravity wells (black holes = fiery amber ring; exotic repulsors = emerald-violet!)
      for (const wl of g.wells) {
        const isPos = wl.sign > 0;
        const grad = ctx.createRadialGradient(wl.x, wl.y, wl.rs * 0.7, wl.x, wl.y, wl.rs * 3.8);
        grad.addColorStop(0, isPos ? 'rgba(255,155,60,0.85)' : 'rgba(130,85,255,0.85)');
        grad.addColorStop(0.28, isPos ? 'rgba(255,110,40,0.28)' : 'rgba(50,240,210,0.25)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs * 3.8, 0, Math.PI * 2); ctx.fill();

        ctx.fillStyle = isPos ? '#020204' : '#180d33';
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = isPos ? '#ffbe66' : '#55ffd8';
        ctx.lineWidth = 2.2;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs + 2, 0, Math.PI * 2); ctx.stroke();

        // Gravity assist bonus halo
        ctx.strokeStyle = isPos ? 'rgba(255,170,70,0.2)' : 'rgba(85,255,216,0.2)';
        ctx.setLineDash([4, 6]);
        ctx.lineWidth = 1;
        ctx.beginPath(); ctx.arc(wl.x, wl.y, wl.rs * 2.1, now, now + Math.PI * 2); ctx.stroke();
        ctx.setLineDash([]);
      }

      // Spinning Orbital Gate target
      ctx.save();
      ctx.translate(g.gate.x, g.gate.y);
      ctx.rotate(now * 1.4);
      ctx.strokeStyle = '#3ef0ff';
      ctx.lineWidth = 3.5;
      ctx.setLineDash([14, 8]);
      ctx.beginPath(); ctx.arc(0, 0, g.gate.r, 0, Math.PI * 2); ctx.stroke();
      ctx.setLineDash([]);
      ctx.rotate(-now * 2.8);
      ctx.strokeStyle = '#ffffff';
      ctx.globalAlpha = 0.65;
      ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(0, 0, g.gate.r * 0.62, 0, Math.PI * 2); ctx.stroke();
      ctx.restore();

      // Launch pad marker
      ctx.strokeStyle = 'rgba(255,255,255,0.45)';
      ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(g.spawn.x, g.spawn.y, 11, 0, Math.PI * 2); ctx.stroke();
      ctx.fillStyle = '#58e8ff';
      ctx.beginPath(); ctx.arc(g.spawn.x, g.spawn.y, 4, 0, Math.PI * 2); ctx.fill();

      // Live RK4 predicted trajectory while aiming!
      if (aim.active && !probe) {
        const vx = Math.max(-520, Math.min(520, (aim.sx - aim.cx) * 2.6));
        const vy = Math.max(-520, Math.min(520, (aim.sy - aim.cy) * 2.6));
        const ghost = { x: g.spawn.x, y: g.spawn.y, vx, vy };
        ctx.strokeStyle = 'rgba(88,232,255,0.75)';
        ctx.lineWidth = 2;
        ctx.setLineDash([5, 6]);
        ctx.beginPath();
        ctx.moveTo(ghost.x, ghost.y);
        for (let i = 0; i < 120; i++) {
          integrateRK4(ghost, 0.018, g.wells);
          ctx.lineTo(ghost.x, ghost.y);
          if (g.wells.some((wl) => Math.hypot(ghost.x - wl.x, ghost.y - wl.y) < wl.rs)) break;
        }
        ctx.stroke();
        ctx.setLineDash([]);
      }

      // Live active probe simulation
      if (probe) {
        for (let s = 0; s < 3; s++) {
          integrateRK4(probe, 0.012, g.wells);
          for (const wl of g.wells) {
            const d = Math.hypot(probe.x - wl.x, probe.y - wl.y);
            if (d < wl.rs) {
              probe = null;
              showMsg('CAPTURED BY EVENT HORIZON — TRY AGAIN');
              break;
            }
            if (wl.sign > 0 && d < wl.rs * 2.15) probe.assist = true;
          }
          if (!probe) break;
          if (Math.hypot(probe.x - g.gate.x, probe.y - g.gate.y) < g.gate.r) {
            const pts = probe.assist ? 250 : 100;
            score += pts;
            if (score > best) {
              best = score;
              try { localStorage.setItem('hz_slingshot_best', String(best)); } catch {}
            }
            showMsg(probe.assist ? `GRAVITY ASSIST! +${pts}` : `GATE CLEARED! +${pts}`);
            if (onSfx) onSfx();
            lvlIdx = (lvlIdx + 1) % LEVELS.length;
            syncHUD();
            probe = null;
            break;
          }
        }
        if (probe) {
          probe.trail.push([probe.x, probe.y]);
          if (probe.trail.length > 52) probe.trail.shift();
          if (probe.x < -80 || probe.x > w + 80 || probe.y < -80 || probe.y > h + 80) {
            probe = null;
            showMsg('LOST TO DEEP SPACE');
          } else {
            ctx.strokeStyle = probe.assist ? '#ffcf5c' : '#58e8ff';
            ctx.lineWidth = 2.6;
            ctx.beginPath();
            probe.trail.forEach((p, i) => (i === 0 ? ctx.moveTo(p[0], p[1]) : ctx.lineTo(p[0], p[1])));
            ctx.stroke();
            ctx.fillStyle = '#fff';
            ctx.beginPath(); ctx.arc(probe.x, probe.y, 5, 0, Math.PI * 2); ctx.fill();
          }
        }
      }

      if (msgT > 0) {
        msgT -= 0.016;
        ctx.font = '700 20px "Cascadia Mono", Consolas, monospace';
        ctx.textAlign = 'center';
        ctx.fillStyle = '#ffffff';
        ctx.fillText(msg, w * 0.5, 118);
      }

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => {
      if (probe) return;
      aim = { active: true, sx: e.clientX, sy: e.clientY, cx: e.clientX, cy: e.clientY };
    });
    canvas.addEventListener('pointermove', (e) => {
      if (aim.active) { aim.cx = e.clientX; aim.cy = e.clientY; }
    });
    window.addEventListener('pointerup', () => {
      if (!aim.active || !open) return;
      aim.active = false;
      const dx = aim.sx - aim.cx, dy = aim.sy - aim.cy;
      if (Math.hypot(dx, dy) < 12) return;
      const g = getLevelGeom();
      probe = {
        x: g.spawn.x, y: g.spawn.y,
        vx: Math.max(-520, Math.min(520, dx * 2.6)),
        vy: Math.max(-520, Math.min(520, dy * 2.6)),
        trail: [[g.spawn.x, g.spawn.y]],
        assist: false,
      };
      if (onSfx) onSfx();
    });

    wrap.querySelector('#gm-next').addEventListener('click', () => {
      probe = null; lvlIdx = (lvlIdx + 1) % LEVELS.length; syncHUD();
    });
    wrap.querySelector('#gm-reset').addEventListener('click', () => {
      probe = null; score = 0; lvlIdx = 0; syncHUD();
    });
    wrap.querySelector('#gm-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { probe = null; syncHUD(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
