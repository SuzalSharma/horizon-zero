// Full-Screen Interactive Star-Chart Sector Atlas (Toggle with Tab or ATLAS button)
window.HZ_Atlas = (function () {
  function create(onSelectWorld, onClose, onLaunchLab) {
    const el = document.createElement('div');
    el.id = 'hz-atlas';
    el.className = 'atlas-overlay';
    document.body.appendChild(el);

    let open = false;

    function render(activeId) {
      const worlds = window.HZ_WORLDS;
      el.innerHTML = `
        <div class="atlas-card">
          <div class="atlas-head">
            <div>
              <div class="atlas-eyebrow">NAVIGATION // GENESIS ENGINE ATLAS</div>
              <div class="atlas-title">${worlds.length} RAYMARCHED &amp; PATH-TRACED WORLDS &amp; 10 LABS</div>
            </div>
            <div style="display:flex;gap:4px;flex-wrap:wrap;justify-content:flex-end;">
              <button class="chip-btn" id="atlas-fluid" style="border-color:#ff7048;">FLUID · U</button>
              <button class="chip-btn" id="atlas-game" style="border-color:#3ef0ff;">SLING · O</button>
              <button class="chip-btn" id="atlas-nbody" style="border-color:#ffd068;">N-BODY · N</button>
              <button class="chip-btn" id="atlas-turing" style="border-color:#30f0a8;">TURING · B</button>
              <button class="chip-btn" id="atlas-physarum" style="border-color:#ff9642;">SWARM · L</button>
              <button class="chip-btn" id="atlas-seq" style="border-color:#c074ff;">SYNTH · J</button>
              <button class="chip-btn" id="atlas-zoom" style="border-color:#68a8ff;">ZOOM · Z</button>
              <button class="chip-btn" id="atlas-boids" style="border-color:#ff5ea8;">BOIDS · K</button>
              <button class="chip-btn" id="atlas-life" style="border-color:#55ebb0;">LIFE · X</button>
              <button class="chip-btn" id="atlas-chaos" style="border-color:#ffbe5c;">CHAOS · Y</button>
              <button class="chip-btn" id="atlas-close">CLOSE · TAB</button>
            </div>
          </div>
          <div class="atlas-grid">
            ${worlds.map((w) => `
              <button class="atlas-node ${w.id === activeId ? 'active' : ''}" data-id="${w.id}" style="--node-c:${w.accent};">
                <div class="atlas-node-top">
                  <span class="atlas-idx">${w.index}</span>
                  <span class="atlas-badges">
                    ${w.supportsProbes ? '<span>RK4</span>' : ''}
                    ${w.supportsGrid ? '<span>GR</span>' : ''}
                    <span>${w.shortName}</span>
                  </span>
                </div>
                <div class="atlas-name">${w.name}</div>
                <div class="atlas-tag">${w.tagline}</div>
              </button>
            `).join('')}
          </div>
        </div>
      `;
      el.querySelector('#atlas-close').addEventListener('click', () => setOpen(false));
      el.querySelector('#atlas-fluid').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('fluid'); });
      el.querySelector('#atlas-game').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('game'); });
      el.querySelector('#atlas-nbody').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('nbody'); });
      el.querySelector('#atlas-turing').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('turing'); });
      el.querySelector('#atlas-physarum').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('physarum'); });
      el.querySelector('#atlas-seq').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('seq'); });
      el.querySelector('#atlas-zoom').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('zoom'); });
      el.querySelector('#atlas-boids').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('boids'); });
      el.querySelector('#atlas-life').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('life'); });
      el.querySelector('#atlas-chaos').addEventListener('click', () => { setOpen(false); if (onLaunchLab) onLaunchLab('chaos'); });
      el.querySelectorAll('.atlas-node').forEach((btn) => {
        btn.addEventListener('click', () => {
          setOpen(false);
          onSelectWorld(btn.dataset.id);
        });
      });
    }

    function setOpen(next, activeId) {
      open = next;
      el.classList.toggle('open', open);
      if (open) render(activeId || window.HZ_STATE.state.worldId);
      if (!open && onClose) onClose();
    }

    el.addEventListener('click', (e) => {
      if (e.target === el) setOpen(false);
    });

    return { setOpen, isOpen: () => open, toggle: (id) => setOpen(!open, id) };
  }
  return { create };
})();
