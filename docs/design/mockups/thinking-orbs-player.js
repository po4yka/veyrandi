/* Browser adapter for the pinned Libraries.dev engine. No financial or service work. */
window.createThinkingOrbPlayer = function(canvas, options) {
  const { state, size, dark, phase, paused = false, reduced = false, active = true } = options;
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
    ctx.clearRect(0, 0, size, size);
    engine.MODE_DRAWS[mode](ctx, size, (reduced || media.matches ? 0.8 : phase.elapsed / 1000) * speed, dark, opts);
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
