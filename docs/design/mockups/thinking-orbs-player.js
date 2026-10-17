/* Browser adapter for the pinned Libraries.dev engine. No financial or service work. */
window.drawThinkingOrbMark = function(canvas, tintOverride) { /* AV-02: one representative frame of the working orb as a static mark; the engine draws it, nothing animates */
  const engine = window.ThinkingOrbsEngine, ctx = canvas.getContext && canvas.getContext('2d'); if (!engine || !ctx) return false;
  const size = (canvas.style && parseFloat(canvas.style.width)) || 20, ratio = Math.min(window.devicePixelRatio || 1, 2);
  const tint = tintOverride ?? (window.getComputedStyle ? window.getComputedStyle(canvas).color : '');
  canvas.width = size * ratio; canvas.height = size * ratio; ctx.setTransform(ratio, 0, 0, ratio, 0, 0); ctx.clearRect(0, 0, size, size);
  const { mode, speed, opts } = engine.resolvePreset('working', size);
  engine.MODE_DRAWS[mode](ctx, size, 0.8 * speed, false, opts);
  if (tint) { ctx.globalCompositeOperation = 'source-atop'; ctx.fillStyle = tint; ctx.fillRect(0, 0, size, size); ctx.globalCompositeOperation = 'source-over'; }
  return true;
};
window.createThinkingOrbPlayer = function(canvas, options) {
  const { state, size, dark, phase, paused = false, reduced = false, active = true, level = null } = options;
  const tint = options.tint ?? (window.getComputedStyle ? window.getComputedStyle(canvas).color : ''); /* the surface ink of the canvas (CSS currentColor); the pinned engine stays monochrome and unmodified */
  const engine = window.ThinkingOrbsEngine;
  const { mode, speed, opts } = engine.resolvePreset(state, size);
  const ctx = canvas.getContext('2d');
  if (!ctx) return { dispose() {} };
  const ratio = Math.min(window.devicePixelRatio || 1, 2);
  canvas.width = size * ratio; canvas.height = size * ratio;
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  const media = window.matchMedia('(prefers-reduced-motion: reduce)');
  let visible = false, running = false, last = 0, timer = null, disposed = false;
  const save = () => {
    if (running) { const now = performance.now(); phase.elapsed += Math.max(0, now - last); last = now; }
  };
  const draw = () => {
    save();
    const s = level ? 1 + 0.1 * Math.min(1, Math.max(0, level())) : 1; /* ponytail: a scale about the center stands for the voice level (0 to 1); the engine has no amplitude input */
    ctx.setTransform(ratio * s, 0, 0, ratio * s, size * ratio * (1 - s) / 2, size * ratio * (1 - s) / 2);
    ctx.clearRect(-size, -size, size * 3, size * 3);
    engine.MODE_DRAWS[mode](ctx, size, (reduced || media.matches ? 0.8 : phase.elapsed / 1000) * speed, dark, opts);
    if (tint) { ctx.globalCompositeOperation = 'source-atop'; ctx.fillStyle = tint; ctx.fillRect(-size, -size, size * 3, size * 3); ctx.globalCompositeOperation = 'source-over'; } /* every mark takes the ink at its own alpha; the grey depth ramp of the engine becomes alpha only */
  };
  const tick = () => {
    timer = null;
    if (disposed || !running) return;
    if (!canvas.isConnected) { dispose(); return; }
    draw(); timer = setTimeout(tick, 1000 / 30);
  };
  const refresh = () => {
    if (disposed) return;
    save(); running = false;
    if (timer !== null) { clearTimeout(timer); timer = null; }
    draw();
    if (active && visible && !document.hidden && !paused && !reduced && !media.matches) {
      running = true; last = performance.now(); timer = setTimeout(tick, 1000 / 30);
    }
  };
  const observer = new IntersectionObserver(entries => {
    visible = entries.some(entry => entry.isIntersecting); refresh();
  }, { threshold: 0 });
  function dispose() {
    if (disposed) return;
    save(); running = false; disposed = true;
    if (timer !== null) clearTimeout(timer);
    observer.disconnect();
    document.removeEventListener('visibilitychange', refresh);
    media.removeEventListener('change', refresh);
  }
  document.addEventListener('visibilitychange', refresh);
  media.addEventListener('change', refresh);
  observer.observe(canvas);
  refresh();
  return { dispose };
};
