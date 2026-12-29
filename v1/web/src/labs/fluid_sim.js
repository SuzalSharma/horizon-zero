// Real-Time WebGL2 Ping-Pong Stable-Fluids Navier-Stokes Plasma Lab (Toggle with U / FLUID)
// Multi-pass Eulerian solver: Advection -> Curl -> Vorticity Confinement -> Divergence
// -> 16-iter Jacobi Pressure Poisson -> Gradient Subtraction -> Iridescent Blackbody Dye Render!
window.HZ_FluidLab = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const SPLAT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_target;
uniform vec2 u_point;
uniform vec3 u_color;
uniform float u_radius;
uniform float u_aspect;
void main() {
  vec2 p = v_uv - u_point;
  p.x *= u_aspect;
  vec3 splat = exp(-dot(p, p) / max(u_radius, 1e-5)) * u_color;
  fragColor = vec4(texture(u_target, v_uv).rgb + splat, 1.0);
}`;

  const ADVECT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform sampler2D u_src;
uniform vec2 u_texel;
uniform float u_dt;
uniform float u_dissip;
void main() {
  vec2 coord = v_uv - u_dt * texture(u_vel, v_uv).xy * u_texel;
  fragColor = vec4(texture(u_src, clamp(coord, 0.002, 0.998)).rgb * u_dissip, 1.0);
}`;

  const CURL_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_vel, v_uv - vec2(u_texel.x, 0.0)).y;
  float R = texture(u_vel, v_uv + vec2(u_texel.x, 0.0)).y;
  float T = texture(u_vel, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_vel, v_uv - vec2(0.0, u_texel.y)).x;
  fragColor = vec4(0.5 * (R - L - T + B), 0.0, 0.0, 1.0);
}`;

  const VORT_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform sampler2D u_curl;
uniform vec2 u_texel;
uniform float u_curlAmt;
uniform float u_dt;
void main() {
  float L = texture(u_curl, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_curl, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_curl, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_curl, v_uv - vec2(0.0, u_texel.y)).x;
  float C = texture(u_curl, v_uv).x;
  vec2 force = 0.5 * vec2(abs(T) - abs(B), abs(R) - abs(L));
  force /= length(force) + 1e-4;
  force *= u_curlAmt * C;
  force.y *= -1.0;
  vec2 vel = texture(u_vel, v_uv).xy + force * u_dt;
  fragColor = vec4(clamp(vel, -1000.0, 1000.0), 0.0, 1.0);
}`;

  const DIV_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_vel, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_vel, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_vel, v_uv + vec2(0.0, u_texel.y)).y;
  float B = texture(u_vel, v_uv - vec2(0.0, u_texel.y)).y;
  fragColor = vec4(0.5 * (R - L + T - B), 0.0, 0.0, 1.0);
}`;

  const PRESS_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_press;
uniform sampler2D u_div;
uniform vec2 u_texel;
void main() {
  float L = texture(u_press, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_press, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_press, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_press, v_uv - vec2(0.0, u_texel.y)).x;
  float div = texture(u_div, v_uv).x;
  fragColor = vec4((L + R + B + T - div) * 0.25, 0.0, 0.0, 1.0);
}`;

  const GRAD_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_press;
uniform sampler2D u_vel;
uniform vec2 u_texel;
void main() {
  float L = texture(u_press, v_uv - vec2(u_texel.x, 0.0)).x;
  float R = texture(u_press, v_uv + vec2(u_texel.x, 0.0)).x;
  float T = texture(u_press, v_uv + vec2(0.0, u_texel.y)).x;
  float B = texture(u_press, v_uv - vec2(0.0, u_texel.y)).x;
  vec2 v = texture(u_vel, v_uv).xy - vec2(R - L, T - B);
  fragColor = vec4(v, 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_dye;
uniform sampler2D u_vel;
void main() {
  vec3 c = texture(u_dye, v_uv).rgb;
  // Subtle velocity sheen makes vortices shimmer like liquid mercury plasma
  float spd = length(texture(u_vel, v_uv).xy) * 0.008;
  c = c + c * clamp(spd, 0.0, 0.8) * 0.45;
  c = max(c, 0.0);
  // Crisp high-saturation color curve (keeps fiery oranges & crimsons instead of pale cream!)
  c = pow(max(c, 0.0), vec3(1.18)) * 0.72;
  c = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
  vec3 bg = vec3(0.012, 0.016, 0.032);
  c = mix(bg, pow(c, vec3(1.0 / 1.95)), clamp(length(c) * 1.6, 0.0, 1.0));
  fragColor = vec4(c, 1.0);
}`;

  const PALETTES = [
    { name: 'SOLAR PLASMA', cols: [[1.0, 0.18, 0.02], [1.0, 0.52, 0.04], [0.85, 0.04, 0.24]] },
    { name: 'BIOLUMINESCENT', cols: [[0.04, 0.85, 0.82], [0.12, 0.38, 1.0], [0.62, 0.08, 0.96]] },
    { name: 'CYBER NEON', cols: [[1.0, 0.12, 0.52], [0.08, 0.84, 1.0], [0.52, 0.12, 1.0]] },
    { name: 'QUANTUM GOLD', cols: [[0.96, 0.58, 0.10], [0.12, 0.64, 0.96], [0.95, 0.32, 0.12]] },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-fluid-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="fluid-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">NAVIER-STOKES <span>//</span> GPU PLASMA FLUID</div>
        <button class="chip-btn active" id="fl-storm">STORM</button>
        <button class="chip-btn" id="fl-burst">BURST</button>
        <button class="chip-btn" id="fl-pal">SOLAR PLASMA</button>
        <button class="chip-btn" id="fl-clear">CLEAR</button>
        <button class="chip-btn" id="fl-close">EXIT · U</button>
      </div>
      <div class="lab-hint">Drag cursor to carve incompressible vortices · 16-iter Jacobi Poisson · RGBA16F Ping-Pong</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#fluid-canvas');
    let gl = null, progs = null, simW = 256, simH = 144, dyeW = 512, dyeH = 288;
    let vel = null, dye = null, press = null, divF = null, curlF = null, vao = null;
    let open = false, storm = true, palIdx = 0, raf = 0, lastTs = 0, stormT = 0;
    let ptr = { down: false, x: 0.5, y: 0.5, dx: 0, dy: 0 };

    function makeProg(fsSrc) {
      const c = (t, s) => {
        const sh = gl.createShader(t);
        gl.shaderSource(sh, s);
        gl.compileShader(sh);
        return sh;
      };
      const p = gl.createProgram();
      gl.attachShader(p, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(p, c(gl.FRAGMENT_SHADER, fsSrc));
      gl.linkProgram(p);
      return p;
    }

    function makeFBO(w, h, intFmt, type) {
      const tex = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texImage2D(gl.TEXTURE_2D, 0, intFmt, w, h, 0, gl.RGBA, type, null);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      const fbo = gl.createFramebuffer();
      gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
      return { tex, fbo, w, h };
    }

    function makeDouble(w, h, intFmt, type) {
      let a = makeFBO(w, h, intFmt, type);
      let b = makeFBO(w, h, intFmt, type);
      return { get read() { return a; }, get write() { return b; }, swap() { const t = a; a = b; b = t; } };
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      const extF = gl.getExtension('EXT_color_buffer_float');
      const extH = gl.getExtension('EXT_color_buffer_half_float');
      let intFmt = gl.RGBA8, type = gl.UNSIGNED_BYTE;
      if (extF) { intFmt = gl.RGBA16F; type = gl.HALF_FLOAT; }
      else if (extH) { intFmt = gl.RGBA16F; type = gl.HALF_FLOAT; }
      // Quick FBO completeness probe
      const t = makeFBO(4, 4, intFmt, type);
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) {
        intFmt = gl.RGBA8; type = gl.UNSIGNED_BYTE;
      }
      gl.deleteTexture(t.tex); gl.deleteFramebuffer(t.fbo);

      vao = gl.createVertexArray();
      gl.bindVertexArray(vao);
      progs = {
        splat: makeProg(SPLAT_FS),
        advect: makeProg(ADVECT_FS),
        curl: makeProg(CURL_FS),
        vort: makeProg(VORT_FS),
        div: makeProg(DIV_FS),
        press: makeProg(PRESS_FS),
        grad: makeProg(GRAD_FS),
        disp: makeProg(DISP_FS),
      };
      vel = makeDouble(simW, simH, intFmt, type);
      dye = makeDouble(dyeW, dyeH, intFmt, type);
      press = makeDouble(simW, simH, intFmt, type);
      divF = makeFBO(simW, simH, intFmt, type);
      curlF = makeFBO(simW, simH, intFmt, type);
      return true;
    }

    function bind(p, target) {
      gl.useProgram(p);
      gl.bindFramebuffer(gl.FRAMEBUFFER, target ? target.fbo : null);
      gl.viewport(0, 0, target ? target.w : canvas.width, target ? target.h : canvas.height);
    }

    function splat(x, y, vx, vy, col, rad = 0.0042) {
      if (!gl) return;
      const asp = canvas.width / Math.max(canvas.height, 1);
      bind(progs.splat, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.splat, 'u_target'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.splat, 'u_point'), x, y);
      gl.uniform3f(gl.getUniformLocation(progs.splat, 'u_color'), vx, vy, 0);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_radius'), rad);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_aspect'), asp);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      bind(progs.splat, dye.write);
      gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.uniform3f(gl.getUniformLocation(progs.splat, 'u_color'), col[0], col[1], col[2]);
      gl.uniform1f(gl.getUniformLocation(progs.splat, 'u_radius'), rad * 1.35);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      dye.swap();
    }

    function burst() {
      const cols = PALETTES[palIdx].cols;
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2 + Math.random() * 0.4;
        const c = cols[i % cols.length];
        splat(0.5 + Math.cos(a) * 0.14, 0.5 + Math.sin(a) * 0.14, Math.cos(a) * 420, Math.sin(a) * 420, [c[0] * 2.2, c[1] * 2.2, c[2] * 2.2], 0.005);
      }
    }

    function clearAll() {
      if (!gl) return;
      [vel.read, vel.write, dye.read, dye.write, press.read, press.write].forEach((f) => {
        gl.bindFramebuffer(gl.FRAMEBUFFER, f.fbo);
        gl.clearColor(0, 0, 0, 1);
        gl.clear(gl.COLOR_BUFFER_BIT);
      });
    }

    function step(ts) {
      if (!open || !gl || gl.isContextLost()) return;
      const dt = Math.min(0.025, Math.max(0.005, (ts - (lastTs || ts)) / 1000));
      lastTs = ts;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr);
      const ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }

      gl.bindVertexArray(vao);
      const cols = PALETTES[palIdx].cols;

      if (storm) {
        stormT += dt;
        // Twin counter-orbiting swirling plasma jets!
        for (let k = 0; k < 2; k++) {
          const ang = stormT * (k === 0 ? 1.15 : -0.92) + k * Math.PI;
          const x = 0.5 + Math.cos(ang) * 0.24;
          const y = 0.5 + Math.sin(ang * 1.35) * 0.22;
          const vx = -Math.sin(ang) * 280;
          const vy = Math.cos(ang * 1.35) * 280;
          const c = cols[k % cols.length];
          splat(x, y, vx, vy, [c[0] * 0.26, c[1] * 0.26, c[2] * 0.26], 0.0024);
        }
      }
      if (ptr.down && (Math.abs(ptr.dx) > 1e-4 || Math.abs(ptr.dy) > 1e-4)) {
        const c = cols[Math.floor(stormT * 1.5) % cols.length];
        splat(ptr.x, ptr.y, ptr.dx * 1650, ptr.dy * 1650, [c[0] * 0.95, c[1] * 0.95, c[2] * 0.95], 0.0034);
        ptr.dx *= 0.4; ptr.dy *= 0.4;
      }

      // Curl
      bind(progs.curl, curlF);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.curl, 'u_vel'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.curl, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // Vorticity confinement
      bind(progs.vort, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, curlF.tex);
      gl.uniform1i(gl.getUniformLocation(progs.vort, 'u_vel'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.vort, 'u_curl'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.vort, 'u_texel'), 1 / simW, 1 / simH);
      gl.uniform1f(gl.getUniformLocation(progs.vort, 'u_curlAmt'), 26.0);
      gl.uniform1f(gl.getUniformLocation(progs.vort, 'u_dt'), dt);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Divergence
      bind(progs.div, divF);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.div, 'u_vel'), 0);
      gl.uniform2f(gl.getUniformLocation(progs.div, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 16-iteration Jacobi pressure solver
      gl.useProgram(progs.press);
      gl.uniform1i(gl.getUniformLocation(progs.press, 'u_press'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.press, 'u_div'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.press, 'u_texel'), 1 / simW, 1 / simH);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, divF.tex);
      gl.activeTexture(gl.TEXTURE0);
      for (let i = 0; i < 16; i++) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, press.write.fbo);
        gl.viewport(0, 0, simW, simH);
        gl.bindTexture(gl.TEXTURE_2D, press.read.tex);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        press.swap();
      }

      // Gradient subtract (enforce incompressibility)
      bind(progs.grad, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, press.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.grad, 'u_press'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.grad, 'u_vel'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.grad, 'u_texel'), 1 / simW, 1 / simH);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Advect velocity
      bind(progs.advect, vel.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.advect, 'u_vel'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.advect, 'u_src'), 1);
      gl.uniform2f(gl.getUniformLocation(progs.advect, 'u_texel'), 1 / simW, 1 / simH);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dt'), dt);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dissip'), 0.985);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      vel.swap();

      // Advect dye
      bind(progs.advect, dye.write);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.uniform1f(gl.getUniformLocation(progs.advect, 'u_dissip'), 0.992);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      dye.swap();

      // Display pass
      bind(progs.disp, null);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, dye.read.tex);
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, vel.read.tex);
      gl.uniform1i(gl.getUniformLocation(progs.disp, 'u_dye'), 0);
      gl.uniform1i(gl.getUniformLocation(progs.disp, 'u_vel'), 1);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(step);
    }

    canvas.addEventListener('pointerdown', (e) => {
      ptr.down = true;
      ptr.x = e.clientX / window.innerWidth;
      ptr.y = 1 - e.clientY / window.innerHeight;
      ptr.dx = 0; ptr.dy = 0;
    });
    canvas.addEventListener('pointermove', (e) => {
      const nx = e.clientX / window.innerWidth;
      const ny = 1 - e.clientY / window.innerHeight;
      ptr.dx = nx - ptr.x; ptr.dy = ny - ptr.y;
      ptr.x = nx; ptr.y = ny;
    });
    window.addEventListener('pointerup', () => { ptr.down = false; });

    wrap.querySelector('#fl-storm').addEventListener('click', (e) => {
      storm = !storm;
      e.target.classList.toggle('active', storm);
    });
    wrap.querySelector('#fl-burst').addEventListener('click', burst);
    wrap.querySelector('#fl-pal').addEventListener('click', (e) => {
      palIdx = (palIdx + 1) % PALETTES.length;
      e.target.textContent = PALETTES[palIdx].name;
      burst();
    });
    wrap.querySelector('#fl-clear').addEventListener('click', clearAll);
    wrap.querySelector('#fl-close').addEventListener('click', () => setOpen(false));

    function setOpen(next) {
      open = next;
      wrap.classList.toggle('open', open);
      if (open) {
        if (!initGL()) return;
        clearAll();
        burst();
        lastTs = 0;
        raf = requestAnimationFrame(step);
      } else {
        if (raf) cancelAnimationFrame(raf);
        if (onClose) onClose();
      }
    }

    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
