// WebGL2 HDR Multi-Pass Raymarching Engine + Progressive Halton TAA/SPP + Dual-Kawase Bloom
// v18 Crash-Hardened: full webglcontextrestored pipeline rebuild, RGBA16F->RGBA8 fallback,
// throttled hysteresis auto-res (zero FBO thrash!), & D3D11 TDR pixel/step guards!
window.HZ_Engine = (function () {
  function parsePasses(src) {
    const out = {};
    const parts = src.split(/\/\*@PASS:([a-zA-Z0-9_]+)\*\//);
    for (let i = 1; i < parts.length; i += 2) {
      out[parts[i]] = parts[i + 1].trim();
    }
    return out;
  }

  function compileShader(gl, type, source, label) {
    const s = gl.createShader(type);
    if (!s) return { error: 'createShader returned null', shader: null };
    gl.shaderSource(s, source);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
      const log = gl.getShaderInfoLog(s) || 'Unknown shader compile error';
      console.error(`[GLSL ERROR] ${label}:\n${log}`);
      gl.deleteShader(s);
      return { error: log, shader: null };
    }
    return { error: null, shader: s };
  }

  function createProgram(gl, vsSrc, fsSrc, label) {
    const vs = compileShader(gl, gl.VERTEX_SHADER, vsSrc, `${label}:VS`);
    const fs = compileShader(gl, gl.FRAGMENT_SHADER, fsSrc, `${label}:FS`);
    if (!vs.shader || !fs.shader) return { program: null, error: vs.error || fs.error };
    const p = gl.createProgram();
    if (!p) {
      gl.deleteShader(vs.shader);
      gl.deleteShader(fs.shader);
      return { program: null, error: 'createProgram returned null' };
    }
    gl.attachShader(p, vs.shader);
    gl.attachShader(p, fs.shader);
    gl.linkProgram(p);
    gl.deleteShader(vs.shader);
    gl.deleteShader(fs.shader);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS)) {
      const log = gl.getProgramInfoLog(p) || 'Link error';
      console.error(`[GLSL LINK] ${label}:\n${log}`);
      gl.deleteProgram(p);
      return { program: null, error: log };
    }
    return { program: p, error: null };
  }

  function createFBO(gl, w, h, hdrFormat) {
    const tex = gl.createTexture();
    const fbo = gl.createFramebuffer();
    if (!tex || !fbo) {
      if (tex) gl.deleteTexture(tex);
      if (fbo) gl.deleteFramebuffer(fbo);
      return null;
    }
    gl.bindTexture(gl.TEXTURE_2D, tex);
    gl.texImage2D(gl.TEXTURE_2D, 0, hdrFormat.internal, w, h, 0, gl.RGBA, hdrFormat.type, null);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
    const status = gl.checkFramebufferStatus(gl.FRAMEBUFFER);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    if (status !== gl.FRAMEBUFFER_COMPLETE) {
      gl.deleteTexture(tex);
      gl.deleteFramebuffer(fbo);
      return null;
    }
    return { fbo, tex, w, h };
  }

  function create(canvas, onProgress, onContextStatus) {
    const gl = canvas.getContext('webgl2', {
      antialias: false,
      alpha: false,
      depth: false,
      stencil: false,
      powerPreference: 'high-performance',
      preserveDrawingBuffer: true,
    });
    if (!gl) {
      throw new Error('WebGL2 is required to run HORIZON // ZERO.');
    }

    let rendererStr = '';
    try {
      const dbg = gl.getExtension('WEBGL_debug_renderer_info');
      if (dbg) rendererStr = gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) || '';
    } catch {}
    const isSoftware = /swiftshader|llvmpipe|software/i.test(rendererStr);
    const isMobileGPU = /adreno|mali|intel.*uhd|intel.*iris|intel.*hd|apple.*gpu/i.test(rendererStr);

    const common = window.HZ_SHADERS.common;
    const postPasses = parsePasses(window.HZ_SHADERS.post);
    const vsSrc = postPasses.fullscreen_vs;
    const worlds = window.HZ_WORLDS;

    let hdrFormat = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
    let vao = null;
    let gpuParticles = null;
    let post = {};
    let worldPrograms = {};
    let compileErrors = {};

    let sceneFbo = null;
    let accumFbos = [null, null];
    let accumIdx = 0;
    let frameIdx = 0;
    let accumCount = 0;
    let lastSig = '';
    let bloomChain = [];
    let renderW = 0, renderH = 0;
    let resScale = isSoftware ? 0.62 : (isMobileGPU ? 0.88 : 0.96);
    let lastAdaptTs = 0;
    let fboRetryAfter = 0;
    let contextLost = false;
    let ready = false;

    function pickHdrFormat() {
      const extFloat = gl.getExtension('EXT_color_buffer_float');
      const extHalf = gl.getExtension('EXT_color_buffer_half_float');
      let fmt = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
      if ((extFloat && !isSoftware) || extHalf) {
        fmt = { internal: gl.RGBA16F, type: gl.HALF_FLOAT, isHDR: true };
      }
      const probe = createFBO(gl, 8, 8, fmt);
      if (!probe) return { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
      gl.deleteTexture(probe.tex);
      gl.deleteFramebuffer(probe.fbo);
      return fmt;
    }

    function destroyFBOs() {
      if (sceneFbo) {
        try { gl.deleteTexture(sceneFbo.tex); gl.deleteFramebuffer(sceneFbo.fbo); } catch {}
        sceneFbo = null;
      }
      for (let i = 0; i < 2; i++) {
        if (accumFbos[i]) {
          try { gl.deleteTexture(accumFbos[i].tex); gl.deleteFramebuffer(accumFbos[i].fbo); } catch {}
          accumFbos[i] = null;
        }
      }
      for (const b of bloomChain) {
        if (b) {
          try { gl.deleteTexture(b.tex); gl.deleteFramebuffer(b.fbo); } catch {}
        }
      }
      bloomChain = [];
      renderW = 0;
      renderH = 0;
      accumCount = 0;
    }

    function initResources(reportProgress) {
      ready = false;
      post = {};
      worldPrograms = {};
      compileErrors = {};
      hdrFormat = pickHdrFormat();

      vao = gl.createVertexArray();
      if (!vao) return false;
      gl.bindVertexArray(vao);

      gpuParticles = window.HZ_GPUParticles ? window.HZ_GPUParticles.create(gl, 8400) : null;

      const postNames = ['accum', 'bright', 'downsample', 'upsample', 'composite'];
      for (const name of postNames) {
        const res = createProgram(gl, vsSrc, postPasses[`${name}_fs`], `post:${name}`);
        if (!res.program) {
          if (reportProgress) throw new Error(`Failed to compile post shader ${name}: ${res.error}`);
          return false;
        }
        post[name] = { program: res.program, uniforms: {} };
      }

      worlds.forEach((w, idx) => {
        if (reportProgress) reportProgress(15 + (idx / worlds.length) * 75, `Compiling ${w.name} shader…`);
        const body = window.HZ_SHADERS[w.shader];
        const fsSrc = `#version 300 es\nprecision highp float;\n${common}\n${body}`;
        const res = createProgram(gl, vsSrc, fsSrc, w.id);
        if (res.program) {
          worldPrograms[w.id] = { program: res.program, uniforms: {} };
        } else {
          compileErrors[w.id] = res.error;
        }
      });

      ready = true;
      return true;
    }

    initResources(onProgress);

    function getUniform(entry, name) {
      if (!(name in entry.uniforms)) {
        entry.uniforms[name] = gl.getUniformLocation(entry.program, name);
      }
      return entry.uniforms[name];
    }

    function halton(index, base) {
      let f = 1, r = 0, i = index;
      while (i > 0) {
        f /= base;
        r += f * (i % base);
        i = Math.floor(i / base);
      }
      return r;
    }

    function resetAccum() {
      accumCount = 0;
    }

    canvas.addEventListener('webglcontextlost', (e) => {
      e.preventDefault();
      contextLost = true;
      ready = false;
      sceneFbo = null;
      accumFbos = [null, null];
      bloomChain = [];
      renderW = 0;
      renderH = 0;
      console.warn('[HORIZON // ZERO] WebGL2 context lost — waiting for GPU restore…');
      if (onContextStatus) onContextStatus('lost');
    });

    canvas.addEventListener('webglcontextrestored', () => {
      console.info('[HORIZON // ZERO] WebGL2 context restored — rebuilding shaders & FBOs…');
      contextLost = false;
      fboRetryAfter = 0;
      // Drop resolution safely on recovery so the GPU doesn't immediately TDR again!
      resScale = Math.min(resScale, 0.72);
      const ok = initResources(null);
      if (onContextStatus) onContextStatus(ok ? 'restored' : 'error');
    });

    function ensureSize(displayW, displayH, quality, autoRes) {
      const now = performance.now();
      if (now < fboRetryAfter) return false;

      const dpr = Math.min(window.devicePixelRatio || 1, (quality === 3 && !isMobileGPU) ? 1.25 : 1.0);
      const qTarget = isSoftware
        ? [0.48, 0.62, 0.74, 0.84][quality]
        : isMobileGPU
          ? [0.60, 0.74, 0.86, 0.94][quality]
          : [0.64, 0.80, 0.96, 1.0][quality];
      const scale = autoRes ? Math.min(resScale, qTarget) : qTarget;
      let rw = Math.max(240, Math.floor(displayW * dpr * scale));
      let rh = Math.max(135, Math.floor(displayH * dpr * scale));

      // Hard TDR safety cap for integrated/Adreno GPUs on large or maximized 4K monitors!
      const maxPixels = isSoftware ? 640 * 360 : isMobileGPU ? 1056 * 640 : 1920 * 1080;
      const curPixels = rw * rh;
      if (curPixels > maxPixels) {
        const shrink = Math.sqrt(maxPixels / curPixels);
        rw = Math.max(240, Math.floor(rw * shrink));
        rh = Math.max(135, Math.floor(rh * shrink));
      }

      const cw = Math.max(320, Math.floor(displayW * dpr));
      const ch = Math.max(180, Math.floor(displayH * dpr));
      if (canvas.width !== cw || canvas.height !== ch) {
        canvas.width = cw;
        canvas.height = ch;
      }
      if (rw === renderW && rh === renderH && sceneFbo && accumFbos[0] && accumFbos[1] && bloomChain.length === 5) {
        return true;
      }

      destroyFBOs();
      renderW = rw;
      renderH = rh;
      sceneFbo = createFBO(gl, rw, rh, hdrFormat);
      accumFbos[0] = createFBO(gl, rw, rh, hdrFormat);
      accumFbos[1] = createFBO(gl, rw, rh, hdrFormat);

      let bw = Math.max(16, rw >> 1);
      let bh = Math.max(16, rh >> 1);
      for (let i = 0; i < 5; i++) {
        const fb = createFBO(gl, bw, bh, hdrFormat);
        if (fb) bloomChain.push(fb);
        bw = Math.max(8, bw >> 1);
        bh = Math.max(8, bh >> 1);
      }

      const complete = sceneFbo && accumFbos[0] && accumFbos[1] && bloomChain.length === 5 && bloomChain.every(Boolean);
      if (!complete) {
        destroyFBOs();
        // Automatic one-shot fallback from RGBA16F -> RGBA8 if memory pressure kills HDR FBOs!
        if (hdrFormat.isHDR) {
          console.warn('[HORIZON // ZERO] HDR FBO incomplete — falling back cleanly to RGBA8.');
          hdrFormat = { internal: gl.RGBA8, type: gl.UNSIGNED_BYTE, isHDR: false };
          fboRetryAfter = now + 250;
        } else {
          fboRetryAfter = now + 1500;
        }
        return false;
      }
      return true;
    }

    // Hysteresis-throttled auto-res (max 1 resize per 1.4s — ZERO FBO thrashing crashes!)
    function adaptRes(frameMs, quality, worldId) {
      if (isSoftware || worldId === 'cycles') return;
      const now = performance.now();
      if (now - lastAdaptTs < 1400) return;
      const maxS = isMobileGPU ? [0.60, 0.74, 0.86, 0.94][quality] : [0.64, 0.80, 0.96, 1.0][quality];
      const minS = isMobileGPU ? [0.50, 0.62, 0.68, 0.72][quality] : [0.58, 0.70, 0.76, 0.82][quality];
      let next = resScale;
      if (frameMs > 46) next = Math.max(minS, resScale - 0.08);
      else if (frameMs < 24) next = Math.min(maxS, resScale + 0.06);
      if (Math.abs(next - resScale) >= 0.05) {
        resScale = +next.toFixed(2);
        lastAdaptTs = now;
      }
    }

    function resetResScale() {
      resScale = isSoftware ? 0.62 : (isMobileGPU ? 0.86 : 0.96);
      lastAdaptTs = performance.now();
    }

    function probeCenterPixel() {
      if (contextLost || gl.isContextLost()) {
        return { rgba: [0, 0, 0, 0], glError: -1, contextLost: true, resW: renderW, resH: renderH };
      }
      const px = new Uint8Array(4);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.readPixels(canvas.width >> 1, canvas.height >> 1, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
      return { rgba: [px[0], px[1], px[2], px[3]], glError: gl.getError(), contextLost, resW: renderW, resH: renderH };
    }

    function render(params) {
      const {
        worldId, time, worldTime, cam, seed,
        paramA, paramB, paramC, audio, warp, flash,
        quality, autoRes, showGrid, exposure, bloom, chroma, grain, flare, sharpness,
        displayW, displayH,
      } = params;

      if (contextLost || !ready || gl.isContextLost()) return;
      if (!ensureSize(displayW, displayH, quality, autoRes)) return;

      const wp = worldPrograms[worldId] || worldPrograms.gargantua;
      if (!wp || !post.accum || !post.bright || !post.downsample || !post.upsample || !post.composite) return;

      const isPathTraced = (worldId === 'cycles');
      const sig = `${worldId}|${seed.toFixed(3)}|${paramA.toFixed(3)}|${paramB.toFixed(3)}|${paramC.toFixed(3)}|` +
                  `${cam.pos[0].toFixed(3)},${cam.pos[1].toFixed(3)},${cam.pos[2].toFixed(3)}|` +
                  `${cam.fwd[0].toFixed(4)},${cam.fwd[1].toFixed(4)},${cam.fwd[2].toFixed(4)}|${cam.fov.toFixed(2)}|${showGrid ? 1 : 0}`;
      const camStatic = (sig === lastSig);
      if (!camStatic) {
        lastSig = sig;
        if (isPathTraced) accumCount = 0;
      }
      frameIdx = (frameIdx + 1) & 0x3fff;
      const jx = halton((frameIdx % 16) + 1, 2) - 0.5;
      const jy = halton((frameIdx % 16) + 1, 3) - 0.5;

      const isFlythrough = (worldId === 'hyperion' || worldId === 'hypertunnel' || worldId === 'exoterrain');
      let blend = 1.0;
      if (isPathTraced) {
        accumCount = Math.min(accumCount + 1, 1024);
        blend = 1.0 / accumCount;
      } else if (isFlythrough) {
        accumCount = 1;
        blend = 0.86;
      } else {
        accumCount = camStatic ? Math.min(accumCount + 1, 16) : 1;
        blend = camStatic ? Math.max(0.28, 1.0 / accumCount) : 0.72;
      }

      const safeQuality = isSoftware ? Math.min(quality, 1) : (isMobileGPU ? Math.min(quality, 2) : quality);

      gl.bindVertexArray(vao);

      // 1. Primary raymarched / path-traced pass -> sceneFbo
      gl.bindFramebuffer(gl.FRAMEBUFFER, sceneFbo.fbo);
      gl.viewport(0, 0, sceneFbo.w, sceneFbo.h);
      gl.useProgram(wp.program);

      gl.uniform2f(getUniform(wp, 'u_res'), sceneFbo.w, sceneFbo.h);
      gl.uniform1f(getUniform(wp, 'u_time'), time);
      gl.uniform1f(getUniform(wp, 'u_worldTime'), worldTime);
      gl.uniform3f(getUniform(wp, 'u_camPos'), cam.pos[0], cam.pos[1], cam.pos[2]);
      gl.uniform3f(getUniform(wp, 'u_camFwd'), cam.fwd[0], cam.fwd[1], cam.fwd[2]);
      gl.uniform3f(getUniform(wp, 'u_camRight'), cam.right[0], cam.right[1], cam.right[2]);
      gl.uniform3f(getUniform(wp, 'u_camUp'), cam.up[0], cam.up[1], cam.up[2]);
      gl.uniform1f(getUniform(wp, 'u_fov'), cam.fov);
      gl.uniform1f(getUniform(wp, 'u_seed'), seed);
      gl.uniform1f(getUniform(wp, 'u_paramA'), paramA);
      gl.uniform1f(getUniform(wp, 'u_paramB'), paramB);
      gl.uniform1f(getUniform(wp, 'u_paramC'), paramC);
      gl.uniform1f(getUniform(wp, 'u_audioEnergy'), audio.energy);
      gl.uniform1f(getUniform(wp, 'u_audioBass'), audio.bass);
      gl.uniform1f(getUniform(wp, 'u_audioHigh'), audio.high);
      gl.uniform1f(getUniform(wp, 'u_warp'), warp);
      gl.uniform1i(getUniform(wp, 'u_quality'), safeQuality);
      gl.uniform1f(getUniform(wp, 'u_showGrid'), showGrid ? 1.0 : 0.0);
      gl.uniform2f(getUniform(wp, 'u_jitter'), jx, jy);
      gl.uniform1i(getUniform(wp, 'u_frameIdx'), frameIdx);

      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 1b. Ping-pong Halton TAA / Progressive Path-Tracer Accumulation
      const prevFbo = accumFbos[accumIdx];
      const nextFbo = accumFbos[1 - accumIdx];
      const useAccum = params.useTAA !== false && warp < 0.02;
      const srcForPost = useAccum ? nextFbo : sceneFbo;
      if (useAccum) {
        const ap = post.accum;
        gl.bindFramebuffer(gl.FRAMEBUFFER, nextFbo.fbo);
        gl.viewport(0, 0, nextFbo.w, nextFbo.h);
        gl.useProgram(ap.program);
        gl.activeTexture(gl.TEXTURE0);
        gl.bindTexture(gl.TEXTURE_2D, sceneFbo.tex);
        gl.uniform1i(getUniform(ap, 'u_curr'), 0);
        gl.activeTexture(gl.TEXTURE1);
        gl.bindTexture(gl.TEXTURE_2D, prevFbo.tex);
        gl.uniform1i(getUniform(ap, 'u_prev'), 1);
        gl.uniform1f(getUniform(ap, 'u_blend'), blend);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        accumIdx = 1 - accumIdx;
      } else {
        accumCount = 0;
      }

      // 2. Bright extract -> bloomChain[0]
      const bp = post.bright;
      gl.bindFramebuffer(gl.FRAMEBUFFER, bloomChain[0].fbo);
      gl.viewport(0, 0, bloomChain[0].w, bloomChain[0].h);
      gl.useProgram(bp.program);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, srcForPost.tex);
      gl.uniform1i(getUniform(bp, 'u_tex'), 0);
      gl.uniform1f(getUniform(bp, 'u_threshold'), 1.05);
      gl.uniform1f(getUniform(bp, 'u_knee'), 0.38);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 3. Dual-Kawase downsample pyramid
      const dp = post.downsample;
      gl.useProgram(dp.program);
      gl.uniform1i(getUniform(dp, 'u_tex'), 0);
      for (let i = 1; i < bloomChain.length; i++) {
        const src = bloomChain[i - 1];
        const dst = bloomChain[i];
        gl.bindFramebuffer(gl.FRAMEBUFFER, dst.fbo);
        gl.viewport(0, 0, dst.w, dst.h);
        gl.bindTexture(gl.TEXTURE_2D, src.tex);
        gl.uniform2f(getUniform(dp, 'u_texel'), 1.0 / src.w, 1.0 / src.h);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      }

      // 4. Dual-Kawase upsample additive blend back up
      const up = post.upsample;
      gl.useProgram(up.program);
      gl.uniform1i(getUniform(up, 'u_tex'), 0);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE, gl.ONE);
      for (let i = bloomChain.length - 1; i >= 1; i--) {
        const src = bloomChain[i];
        const dst = bloomChain[i - 1];
        gl.bindFramebuffer(gl.FRAMEBUFFER, dst.fbo);
        gl.viewport(0, 0, dst.w, dst.h);
        gl.bindTexture(gl.TEXTURE_2D, src.tex);
        gl.uniform2f(getUniform(up, 'u_texel'), 1.0 / src.w, 1.0 / src.h);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      }
      gl.disable(gl.BLEND);

      // 5. Final Cinematic Composite -> Screen
      const cp = post.composite;
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.useProgram(cp.program);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, srcForPost.tex);
      gl.uniform1i(getUniform(cp, 'u_scene'), 0);
      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(gl.TEXTURE_2D, bloomChain[0].tex);
      gl.uniform1i(getUniform(cp, 'u_bloom'), 1);
      gl.uniform2f(getUniform(cp, 'u_res'), canvas.width, canvas.height);
      gl.uniform1f(getUniform(cp, 'u_time'), time);
      gl.uniform1f(getUniform(cp, 'u_exposure'), exposure);
      gl.uniform1f(getUniform(cp, 'u_bloomStrength'), bloom);
      gl.uniform1f(getUniform(cp, 'u_chroma'), chroma);
      gl.uniform1f(getUniform(cp, 'u_grain'), grain);
      gl.uniform1f(getUniform(cp, 'u_warp'), warp);
      gl.uniform1f(getUniform(cp, 'u_flareStrength'), flare);
      gl.uniform1f(getUniform(cp, 'u_sharpness'), sharpness !== undefined ? sharpness : 0.46);
      gl.uniform1f(getUniform(cp, 'u_flash'), flash);
      gl.drawArrays(gl.TRIANGLES, 0, 3);

      // 6. Optional pure-GPU stardust overlay
      if (gpuParticles && params.showParticles) {
        gpuParticles.draw(cam, canvas.width, canvas.height, worldTime, audio.bass, warp, worldId, isSoftware);
      }
    }

    function recompileWorldShader(worldId, bodySrc) {
      if (contextLost || gl.isContextLost()) return { ok: false, error: 'WebGL2 context lost — waiting for restore.' };
      const fsSrc = `#version 300 es\nprecision highp float;\n${common}\n${bodySrc}`;
      const res = createProgram(gl, vsSrc, fsSrc, `${worldId}:live`);
      if (!res.program) return { ok: false, error: res.error };
      if (worldPrograms[worldId]) {
        gl.deleteProgram(worldPrograms[worldId].program);
      }
      worldPrograms[worldId] = { program: res.program, uniforms: {} };
      accumCount = 0;
      return { ok: true, error: null };
    }

    return {
      gl,
      render,
      adaptRes,
      resetResScale,
      resetAccum,
      probeCenterPixel,
      recompileWorldShader,
      getInfo: () => ({
        renderer: rendererStr || 'WebGL2 GPU',
        isSoftware,
        isMobileGPU,
        isHDR: hdrFormat.isHDR,
        contextLost,
        renderW,
        renderH,
        spp: accumCount,
        compileErrors,
        compiledCount: Object.keys(worldPrograms).length,
        gpuParticleCount: gpuParticles ? gpuParticles.count : 0,
      }),
    };
  }

  return { create };
})();
