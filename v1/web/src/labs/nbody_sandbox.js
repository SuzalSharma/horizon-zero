// Interactive 3D Symplectic Velocity-Verlet N-Body Gravity Sandbox (Toggle with N)
// Includes Solar System, exact Figure-8 Three-Body orbit, Binary+Planets, Galaxy Collision & Swarm!
window.HZ_NBody = (function () {
  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-nbody-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="nbody-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">N-BODY <span>//</span> 3D GRAVITY SANDBOX</div>
        <button class="chip-btn active" data-pre="fig8">FIGURE-8</button>
        <button class="chip-btn" data-pre="solar">SOLAR</button>
        <button class="chip-btn" data-pre="galaxy">GALAXY</button>
        <button class="chip-btn" data-pre="binary">BINARY</button>
        <button class="chip-btn" id="nb-spawn">+ PLANET</button>
        <button class="chip-btn" id="nb-close">EXIT · N</button>
      </div>
      <div class="lab-hint" id="nb-hint">Drag to orbit 3D · Scroll to zoom · Mergers ignite shockwaves · Symplectic Velocity-Verlet</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#nbody-canvas');
    const ctx = canvas.getContext('2d');
    let open = false, raf = 0, preset = 'fig8', bodies = [], flashes = [], merges = 0;
    let yaw = 0.25, pitch = 0.35, dist = 16, dragging = false, lx = 0, ly = 0;

    function addBody(x, y, z, vx, vy, vz, m, r, col, trailMax = 65) {
      bodies.push({ x, y, z, vx, vy, vz, ax: 0, ay: 0, az: 0, m, r, col, trail: [[x, y, z]], trailMax });
    }

    function loadPreset(name) {
      preset = name;
      bodies = [];
      flashes = [];
      merges = 0;
      wrap.querySelectorAll('[data-pre]').forEach((b) => b.classList.toggle('active', b.dataset.pre === name));

      if (name === 'fig8') {
        dist = 5.2; yaw = 0.1; pitch = 0.18;
        // Exact Chenciner-Montgomery periodic 3-body figure-eight initial conditions!
        const x = 0.97000436, y = -0.24308753;
        const vx = 0.4662036850, vy = 0.4323657300;
        addBody( x,  y, 0,  vx,  vy, 0, 1.0, 0.14, '#ff9d4a', 130);
        addBody(-x, -y, 0,  vx,  vy, 0, 1.0, 0.14, '#4cd8ff', 130);
        addBody( 0,  0, 0, -2 * vx, -2 * vy, 0, 1.0, 0.14, '#ff55aa', 130);
      } else if (name === 'solar') {
        dist = 18; yaw = 0.4; pitch = 0.45;
        addBody(0, 0, 0, 0, 0, 0, 36.0, 0.72, '#ffcf5c', 12);
        const defs = [
          [2.4, '#b8a898', 0.11, 0.08],
          [3.6, '#e8b878', 0.17, 0.18],
          [4.9, '#4cb8ff', 0.19, 0.22],
          [6.3, '#e86848', 0.14, 0.14],
          [8.4, '#e8c498', 0.34, 0.85],
          [10.8, '#8cc8e8', 0.28, 0.65],
        ];
        defs.forEach(([r, c, rad, m], i) => {
          const a = i * 1.1;
          const v = Math.sqrt(36.0 / r);
          addBody(Math.cos(a) * r, (i % 2 ? 0.1 : -0.1), Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, m, rad, c, 90);
        });
      } else if (name === 'binary') {
        dist = 15; yaw = 0.2; pitch = 0.38;
        addBody(-1.6, 0, 0, 0, 0,  1.65, 16, 0.45, '#58c8ff', 60);
        addBody( 1.6, 0, 0, 0, 0, -1.65, 16, 0.45, '#ff8854', 60);
        [5.2, 7.2, 9.4].forEach((r, i) => {
          const a = i * 2.1;
          const v = Math.sqrt(32.0 / r);
          addBody(Math.cos(a) * r, (i - 1) * 0.3, Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, 0.25, 0.20, ['#55ebb0','#ffd068','#c488ff'][i], 100);
        });
      } else {
        // Twin colliding spiral galaxies!
        dist = 24; yaw = 0.35; pitch = 0.42;
        const makeGal = (ox, oy, oz, vx0, vy0, vz0, col, tilt) => {
          addBody(ox, oy, oz, vx0, vy0, vz0, 22, 0.48, '#fff0cc', 18);
          for (let i = 0; i < 65; i++) {
            const r = 1.0 + Math.random() * 4.4;
            const a = Math.random() * Math.PI * 2;
            const v = Math.sqrt(22.0 / r) * 0.94;
            const lx = Math.cos(a) * r, lz = Math.sin(a) * r;
            const ly = Math.sin(a) * r * tilt + (Math.random() - 0.5) * 0.2;
            addBody(ox + lx, oy + ly, oz + lz, vx0 - Math.sin(a) * v, vy0 + Math.cos(a) * v * tilt, vz0 + Math.cos(a) * v, 0.04, 0.075, col, 16);
          }
        };
        makeGal(-5.8, -0.8, -1.2,  1.05,  0.14,  0.42, '#48d8ff',  0.22);
        makeGal( 5.8,  0.8,  1.2, -1.05, -0.14, -0.42, '#ff64a8', -0.22);
      }
    }

    function computeAcc() {
      const G = 1.0, eps2 = preset === 'fig8' ? 0.0 : 0.14;
      for (const b of bodies) { b.ax = 0; b.ay = 0; b.az = 0; }
      for (let i = 0; i < bodies.length; i++) {
        const a = bodies[i];
        for (let j = i + 1; j < bodies.length; j++) {
          const b = bodies[j];
          const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
          const r2 = dx * dx + dy * dy + dz * dz + eps2;
          const invR3 = G / Math.max(r2 * Math.sqrt(r2), 1e-5);
          a.ax += dx * invR3 * b.m; a.ay += dy * invR3 * b.m; a.az += dz * invR3 * b.m;
          b.ax -= dx * invR3 * a.m; b.ay -= dy * invR3 * a.m; b.az -= dz * invR3 * a.m;
        }
      }
    }

    function stepPhysics(dt) {
      const sub = preset === 'fig8' ? 8 : 3;
      const h = dt / sub;
      for (let s = 0; s < sub; s++) {
        computeAcc();
        for (const b of bodies) {
          b.vx += 0.5 * h * b.ax; b.vy += 0.5 * h * b.ay; b.vz += 0.5 * h * b.az;
          b.x += h * b.vx; b.y += h * b.vy; b.z += h * b.vz;
        }
        computeAcc();
        for (const b of bodies) {
          b.vx += 0.5 * h * b.ax; b.vy += 0.5 * h * b.ay; b.vz += 0.5 * h * b.az;
        }
      }
      // Check inelastic mergers (skip on exact fig8!)
      if (preset !== 'fig8') {
        for (let i = bodies.length - 1; i >= 0; i--) {
          for (let j = i - 1; j >= 0; j--) {
            const a = bodies[j], b = bodies[i];
            if (!a || !b) continue;
            const d = Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);
            if (d < (a.r + b.r) * 0.72) {
              const tm = a.m + b.m;
              a.x = (a.x * a.m + b.x * b.m) / tm;
              a.y = (a.y * a.m + b.y * b.m) / tm;
              a.z = (a.z * a.m + b.z * b.m) / tm;
              a.vx = (a.vx * a.m + b.vx * b.m) / tm;
              a.vy = (a.vy * a.m + b.vy * b.m) / tm;
              a.vz = (a.vz * a.m + b.vz * b.m) / tm;
              a.r = Math.min(1.1, Math.cbrt(a.r ** 3 + b.r ** 3));
              a.m = tm;
              flashes.push({ x: a.x, y: a.y, z: a.z, age: 0, col: b.col });
              merges++;
              bodies.splice(i, 1);
              break;
            }
          }
        }
      }
      for (const b of bodies) {
        b.trail.push([b.x, b.y, b.z]);
        if (b.trail.length > b.trailMax) b.trail.shift();
      }
      for (let i = flashes.length - 1; i >= 0; i--) {
        flashes[i].age += dt;
        if (flashes[i].age > 0.7) flashes.splice(i, 1);
      }
    }

    function project(x, y, z, w, h) {
      const cy = Math.cos(yaw), sy = Math.sin(yaw);
      const cp = Math.cos(pitch), sp = Math.sin(pitch);
      const x1 = x * cy - z * sy;
      const z1 = x * sy + z * cy;
      const y2 = y * cp - z1 * sp;
      const z2 = y * sp + z1 * cp + dist;
      if (z2 < 0.4) return null;
      const fov = Math.min(w, h) * 0.92;
      return [w * 0.5 + (x1 * fov) / z2, h * 0.5 - (y2 * fov) / z2, z2];
    }

    function loop() {
      if (!open) return;
      const w = window.innerWidth, h = window.innerHeight;
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      if (!dragging) yaw += 0.0022;

      stepPhysics(preset === 'fig8' ? 0.022 : 0.032);

      ctx.fillStyle = '#03050c';
      ctx.fillRect(0, 0, w, h);

      // Orbit trails
      ctx.globalCompositeOperation = 'lighter';
      for (const b of bodies) {
        if (b.trail.length < 2) continue;
        ctx.strokeStyle = b.col;
        ctx.lineWidth = preset === 'galaxy' ? 1.0 : 1.8;
        ctx.beginPath();
        let started = false;
        for (let i = 0; i < b.trail.length; i++) {
          const p = project(b.trail[i][0], b.trail[i][1], b.trail[i][2], w, h);
          if (!p) continue;
          if (!started) { ctx.moveTo(p[0], p[1]); started = true; }
          else ctx.lineTo(p[0], p[1]);
        }
        ctx.globalAlpha = preset === 'galaxy' ? 0.25 : 0.62;
        ctx.stroke();
      }
      ctx.globalAlpha = 1;

      // Glowing bodies sorted far -> near
      const sorted = bodies.map((b) => ({ b, p: project(b.x, b.y, b.z, w, h) })).filter((x) => x.p).sort((a, b) => b.p[2] - a.p[2]);
      for (const { b, p } of sorted) {
        const rad = Math.max(2.0, (b.r * Math.min(w, h) * 0.92) / p[2]);
        const grad = ctx.createRadialGradient(p[0], p[1], 0, p[0], p[1], rad * 3.0);
        grad.addColorStop(0, '#ffffff');
        grad.addColorStop(0.28, b.col);
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.beginPath(); ctx.arc(p[0], p[1], rad * 3.0, 0, Math.PI * 2); ctx.fill();
      }

      // Merger shockwave rings
      for (const fl of flashes) {
        const p = project(fl.x, fl.y, fl.z, w, h);
        if (!p) continue;
        const t = fl.age / 0.7;
        ctx.strokeStyle = fl.col;
        ctx.globalAlpha = 1 - t;
        ctx.lineWidth = 3 * (1 - t);
        ctx.beginPath(); ctx.arc(p[0], p[1], 8 + t * 62, 0, Math.PI * 2); ctx.stroke();
      }
      ctx.globalCompositeOperation = 'source-over';
      ctx.globalAlpha = 1;

      wrap.querySelector('#nb-hint').textContent = `BODIES ${bodies.length} · MERGERS ${merges} · Drag to orbit 3D · Scroll to zoom · Exact Symplectic Velocity-Verlet`;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { dragging = true; lx = e.clientX; ly = e.clientY; });
    canvas.addEventListener('pointermove', (e) => {
      if (!dragging) return;
      yaw += (e.clientX - lx) * 0.007;
      pitch = Math.max(-1.3, Math.min(1.3, pitch + (e.clientY - ly) * 0.006));
      lx = e.clientX; ly = e.clientY;
    });
    window.addEventListener('pointerup', () => { dragging = false; });
    canvas.addEventListener('wheel', (e) => {
      dist = Math.max(3.2, Math.min(44, dist * (1 + Math.sign(e.deltaY) * 0.1)));
    }, { passive: true });

    wrap.querySelectorAll('[data-pre]').forEach((b) => b.addEventListener('click', () => loadPreset(b.dataset.pre)));
    wrap.querySelector('#nb-spawn').addEventListener('click', () => {
      const r = 3.0 + Math.random() * 6.0;
      const a = Math.random() * Math.PI * 2;
      const v = Math.sqrt(18 / r);
      addBody(Math.cos(a) * r, (Math.random() - 0.5) * 1.6, Math.sin(a) * r, -Math.sin(a) * v, 0, Math.cos(a) * v, 0.8 + Math.random() * 2.5, 0.24, ['#ffd068','#55ffd8','#ff64a8'][Math.floor(Math.random() * 3)], 90);
    });
    wrap.querySelector('#nb-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { loadPreset(preset); raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
