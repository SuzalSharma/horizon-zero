// Real-Time Butterfly-Effect Double Pendulum Chaos Lab (Toggle with Y)
// 28 coupled RK4 Lagrangian double pendulums differing by only 0.0005 rad diverge into rainbow chaos!
window.HZ_ChaosLab = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-chaos-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="chaos-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">CHAOS <span>//</span> 28× DOUBLE PENDULUM</div>
        <button class="chip-btn" id="ch-reset">RESTART · Δθ=0.0005</button>
        <button class="chip-btn" id="ch-close">EXIT · Y</button>
      </div>
      <div class="lab-hint" id="ch-hint">Exact RK4 Lagrangian solver · Watch 28 identical-looking pendulums diverge via the butterfly effect</div>
    `;
    document.body.appendChild(wrap);
    const canvas = wrap.querySelector('#chaos-canvas');
    const ctx = canvas.getContext('2d');
    const N = 28;
    let pends = [], open = false, raf = 0, elapsed = 0;

    function reset() {
      elapsed = 0;
      pends = Array.from({ length: N }, (_, i) => ({
        t1: Math.PI * 0.72 + i * 0.0005,
        t2: Math.PI * 0.78,
        w1: 0, w2: 0,
        col: `hsl(${(i / N) * 300}, 95%, 64%)`,
        trail: [],
      }));
    }

    function deriv(t1, t2, w1, w2) {
      const g = 9.81, m1 = 1, m2 = 1, L1 = 1, L2 = 1;
      const d = t1 - t2;
      const den1 = (2 * m1 + m2 - m2 * Math.cos(2 * d));
      const a1 = (-g * (2 * m1 + m2) * Math.sin(t1) - m2 * g * Math.sin(t1 - 2 * t2) - 2 * Math.sin(d) * m2 * (w2 * w2 * L2 + w1 * w1 * L1 * Math.cos(d))) / (L1 * den1);
      const a2 = (2 * Math.sin(d) * (w1 * w1 * L1 * (m1 + m2) + g * (m1 + m2) * Math.cos(t1) + w2 * w2 * L2 * m2 * Math.cos(d))) / (L2 * den1);
      return [w1, w2, a1, a2];
    }

    function stepRK4(p, dt) {
      const k1 = deriv(p.t1, p.t2, p.w1, p.w2);
      const k2 = deriv(p.t1 + 0.5 * dt * k1[0], p.t2 + 0.5 * dt * k1[1], p.w1 + 0.5 * dt * k1[2], p.w2 + 0.5 * dt * k1[3]);
      const k3 = deriv(p.t1 + 0.5 * dt * k2[0], p.t2 + 0.5 * dt * k2[1], p.w1 + 0.5 * dt * k2[2], p.w2 + 0.5 * dt * k2[3]);
      const k4 = deriv(p.t1 + dt * k3[0], p.t2 + dt * k3[1], p.w1 + dt * k3[2], p.w2 + dt * k3[3]);
      p.t1 += (dt / 6) * (k1[0] + 2 * k2[0] + 2 * k3[0] + k4[0]);
      p.t2 += (dt / 6) * (k1[1] + 2 * k2[1] + 2 * k3[1] + k4[1]);
      p.w1 += (dt / 6) * (k1[2] + 2 * k2[2] + 2 * k3[2] + k4[2]);
      p.w2 += (dt / 6) * (k1[3] + 2 * k2[3] + 2 * k3[3] + k4[3]);
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      const cx = w * 0.5, cy = h * 0.42, L = Math.min(w, h) * 0.21;
      elapsed += 0.016;

      ctx.fillStyle = '#04060e';
      ctx.fillRect(0, 0, w, h);
      ctx.globalCompositeOperation = 'lighter';

      for (const p of pends) {
        stepRK4(p, 0.012);
        stepRK4(p, 0.012);
        const x1 = cx + Math.sin(p.t1) * L;
        const y1 = cy + Math.cos(p.t1) * L;
        const x2 = x1 + Math.sin(p.t2) * L;
        const y2 = y1 + Math.cos(p.t2) * L;
        p.trail.push([x2, y2]);
        if (p.trail.length > 90) p.trail.shift();

        ctx.strokeStyle = p.col;
        ctx.lineWidth = 1.6;
        ctx.globalAlpha = 0.55;
        ctx.beginPath();
        p.trail.forEach((pt, idx) => (idx === 0 ? ctx.moveTo(pt[0], pt[1]) : ctx.lineTo(pt[0], pt[1])));
        ctx.stroke();

        ctx.globalAlpha = 0.35;
        ctx.lineWidth = 1.2;
        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();

        ctx.globalAlpha = 0.9;
        ctx.fillStyle = p.col;
        ctx.beginPath(); ctx.arc(x2, y2, 3.2, 0, Math.PI * 2); ctx.fill();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;
      wrap.querySelector('#ch-hint').textContent = `t = ${elapsed.toFixed(1)}s · 28 RK4 double pendulums launched Δθ₀ = 0.0005 rad apart (butterfly effect)`;
      raf = requestAnimationFrame(loop);
    }

    wrap.querySelector('#ch-reset').addEventListener('click', reset);
    wrap.querySelector('#ch-close').addEventListener('click', () => setOpen(false));
    function setOpen(next) {
      open = next; wrap.classList.toggle('open', open);
      if (open) { reset(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }
    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
