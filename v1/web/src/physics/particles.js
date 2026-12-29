// Real-time 3D Curl-Field Cosmic Dust & Orbital Embers Layer
window.HZ_Particles = (function () {
  function create(count = 420) {
    const pts = [];
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 3.2 + Math.random() * 14.5;
      pts.push({
        x: Math.cos(a) * r,
        y: (Math.random() - 0.5) * 9.5,
        z: Math.sin(a) * r,
        r,
        a,
        spd: (0.08 + Math.random() * 0.24) / Math.sqrt(r * 0.35),
        size: 0.7 + Math.random() * 1.9,
        tint: Math.random(),
      });
    }

    function update(dt, world, bass) {
      const dir = world.id === 'europa' ? 0.35 : world.id === 'quantum' ? 0.5 : 1.0;
      for (const p of pts) {
        if (world.id === 'hyperion') {
          p.z += dt * (8.5 + p.size * 3.0);
          if (p.z > 14) p.z = -18;
        } else {
          p.a += dt * p.spd * dir * (1 + bass * 0.65);
          p.x = Math.cos(p.a) * p.r;
          p.z = Math.sin(p.a) * p.r;
          if (world.id === 'europa') {
            p.y += dt * 0.35;
            if (p.y > 5) p.y = -5;
          }
        }
      }
    }

    function draw(ctx, w, h, camera, world, warpAmt) {
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';
      const c1 = world.accent;
      const c2 = world.accent2;
      for (const p of pts) {
        const pr = camera.project(p.x, p.y, p.z, w, h);
        if (!pr[3]) continue;
        // Skip points hidden behind central black hole shadow
        if ((world.id === 'gargantua' || world.id === 'corona') && pr[2] > camera.cam.dist) {
          const cx = w * 0.5, cy = h * 0.5;
          if (Math.hypot(pr[0] - cx, pr[1] - cy) < Math.min(w, h) * 0.085) continue;
        }
        const rad = Math.min(2.6, (p.size * 7.5) / Math.max(pr[2], 1.5));
        ctx.fillStyle = p.tint > 0.45 ? c1 : c2;
        ctx.globalAlpha = Math.min(0.32, 0.08 + 0.65 / Math.max(pr[2], 1.5));

        if (warpAmt > 0.05) {
          const dx = pr[0] - w * 0.5;
          const dy = pr[1] - h * 0.5;
          ctx.strokeStyle = ctx.fillStyle;
          ctx.lineWidth = rad * 0.65;
          ctx.beginPath();
          ctx.moveTo(pr[0], pr[1]);
          ctx.lineTo(pr[0] + dx * warpAmt * 0.22, pr[1] + dy * warpAmt * 0.22);
          ctx.stroke();
        } else {
          ctx.beginPath();
          ctx.arc(pr[0], pr[1], rad, 0, Math.PI * 2);
          ctx.fill();
        }
      }
      ctx.restore();
    }

    return { update, draw };
  }
  return { create };
})();
