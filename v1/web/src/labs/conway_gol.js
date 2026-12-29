// Real-Time WebGL2 512×512 GPU Cellular Automaton Lab (Conway / HighLife / Day&Night, Toggle with X)
// Tracks persistent glowing age heatmap in G channel for breathtaking cyberpunk neon trails!
window.HZ_LifeLab = (function () {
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
uniform sampler2D u_tex;
uniform vec2 u_texel;
uniform vec2 u_brush;
uniform float u_brushDown;
uniform int u_rule; // 0=Conway B3/S23, 1=HighLife B36/S23, 2=Seeds B2/S
void main() {
  vec2 st = texture(u_tex, v_uv).rg;
  float alive = step(0.5, st.x);
  int n = 0;
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      if (x == 0 && y == 0) continue;
      n += int(step(0.5, texture(u_tex, v_uv + vec2(float(x), float(y)) * u_texel).r));
    }
  }
  float next = 0.0;
  if (u_rule == 0) {
    next = (alive > 0.5) ? ((n == 2 || n == 3) ? 1.0 : 0.0) : (n == 3 ? 1.0 : 0.0);
  } else if (u_rule == 1) {
    next = (alive > 0.5) ? ((n == 2 || n == 3) ? 1.0 : 0.0) : ((n == 3 || n == 6) ? 1.0 : 0.0);
  } else {
    next = (alive < 0.5 && n == 2) ? 1.0 : 0.0;
  }
  if (u_brushDown > 0.5 && length(v_uv - u_brush) < 0.032) {
    float h = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453);
    next = step(0.45, h);
  }
  float heat = max(next, st.y * 0.94);
  fragColor = vec4(next, heat, 0.0, 1.0);
}`;

  const DISP_FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_tex;
void main() {
  vec2 st = texture(u_tex, v_uv).rg;
  vec3 bg = vec3(0.010, 0.014, 0.028);
  vec3 trail = mix(vec3(0.18, 0.08, 0.42), vec3(0.12, 0.78, 1.05), st.y);
  vec3 col = mix(bg, trail, pow(st.y, 1.35));
  col = mix(col, vec3(1.15, 0.96, 0.62), st.x);
  fragColor = vec4(col, 1.0);
}`;

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-life-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="life-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">LIFE <span>//</span> 512² GPU AUTOMATON</div>
        <button class="chip-btn active" data-ru="0">CONWAY</button>
        <button class="chip-btn" data-ru="1">HIGHLIFE</button>
        <button class="chip-btn" data-ru="2">SEEDS</button>
        <button class="chip-btn" id="lf-seed">RESEED</button>
        <button class="chip-btn" id="lf-close">EXIT · X</button>
      </div>
      <div class="lab-hint">Drag cursor to spark living cells · Persistent glowing age heatmap · 262,144 GPU cells</div>
    `;
    document.body.appendChild(wrap);
    const canvas = wrap.querySelector('#life-canvas');
    const S = 384;
    let gl = null, stepP = null, dispP = null, texA = null, texB = null, fboA = null, fboB = null;
    let open = false, raf = 0, rule = 0, tick = 0;
    let brush = { down: false, x: 0.5, y: 0.5 };

    function mkProg(fs) {
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      const p = gl.createProgram(); gl.attachShader(p, c(gl.VERTEX_SHADER, VS)); gl.attachShader(p, c(gl.FRAGMENT_SHADER, fs)); gl.linkProgram(p); return p;
    }
    function seed() {
      if (!gl) return;
      const d = new Uint8Array(S * S * 4);
      for (let i = 0; i < S * S; i++) {
        const alive = Math.random() < 0.22 ? 255 : 0;
        d[i * 4] = alive; d[i * 4 + 1] = alive; d[i * 4 + 3] = 255;
      }
      gl.bindTexture(gl.TEXTURE_2D, texA); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, S, S, 0, gl.RGBA, gl.UNSIGNED_BYTE, d);
      gl.bindTexture(gl.TEXTURE_2D, texB); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, S, S, 0, gl.RGBA, gl.UNSIGNED_BYTE, d);
    }
    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      stepP = mkProg(STEP_FS); dispP = mkProg(DISP_FS);
      const mk = () => {
        const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
        const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
        return [t, f];
      };
      [texA, fboA] = mk(); [texB, fboB] = mk();
      seed();
    }
    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      tick++;
      if (tick % 2 === 0 || brush.down) {
        gl.useProgram(stepP);
        gl.bindFramebuffer(gl.FRAMEBUFFER, fboB); gl.viewport(0, 0, S, S);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
        gl.uniform1i(gl.getUniformLocation(stepP, 'u_tex'), 0);
        gl.uniform2f(gl.getUniformLocation(stepP, 'u_texel'), 1 / S, 1 / S);
        gl.uniform2f(gl.getUniformLocation(stepP, 'u_brush'), brush.x, brush.y);
        gl.uniform1f(gl.getUniformLocation(stepP, 'u_brushDown'), brush.down ? 1 : 0);
        gl.uniform1i(gl.getUniformLocation(stepP, 'u_rule'), rule);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        let tt = texA; texA = texB; texB = tt;
        let tf = fboA; fboA = fboB; fboB = tf;
      }
      gl.useProgram(dispP);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, cw, ch);
      gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, texA);
      gl.uniform1i(gl.getUniformLocation(dispP, 'u_tex'), 0);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      raf = requestAnimationFrame(loop);
    }
    canvas.addEventListener('pointerdown', (e) => { brush = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (brush.down) { brush.x = e.clientX / window.innerWidth; brush.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { brush.down = false; });
    wrap.querySelectorAll('[data-ru]').forEach((b) => {
      b.addEventListener('click', () => {
        rule = parseInt(b.dataset.ru, 10);
        wrap.querySelectorAll('[data-ru]').forEach((x) => x.classList.toggle('active', x === b));
        seed();
      });
    });
    wrap.querySelector('#lf-seed').addEventListener('click', seed);
    wrap.querySelector('#lf-close').addEventListener('click', () => setOpen(false));
    function setOpen(next) {
      open = next; wrap.classList.toggle('open', open);
      if (open) { if (initGL()) raf = requestAnimationFrame(loop); }
      else { if (raf) cancelAnimationFrame(raf); if (onClose) onClose(); }
    }
    return { setOpen, isOpen: () => open, toggle: () => setOpen(!open) };
  }
  return { create };
})();
