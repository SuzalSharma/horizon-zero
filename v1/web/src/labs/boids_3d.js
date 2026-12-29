// Real-Time 3D Craig Reynolds Boids Murmuration / Starship Squadron Lab (Toggle with K)
// 260 autonomous glowing agents following Separation, Alignment, & Cohesion in 3D space!
window.HZ_Boids = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-boids-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="boids-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">BOIDS <span>//</span> 3D MURMURATION SWARM</div>
        <button class="chip-btn active" id="bd-mode">ATTRACT</button>
        <button class="chip-btn" id="bd-reset">SCATTER</button>
        <button class="chip-btn" id="bd-close">EXIT · K</button>
      </div>
      <div class="lab-hint">Move cursor to guide or repel the flock · Separation + Alignment + Cohesion · 260 3D agents</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#boids-canvas');
    const ctx = canvas.getContext('2d');
    const N = 260;
    let boids = [], open = false, raf = 0, attract = true, yaw = 0;
    let target = { x: 0, y: 0, z: 0 };

    function scatter() {
      boids = Array.from({ length: N }, (_, i) => ({
        x: (Math.random() - 0.5) * 14,
        y: (Math.random() - 0.5) * 9,
        z: (Math.random() - 0.5) * 14,
        vx: (Math.random() - 0.5) * 4,
        vy: (Math.random() - 0.5) * 3,
        vz: (Math.random() - 0.5) * 4,
        col: i % 3 === 0 ? '#3ef0ff' : i % 3 === 1 ? '#ff64a8' : '#ffd068',
        trail: [],
      }));
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      yaw += 0.003;

      const dt = 0.022;
      for (let i = 0; i < N; i++) {
        const b = boids[i];
        let sx = 0, sy = 0, sz = 0, ax = 0, ay = 0, az = 0, cx = 0, cy = 0, cz = 0, cnt = 0;
        for (let j = 0; j < N; j++) {
          if (i === j) continue;
          const o = boids[j];
          const dx = o.x - b.x, dy = o.y - b.y, dz = o.z - b.z;
          const d2 = dx * dx + dy * dy + dz * dz;
          if (d2 < 8.5) {
            cx += o.x; cy += o.y; cz += o.z;
            ax += o.vx; ay += o.vy; az += o.vz;
            if (d2 < 1.8 && d2 > 0.001) {
              const inv = 1 / d2;
              sx -= dx * inv; sy -= dy * inv; sz -= dz * inv;
            }
            cnt++;
          }
        }
        if (cnt > 0) {
          cx = cx / cnt - b.x; cy = cy / cnt - b.y; cz = cz / cnt - b.z;
          ax = ax / cnt - b.vx; ay = ay / cnt - b.vy; az = az / cnt - b.vz;
        }
        const tx = target.x - b.x, ty = target.y - b.y, tz = target.z - b.z;
        const tSign = attract ? 0.55 : -1.4;
        const tDist = Math.hypot(tx, ty, tz) + 1;
        b.vx += (sx * 2.2 + ax * 0.9 + cx * 0.65 + (tx / tDist) * tSign * 3.2 - b.x * 0.14) * dt;
        b.vy += (sy * 2.2 + ay * 0.9 + cy * 0.65 + (ty / tDist) * tSign * 3.2 - b.y * 0.16) * dt;
        b.vz += (sz * 2.2 + az * 0.9 + cz * 0.65 + (tz / tDist) * tSign * 3.2 - b.z * 0.14) * dt;
        const spd = Math.hypot(b.vx, b.vy, b.vz) || 1;
        const clamped = Math.max(2.6, Math.min(6.8, spd));
        b.vx = (b.vx / spd) * clamped; b.vy = (b.vy / spd) * clamped; b.vz = (b.vz / spd) * clamped;
        b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
        b.trail.push([b.x, b.y, b.z]);
        if (b.trail.length > 9) b.trail.shift();
      }

      ctx.fillStyle = 'rgba(4, 6, 14, 0.92)';
      ctx.fillRect(0, 0, w, h);
      ctx.globalCompositeOperation = 'lighter';
      const cy = Math.cos(yaw), sy = Math.sin(yaw), fov = Math.min(w, h) * 0.85;
      for (const b of boids) {
        if (b.trail.length < 2) continue;
        ctx.strokeStyle = b.col;
        ctx.lineWidth = 1.8;
        ctx.beginPath();
        let ok = false;
        for (const p of b.trail) {
          const rx = p[0] * cy - p[2] * sy;
          const rz = p[0] * sy + p[2] * cy + 21;
          if (rz < 1) continue;
          const sx = w * 0.5 + (rx * fov) / rz;
          const sy2 = h * 0.5 - (p[1] * fov) / rz;
          if (!ok) { ctx.moveTo(sx, sy2); ok = true; } else ctx.lineTo(sx, sy2);
        }
        ctx.globalAlpha = 0.72;
        ctx.stroke();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointermove', (e) => {
      target.x = ((e.clientX / window.innerWidth) - 0.5) * 14;
      target.y = (0.5 - (e.clientY / window.innerHeight)) * 9;
    });
    wrap.querySelector('#bd-mode').addEventListener('click', (e) => {
      attract = !attract;
      e.target.textContent = attract ? 'ATTRACT' : 'REPEL';
      e.target.classList.toggle('active', attract);
    });
    wrap.querySelector('#bd-reset').addEventListener('click', scatter);
    wrap.querySelector('#bd-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (!boids.length) scatter(); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
