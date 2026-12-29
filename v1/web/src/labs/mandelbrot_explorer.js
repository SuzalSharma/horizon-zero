// Interactive WebGL2 Deep-Zoom Mandelbrot / Burning Ship / Julia Explorer (Toggle with Z)
// Scroll to zoom infinitely around cursor · Drag to pan · 4 Cosine Palettes · Auto-Zoom Tour!
window.HZ_FractalZoom = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos * 2.0 - 1.0;
  gl_Position = vec4(v_uv, 0.0, 1.0);
}`;

  const FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform vec2 u_res;
uniform vec2 u_center;
uniform float u_zoom;
uniform float u_time;
uniform int u_mode; // 0=mandelbrot, 1=burning ship, 2=julia morph
uniform int u_pal;

vec3 pal(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
  return a + b * cos(6.2831853 * (c * t + d));
}

void main() {
  float asp = u_res.x / max(u_res.y, 1.0);
  vec2 uv = vec2(v_uv.x * asp, v_uv.y);
  vec2 c = u_center + uv / u_zoom;
  vec2 z = (u_mode == 2) ? c : vec2(0.0);
  if (u_mode == 2) {
    c = vec2(-0.745 + 0.12 * cos(u_time * 0.25), 0.186 + 0.12 * sin(u_time * 0.31));
  }

  float iter = 0.0;
  const float MAX_I = 180.0;
  for (int i = 0; i < 180; i++) {
    if (dot(z, z) > 256.0) break;
    if (u_mode == 1) z = abs(z);
    z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c;
    iter += 1.0;
  }

  if (iter >= MAX_I) {
    fragColor = vec4(0.01, 0.012, 0.024, 1.0);
    return;
  }
  float smoothI = iter - log2(max(log2(max(dot(z, z), 1.001)), 0.001)) + 4.0;
  float edgeGlow = smoothstep(2.0, 26.0, smoothI);
  float t = smoothI * 0.032 + u_time * 0.03;
  vec3 deepBg = vec3(0.008, 0.016, 0.046);
  vec3 col;
  if (u_pal == 0) {
    // Deep sapphire cosmos -> electric cobalt -> burnt copper -> incandescent gold!
    vec3 cA = mix(vec3(0.04, 0.16, 0.58), vec3(0.08, 0.62, 0.96), 0.5 + 0.5 * sin(t * 5.2));
    vec3 cB = mix(vec3(0.88, 0.32, 0.08), vec3(1.18, 0.86, 0.34), 0.5 + 0.5 * cos(t * 4.4));
    col = mix(cA, cB, smoothstep(0.25, 0.85, 0.5 + 0.5 * sin(t * 2.8 - 1.1)));
    col = mix(deepBg, col, edgeGlow);
  }
  else if (u_pal == 1) col = mix(deepBg, pal(t, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.00, 0.15, 0.38)), edgeGlow);
  else if (u_pal == 2) col = mix(vec3(0.018, 0.008, 0.028), pal(t, vec3(0.5), vec3(0.5), vec3(1.0), vec3(0.30, 0.20, 0.20)), edgeGlow);
  else col = mix(vec3(0.010, 0.014, 0.022), pal(t, vec3(0.5), vec3(0.5), vec3(1.0, 1.0, 0.5), vec3(0.80, 0.90, 0.30)), edgeGlow);
  fragColor = vec4(col, 1.0);
}`;

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-zoom-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="zoom-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">FRACTAL <span>//</span> DEEP-ZOOM EXPLORER</div>
        <button class="chip-btn active" data-m="0">MANDELBROT</button>
        <button class="chip-btn" data-m="1">BURNING SHIP</button>
        <button class="chip-btn" data-m="2">JULIA MORPH</button>
        <button class="chip-btn" id="fz-dive">AUTO DIVE</button>
        <button class="chip-btn" id="fz-pal">PALETTE</button>
        <button class="chip-btn" id="fz-reset">RESET</button>
        <button class="chip-btn" id="fz-close">EXIT · Z</button>
      </div>
      <div class="lab-hint" id="fz-hint">Scroll to zoom · Drag to pan · Smooth logarithmic escape coloring</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#zoom-canvas');
    let gl = null, prog = null, loc = {};
    let open = false, raf = 0, mode = 0, pal = 0, autoDive = false;
    let cx = -0.74364388, cy = 0.13182590, zoom = 0.72;
    let drag = false, lx = 0, ly = 0;

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      prog = gl.createProgram();
      gl.attachShader(prog, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(prog, c(gl.FRAGMENT_SHADER, FS));
      gl.linkProgram(prog);
      ['u_res','u_center','u_zoom','u_time','u_mode','u_pal'].forEach((k) => { loc[k] = gl.getUniformLocation(prog, k); });
    }

    function loop(ts) {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      if (autoDive) {
        zoom *= 1.018;
        if (zoom > 22000) zoom = 0.72;
      }
      gl.useProgram(prog);
      gl.viewport(0, 0, cw, ch);
      gl.uniform2f(loc.u_res, cw, ch);
      gl.uniform2f(loc.u_center, cx, cy);
      gl.uniform1f(loc.u_zoom, zoom);
      gl.uniform1f(loc.u_time, ts * 0.001);
      gl.uniform1i(loc.u_mode, mode);
      gl.uniform1i(loc.u_pal, pal);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      wrap.querySelector('#fz-hint').textContent = `ZOOM ×${zoom.toFixed(zoom < 10 ? 2 : 0)} · CENTER (${cx.toFixed(5)}, ${cy.toFixed(5)}) · Scroll to zoom · Drag to pan`;
      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { drag = true; lx = e.clientX; ly = e.clientY; });
    canvas.addEventListener('pointermove', (e) => {
      if (!drag) return;
      const dx = (e.clientX - lx) / (window.innerHeight * 0.5 * zoom);
      const dy = (e.clientY - ly) / (window.innerHeight * 0.5 * zoom);
      cx -= dx; cy += dy;
      lx = e.clientX; ly = e.clientY;
    });
    window.addEventListener('pointerup', () => { drag = false; });
    canvas.addEventListener('wheel', (e) => {
      e.preventDefault();
      zoom = Math.max(0.35, Math.min(80000, zoom * (e.deltaY < 0 ? 1.24 : 0.80)));
    }, { passive: false });

    wrap.querySelectorAll('[data-m]').forEach((b) => {
      b.addEventListener('click', () => {
        mode = parseInt(b.dataset.m, 10);
        wrap.querySelectorAll('[data-m]').forEach((x) => x.classList.toggle('active', x === b));
        if (mode === 0) { cx = -0.74364388; cy = 0.13182590; zoom = 0.72; }
        else if (mode === 1) { cx = -1.755; cy = 0.032; zoom = 14.0; }
        else { cx = 0; cy = 0; zoom = 0.75; }
      });
    });
    wrap.querySelector('#fz-dive').addEventListener('click', (e) => { autoDive = !autoDive; e.target.classList.toggle('active', autoDive); });
    wrap.querySelector('#fz-pal').addEventListener('click', () => { pal = (pal + 1) % 4; });
    wrap.querySelector('#fz-reset').addEventListener('click', () => { zoom = 0.72; autoDive = false; });
    wrap.querySelector('#fz-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
