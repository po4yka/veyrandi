# Design

## Context

`render-audit.js` runs in a rendered page. Its tests run the real script against a stub layout (`tools/tests/render_audit_dom.cjs`): each element states its box, computed styles, and line boxes. Real renders are the second proof: the harness injects the script into a mockup and writes the findings as JSON.

## Goals / Non-Goals

Goals: remove each false positive and blind spot of the audit section without losing a real finding, and keep the existing checks green.

Non-goals: new product rules, mockup fixes, a pass or fail verdict, and review chrome outside the app layer when the root is not `.app` (the `chrome` option already covers it).

## Decisions

- Hit region. An absolutely positioned pseudo-element is placed against its containing block, which is the nearest positioned ancestor and not always the element. The region uses the padding box of that block, the four computed offsets, and the translation of the computed `transform` matrix. `.tile-h::after{inset:0}` on a static button then measures the tile, and `left:50%;top:50%;width:max(100%,44px);transform:translate(-50%,-50%)` measures a centered 44 pt box.
- Visually hidden text. A box that hides its overflow and has a side of at most 2 pt (in app points; padding can keep the other side taller, as in `.vh` on `.private-note`), or a box with an empty `clip` rectangle, is visually hidden, as is every descendant. The clipped, truncated, text-overlap, and small-text checks skip it. Copy checks (slop, emoji, exclamation, em dash, bad value) still read it, because a screen reader speaks it.
- Chrome that content scrolls under. Two targets do not overlap when one is in a scroll container (`overflow-y` auto or scroll) and the other is outside every scroll container (a tab bar, a glass toolbar, a docked bar, a sticky composer), or is a sticky or fixed box inside the same container (a sticky header). A docked bar can be a static flex sibling of the scroller, so the rule does not ask for a positioned box. Two targets in one chrome, in one scroller, or in two scroll containers still overlap. The audit does not check that the first row clears the chrome at scroll top.
- Open sheet or dialog. When an element with `aria-modal="true"` (or an open `dialog`) is drawn in the frame, a target outside it is covered and is not visible. The scrim that holds the dialog stays a scrim. A sheet that still slides in is not in the frame, so the report adds `animating`: the number of finite animations that still run. A count above 0 explains `targets: 0`.
- SVG text. The computed font size of an SVG text is in user units. The audit multiplies it by the scale of the screen transform of the text and divides by the review scale.
- `word-break`. A text node that spans more than one line box is tested word by word: a run of letters or digits whose range has two line boxes that do not share a line is a broken word. `hyphens: auto` words are reported too, because the browser may break without a dictionary.
- `bad-value`. The words `undefined` and `NaN` (case-sensitive, whole words) in own text.

## Scenarios

Each branch has a stub-layout test that was red first and a mutation check (the branch removed or inverted makes a named test fail). Real renders of the baseline states of the audit prove that the false positives are gone and the real findings stay.
