// Real-Time Physarum Slime-Mold / Emergent Cosmic-Web Swarm Lab (Toggle with L)
// 14,000 autonomous sensory agents on a 256×256 chemtrail field with WebGL2 neon glow shader!
// Emergent behaviors: Golden Mycelium, Cosmic Web, Biolume Neural Pulse, & Void Synapse!
window.HZ_Physarum = (function () {
  const VS = `#version 300 es
precision highp float;
out vec2 v_uv;
void main() {
  vec2 pos = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  v_uv = pos;
  gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}`;

  const FS = `#version 300 es
precision highp float;
in vec2 v_uv;
out vec4 fragColor;
uniform sampler2D u_trail;
uniform int u_pal;
void main() {
  float v = texture(u_trail, v_uv).r;
  float core = pow(clamp(v * 1.10, 0.0, 1.0), 3.1);
  float halo = pow(clamp(v * 0.92, 0.0, 1.0), 1.45) * 0.36;
  vec3 c0 = vec3(0.004, 0.006, 0.016);
  vec3 c1, c2;
  if (u_pal == 0) { c1 = vec3(0.95, 0.44, 0.08); c2 = vec3(1.25, 0.94, 0.52); }
  else if (u_pal == 1) { c1 = vec3(0.06, 0.56, 1.12); c2 = vec3(0.68, 1.15, 1.05); }
  else if (u_pal == 2) { c1 = vec3(0.92, 0.14, 0.58); c2 = vec3(0.32, 0.96, 1.22); }
  else { c1 = vec3(0.45, 0.24, 1.15); c2 = vec3(1.12, 0.78, 1.25); }
  vec3 col = c0 + c1 * halo * 1.15 + mix(c1, c2, smoothstep(0.32, 0.92, core)) * core * 1.25;
  fragColor = vec4(col, 1.0);
}`;

  const PRESETS = [
    { name: 'MYCELIUM', sa: 0.42, sd: 8,  ra: 0.48, spd: 1.22, decay: 0.900, pal: 0 },
    { name: 'COSMIC WEB', sa: 0.68, sd: 11, ra: 0.58, spd: 1.38, decay: 0.912, pal: 1 },
    { name: 'NEURAL', sa: 0.34, sd: 7,  ra: 0.52, spd: 1.15, decay: 0.892, pal: 2 },
    { name: 'SYNAPSE', sa: 0.84, sd: 10, ra: 0.42, spd: 1.48, decay: 0.908, pal: 3 },
  ];

  function create(onClose) {
    const wrap = document.createElement('div');
    wrap.id = 'hz-physarum-wrap';
    wrap.className = 'lab-overlay';
    wrap.innerHTML = `
      <canvas id="phys-canvas"></canvas>
      <div class="lab-toolbar">
        <div class="lab-title">PHYSARUM <span>//</span> 14K EMERGENT SWARM</div>
        ${PRESETS.map((p, i) => `<button class="chip-btn ${i === 1 ? 'active' : ''}" data-p="${i}">${p.name}</button>`).join('')}
        <button class="chip-btn" id="ph-seed">RESEED</button>
        <button class="chip-btn" id="ph-close">EXIT · L</button>
      </div>
      <div class="lab-hint">Hold cursor to drop chemical attractant · 14,000 autonomous sensory agents self-organizing live</div>
    `;
    document.body.appendChild(wrap);

    const canvas = wrap.querySelector('#phys-canvas');
    const S = 256, N = 14000;
    const trail = new Float32Array(S * S);
    const trailTmp = new Float32Array(S * S);
    const upload = new Uint8Array(S * S);
    const ax = new Float32Array(N), ay = new Float32Array(N), aa = new Float32Array(N);

    let gl = null, prog = null, tex = null, uPalLoc = null;
    let open = false, raf = 0, pIdx = 1;
    let ptr = { down: false, x: 0.5, y: 0.5 };

    function reseed() {
      trail.fill(0);
      for (let i = 0; i < N; i++) {
        const ang = Math.random() * Math.PI * 2;
        const r = Math.sqrt(Math.random()) * (S * 0.38);
        ax[i] = S * 0.5 + Math.cos(ang) * r;
        ay[i] = S * 0.5 + Math.sin(ang) * r;
        aa[i] = ang + Math.PI; // start facing inward for dramatic ring collapse!
      }
    }

    function initGL() {
      if (gl && !gl.isContextLost()) return true;
      gl = canvas.getContext('webgl2', { alpha: false, antialias: false });
      if (!gl) return false;
      canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); gl = null; });
      gl.bindVertexArray(gl.createVertexArray());
      const c = (t, s) => { const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh); return sh; };
      prog = gl.createProgram();
      gl.attachShader(prog, c(gl.VERTEX_SHADER, VS));
      gl.attachShader(prog, c(gl.FRAGMENT_SHADER, FS));
      gl.linkProgram(prog);
      uPalLoc = gl.getUniformLocation(prog, 'u_pal');
      tex = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
      gl.pixelStorei(gl.UNPACK_ALIGNMENT, 1);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, S, S, 0, gl.RED, gl.UNSIGNED_BYTE, upload);
      reseed();
    }

    function sample(x, y) {
      const ix = ((x | 0) + S) & 255;
      const iy = ((y | 0) + S) & 255;
      return trail[(iy << 8) + ix];
    }

    function loop() {
      if (!open || !gl || gl.isContextLost()) return;
      const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
      const cw = Math.floor(window.innerWidth * dpr), ch = Math.floor(window.innerHeight * dpr);
      if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
      const P = PRESETS[pIdx];

      if (ptr.down) {
        const cx = Math.floor(ptr.x * S), cy = Math.floor(ptr.y * S);
        for (let dy = -8; dy <= 8; dy++) {
          for (let dx = -8; dx <= 8; dx++) {
            if (dx * dx + dy * dy <= 64) {
              const ix = (cx + dx + S) & 255, iy = (cy + dy + S) & 255;
              trail[(iy << 8) + ix] = Math.min(1.0, trail[(iy << 8) + ix] + 0.55);
            }
          }
        }
      }

      // Sensory steering + deposit for 14,000 agents
      const sa = P.sa, sd = P.sd, ra = P.ra, spd = P.spd;
      for (let i = 0; i < N; i++) {
        let x = ax[i], y = ay[i], a = aa[i];
        const f = sample(x + Math.cos(a) * sd, y + Math.sin(a) * sd);
        const l = sample(x + Math.cos(a + sa) * sd, y + Math.sin(a + sa) * sd);
        const r = sample(x + Math.cos(a - sa) * sd, y + Math.sin(a - sa) * sd);
        if (f > l && f > r) {
          // stay course
        } else if (f < l && f < r) {
          a += (Math.random() > 0.5 ? 1 : -1) * ra;
        } else if (l > r) {
          a += ra;
        } else if (r > l) {
          a -= ra;
        }
        x = (x + Math.cos(a) * spd + S) % S;
        y = (y + Math.sin(a) * spd + S) % S;
        ax[i] = x; ay[i] = y; aa[i] = a;
        const idx = ((y | 0) << 8) + (x | 0);
        const v = trail[idx] + 0.045;
        trail[idx] = v > 1.0 ? 1.0 : v;
      }

      // Fast 5-tap diffusion + exponential evaporation
      const dec = P.decay;
      for (let y = 0; y < S; y++) {
        const yOff = y << 8;
        const yU = ((y - 1) & 255) << 8;
        const yD = ((y + 1) & 255) << 8;
        for (let x = 0; x < S; x++) {
          const xL = (x - 1) & 255, xR = (x + 1) & 255;
          const nv = (trail[yOff + x] * 0.4 + (trail[yOff + xL] + trail[yOff + xR] + trail[yU + x] + trail[yD + x]) * 0.15) * dec;
          trailTmp[yOff + x] = nv;
          upload[yOff + x] = nv > 1 ? 255 : (nv * 255) | 0;
        }
      }
      trail.set(trailTmp);

      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, S, S, gl.RED, gl.UNSIGNED_BYTE, upload);
      gl.useProgram(prog);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, cw, ch);
      gl.uniform1i(uPalLoc, P.pal);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      raf = requestAnimationFrame(loop);
    }

    canvas.addEventListener('pointerdown', (e) => { ptr = { down: true, x: e.clientX / window.innerWidth, y: 1 - e.clientY / window.innerHeight }; });
    canvas.addEventListener('pointermove', (e) => { if (ptr.down) { ptr.x = e.clientX / window.innerWidth; ptr.y = 1 - e.clientY / window.innerHeight; } });
    window.addEventListener('pointerup', () => { ptr.down = false; });

    wrap.querySelectorAll('[data-p]').forEach((b) => {
      b.addEventListener('click', () => {
        pIdx = parseInt(b.dataset.p, 10);
        wrap.querySelectorAll('[data-p]').forEach((x) => x.classList.toggle('active', x === b));
      });
    });
    wrap.querySelector('#ph-seed').addEventListener('click', reseed);
    wrap.querySelector('#ph-close').addEventListener('click', () => setOpen(false));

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
