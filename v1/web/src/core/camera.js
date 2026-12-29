// Orbital + Free-Fly 6-DOF + Autopilot Cinema Spline Camera Controller
window.HZ_Camera = (function () {
  function create() {
    const cam = {
      dist: 15.8,
      yaw: -0.52,
      pitch: 0.145,
      fov: 48,
      target: [0, 0.1, 0],

      // Smoothed targets
      tDist: 15.8,
      tYaw: -0.52,
      tPitch: 0.145,
      tFov: 48,
      tTarget: [0, 0.1, 0],

      // Computed world basis
      pos: [0, 2, 15],
      fwd: [0, 0, -1],
      right: [1, 0, 0],
      up: [0, 1, 0],

      // Orbit drag & momentum
      dragging: false,
      lastX: 0,
      lastY: 0,
      velYaw: 0,
      velPitch: 0,
      autoOrbit: true,
      keys: new Set(),

      // Director spline state
      directorT: 0,
      manualOverrideTimer: 0,
    };

    function snapToWorld(world) {
      const c = world.cam;
      cam.dist = cam.tDist = c.dist;
      cam.yaw = cam.tYaw = c.yaw;
      cam.pitch = cam.tPitch = c.pitch;
      cam.fov = cam.tFov = c.fov;
      cam.target = c.target.slice();
      cam.tTarget = c.target.slice();
      cam.velYaw = 0;
      cam.velPitch = 0;
      cam.directorT = 0;
      recomputeBasis();
    }

    function setTarget(patch) {
      if (patch.dist !== undefined) cam.tDist = patch.dist;
      if (patch.yaw !== undefined) cam.tYaw = patch.yaw;
      if (patch.pitch !== undefined) cam.tPitch = patch.pitch;
      if (patch.fov !== undefined) cam.tFov = patch.fov;
      if (patch.target) cam.tTarget = patch.target.slice();
    }

    function recomputeBasis() {
      const cp = Math.cos(cam.pitch);
      const sp = Math.sin(cam.pitch);
      const cy = Math.cos(cam.yaw);
      const sy = Math.sin(cam.yaw);

      const ox = cam.dist * cp * sy;
      const oy = cam.dist * sp;
      const oz = cam.dist * cp * cy;

      cam.pos = [cam.target[0] + ox, cam.target[1] + oy, cam.target[2] + oz];

      let fx = cam.target[0] - cam.pos[0];
      let fy = cam.target[1] - cam.pos[1];
      let fz = cam.target[2] - cam.pos[2];
      const fl = Math.hypot(fx, fy, fz) || 1;
      fx /= fl; fy /= fl; fz /= fl;
      cam.fwd = [fx, fy, fz];

      // right = normalize(cross(fwd, worldUp))
      let rx = -fz;
      let ry = 0;
      let rz = fx;
      const rl = Math.hypot(rx, ry, rz) || 1;
      rx /= rl; ry /= rl; rz /= rl;
      cam.right = [rx, ry, rz];

      // up = cross(right, fwd)
      cam.up = [
        ry * fz - rz * fy,
        rz * fx - rx * fz,
        rx * fy - ry * fx,
      ];
    }

    function update(dt, world, directorMode, paused) {
      const clampedDt = Math.min(dt, 0.05);

      if (cam.manualOverrideTimer > 0) {
        cam.manualOverrideTimer = Math.max(0, cam.manualOverrideTimer - clampedDt);
      }

      // Keyboard free-orbit / zoom control
      const speed = (cam.keys.has('ShiftLeft') || cam.keys.has('ShiftRight')) ? 2.4 : 1.0;
      if (cam.keys.has('KeyA') || cam.keys.has('ArrowLeft')) { cam.tYaw -= clampedDt * 1.1 * speed; cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyD') || cam.keys.has('ArrowRight')) { cam.tYaw += clampedDt * 1.1 * speed; cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyW') || cam.keys.has('ArrowUp')) { cam.tDist = Math.max(2.6, cam.tDist - clampedDt * 5.2 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyS') || cam.keys.has('ArrowDown')) { cam.tDist = Math.min(34.0, cam.tDist + clampedDt * 5.2 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyQ')) { cam.tPitch = Math.max(-1.35, cam.tPitch - clampedDt * 0.8 * speed); cam.manualOverrideTimer = 6; }
      if (cam.keys.has('KeyE')) { cam.tPitch = Math.min(1.35, cam.tPitch + clampedDt * 0.8 * speed); cam.manualOverrideTimer = 6; }

      if (directorMode && world.directorPath && world.directorPath.length >= 2) {
        cam.directorT += clampedDt * 0.068;
        const pts = world.directorPath;
        const n = pts.length;
        const u = (cam.directorT % n);
        const i0 = Math.floor(u);
        const i1 = (i0 + 1) % n;
        const f = u - i0;
        const ease = f * f * (3 - 2 * f);
        const a = pts[i0], b = pts[i1];
        cam.tDist = a.dist + (b.dist - a.dist) * ease;
        cam.tYaw = a.yaw + (b.yaw - a.yaw) * ease;
        cam.tPitch = a.pitch + (b.pitch - a.pitch) * ease;
        cam.tFov = a.fov + (b.fov - a.fov) * ease;
        cam.tTarget = [
          a.target[0] + (b.target[0] - a.target[0]) * ease,
          a.target[1] + (b.target[1] - a.target[1]) * ease,
          a.target[2] + (b.target[2] - a.target[2]) * ease,
        ];
      } else if (!cam.dragging && cam.autoOrbit && !paused && cam.manualOverrideTimer <= 0) {
        const rate = (world.id === 'hyperion' || world.id === 'cycles') ? 0.0 : world.id === 'oceanus' ? 0.025 : 0.055;
        cam.tYaw += clampedDt * rate;
        if (world.id === 'gargantua') {
          cam.tPitch = cam.tPitch * 0.996 + (0.145 + Math.sin(performance.now() * 0.00018) * 0.05) * 0.004;
        }
      }

      if (!cam.dragging) {
        cam.tYaw += cam.velYaw * clampedDt;
        cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch + cam.velPitch * clampedDt));
        cam.velYaw *= Math.pow(0.06, clampedDt);
        cam.velPitch *= Math.pow(0.06, clampedDt);
      }

      if (!directorMode && !(cam.keys.has('ShiftLeft') || cam.keys.has('ShiftRight')) && world && world.cam) {
        cam.tFov += (world.cam.fov - cam.tFov) * Math.min(1, clampedDt * 2.2);
      }

      cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch));
      cam.tDist = Math.max(2.6, Math.min(34.0, cam.tDist));
      cam.tFov = Math.max(28, Math.min(86, cam.tFov));

      const k = 1.0 - Math.exp(-clampedDt * 6.5);
      cam.dist += (cam.tDist - cam.dist) * k;
      cam.yaw += (cam.tYaw - cam.yaw) * k;
      cam.pitch += (cam.tPitch - cam.pitch) * k;
      cam.fov += (cam.tFov - cam.fov) * k;
      for (let i = 0; i < 3; i++) cam.target[i] += (cam.tTarget[i] - cam.target[i]) * k;

      recomputeBasis();
    }

    function bindCanvas(canvas) {
      canvas.addEventListener('pointerdown', (e) => {
        if (e.button !== 0) return;
        cam.dragging = true;
        cam.lastX = e.clientX;
        cam.lastY = e.clientY;
        cam.velYaw = 0;
        cam.velPitch = 0;
        cam.manualOverrideTimer = 10;
        canvas.setPointerCapture(e.pointerId);
      });
      canvas.addEventListener('pointermove', (e) => {
        if (!cam.dragging) return;
        const dx = e.clientX - cam.lastX;
        const dy = e.clientY - cam.lastY;
        cam.lastX = e.clientX;
        cam.lastY = e.clientY;
        cam.tYaw -= dx * 0.0055;
        cam.tPitch = Math.max(-1.38, Math.min(1.38, cam.tPitch + dy * 0.0048));
        cam.velYaw = -dx * 0.16;
        cam.velPitch = dy * 0.13;
      });
      const endDrag = () => { cam.dragging = false; };
      canvas.addEventListener('pointerup', endDrag);
      canvas.addEventListener('pointercancel', endDrag);
      canvas.addEventListener('wheel', (e) => {
        e.preventDefault();
        cam.tDist = Math.max(2.6, Math.min(34.0, cam.tDist * (1 + Math.sign(e.deltaY) * 0.09)));
        cam.manualOverrideTimer = 10;
      }, { passive: false });

      window.addEventListener('keydown', (e) => {
        if (e.target && (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA')) return;
        cam.keys.add(e.code);
      });
      window.addEventListener('keyup', (e) => cam.keys.delete(e.code));
    }

    // Project 3D world point -> screen pixel [x, y, depth, visible]
    function project(wx, wy, wz, width, height) {
      const rx = wx - cam.pos[0];
      const ry = wy - cam.pos[1];
      const rz = wz - cam.pos[2];
      const z = rx * cam.fwd[0] + ry * cam.fwd[1] + rz * cam.fwd[2];
      if (z <= 0.15) return [0, 0, z, false];
      const x = rx * cam.right[0] + ry * cam.right[1] + rz * cam.right[2];
      const y = rx * cam.up[0] + ry * cam.up[1] + rz * cam.up[2];
      const tanHalf = Math.tan(cam.fov * Math.PI / 360);
      const aspect = width / Math.max(height, 1);
      const ndcX = x / (z * tanHalf * aspect);
      const ndcY = y / (z * tanHalf);
      return [
        (ndcX * 0.5 + 0.5) * width,
        (0.5 - ndcY * 0.5) * height,
        z,
        Math.abs(ndcX) < 1.35 && Math.abs(ndcY) < 1.35,
      ];
    }

    return { cam, snapToWorld, setTarget, update, bindCanvas, project };
  }

  return { create };
})();
