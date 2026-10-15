// A stub layout for render-audit.js tests. Each element states its box, styles, and scroll sizes;
// nothing is laid out. Selector support covers the simple selectors that the audit uses.
const audit = require('../../.agents/skills/ios-html-mockup/scripts/render-audit.js');

function simple(el, selector) {
  if (selector === '*') return true;
  const not = selector.match(/^(.*):not\((.+)\)$/);
  if (not) return (not[1] === '' || simple(el, not[1])) && !simple(el, not[2]);
  const match = selector.match(/^([a-z]*)((?:\.[\w-]+)*)((?:\[[^\]]+\])*)$/);
  if (!match) throw new Error(`unsupported selector ${selector}`);
  const [, tag, classes, attributes] = match;
  if (tag && el.tag !== tag) return false;
  for (const name of classes.split('.').filter(Boolean)) {
    if (!(el.attrs.class || '').split(/\s+/).includes(name)) return false;
  }
  for (const [, name, value] of attributes.matchAll(/\[([\w-]+)(?:=["']?([^"'\]]*)["']?)?\]/g)) {
    if (!(name in el.attrs)) return false;
    if (value !== undefined && el.attrs[name] !== value) return false;
  }
  return true;
}
const matches = (el, list) => list.split(',').some((s) => simple(el, s.trim()));

function build(spec, parent = null) {
  const [left, top, width, height] = spec.rect || [0, 0, 0, 0];
  const el = {
    tag: spec.tag || 'div', attrs: spec.attrs || {}, parentElement: parent, kids: [],
    style: { position: 'static', visibility: 'visible', pointerEvents: 'auto', overflowX: 'visible', overflowY: 'visible', textOverflow: 'clip', fontSize: '17px', ...spec.style },
    pseudo: spec.pseudo || {},
    offsetWidth: spec.offsetWidth ?? width,
    scrollWidth: spec.scroll?.[0] ?? width, clientWidth: spec.scroll?.[1] ?? width,
    scrollHeight: spec.scroll?.[2] ?? height, clientHeight: spec.scroll?.[3] ?? height,
    textContent: spec.text || '', id: spec.attrs?.id || '',
  };
  el.tagName = el.tag.toUpperCase();
  /* spec.svg marks an SVG text; its screen transform scales user units to screen px. */
  if (spec.svg) el.getScreenCTM = () => ({ a: spec.svg.scale, b: 0, c: 0, d: spec.svg.scale, e: 0, f: 0 });
  el.getAttribute = (name) => (name in el.attrs ? el.attrs[name] : null);
  el.getBoundingClientRect = () => ({ left, top, width, height, right: left + width, bottom: top + height });
  el.getClientRects = () => (el.style.display === 'none' || !spec.rect ? [] : [el.getBoundingClientRect()]);
  el.closest = (selector) => { for (let n = el; n; n = n.parentElement) if (matches(n, selector)) return n; return null; };
  el.nodeType = 1;
  el.kids = (spec.children || []).map((child) => build(child, el));
  /* A text node states its line boxes; by default one box, the element box. */
  const toRect = ([l, t, w, h]) => ({ left: l, top: t, width: w, height: h, right: l + w, bottom: t + h });
  const lines = (spec.textRects || [[left, top, width, height]]).map(toRect);
  /* wordRects states the line boxes of a word; any other word has the first line box of the text. */
  const wordRects = Object.fromEntries(Object.entries(spec.wordRects || {}).map(([word, rects]) => [word, rects.map(toRect)]));
  el.childNodes = [...(spec.text ? [{ nodeType: 3, nodeValue: spec.text, rects: lines, wordRects }] : []), ...el.kids];
  el.querySelectorAll = (selector) => {
    const out = [];
    const walk = (n) => n.kids.forEach((k) => { if (matches(k, selector)) out.push(k); walk(k); });
    walk(el);
    return out;
  };
  el.querySelector = (selector) => (matches(el, selector) ? el : el.querySelectorAll(selector)[0] || null);
  return el;
}

function run(spec, options = {}) {
  const body = build({ tag: 'body', rect: [0, 0, 1000, 1000], children: [spec] });
  const doc = {
    body, querySelector: (selector) => body.querySelector(selector),
    createRange: () => {
      let node = null, start = 0, end = 0, whole = true;
      return {
        selectNodeContents: (n) => { node = n; whole = true; },
        setStart: (n, offset) => { node = n; start = offset; whole = false; },
        setEnd: (n, offset) => { end = offset; },
        getClientRects: () => (whole ? node.rects : node.wordRects[node.nodeValue.slice(start, end)] || [node.rects[0]]),
      };
    },
    getAnimations: () => (options.animations || []).map((a) => ({ playState: a.playState || 'running', effect: { target: a.outside ? { parentElement: null } : undefined, getComputedTiming: () => ({ iterations: a.iterations === 'Infinity' ? Infinity : a.iterations ?? 1 }) } })),
  };
  const win = { getComputedStyle: (el, pseudo) => (pseudo ? el.pseudo[pseudo] || { content: 'none' } : el.style) };
  return audit({ document: doc, window: win, ...options });
}

module.exports = { run };
