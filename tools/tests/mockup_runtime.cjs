// Template and event checks only. This harness does not implement browser layout.
const fs = require('node:fs');
const vm = require('node:vm');

function decode(value) {
  return value.replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
}

class Element {
  constructor(tag, attributes = {}, owner = null) {
    this.tagName = tag.toUpperCase(); this.attributes = attributes;
    this.ownerDocument = owner; this.children = []; this.listeners = {};
    this.scrollTop = 0; this.offsetHeight = 600; this.value = attributes.value || '';
    this.checked = 'checked' in attributes;
    this.classList = {
      contains: name => (this.attributes.class || '').split(/\s+/).includes(name),
      toggle: (name, force) => {
        const classes = new Set((this.attributes.class || '').split(/\s+/).filter(Boolean));
        const include = force === undefined ? !classes.has(name) : force;
        if (include) classes.add(name); else classes.delete(name);
        this.attributes.class = [...classes].join(' '); return include;
      },
      add: (...names) => names.forEach(name => this.classList.toggle(name, true)),
      remove: (...names) => names.forEach(name => this.classList.toggle(name, false)),
    };
  }
  get dataset() {
    return Object.fromEntries(Object.entries(this.attributes).filter(([key]) => key.startsWith('data-'))
      .map(([key, value]) => [key.slice(5).replace(/-([a-z])/g, (_, c) => c.toUpperCase()), value]));
  }
  get parentElement() { return this.parentNode; }
  get id() { return this.attributes.id || ''; }
  get disabled() { return 'disabled' in this.attributes; }
  get textContent() { return decode((this._html || '').replace(/<[^>]*>/g, '')); }
  set textContent(value) { this.innerHTML = String(value).replace(/&/g, '&amp;').replace(/</g, '&lt;'); }
  get innerHTML() { return this._html || ''; }
  set innerHTML(value) {
    this._html = String(value); this.children = [];
    const stack = [this];
    const tokens = /<!--[\s\S]*?-->|<\/?[a-zA-Z][^>]*>/g;
    for (const match of this._html.matchAll(tokens)) {
      const token = match[0];
      if (token.startsWith('<!--')) continue;
      if (token.startsWith('</')) {
        const tag = token.slice(2).match(/^\w+/)[0].toUpperCase();
        for (let i = stack.length - 1; i > 0; i--) {
          if (stack[i].tagName === tag) { stack[i]._html = this._html.slice(stack[i]._start, match.index); stack.length = i; break; }
        }
        continue;
      }
      const tag = token.slice(1).match(/^[\w-]+/)[0]; const attrs = {};
      const source = token.slice(tag.length + 1, -1);
      for (const attr of source.matchAll(/([^\s=/>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?/g)) {
        attrs[attr[1]] = decode(attr[2] ?? attr[3] ?? attr[4] ?? '');
      }
      const child = new Element(tag, attrs, this.ownerDocument);
      child.parentNode = stack.at(-1); child.parentNode.children.push(child);
      child._start = match.index + token.length;
      if (!/^(area|base|br|col|embed|hr|img|input|link|meta|param|source|track|wbr)$/i.test(tag) && !token.endsWith('/>')) stack.push(child);
    }
  }
  getAttribute(name) { return this.attributes[name] ?? null; }
  setAttribute(name, value) { this.attributes[name] = String(value); }
  removeAttribute(name) { delete this.attributes[name]; }
  matches(selector) {
    if (selector.includes(',')) return selector.split(',').some(part => this.matches(part.trim()));
    const parts = selector.trim().split(/\s+(?![^[]*\])/);
    if (parts.length > 1) {
      if (!this.matches(parts.pop())) return false;
      let parent = this.parentNode;
      while (parent) { if (parent.matches(parts.join(' '))) return true; parent = parent.parentNode; }
      return false;
    }
    let simple = selector;
    const attributes = [...simple.matchAll(/\[([\w-]+)(?:([~|^$*]?=)["']?([^\]"']*)["']?)?\]/g)];
    for (const [, name, op, value] of attributes) {
      const actual = this.getAttribute(name);
      if (actual === null || (op === '=' && actual !== value) || (op === '^=' && !actual.startsWith(value))) return false;
    }
    simple = simple.replace(/\[[^\]]*\]/g, '');
    if (simple.includes(':not(')) { const excluded = simple.match(/:not\(([^)]+)\)/)[1]; if (this.matches(excluded)) return false; simple = simple.replace(/:not\([^)]+\)/g, ''); }
    if (simple.includes(':checked') && !this.checked) return false;
    if (simple.includes(':disabled') && !this.disabled) return false;
    simple = simple.replace(/:(checked|disabled|first-child)/g, '');
    const tag = simple.match(/^[\w-]+/); if (tag && this.tagName !== tag[0].toUpperCase()) return false;
    const id = simple.match(/#([\w-]+)/); if (id && this.id !== id[1]) return false;
    for (const [, cls] of simple.matchAll(/\.([\w-]+)/g)) if (!this.classList.contains(cls)) return false;
    return true;
  }
  querySelectorAll(selector) {
    const found = []; const visit = node => node.children.forEach(child => { if (child.matches(selector)) found.push(child); visit(child); });
    visit(this); return found;
  }
  // Depth-first, so the first hit is the first element in document order, as querySelectorAll returns it.
  find(test) {
    for (const child of this.children) { if (test(child)) return child; const hit = child.find(test); if (hit) return hit; }
    return null;
  }
  querySelector(selector) { return this.find(node => node.matches(selector)); }
  closest(selector) { let node = this; while (node) { if (node.matches(selector)) return node; node = node.parentNode; } return null; }
  addEventListener(type, handler) { (this.listeners[type] ||= []).push(handler); }
  dispatchEvent(event) {
    event.target ||= this; event.preventDefault ||= (() => { event.defaultPrevented = true; });
    event.stopPropagation ||= (() => { event.stopped = true; }); event.currentTarget = this;
    for (const handler of this.listeners[event.type] || []) handler(event);
    if (event.bubbles !== false && !event.stopped && this.parentNode) this.parentNode.dispatchEvent(event);
    return !event.defaultPrevented;
  }
  click() { if (!this.disabled) this.dispatchEvent({ type: 'click', bubbles: true }); }
  focus() { this.ownerDocument.activeElement = this; }
  scrollIntoView() {} // No layout assertion uses this method.
}

function loadMockup(path) {
  const source = fs.readFileSync(path, 'utf8');
  const script = source.match(/<script>([\s\S]*?)<\/script>/)[1];
  const document = new Element('document'); document.ownerDocument = document;
  document.innerHTML = '<aside id="panel"></aside><main id="stage"></main><aside id="notes"></aside>';
  document.getElementById = id => document.find(node => node.attributes.id === id);
  document.createElement = tag => new Element(tag, {}, document);
  const location = { hash: '' }; const window = { addEventListener() {} };
  const context = vm.createContext({ document, location, window, URLSearchParams,
    history: { replaceState(_state, _title, url) { location.hash = url; } },
    console, setTimeout, clearTimeout, requestAnimationFrame: callback => callback(),
  });
  const evaluate = (expression, phase) => {
    const started = process.hrtime.bigint(), cpuStarted = process.cpuUsage();
    try {
      return vm.runInContext(expression, context, { timeout: 3000 });
    } catch (error) {
      if (error?.code === 'ERR_SCRIPT_EXECUTION_TIMEOUT') {
        try {
          const cpu = process.cpuUsage(cpuStarted);
          process.stderr.write('mockup-vm-timeout ' + JSON.stringify({ phase,
            wall_ms: Number(process.hrtime.bigint() - started) / 1e6,
            cpu_user_us: cpu.user, cpu_system_us: cpu.system }) + '\n');
        } catch { /* Diagnostic output must not replace the original VM error. */ }
      }
      throw error;
    }
  };
  const run = expression => evaluate(expression, 'run');
  const startup = script.lastIndexOf('\nreadHash();');
  evaluate(startup < 0 ? script : script.slice(0, startup), 'init');
  const nodes = new Proxy({}, { get: (_target, id) => document.getElementById(id) });
  return { run, document, nodes, location, source };
}

module.exports = { loadMockup };
