// Real-Time WebGL2 Gray-Scott Turing Reaction-Diffusion Morphogenesis Lab (Toggle with B)
// Integrates ∂U/∂t = Du∇²U - UV² + F(1-U), ∂V/∂t = Dv∇²V + UV² - (F+k)V (10 sub-steps/frame!)
// Rendered as 3D bump-shaded iridescent alien biological coral & living maze tissue!
window.HZ_TuringLab = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const STEP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_state;
uniform vec2 u_texel;
uniform float u_f;
uniform float u_k;
uniform vec2 u_brush;
uniform float u_brushDown;
void main() {
  vec2 s = texture(u_state, v_uv).rg;
  float u = s.x, v = s.y;
  // 9-point isotropic Laplacian stencil
  vec2 lap = -u * vec2(1.0, 0.0) - v * vec2(0.0, 1.0);
  lap += (texture(u_state, v_uv + vec2( u_texel.x, 0.0)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x, 0.0)).rg
        + texture(u_state, v_uv + vec2(0.0,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2(0.0, -u_texel.y)).rg) * 0.2;
  lap += (texture(u_state, v_uv + vec2( u_texel.x,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x,  u_texel.y)).rg
        + texture(u_state, v_uv + vec2( u_texel.x, -u_texel.y)).rg
        + texture(u_state, v_uv + vec2(-u_texel.x, -u_texel.y)).rg) * 0.05;
  float uvv = u * v * v;
  float nu = u + (1.0 * lap.x - uvv + u_f * (1.0 - u));
  float nv = v + (0.5 * lap.y + uvv - (u_f + u_k) * v);
  if (u_brushDown > 0.5 && length(v_uv - u_brush) < 0.032) nv = 0.85;
  fragColor = vec4(clamp(nu, 0.0, 1.0), clamp(nv, 0.0, 1.0), 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_state;
uniform vec2 u_texel;
uniform int u_theme;
void main() {
  float v0 = texture(u_state, v_uv).g;
  float vx = texture(u_state, v_uv + vec2(u_texel.x * 1.5, 0.0)).g;
  float vy = texture(u_state, v_uv + vec2(0.0, u_texel.y * 1.5)).g;
  vec3 n = normalize(vec3((v0 - vx) * 18.0, (v0 - vy) * 18.0, 1.0));
  vec3 l = normalize(vec3(0.55, 0.65, 0.72));
  float diff = max(dot(n, l), 0.0);
  float spec = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 28.0);
  float ridge = smoothstep(0.10, 0.42, v0);
  vec3 a = (u_theme == 0) ? vec3(0.04, 0.14, 0.24) : (u_theme == 1) ? vec3(0.08, 0.04, 0.14) : vec3(0.06, 0.05, 0.03);
  vec3 b = (u_theme == 0) ? vec3(0.18, 0.96, 0.84) : (u_theme == 1) ? vec3(0.95, 0.28, 0.68) : vec3(1.05, 0.78, 0.28);
  vec3 c = (u_theme == 0) ? vec3(0.92, 0.45, 0.95) : (u_theme == 1) ? vec3(0.28, 0.88, 1.05) : vec3(0.24, 0.85, 0.95);
  vec3 col = mix(a, mix(b, c, smoothstep(0.24, 0.52, v0)), ridge) * (0.35 + 0.95 * diff);
  col += vec3(0.9, 0.95, 1.0) * spec * 0.55 * ridge;
  fragColor = vec4(col, 1.0);
}`;

  const REGIMES = [
    { name: 'CORAL', f: 0.0545, k: 0.062, theme: 0 },
    { name: 'MITOSIS', f: 0.0367, k: 0.0649, theme: 1 },
    { name: 'SOLITONS', f: 0.030, k: 0.060, theme: 2 },
    { name: 'MAZE', f: 0.029, k: 0.057, theme: 0 },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-turing-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="turing-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">TURING <span>//</span> GRAY-SCOTT MORPHOGENESIS</div>
        ${REGIMES.map((r, i) => `<button class="chip-btn ${i === 0 ? 'active' : ''}" data-reg="${i}">${r.name}</button>`).join('')}
        <button class="chip-btn" id="tu-seed">RESEED</button>
        <button class="chip-btn" id="tu-close">EXIT · B</button>
      </div>
      <div class="lab-hint">Paint living reaction-diffusion biology with cursor · 10 PDE sub-steps/frame · Bump-lit RGBA16F</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#turing-canvas');
    let gl = null, stepP = null, dispP = null, fboA = null, fboB = null, texA = null, texB = null;
    let useFloat = false;
    const W = 256, H = 256;
    let open = false, raf = 0, regIdx = 0;
    let brush = { down: false, x: 0.5, y: 0.5 };

    function mkProg(fsSrc) {
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      const p = gl.createProgram(); gl.attachShader(p, c(gl.VERTEX_SHADER, VS)); gl.attachShader(p, c(gl.FRAGMENT_SHADER, fsSrc)); gl.linkProgram(p); return p;
    }

    function seed() {
      if (!gl || gl.isContextLost()) return;
      const count = W * H * 4;
      const fdata = useFloat ? new Float32Array(count) : null;
      const bdata = useFloat ? null : new Uint8Array(count);
      for (let i = 0; i < W * H; i++) {
        if (useFloat) { fdata[i * 4] = 1.0; fdata[i * 4 + 1] = 0.0; fdata[i * 4 + 3] = 1.0; }
        else { bdata[i * 4] = 255; bdata[i * 4 + 1] = 0; bdata[i * 4 + 3] = 255; }
      }
      for (let s = 0; s < 14; s++) {
        const cx = Math.floor(40 + Math.random() * (W - 80));
        const cy = Math.floor(40 + Math.random() * (H - 80));
        const rad = 6 + Math.floor(Math.random() * 8);
        for (let y = -rad; y <= rad; y++) {
          for (let x = -rad; x <= rad; x++) {
            if (x * x + y * y > rad * rad) continue;
            const idx = ((cy + y) * W + (cx + x)) * 4;
            if (useFloat) { fdata[idx] = 0.5; fdata[idx + 1] = 0.72 + Math.random() * 0.15; }
            else { bdata[idx] = 128; bdata[idx + 1] = Math.floor((0.72 + Math.random() * 0.15) * 255); }
          }
        }
      }
      const upload = (t) => {
        gl.bindTexture(gl.TEXTURE_2D, t);
        if (useFloat) gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, W, H, 0, gl.RGBA, gl.FLOAT, fdata);
        else gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, bdata);
      };
      upload(texA);
      upload(texB);
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      const extF = gl.getExtension('EXT_color_buffer_float');
      useFloat = Boolean(extF);
      gl.bindVertexArray(gl.createVertexArray());
      stepP = mkProg(STEP_FS);
      dispP = mkProg(DISP_FS);
      const mkTex = () => {
        const t = gl.createTexture();
        gl.bindTexture(gl.TEXTURE_2D, t);
        if (useFloat) gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, W, H, 0, gl.RGBA, gl.FLOAT, null);
        else gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
        const f = gl.createFramebuffer();
        gl.bindFramebuffer(gl.FRAMEBUFFER, f);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
        if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE && useFloat) {
          useFloat = false;
          gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, W, H, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
        }
        return [t, f];
      };
      [texA, fboA] = mkTex();
      [texB, fboB] = mkTex();
      seed();
      return true;
    }

    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      const reg = REGIMES[regIdx];

      gl.useProgram(stepP);
      gl.uniform1i(gl.getUniformLocation(stepP, 'u_state'), 0);
      gl.uniform2f(gl.getUniformLocation(stepP, 'u_texel'), 1 / W, 1 / H);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_f'), reg.f);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_k'), reg.k);
      gl.uniform2f(gl.getUniformLocation(stepP, 'u_brush'), brush.x, brush.y);
      gl.uniform1f(gl.getUniformLocation(stepP, 'u_brushDown'), brush.down ? 1 : 0);

      for (let i = 0; i < 10; i++) {
        gl.bindFramebuffer(gl.FRAMEBUFFER, fboB);
        gl.viewport(0, 0, W, H);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        let tt = texA; texA = texB; texB = tt;
        let tf = fboA; fboA = fboB; fboB = tf;
      }

      gl.useProgram(dispP);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, cw, ch);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_state'), 0);
      gl.uniform2f(gl.getUniformLocation(dispP, 'u_texel'), 1 / W, 1 / H);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_theme'), reg.theme);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { brush = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (brush.down) { brush.x = e.clientX / window.innerWidth; brush.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { brush.down = false; });

    wrap.querySelectorAll('[data-reg]').forEach((b) => {
      b.addEventListener('click', () => {
        regIdx = parseInt(b.dataset.reg, 10);
        wrap.querySelectorAll('[data-reg]').forEach((x) => x.classList.toggle('active', x === b));
        seed();
      });
    });
    wrap.querySelector('#tu-seed').addEventListener('click', seed);
    wrap.querySelector('#tu-close').addEventListener('click', () => setOpen(false));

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
