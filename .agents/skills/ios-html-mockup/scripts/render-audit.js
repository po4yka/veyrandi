/*
 * Render audit for a Veyrandi HTML mockup. Run it in a rendered page, for example with the
 * evaluate step of a browser automation tool:
 *
 *   () => { <this file>; return veyrandiRenderAudit(); }
 *
 * It measures the current state only. Open each address state that the review needs first
 * (references/render-check.md). The result has the review scale, the number of targets, the
 * number of scrims, the number of animations that still run (a sheet that still slides in has no
 * controls in the frame: wait, or open the state with motion=reduced), and the findings:
 *
 *   small-target  A control whose hit region is smaller than 44 x 44 pt (taste review A10).
 *   overlap       Two hit regions that overlap (A10). Content that scrolls under chrome is not an
 *                 overlap: the chrome is outside every scroll container (a tab bar, a toolbar,
 *                 a docked bar) or is a sticky or fixed box inside the same one.
 *   page-overflow The app layer is wider than its frame: horizontal page scroll.
 *   h-scroll      An element with overflow-x auto or scroll has wider content. A page scroller
 *                 that scrolls sideways is a finding; a carousel can be intended.
 *   clipped       An element that hides overflowing content (overflow hidden or clip). Visually
 *                 hidden text (a box that clips to about 1 pt: .vh, .sr) is skipped here, in
 *                 text-overlap, and in small-text; its copy is still read.
 *   truncated     The same with text-overflow: ellipsis. DESIGN.md decides if it is allowed.
 *   small-text    Text under 11 pt, the iOS caption 2 floor. Text in the tab bar and in the
 *                 chrome that the option chrome adds is not checked. SVG text is measured as
 *                 drawn: its font size in user units times the screen scale of the text.
 *   text-overlap  The line boxes of two texts overlap by at least a quarter of the lower box,
 *                 in the same positioned or clipping container.
 *   word-break    A word, or a run of digits, that wraps mid-word onto two lines (a hyphenated
 *                 word counts too). Only text that spans lines is examined.
 *   slop-phrase   A marketing, praise, placeholder, or fake-data phrase in EN or RU (taste review
 *                 C1, C2, C5). tools/screen_text_lint.py reads the same list in the static copy.
 *   emoji         Emoji in the text (taste review C6). User content can hold emoji: judge it.
 *   bad-value     The literal text "undefined" or "NaN" (a value that leaked from the code).
 *                 It is read in visually hidden text too.
 *   exclamation   An exclamation mark (taste review C6).
 *   em-dash       An em dash in English text (taste review C6). The check skips an element
 *                 whose own text has Cyrillic letters, so Russian text keeps its dash and
 *                 an EN string that holds a Russian name is not checked.
 *
 * Text checks read the text that an element holds itself, in the visible frame. They read the
 * current language only: open the RU state for Russian text.
 *
 * The mockups use 1 CSS px = 1 pt. The review stage scales the device frame with a transform,
 * so the audit divides measured sizes by the scale of the app layer. A hit region includes an
 * absolutely positioned ::before or ::after box, the pattern that enlarges a small glyph. The
 * box is placed against the padding box of the nearest positioned ancestor, with the computed
 * offsets (an inset, or a left and top with a width) and the translation of a transform. Other
 * hit-region tricks are not measured: inspect them by hand.
 * A scrim (a dim or backdrop target that covers at least 90 % of the frame in both axes) is not
 * a target: the audit counts it apart, measures the controls inside it, and finds no overlap
 * with it.
 * While a modal (aria-modal="true" or an open dialog) is in the frame, only the controls inside it
 * are targets: the page behind it is covered.
 * The findings are evidence for a person to judge, not an acceptance verdict.
 *
 * The advisory list holds measured visual tells (taste review, Measured tells). They are weaker
 * evidence than the findings: confirm each one on the screenshot. They read the direct children
 * of a named container (an element with a class) outside SVG, controls, and measured chrome, and
 * skip inline boxes:
 *
 *   off-scale-gap        A gap between two siblings that is above 2 pt and at most 32 pt and is
 *                        not a spacing step (options.steps, else the DESIGN.md section 9 scale; a
 *                        test keeps it equal to tools/visual-tell-allow.json). Two text runs side by side
 *                        are type spacing and are skipped. data-gap-reason on a sibling states a
 *                        reason and skips the gap.
 *   group-gap-inversion  The space above a heading is not larger than the space below it (A14).
 *   non-concentric       A child with a uniform inset smaller than the parent radius whose radius
 *                        is not the parent radius minus the inset, at least 4 pt (DESIGN.md
 *                        section 9). A capsule in a capsule and a control are skipped.
 *   card-in-card         A surface (a background and a radius of 8 pt or more) whose child is a
 *                        surface at least half as wide: the nested cards of taste review section D.
 *   multiple-hero        More than one Geist figure at the hero size (34 pt or more) in the frame
 *                        (A2). The spans of one figure count once.
 *   repeated-row-chip    Four or more rows that each hold the same small painted chip (A13).
 *   card-wall            Three or more equal-width surfaces with the same children (A4). The
 *                        decided Overview tiles (.tiles) are skipped.
 *   tint-spread          More elements painted with the palette tint than the budget (2) outside
 *                        controls (DESIGN.md section 9: the tint marks controls, the current
 *                        period, and covers).
 *
 * Options: steps, heroSize, tiles, tint (else the --tint of the root), tintAllowed, tintBudget.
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
  const inside = (el, other) => { for (let n = el; n; n = n.parentElement) if (n === other) return true; return false; };
  /* Drawn in the frame: the clip scan uses this. */
  const rendered = (el) => {
    if (!el.getClientRects().length) return false;
    if (win.getComputedStyle(el).visibility === 'hidden') return false;
    const r = el.getBoundingClientRect();
    if (r.width === 0 || r.height === 0) return false;
    return r.right > frame.left && r.left < frame.right && r.bottom > frame.top && r.top < frame.bottom;
  };
  /* An open modal, a sheet or a dialog, covers the page: only its controls (and the scrim around
     it) are reachable. In a stack, the last one in the document is on top. */
  const modal = [...root.querySelectorAll('[aria-modal="true"], dialog[open]')].filter(rendered).pop();
  /* Drawn and reachable: the target scan uses this. */
  const visible = (el) => {
    if (el.closest('[aria-hidden="true"], [inert], [hidden]')) return false;
    if (modal && !inside(el, modal) && !inside(modal, el)) return false;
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
  /* The padding box that an absolutely positioned pseudo-element is placed against: the box of
     the nearest positioned ancestor (the element itself when it is positioned), or the root. */
  const containingBlock = (el) => {
    let block = el;
    while (block !== root && block.parentElement && win.getComputedStyle(block).position === 'static') block = block.parentElement;
    const r = block.getBoundingClientRect(), s = win.getComputedStyle(block);
    const border = (side) => (parseFloat(s[`border${side}Width`]) || 0) * scale;
    return { left: r.left + border('Left'), top: r.top + border('Top'), right: r.right - border('Right'), bottom: r.bottom - border('Bottom') };
  };
  /* The x and y of a translate in a computed transform matrix, in layout px. */
  const translation = (transform) => {
    const match = /^matrix(3d)?\(([^)]+)\)$/.exec(transform || '');
    if (!match) return [0, 0];
    const v = match[2].split(',').map(parseFloat);
    return (match[1] ? [v[12], v[13]] : [v[4], v[5]]).map((n) => n || 0);
  };
  /* The element box plus an absolutely positioned pseudo-element box. Its box comes from the four
     computed offsets (an inset, or a left and top with a width) and a translate transform. */
  const hitRegion = (el) => {
    const r = el.getBoundingClientRect();
    const region = { left: r.left, top: r.top, right: r.right, bottom: r.bottom };
    let block = null;
    for (const pseudo of ['::before', '::after']) {
      const s = win.getComputedStyle(el, pseudo);
      if (!s || s.content === 'none' || s.content === 'normal' || s.position !== 'absolute' || s.pointerEvents === 'none') continue;
      const offsets = ['top', 'right', 'bottom', 'left'].map((side) => parseFloat(s[side]));
      if (offsets.some(Number.isNaN)) continue;
      block = block || containingBlock(el);
      const [top, right, bottom, left] = offsets.map((v) => v * scale);
      const [dx, dy] = translation(s.transform).map((v) => v * scale);
      region.left = Math.min(region.left, block.left + left + dx);
      region.top = Math.min(region.top, block.top + top + dy);
      region.right = Math.max(region.right, block.right - right + dx);
      region.bottom = Math.max(region.bottom, block.bottom - bottom + dy);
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
  /* Content scrolls under chrome by design: a tab bar, a glass toolbar, a docked bar, a sticky
     composer or header. The content is in a scroll container (overflow-y auto or scroll). The
     chrome is outside every scroll container, or it is a sticky or fixed box inside that one. */
  const scrollerOf = (el) => {
    for (let n = el.parentElement; n && n !== root; n = n.parentElement) {
      const overflow = win.getComputedStyle(n).overflowY;
      if (overflow === 'auto' || overflow === 'scroll') return n;
    }
    return null;
  };
  const scrollsUnder = (content, chrome) => {
    const scroller = scrollerOf(content);
    if (!scroller) return false;
    if (!inside(chrome, scroller)) return !scrollerOf(chrome);
    for (let n = chrome; n !== scroller; n = n.parentElement) {
      const position = win.getComputedStyle(n).position;
      if (position === 'sticky' || position === 'fixed') return true;
    }
    return false;
  };
  for (let i = 0; i < targets.length; i += 1) {
    for (let j = i + 1; j < targets.length; j += 1) {
      if (scrollsUnder(targets[i].el, targets[j].el) || scrollsUnder(targets[j].el, targets[i].el)) continue;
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
  const hides = (value) => value === 'hidden' || value === 'clip';
  /* Visually hidden content (the .vh and .sr pattern): a box that clips to about 1 pt in one
     axis (padding can keep the other axis taller), or to an empty clip rectangle, and all that
     it holds. A screen reader speaks it; nobody sees it, so it cannot be clipped, collide, or
     be small. */
  const visuallyHidden = (el) => {
    for (let n = el; n && n !== root; n = n.parentElement) {
      const s = win.getComputedStyle(n);
      if (String(s.clip).replace(/px|\s/g, '') === 'rect(0,0,0,0)') return true;
      if (!hides(s.overflowX) && !hides(s.overflowY)) continue;
      const r = n.getBoundingClientRect();
      if (pt(Math.min(r.width, r.height)) <= 2) return true;
    }
    return false;
  };
  for (const el of root.querySelectorAll('*')) {
    if (!rendered(el)) continue;
    const style = win.getComputedStyle(el);
    if ((style.overflowX === 'auto' || style.overflowX === 'scroll') && el.scrollWidth > el.clientWidth + 1) {
      findings.push({ check: 'h-scroll', element: describe(el), width: layout(el.scrollWidth), frame: layout(el.clientWidth) });
    }
    const wide = hides(style.overflowX) && el.scrollWidth > el.clientWidth + 1;
    const tall = hides(style.overflowY) && el.scrollHeight > el.clientHeight + 1;
    if ((!wide && !tall) || visuallyHidden(el)) continue;
    findings.push({
      check: wide && style.textOverflow === 'ellipsis' ? 'truncated' : 'clipped',
      element: describe(el),
      axis: wide && tall ? 'both' : wide ? 'horizontal' : 'vertical',
    });
  }

  /* Text checks read the text that an element holds itself, not the text of its children. */
  const ownText = (el) => [...el.childNodes].filter((n) => n.nodeType === 3)
    .map((n) => n.nodeValue).join('').replace(/\s+/g, ' ').trim();
  const texts = [...root.querySelectorAll('*')].filter((el) => rendered(el) && ownText(el));
  /* The text that a person sees: the size and collision checks skip visually hidden text. */
  const seen = texts.filter((el) => !visuallyHidden(el));
  /* Chrome that the visual system measures under 11 pt: the tab bar labels are SF 10. The
     option adds selectors to the tab bar. */
  const chrome = ['.tabbar', options.chrome].filter(Boolean).join(',');
  /* An SVG text states its font size in user units. The screen transform of the text (the
     viewBox scale and the review scale) gives the size that is drawn. */
  const fontSize = (el) => {
    const size = parseFloat(win.getComputedStyle(el).fontSize);
    const matrix = el.getScreenCTM && el.getScreenCTM();
    return matrix ? Math.round(size * Math.hypot(matrix.a, matrix.b) / scale * 10) / 10 : size;
  };
  for (const el of seen) {
    if (el.closest(chrome)) continue;
    const size = fontSize(el);
    if (size < 11) findings.push({ check: 'small-text', element: describe(el), size });
  }
  /* A word that wraps mid-word (AS-7: "categorie" and "s"): a text of two or more lines whose run
     of letters or digits has line boxes on two lines. Only a text that spans lines is walked. */
  const lineOf = (r) => (r.top + r.bottom) / 2, lineHeight = (r) => r.bottom - r.top;
  const spansLines = (rects) => rects.some((p) => rects.some((q) => Math.abs(lineOf(p) - lineOf(q)) > 0.5 * Math.min(lineHeight(p), lineHeight(q))));
  for (const el of seen) {
    for (const node of el.childNodes) {
      if (node.nodeType !== 3) continue;
      const whole = doc.createRange();
      whole.selectNodeContents(node);
      if (!spansLines([...whole.getClientRects()])) continue;
      for (const match of node.nodeValue.matchAll(/[\p{L}\p{N}]{2,}/gu)) {
        const word = doc.createRange();
        word.setStart(node, match.index);
        word.setEnd(node, match.index + match[0].length);
        if (spansLines([...word.getClientRects()])) findings.push({ check: 'word-break', element: describe(el), word: match[0] });
      }
    }
  }
  /* Only text in the same positioned or clipping container is compared: content that scrolls
     under floating chrome is in another container. */
  const containerOf = (el) => {
    for (let n = el.parentElement; n && n !== root; n = n.parentElement) {
      const s = win.getComputedStyle(n);
      if (s.position !== 'static' || s.overflowX !== 'visible' || s.overflowY !== 'visible') return n;
    }
    return root;
  };
  const groups = new Map();
  for (const el of seen) {
    const key = containerOf(el);
    if (!groups.has(key)) groups.set(key, []);
    /* The line boxes of the text itself, not the element box: a block heading is as wide as
       its container, but its text is not. */
    const boxes = [];
    for (const node of el.childNodes) {
      if (node.nodeType !== 3 || !node.nodeValue.trim()) continue;
      const range = doc.createRange();
      range.selectNodeContents(node);
      boxes.push(...range.getClientRects());
    }
    groups.get(key).push({ el, boxes });
  }
  for (const group of groups.values()) {
    for (let i = 0; i < group.length; i += 1) {
      for (let j = i + 1; j < group.length; j += 1) {
        const a = group[i], b = group[j];
        if (inside(a.el, b.el) || inside(b.el, a.el)) continue;
        /* Line boxes of adjacent lines can touch by a few points; the ink cannot. A collision
           covers at least a quarter of the lower box. */
        const hit = a.boxes.some((p) => b.boxes.some((q) => (
          pt(Math.min(p.right, q.right) - Math.max(p.left, q.left)) > 1
          && Math.min(p.bottom, q.bottom) - Math.max(p.top, q.top)
            > 0.25 * Math.min(p.bottom - p.top, q.bottom - q.top))));
        if (hit) findings.push({ check: 'text-overlap', element: describe(a.el), other: describe(b.el) });
      }
    }
  }
  /* Copy: taste review C1, C2, C5, and C6. Whole words; an -s, -ed, or -ing ending also
     matches, and a final e can drop ("streamlined", "skyrocketing"). A Russian stem(a|b)
     matches with each ending in its list. */
  /* The same list as slop in tools/screen-text-rules.json (a test compares them). */
  const SLOP = [
    'effortless', 'effortlessly', 'seamless', 'seamlessly', 'elevate your', 'supercharge', 'empower', 'unleash',
    'next-gen', 'next-level', 'game-changer', 'game changer', 'cutting-edge', 'state-of-the-art', 'revolutionize',
    'revolutionise', 'revolutionary', 'reimagine', 'smarter', 'delve', 'oops', 'welcome back', "let's get started",
    'let’s get started', 'your journey', 'lorem ipsum', 'john doe', 'jane doe', 'ai-powered', 'all-in-one',
    'at your fingertips', 'take control', 'level up', 'like never before', 'transform your', 'skyrocket',
    'streamline', 'say goodbye to', 'look no further', 'designed to help', 'tailored to you', 'made simple',
    'made easy', "you've got this", 'you’ve got this', 'great job',
    'search anything', 'type here', 'xxx', '[x]', '12345',
    'бесшовн(ый|ая|ое|ые|ого|ому|ой|ую|ым|ыми|ых|ом|о)', 'без усилий',
    'революционн(ый|ая|ое|ые|ого|ому|ой|ую|ым|ыми|ых|ом|о)', 'нового поколения',
    'всё под контролем', 'все под контролем', 'на кончиках пальцев', 'с возвращением', 'давайте начнём',
    'давайте начнем', 'отличная работа', 'у вас всё получится', 'упс', 'иван иванов',
    'поиск чего угодно',
  ];
  const escape = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const words = SLOP.map((s) => {
    const stem = /^([^()]+)\(([^()]+)\)$/.exec(s);
    if (stem && /\p{Script=Cyrillic}/u.test(s)) return `${escape(stem[1])}(?:${stem[2].split('|').map(escape).join('|')})`;
    return s.endsWith('e') ? `${escape(s.slice(0, -1))}(?:e|es|ed|ing)` : `${escape(s)}(?:s|ed|ing)?`;
  }).join('|');
  const slop = new RegExp(`(?<![\\p{L}\\p{N}])((?:${words}))(?![\\p{L}\\p{N}])`, 'giu');
  const emoji = /\p{Emoji_Presentation}|\p{Extended_Pictographic}️/u;
  /* A value that leaked into the text from the code (PC-01: "due 0 undefined"). Case matters: a word
     such as Nan or Banana is text. */
  const leaked = /(?<![\p{L}\p{N}])(?:undefined|NaN)(?![\p{L}\p{N}])/gu;
  for (const el of texts) {
    const value = ownText(el);
    for (const match of value.matchAll(slop)) {
      findings.push({ check: 'slop-phrase', element: describe(el), phrase: match[1].toLowerCase() });
    }
    for (const match of value.matchAll(leaked)) findings.push({ check: 'bad-value', element: describe(el), value: match[0] });
    if (emoji.test(value)) findings.push({ check: 'emoji', element: describe(el) });
    if (/[!！¡]/.test(value)) findings.push({ check: 'exclamation', element: describe(el) });
    if (value.includes('\u2014') && !/\p{Script=Cyrillic}/u.test(value)) findings.push({ check: 'em-dash', element: describe(el) });
  }
  /* Advisory tells: measured facts for a person to confirm on the screenshot. */
  const advisory = [];
  /* The spacing_steps of tools/visual-tell-allow.json (a test compares them). */
  const steps = options.steps || [0, 4, 8, 12, 16, 24, 32];
  const num = (v) => parseFloat(v) || 0;
  const rgb = (value) => {
    const c = String(value || '').trim();
    const hex = /^#([0-9a-f]{3}|[0-9a-f]{6})$/i.exec(c);
    if (hex) {
      const h = hex[1].length === 3 ? hex[1].replace(/./g, '$&$&') : hex[1];
      return [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16)).join(',');
    }
    const m = /^rgba?\(\s*([\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)(?:[,\s/]+([\d.]+)(%?))?\s*\)$/.exec(c);
    if (!m || (m[4] !== undefined && parseFloat(m[4]) === 0)) return null;
    return [m[1], m[2], m[3]].map((v) => Math.round(Number(v))).join(',');
  };
  const box = (el) => el.getBoundingClientRect();
  const kids = (el) => [...el.childNodes].filter((n) => n.nodeType === 1 && rendered(n) && !visuallyHidden(n)
    && !/^(inline|contents)$/.test(win.getComputedStyle(n).display || ''));
  const radius = (el) => pt(num(win.getComputedStyle(el).borderTopLeftRadius) * scale);
  const capsule = (el) => radius(el) >= pt(box(el).height) / 2 - 0.5;
  const surface = (el) => !el.closest(TARGET) && rgb(win.getComputedStyle(el).backgroundColor)
    && radius(el) >= 8 && !capsule(el);
  /* Controls and measured chrome keep native metrics; their insides are not measured. */
  const containers = [root, ...root.querySelectorAll('[class]')].filter((el) => rendered(el) && !el.closest('svg')
    && !el.closest(TARGET) && !el.closest(chrome) && !/^inline/.test(win.getComputedStyle(el).display || ''));
  const textRun = (el) => !kids(el).length;
  const gapsSeen = new Set();
  for (const parent of containers) {
    const list = kids(parent);
    for (let i = 1; i < list.length; i += 1) {
      const a = box(list[i - 1]), b = box(list[i]);
      /* Two text runs side by side are type spacing, not layout. */
      const gap = b.top >= a.bottom - 0.5 ? pt(b.top - a.bottom)
        : b.left >= a.right - 0.5 && !(textRun(list[i - 1]) && textRun(list[i])) ? pt(b.left - a.right) : null;
      if (gap === null || gap <= 2 || gap > 32 || steps.some((s) => Math.abs(s - gap) <= 0.5)) continue;
      if (list[i - 1].getAttribute('data-gap-reason') !== null || list[i].getAttribute('data-gap-reason') !== null) continue;
      const key = `${describe(parent)} ${gap}`;
      if (!gapsSeen.has(key)) { gapsSeen.add(key); advisory.push({ check: 'off-scale-gap', element: describe(parent), gap }); }
    }
    for (let i = 1; i < list.length - 1; i += 1) {
      if (!/^h[1-6]$/i.test(list[i].tagName) && list[i].getAttribute('role') !== 'heading') continue;
      const above = pt(box(list[i]).top - box(list[i - 1]).bottom), below = pt(box(list[i + 1]).top - box(list[i]).bottom);
      if (above >= 0 && below >= 0 && above <= below) advisory.push({ check: 'group-gap-inversion', element: describe(list[i]), above, below });
    }
    const outer = radius(parent);
    for (const child of list) {
      const inner = radius(child);
      if (!outer || !inner || child.closest(TARGET) || (capsule(parent) && capsule(child))) continue;
      const x = pt(box(child).left - box(parent).left), y = pt(box(child).top - box(parent).top);
      if (x < 0 || Math.abs(x - y) > 1 || x >= outer) continue;
      const expected = Math.max(4, Math.round((outer - x) * 10) / 10);
      if (Math.abs(inner - expected) > 1) advisory.push({ check: 'non-concentric', element: describe(child), outer, inset: x, radius: inner, expected });
    }
    if (surface(parent)) {
      for (const child of list) {
        if (surface(child) && box(child).width >= box(parent).width / 2) advisory.push({ check: 'card-in-card', element: describe(child), parent: describe(parent) });
      }
    }
    const shape = (el) => kids(el).map((k) => `${k.tagName}.${k.getAttribute('class') || ''}`).join(',');
    const cards = list.filter(surface);
    if (cards.length >= 3 && cards.length === list.length && !parent.closest(options.tiles || '.tiles')
      && cards.every((c) => Math.abs(pt(box(c).width) - pt(box(cards[0]).width)) <= 1 && shape(c) === shape(cards[0]))) {
      advisory.push({ check: 'card-wall', element: describe(parent), cards: cards.length, width: pt(box(cards[0]).width) });
    }
    if (list.length >= 4) {
      const chipOf = (row) => [...row.querySelectorAll('*')].find((el) => {
        const r = box(el);
        return rendered(el) && rgb(win.getComputedStyle(el).backgroundColor) && radius(el) > 0 && pt(r.width) <= 44 && pt(r.height) <= 44;
      });
      const chips = list.map(chipOf);
      const mark = (el) => `${win.getComputedStyle(el).backgroundColor} ${el.innerHTML === undefined ? el.textContent : el.innerHTML}`;
      if (chips.every(Boolean) && new Set(chips.map(mark)).size === 1) advisory.push({ check: 'repeated-row-chip', element: describe(parent), rows: list.length });
    }
  }
  /* One hero figure can hold several spans (a sign, the digits): the outermost Geist box at the hero
     size is the figure. */
  const heroSize = (el) => /geist/i.test(win.getComputedStyle(el).fontFamily || '') && fontSize(el) >= (options.heroSize || 34);
  const figure = (el) => { let top = el; while (top.parentElement && top !== root && heroSize(top.parentElement)) top = top.parentElement; return top; };
  const heroes = [...new Set(seen.filter(heroSize).map(figure))];
  if (heroes.length > 1) advisory.push({ check: 'multiple-hero', count: heroes.length, elements: heroes.map(describe) });
  const rootStyle = win.getComputedStyle(root);
  const tint = rgb(options.tint || (rootStyle.getPropertyValue ? rootStyle.getPropertyValue('--tint') : rootStyle['--tint']));
  if (tint) {
    const tinted = [...root.querySelectorAll('*')].filter((el) => {
      if (!rendered(el) || visuallyHidden(el) || el.closest(TARGET) || (options.tintAllowed && el.closest(options.tintAllowed))) return false;
      const s = win.getComputedStyle(el);
      return (ownText(el) && rgb(s.color) === tint) || rgb(s.backgroundColor) === tint || rgb(s.fill) === tint
        || rgb(s.stroke) === tint || (num(s.borderTopWidth) > 0 && rgb(s.borderTopColor) === tint);
    });
    const budget = options.tintBudget === undefined ? 2 : options.tintBudget;
    if (tinted.length > budget) advisory.push({ check: 'tint-spread', count: tinted.length, budget, elements: tinted.slice(0, 8).map(describe) });
  }
  /* A sheet that still slides in is not in the frame yet, and its controls are not counted: the
     number of finite animations that still run tells that the sizes can be mid-motion. */
  const animating = doc.getAnimations ? doc.getAnimations().filter((a) => {
    const target = a.effect && a.effect.target;
    return a.playState === 'running' && Number.isFinite(a.effect.getComputedTiming().iterations) && (!target || inside(target, root));
  }).length : 0;
  return { scale: Math.round(scale * 1000) / 1000, targets: targets.length, scrims: scrims.length, animating, findings, advisory };
}

if (typeof module !== 'undefined') module.exports = veyrandiRenderAudit;
