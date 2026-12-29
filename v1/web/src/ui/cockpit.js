// Diegetic 3D Spacecraft Canopy HUD — PILOT MODE (Toggle with V)
// Renders titanium visor struts, dynamic artificial horizon pitch/roll ladder, singularity lock reticle,
// warp-boost speed lines, recoil kick, & live SHIP CLOCK (τ) vs EARTH CLOCK (t) relativistic drift!
window.HZ_Cockpit = (function () {
  function create() {
    let shipTau = 0;
    let earthT = 0;
    let recoil = 0;
    let boostVal = 0;
    let lastYaw = 0;
    let rollBank = 0;

    function triggerRecoil() {
      recoil = 1.0;
    }

    function resetClocks() {
      shipTau = 0;
      earthT = 0;
    }

    function update(dt, tel, camera, boosting) {
      earthT += dt;
      shipTau += dt * Math.max(0.05, tel.timeDilation);
      recoil *= Math.exp(-dt * 14.0);
      boostVal += ((boosting ? 1 : 0) - boostVal) * (1 - Math.exp(-dt * 7.5));

      const dy = camera.cam.yaw - lastYaw;
      lastYaw = camera.cam.yaw;
      const targetBank = Math.max(-0.22, Math.min(0.22, dy * 6.5));
      rollBank += (targetBank - rollBank) * (1 - Math.exp(-dt * 9.0));
    }

    function draw(ctx, w, h, camera, world, tel) {
      const cx = w * 0.5;
      const cy = h * 0.5;
      const accent = world.accent || '#ff9d4a';
      const kick = recoil * 12;

      ctx.save();
      ctx.translate(cx, cy + kick);

      // Subtle dark glass canopy struts framing left/right edges
      ctx.strokeStyle = 'rgba(18, 24, 38, 0.72)';
      ctx.lineWidth = Math.max(10, w * 0.012);
      ctx.beginPath();
      ctx.moveTo(-w * 0.52, -h * 0.52);
      ctx.lineTo(-w * 0.36, -h * 0.24);
      ctx.lineTo(-w * 0.33, h * 0.52);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(w * 0.52, -h * 0.52);
      ctx.lineTo(w * 0.36, -h * 0.24);
      ctx.lineTo(w * 0.33, h * 0.52);
      ctx.stroke();

      // Subtle rim highlight along inner struts
      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.22;
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(-w * 0.36, -h * 0.24);
      ctx.lineTo(-w * 0.33, h * 0.52);
      ctx.moveTo(w * 0.36, -h * 0.24);
      ctx.lineTo(w * 0.33, h * 0.52);
      ctx.stroke();

      // Afterburner warp-boost speed lines
      if (boostVal > 0.04) {
        ctx.globalAlpha = boostVal * 0.48;
        ctx.strokeStyle = accent;
        ctx.lineWidth = 1.6;
        const now = performance.now() * 0.004;
        for (let i = 0; i < 28; i++) {
          const ang = (i / 28) * Math.PI * 2 + Math.sin(i * 7.3) * 0.1;
          const r0 = Math.min(w, h) * (0.28 + ((i * 0.37 + now) % 1) * 0.14);
          const r1 = r0 + Math.min(w, h) * 0.22 * boostVal;
          ctx.beginPath();
          ctx.moveTo(Math.cos(ang) * r0, Math.sin(ang) * r0);
          ctx.lineTo(Math.cos(ang) * r1, Math.sin(ang) * r1);
          ctx.stroke();
        }
      }

      // Rotating holo pitch/roll artificial horizon ladder
      ctx.save();
      ctx.rotate(rollBank);
      ctx.strokeStyle = accent;
      ctx.fillStyle = accent;
      ctx.globalAlpha = 0.58;
      ctx.lineWidth = 1.2;
      const pitchPx = (camera.cam.pitch / (Math.PI * 0.5)) * (h * 0.34);
      for (let k = -2; k <= 2; k++) {
        const y = k * 44 + (pitchPx % 44);
        const span = k === 0 ? 110 : 54;
        const gap = k === 0 ? 28 : 22;
        ctx.beginPath();
        ctx.moveTo(-span, y);
        ctx.lineTo(-gap, y);
        ctx.moveTo(gap, y);
        ctx.lineTo(span, y);
        ctx.stroke();
        if (k !== 0) {
          ctx.font = '600 9px "Cascadia Mono", Consolas, monospace';
          ctx.fillText(`${-k * 15}°`, span + 6, y + 3);
        }
      }
      ctx.restore();

      // Center precision flight-vector reticle
      ctx.globalAlpha = 0.85;
      ctx.strokeStyle = '#eaf4ff';
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.arc(0, 0, 14 + recoil * 8, 0, Math.PI * 2);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(-26, 0); ctx.lineTo(-17, 0);
      ctx.moveTo(17, 0); ctx.lineTo(26, 0);
      ctx.moveTo(0, -26); ctx.lineTo(0, -17);
      ctx.moveTo(0, 17); ctx.lineTo(0, 26);
      ctx.stroke();

      // Target lock-on diamond projected onto central object (0, 0, 0)
      const tp = camera.project(0, 0, 0, w, h);
      if (tp[3] && world.supportsProbes) {
        const tx = tp[0] - cx;
        const ty = tp[1] - cy - kick;
        const s = 28 + Math.sin(performance.now() * 0.006) * 2.5;
        ctx.strokeStyle = tel.inPhotonZone ? '#ff4455' : accent;
        ctx.globalAlpha = 0.72;
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.moveTo(tx, ty - s);
        ctx.lineTo(tx + s, ty);
        ctx.lineTo(tx, ty + s);
        ctx.lineTo(tx - s, ty);
        ctx.closePath();
        ctx.stroke();
        ctx.font = '600 10px "Cascadia Mono", Consolas, monospace';
        ctx.fillStyle = tel.inPhotonZone ? '#ff5566' : accent;
        ctx.fillText(tel.inPhotonZone ? 'PHOTON SPHERE PROXIMITY!' : `LOCK · ${world.name}`, tx + s + 8, ty - 2);
        ctx.fillStyle = 'rgba(235,244,255,0.78)';
        ctx.fillText(`RNG ${tel.r.toFixed(2)} rₛ · Z ${tel.redshift.toFixed(3)}`, tx + s + 8, ty + 11);
      }

      // Curved arc gauges left (Velocity % c) & right (Time Dilation τ/t)
      const gaugeR = Math.min(w, h) * 0.28;
      const vFrac = Math.min(1, Math.max(0.08, boostVal * 0.65 + (1 - Math.min(1, tel.timeDilation)) * 1.4));
      ctx.lineWidth = 3;
      ctx.strokeStyle = 'rgba(255,255,255,0.12)';
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, Math.PI * 0.80, Math.PI * 1.20); ctx.stroke();
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, -Math.PI * 0.20, Math.PI * 0.20); ctx.stroke();

      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.85;
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, Math.PI * 1.20 - vFrac * Math.PI * 0.40, Math.PI * 1.20); ctx.stroke();
      const tauFrac = Math.min(1, Math.max(0.05, tel.timeDilation));
      ctx.strokeStyle = tel.inPhotonZone ? '#ff5566' : '#55ebb0';
      ctx.beginPath(); ctx.arc(0, 0, gaugeR, -Math.PI * 0.20, -Math.PI * 0.20 + tauFrac * Math.PI * 0.40); ctx.stroke();

      // Relativistic Ship Clock vs Earth Clock readout cleanly ABOVE the 13-world dock!
      const drift = Math.max(0, earthT - shipTau);
      const clockY = h * 0.5 - Math.max(118, h * 0.17);
      const clockText = `SHIP τ ${shipTau.toFixed(1)}s   |   EARTH t ${earthT.toFixed(1)}s   |   DRIFT −${drift.toFixed(2)}s   |   ${boostVal > 0.2 ? 'WARP BOOST' : 'PILOT · V EXIT'}`;
      ctx.font = '600 11px "Cascadia Mono", Consolas, monospace';
      const tw = ctx.measureText(clockText).width + 26;
      ctx.fillStyle = 'rgba(6, 9, 16, 0.68)';
      ctx.globalAlpha = 1;
      ctx.beginPath();
      ctx.roundRect ? ctx.roundRect(-tw * 0.5, clockY - 15, tw, 24, 12) : ctx.rect(-tw * 0.5, clockY - 15, tw, 24);
      ctx.fill();
      ctx.strokeStyle = accent;
      ctx.globalAlpha = 0.42;
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.globalAlpha = 0.95;
      ctx.textAlign = 'center';
      ctx.fillStyle = '#eef4ff';
      ctx.fillText(clockText, 0, clockY + 1);
      if (tel.inPhotonZone) {
        ctx.fillStyle = '#ff5566';
        ctx.fillText('⚠ GRAVITATIONAL WELL WARNING — TIME DILATION ACTIVE', 0, -h * 0.5 + 114);
      }

      ctx.restore();
    }

    return { update, draw, triggerRecoil, resetClocks, getDrift: () => Math.max(0, earthT - shipTau) };
  }
  return { create };
})();
