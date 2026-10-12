/*
 * Render audit for a Veyrandi HTML mockup. Run it in a rendered page, for example with the
 * evaluate step of a browser automation tool:
 *
 *   () => { <this file>; return veyrandiRenderAudit(); }
 *
 * It measures the current state only. Open each address state that the review needs first
 * (references/render-check.md). It reports:
 *
 *   small-target  A control whose hit region is smaller than 44 x 44 pt (taste review A10).
 *   overlap       Two hit regions that overlap (A10).
 *   page-overflow The app layer is wider than its frame: horizontal page scroll.
 *   h-scroll      An element with overflow-x auto or scroll has wider content. A page scroller
 *                 that scrolls sideways is a finding; a carousel can be intended.
 *   clipped       An element that hides overflowing content (overflow hidden or clip).
 *   truncated     The same with text-overflow: ellipsis. DESIGN.md decides if it is allowed.
 *
 * The mockups use 1 CSS px = 1 pt. The review stage scales the device frame with a transform,
 * so the audit divides measured sizes by the scale of the app layer. A hit region includes an
 * absolutely positioned ::before or ::after box with explicit offsets, the pattern that
 * enlarges a small glyph. Other hit-region tricks are not measured: inspect them by hand.
 * A scrim (a dim or backdrop target that covers at least 90 % of the frame in both axes) is not
 * a target: the audit counts it apart, measures the controls inside it, and finds no overlap
 * with it.
 * The findings are evidence for a person to judge, not an acceptance verdict.
 */
function veyrandiRenderAudit(options = {}) {
  const doc = options.document || document;
  const win = options.window || window;
  const minimum = options.minimum || 44;
  const root = doc.querySelector(options.root || '.app') || doc.body;
  const TARGET = [
    'button', 'a[href]', 'input:not([type=hidden])', 'select', 'textarea', 'summary',
    '[role=button]', '[role=link]', '[role=tab]', '[role=switch]', '[role=checkbox]',
    '[role=radio]', '[role=menuitem]', '[role=slider]', '[data-action]', '[tabindex]:not([tabindex="-1"])',
  ].join(',');
  const frame = root.getBoundingClientRect();
  const scale = root.offsetWidth ? frame.width / root.offsetWidth : 1;
  const pt = (px) => Math.round((px / scale) * 10) / 10;

  const describe = (el) => {
    const cls = (el.getAttribute('class') || '').trim().split(/\s+/).filter(Boolean).slice(0, 3).join('.');
    const action = el.getAttribute('data-action');
    const label = (el.getAttribute('aria-label') || el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 40);
    return `${el.tagName.toLowerCase()}${el.id ? '#' + el.id : ''}${cls ? '.' + cls : ''}`
      + `${action ? `[data-action="${action}"]` : ''}${label ? ` "${label}"` : ''}`;
  };
  /* Drawn in the frame: the clip scan uses this. */
  const rendered = (el) => {
    if (!el.getClientRects().length) return false;
    if (win.getComputedStyle(el).visibility === 'hidden') return false;
    const r = el.getBoundingClientRect();
    if (r.width === 0 || r.height === 0) return false;
    return r.right > frame.left && r.left < frame.right && r.bottom > frame.top && r.top < frame.bottom;
  };
  /* Drawn and reachable: the target scan uses this. */
  const visible = (el) => {
    if (el.closest('[aria-hidden="true"], [inert], [hidden]')) return false;
    return rendered(el) && win.getComputedStyle(el).pointerEvents !== 'none';
  };
  const isScrim = (el) => {
    const r = el.getBoundingClientRect();
    return r.width >= frame.width * 0.9 && r.height >= frame.height * 0.9;
  };
  /* The nearest enclosing target that is not a scrim. */
  const outerTarget = (el) => {
    for (let n = el.parentElement && el.parentElement.closest(TARGET); n; n = n.parentElement && n.parentElement.closest(TARGET)) {
      if (!isScrim(n)) return n;
    }
    return null;
  };
  /* The element box plus an absolutely positioned pseudo-element box with explicit offsets. */
  const hitRegion = (el) => {
    const r = el.getBoundingClientRect();
    const region = { left: r.left, top: r.top, right: r.right, bottom: r.bottom };
    if (win.getComputedStyle(el).position === 'static') return region;
    for (const pseudo of ['::before', '::after']) {
      const s = win.getComputedStyle(el, pseudo);
      if (!s || s.content === 'none' || s.content === 'normal' || s.position !== 'absolute' || s.pointerEvents === 'none') continue;
      const offsets = ['top', 'right', 'bottom', 'left'].map((side) => parseFloat(s[side]));
      if (offsets.some(Number.isNaN)) continue;
      const [top, right, bottom, left] = offsets.map((v) => v * scale);
      region.left = Math.min(region.left, r.left + left);
      region.top = Math.min(region.top, r.top + top);
      region.right = Math.max(region.right, r.right - right);
      region.bottom = Math.max(region.bottom, r.bottom - bottom);
    }
    return region;
  };

  const findings = [];
  /* A target inside another target uses the outer hit region. */
  const candidates = [...root.querySelectorAll(TARGET)].filter(visible);
  const scrims = candidates.filter(isScrim);
  const targets = candidates
    .filter((el) => !isScrim(el) && !outerTarget(el))
    .map((el) => ({ el, region: hitRegion(el) }));
  for (const { el, region } of targets) {
    const width = pt(region.right - region.left), height = pt(region.bottom - region.top);
    if (width < minimum || height < minimum) {
      findings.push({ check: 'small-target', element: describe(el), width, height });
    }
  }
  for (let i = 0; i < targets.length; i += 1) {
    for (let j = i + 1; j < targets.length; j += 1) {
      const a = targets[i].region, b = targets[j].region;
      const x = Math.min(a.right, b.right) - Math.max(a.left, b.left);
      const y = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
      if (pt(x) > 1 && pt(y) > 1) {
        findings.push({ check: 'overlap', element: describe(targets[i].el), other: describe(targets[j].el), width: pt(x), height: pt(y) });
      }
    }
  }
  /* scrollWidth and clientWidth are layout sizes: the review transform does not change them. */
  const layout = (px) => Math.round(px * 10) / 10;
  if (root.scrollWidth > root.clientWidth + 1) {
    findings.push({ check: 'page-overflow', element: describe(root), width: layout(root.scrollWidth), frame: layout(root.clientWidth) });
  }
  for (const el of root.querySelectorAll('*')) {
    if (!rendered(el)) continue;
    const style = win.getComputedStyle(el);
    if ((style.overflowX === 'auto' || style.overflowX === 'scroll') && el.scrollWidth > el.clientWidth + 1) {
      findings.push({ check: 'h-scroll', element: describe(el), width: layout(el.scrollWidth), frame: layout(el.clientWidth) });
    }
    const hides = (value) => value === 'hidden' || value === 'clip';
    const wide = hides(style.overflowX) && el.scrollWidth > el.clientWidth + 1;
    const tall = hides(style.overflowY) && el.scrollHeight > el.clientHeight + 1;
    if (!wide && !tall) continue;
    findings.push({
      check: wide && style.textOverflow === 'ellipsis' ? 'truncated' : 'clipped',
      element: describe(el),
      axis: wide && tall ? 'both' : wide ? 'horizontal' : 'vertical',
    });
  }
  return { scale: Math.round(scale * 1000) / 1000, targets: targets.length, scrims: scrims.length, findings };
}

if (typeof module !== 'undefined') module.exports = veyrandiRenderAudit;
