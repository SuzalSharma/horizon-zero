// Subtle Pure-GPU Micro-Stardust & Orbital Ember Field (WebGL2 Point-Sprites)
// Tastefully calibrated whisper-light cosmic motes — enhances depth without ever cluttering art!
window.HZ_GPUParticles = (function () {
  const VS = `#version 300 es
precision highp float;

layout(location = 0) in vec4 a_orb;   // x=radius, y=angle0, z=yOffset, w=speed
layout(location = 1) in vec3 a_meta;  // x=size, y=hueSeed, z=eccentricity

uniform vec3  u_camPos;
uniform vec3  u_camFwd;
uniform vec3  u_camRight;
uniform vec3  u_camUp;
uniform float u_fov;
uniform float u_aspect;
uniform float u_resY;
uniform float u_time;
uniform float u_audioBass;
uniform float u_warp;
uniform int   u_mode; // 0=sparse disk embers, 1=soft nebula dust, 3=rising marine snow

out vec3 v_col;
out float v_alpha;

void main() {
  float r = a_orb.x;
  float ang = a_orb.y + u_time * a_orb.w * (1.0 + u_audioBass * 0.22);
  vec3 wp;

  if (u_mode == 0) {
    float e = 1.0 + a_meta.z * 0.14 * sin(ang * 2.0);
    wp = vec3(cos(ang) * r * e, a_orb.z * 0.65 + sin(ang * 3.0 + u_time * 0.35) * 0.12, sin(ang) * r * e);
    vec3 tang = normalize(vec3(-sin(ang), 0.0, cos(ang)));
    float doppler = dot(tang, normalize(u_camPos - wp + vec3(1e-5)));
    v_col = mix(vec3(1.0, 0.58, 0.24), vec3(0.45, 0.80, 1.15), smoothstep(-0.6, 0.8, doppler) * 0.6);
  } else if (u_mode == 1) {
    float elev = a_orb.z * 0.26;
    wp = vec3(cos(ang) * cos(elev), sin(elev), sin(ang) * cos(elev)) * (r * 0.92 + 2.5);
    v_col = mix(vec3(0.42, 0.86, 1.15), vec3(1.0, 0.62, 0.72), a_meta.y);
  } else {
    float y = mod(a_orb.z + u_time * (0.35 + a_meta.z * 0.45) + 6.0, 12.0) - 6.0;
    wp = vec3(cos(ang * 0.35) * r * 0.85, y, sin(ang * 0.35) * r * 0.85);
    v_col = mix(vec3(0.22, 0.92, 0.85), vec3(0.42, 0.75, 1.15), a_meta.y);
  }

  vec3 rel = wp - u_camPos;
  float z = dot(rel, u_camFwd);
  if (z < 1.2) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    gl_PointSize = 0.0;
    v_alpha = 0.0;
    return;
  }

  // Occlude particles behind central black hole / star / wormhole core
  if (u_mode == 0 && z > length(u_camPos)) {
    float b = length(cross(u_camPos, normalize(rel)));
    if (b < 2.65) {
      gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
      gl_PointSize = 0.0;
      v_alpha = 0.0;
      return;
    }
  }

  float tanHalf = tan(radians(u_fov) * 0.5);
  float x = dot(rel, u_camRight) / (z * tanHalf * u_aspect);
  float y = dot(rel, u_camUp) / (z * tanHalf);

  gl_Position = vec4(x, y, 0.0, 1.0);
  float px = (a_meta.x * u_resY * 0.0068) / max(z * 0.42, 0.75);
  gl_PointSize = clamp(px, 1.0, 3.6);
  // Whisper-light alpha so hero raymarched art stays razor-sharp!
  v_alpha = clamp((0.08 + 0.24 * a_meta.y) * smoothstep(32.0, 7.0, z) * smoothstep(1.2, 4.5, z), 0.0, 0.30);
}
`;

  const FS = `#version 300 es
precision highp float;
in vec3 v_col;
in float v_alpha;
out vec4 fragColor;

void main() {
  vec2 c = gl_PointCoord - 0.5;
  float d2 = dot(c, c);
  if (d2 > 0.25) discard;
  float core = exp(-d2 * 22.0);
  fragColor = vec4(v_col * core * v_alpha, core * v_alpha);
}
`;

  function compile(gl, type, src) {
    const s = gl.createShader(type);
    gl.shaderSource(s, src);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
      console.error('[GPU Particles]', gl.getShaderInfoLog(s));
      return null;
    }
    return s;
  }

  function create(gl, count = 8400) {
    const vs = compile(gl, gl.VERTEX_SHADER, VS);
    const fs = compile(gl, gl.FRAGMENT_SHADER, FS);
    if (!vs || !fs) return null;
    const prog = gl.createProgram();
    gl.attachShader(prog, vs);
    gl.attachShader(prog, fs);
    gl.linkProgram(prog);
    gl.deleteShader(vs);
    gl.deleteShader(fs);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) {
      console.error('[GPU Particles link]', gl.getProgramInfoLog(prog));
      return null;
    }

    const orbData = new Float32Array(count * 4);
    const metaData = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) {
      const rPow = Math.pow(Math.random(), 0.72);
      const r = 3.2 + rPow * 14.5;
      const ang0 = Math.random() * Math.PI * 2;
      const yOff = (Math.random() - 0.5) * (0.35 + rPow * 4.2);
      const spd = (0.72 / Math.pow(r, 1.15)) * (0.85 + Math.random() * 0.35);
      orbData[i * 4 + 0] = r;
      orbData[i * 4 + 1] = ang0;
      orbData[i * 4 + 2] = yOff;
      orbData[i * 4 + 3] = spd;
      metaData[i * 3 + 0] = 0.65 + Math.pow(Math.random(), 2.4) * 2.1;
      metaData[i * 3 + 1] = Math.random();
      metaData[i * 3 + 2] = Math.random();
    }

    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);

    const bOrb = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, bOrb);
    gl.bufferData(gl.ARRAY_BUFFER, orbData, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 0, 0);

    const bMeta = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, bMeta);
    gl.bufferData(gl.ARRAY_BUFFER, metaData, gl.STATIC_DRAW);
    gl.enableVertexAttribArray(1);
    gl.vertexAttribPointer(1, 3, gl.FLOAT, false, 0, 0);

    gl.bindVertexArray(null);

    const loc = {};
    ['u_camPos','u_camFwd','u_camRight','u_camUp','u_fov','u_aspect','u_resY','u_time','u_audioBass','u_warp','u_mode'].forEach((k) => {
      loc[k] = gl.getUniformLocation(prog, k);
    });

    function draw(cam, w, h, time, bass, warp, worldId, isSoftware) {
      // Only add micro-dust where it genuinely enhances atmosphere (zero clutter on Megacity/Fractal/Orrery/Oceanus!)
      const mode = (worldId === 'europa') ? 3
                 : (worldId === 'carina') ? 1
                 : (worldId === 'gargantua' || worldId === 'pulsar' || worldId === 'corona') ? 0
                 : -1;
      if (mode < 0) return;

      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.viewport(0, 0, w, h);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE, gl.ONE);
      gl.useProgram(prog);
      gl.bindVertexArray(vao);

      gl.uniform3f(loc.u_camPos, cam.pos[0], cam.pos[1], cam.pos[2]);
      gl.uniform3f(loc.u_camFwd, cam.fwd[0], cam.fwd[1], cam.fwd[2]);
      gl.uniform3f(loc.u_camRight, cam.right[0], cam.right[1], cam.right[2]);
      gl.uniform3f(loc.u_camUp, cam.up[0], cam.up[1], cam.up[2]);
      gl.uniform1f(loc.u_fov, cam.fov);
      gl.uniform1f(loc.u_aspect, w / Math.max(h, 1));
      gl.uniform1f(loc.u_resY, h);
      gl.uniform1f(loc.u_time, time);
      gl.uniform1f(loc.u_audioBass, bass);
      gl.uniform1f(loc.u_warp, warp);
      gl.uniform1i(loc.u_mode, mode);

      const drawCount = (worldId === 'gargantua' || worldId === 'corona') ? Math.min(count, 2600) : (isSoftware ? Math.min(count, 3200) : count);
      gl.drawArrays(gl.POINTS, 0, drawCount);
      gl.disable(gl.BLEND);
      gl.bindVertexArray(null);
    }

    return { draw, count };
  }

  return { create };
})();
