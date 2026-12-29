// Actual 4th-Order Runge-Kutta (RK4) Relativistic Geodesic Probe Simulator
// Integrates d²x/dt² = -GM/r³·x - 1.5·rs·h²/r⁵·x (Newtonian + GR perihelion/light-bending term!)
window.HZ_Geodesic = (function () {
  function create() {
    const probes = [];
    const maxProbes = 96;
    const trailLen = 46;
    const stats = { captured: 0, escaped: 0, peakSpeed: 0 };

    function clear() {
      probes.length = 0;
    }

    function resetStats() {
      stats.captured = 0;
      stats.escaped = 0;
      stats.peakSpeed = 0;
    }

    function spawnProbe(pos, vel, color, massType = 1) {
      if (probes.length >= maxProbes) probes.shift();
      probes.push({
        x: pos[0], y: pos[1], z: pos[2],
        vx: vel[0], vy: vel[1], vz: vel[2],
        color,
        type: massType, // 1=massive probe, 0=photon
        alive: true,
        age: 0,
        captured: false,
        escaped: false,
        trail: [[pos[0], pos[1], pos[2]]],
      });
    }

    function launchVolley(cam, worldId, mode = 'ring') {
      const rs = worldId === 'corona' ? 2.45 : worldId === 'wormhole' ? 1.85 : 1.0;
      const dist = Math.max(8.5, Math.min(13.5, cam.dist * 0.85));

      if (mode === 'single') {
        // Launch tangent grazing probe aimed near critical impact parameter b ~ 2.7*rs
        const b = rs * (2.35 + Math.random() * 1.15);
        const side = Math.random() > 0.5 ? 1 : -1;
        const px = cam.pos[0] * 0.82 + cam.right[0] * side * b * 0.9;
        const py = cam.pos[1] * 0.82 + (Math.random() - 0.5) * 1.2;
        const pz = cam.pos[2] * 0.82 + cam.right[2] * side * b * 0.9;
        const sp = 0.72 + Math.random() * 0.16;
        spawnProbe([px, py, pz], [cam.fwd[0] * sp * 2.4, cam.fwd[1] * sp * 2.4, cam.fwd[2] * sp * 2.4], '#58e8ff', 1);
      } else if (mode === 'ring') {
        const count = 24;
        for (let i = 0; i < count; i++) {
          const a = (i / count) * Math.PI * 2;
          const r = dist * 0.78;
          const x = Math.cos(a) * r;
          const z = Math.sin(a) * r;
          const y = (Math.sin(a * 3) * 0.75);
          // Mix of capture, unstable orbit, & slingshot velocities
          const speed = (1.35 + (i % 4) * 0.16) * (worldId === 'corona' ? 1.35 : 1.0);
          const vx = -Math.sin(a) * speed - Math.cos(a) * 0.34;
          const vz = Math.cos(a) * speed - Math.sin(a) * 0.34;
          const vy = Math.cos(a * 2) * 0.22;
          const hue = i % 3 === 0 ? '#ffcf5c' : i % 3 === 1 ? '#58e8ff' : '#ff6fa8';
          spawnProbe([x, y, z], [vx, vy, vz], hue, 1);
        }
      } else if (mode === 'stream') {
        // Tidal disruption arc plunging inward
        for (let i = 0; i < 14; i++) {
          const spread = (i - 6.5) * 0.38;
          const x = 10.5 + i * 0.18;
          const y = Math.sin(i * 0.45) * 0.65;
          const z = -2.2 + spread * 0.85;
          spawnProbe([x, y, z], [-2.15, 0.08 * Math.cos(i), 0.72 + spread * 0.06], i % 2 ? '#ff9d4a' : '#ffdd77', 1);
        }
      }
    }

    function accel(x, y, z, vx, vy, vz, rs, worldId) {
      const r2 = x * x + y * y + z * z;
      const r = Math.sqrt(Math.max(r2, 0.09));
      const invR3 = 1.0 / (r2 * r);
      const invR5 = invR3 / Math.max(r2, 0.09);
      const hx = y * vz - z * vy;
      const hy = z * vx - x * vz;
      const hz = x * vy - y * vx;
      const h2 = hx * hx + hy * hy + hz * hz;

      const gm = worldId === 'corona' ? 6.5 : worldId === 'pulsar' ? 4.8 : worldId === 'wormhole' ? 2.6 : 3.2;
      // GR effective potential acceleration term (-3/2 * rs * h^2 / r^5)
      const k = -gm * invR3 - 1.5 * rs * h2 * invR5;
      return [k * x, k * y, k * z];
    }

    function step(dt, worldId) {
      const rs = worldId === 'corona' ? 2.45 : worldId === 'wormhole' ? 1.85 : 1.0;
      const sub = 3;
      const h = Math.min(dt, 0.05) / sub;

      for (let i = probes.length - 1; i >= 0; i--) {
        const p = probes[i];
        p.age += dt;
        if (!p.alive) {
          if (p.age > 14.0) probes.splice(i, 1);
          continue;
        }

        for (let s = 0; s < sub; s++) {
          const k1a = accel(p.x, p.y, p.z, p.vx, p.vy, p.vz, rs, worldId);
          const x2 = p.x + 0.5 * h * p.vx, y2 = p.y + 0.5 * h * p.vy, z2 = p.z + 0.5 * h * p.vz;
          const vx2 = p.vx + 0.5 * h * k1a[0], vy2 = p.vy + 0.5 * h * k1a[1], vz2 = p.vz + 0.5 * h * k1a[2];
          const k2a = accel(x2, y2, z2, vx2, vy2, vz2, rs, worldId);

          const x3 = p.x + 0.5 * h * vx2, y3 = p.y + 0.5 * h * vy2, z3 = p.z + 0.5 * h * vz2;
          const vx3 = p.vx + 0.5 * h * k2a[0], vy3 = p.vy + 0.5 * h * k2a[1], vz3 = p.vz + 0.5 * h * k2a[2];
          const k3a = accel(x3, y3, z3, vx3, vy3, vz3, rs, worldId);

          const x4 = p.x + h * vx3, y4 = p.y + h * vy3, z4 = p.z + h * vz3;
          const vx4 = p.vx + h * k3a[0], vy4 = p.vy + h * k3a[1], vz4 = p.vz + h * k3a[2];
          const k4a = accel(x4, y4, z4, vx4, vy4, vz4, rs, worldId);

          p.x += (h / 6) * (p.vx + 2 * vx2 + 2 * vx3 + vx4);
          p.y += (h / 6) * (p.vy + 2 * vy2 + 2 * vy3 + vy4);
          p.z += (h / 6) * (p.vz + 2 * vz2 + 2 * vz3 + vz4);
          p.vx += (h / 6) * (k1a[0] + 2 * k2a[0] + 2 * k3a[0] + k4a[0]);
          p.vy += (h / 6) * (k1a[1] + 2 * k2a[1] + 2 * k3a[1] + k4a[1]);
          p.vz += (h / 6) * (k1a[2] + 2 * k2a[2] + 2 * k3a[2] + k4a[2]);

          const r = Math.hypot(p.x, p.y, p.z);
          const spd = Math.hypot(p.vx, p.vy, p.vz);
          if (spd > stats.peakSpeed) stats.peakSpeed = spd;
          if (r < rs * (worldId === 'corona' ? 1.02 : 1.05)) {
            p.alive = false;
            p.captured = true;
            stats.captured++;
            break;
          }
          if (r > 36.0) {
            p.alive = false;
            p.escaped = true;
            stats.escaped++;
            break;
          }
        }

        p.trail.push([p.x, p.y, p.z]);
        if (p.trail.length > trailLen) p.trail.shift();
        if (p.age > 24.0) probes.splice(i, 1);
      }
    }

    function isOccludedByCore(wx, wy, wz, camPos, coreR) {
      const rx = wx - camPos[0], ry = wy - camPos[1], rz = wz - camPos[2];
      const len = Math.hypot(rx, ry, rz) || 1;
      const dx = rx / len, dy = ry / len, dz = rz / len;
      const b = camPos[0] * dx + camPos[1] * dy + camPos[2] * dz;
      if (b >= 0) return false;
      const hitT = -b;
      if (hitT >= len) return false;
      const px = camPos[0] + dx * hitT, py = camPos[1] + dy * hitT, pz = camPos[2] + dz * hitT;
      return (px * px + py * py + pz * pz) < (coreR * coreR);
    }

    function draw(ctx, w, h, camera, worldId) {
      if (!probes.length) return;
      const coreR = worldId === 'corona' ? 2.42 : worldId === 'gargantua' ? 1.38 : worldId === 'wormhole' ? 1.45 : 0.72;
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';

      for (const p of probes) {
        const tr = p.trail;
        if (tr.length < 2) continue;
        for (let i = 1; i < tr.length; i++) {
          const a = tr[i - 1], b = tr[i];
          if (isOccludedByCore(b[0], b[1], b[2], camera.cam.pos, coreR)) continue;
          const pa = camera.project(a[0], a[1], a[2], w, h);
          const pb = camera.project(b[0], b[1], b[2], w, h);
          if (!pa[3] || !pb[3]) continue;
          const f = i / tr.length;
          ctx.strokeStyle = p.color;
          ctx.globalAlpha = f * f * (p.alive ? 0.82 : 0.32);
          ctx.lineWidth = Math.max(0.8, f * 2.6);
          ctx.beginPath();
          ctx.moveTo(pa[0], pa[1]);
          ctx.lineTo(pb[0], pb[1]);
          ctx.stroke();
        }
        // Bright glowing probe head
        if (p.alive && !isOccludedByCore(p.x, p.y, p.z, camera.cam.pos, coreR)) {
          const ph = camera.project(p.x, p.y, p.z, w, h);
          if (ph[3]) {
            const rad = Math.max(2.0, 26 / Math.max(ph[2], 1.5));
            const grad = ctx.createRadialGradient(ph[0], ph[1], 0, ph[0], ph[1], rad * 2.8);
            grad.addColorStop(0, '#ffffff');
            grad.addColorStop(0.32, p.color);
            grad.addColorStop(1, 'rgba(0,0,0,0)');
            ctx.globalAlpha = 0.95;
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.arc(ph[0], ph[1], rad * 2.8, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      }
      ctx.restore();
    }

    function computeTelemetry(camera, world) {
      const r = Math.hypot(camera.cam.pos[0], camera.cam.pos[1], camera.cam.pos[2]);
      const rs = world.id === 'corona' ? 2.45 : world.id === 'wormhole' ? 1.8 : 1.0;
      const ratio = Math.max(1.01, r / rs);
      const timeDilation = Math.sqrt(Math.max(0.001, 1 - 1 / ratio));
      const escV = Math.min(0.999, Math.sqrt(1 / ratio));
      const redshift = (1 / timeDilation) - 1;
      const tidal = (2.0 / Math.pow(ratio, 3));
      return {
        r: ratio,
        timeDilation,
        escV,
        redshift,
        tidal,
        probeCount: probes.length,
        inPhotonZone: ratio < 2.2,
      };
    }

    return { probes, stats, clear, resetStats, launchVolley, step, draw, computeTelemetry };
  }

  return { create };
})();
