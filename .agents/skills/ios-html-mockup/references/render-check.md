# Render check and source map

The mockup tests in `tools/tests/` run the artifact scripts without layout. They cannot show
geometry. Taste review checks A2, A9, and A10, overflow, and clipping need a rendered page.
This reference states how to get that evidence and how to read a large mockup.

## Read a large mockup

`docs/design/mockups/root-screens.html` has more than 19,000 lines. Some lines hold embedded
fonts or symbol outlines of up to 96,000 characters. Do not print the file or those lines.

```sh
python3 .agents/skills/ios-html-mockup/scripts/mockup-map.py docs/design/mockups/root-screens.html
python3 .agents/skills/ios-html-mockup/scripts/mockup-map.py <mockup.html> --find sub-costs
```

The map lists the banner regions with line ranges, the `PAGES` registrations, the
`ACTION_HANDLERS` registrations (single assignments and the keys of top-level
`Object.assign(ACTION_HANDLERS, { ... })` blocks), and the long lines. `--functions` adds the
top-level functions. `--find NAME` lists each line that defines or names a page, action,
function, `data-action` value, or string, and elides long lines. Then read a bounded range, for example with `sed -n`.
The map is generated each time; it is not stored, so it is always current.

## Render the states

A render needs a browser and the owner's permission for browser automation. If neither is
available, report the layout checks as "pending render", as the taste review states.

1. Open the artifact from its `file:` URL. Select the state with the address keys from
   `docs/design/README.md`, and add `frame=1` to hide the review layer. For example:
   `root-screens.html#screen=planning&mode=dark&size=xxL&lang=ru&frame=1`.
2. Use the states in scope: each changed screen, the normal and one larger text size, both
   appearances when colors change, RU when copy changes, and iPad when its layout changes.
   Pushed pages and sheets have no address key. Open them through their controls.
3. In each state, run the audit script in the page. With an automation tool that evaluates a
   function, pass the file contents and call the function:

   ```js
   () => { /* contents of scripts/render-audit.js */; return veyrandiRenderAudit(); }
   ```

   The default root is the app layer `.app`. Pass `{ root: '<selector>' }` for an artifact
   with another root.
4. Save a screenshot of each state in ignored local output, for example `.local-output/`.
   Inspect it: the script does not judge composition (A2, A9), color, or glass.

## Read the audit

The result has the review scale, the number of visible targets and scrims, the number of
animations that still run (`animating`), the findings, and the `advisory` list. Sizes are in points (1 CSS px = 1 pt
in the mockups). A scrim is a dim or backdrop target that covers at least 90 % of the frame. It
is not a target: the audit measures the controls inside it and finds no overlap with it.

While a modal is in the frame (`aria-modal="true"` or an open `dialog`, which every sheet is),
the audit counts only the controls inside it: the page behind the sheet is covered. A sheet that
still slides in is not in the frame, so a state with `targets: 0` and `animating` above 0 was
measured mid-motion. Wait until the animation ends, or open the state with `motion=reduced`, and
run the audit again.

| Finding | Meaning | Action |
| --- | --- | --- |
| `small-target` | A hit region under 44 × 44 pt | A10 finding, unless the handoff states a reason. The rule is in [ios-accessibility](../../ios-accessibility/SKILL.md). |
| `overlap` | Two hit regions overlap | A10 finding. Content in a scroll container (`overflow-y` auto or scroll) that passes under chrome is not reported: the chrome is outside every scroll container (a tab bar, a glass toolbar, a docked bar, a sticky composer) or is a sticky or fixed box inside the same one. Check at scroll top that the first row clears the chrome: the audit does not. |
| `page-overflow` | The app layer scrolls sideways | A finding at the smallest layout in scope. |
| `h-scroll` | A scroller has wider content than its frame | A finding when the page scroller scrolls sideways. A carousel can be intended: check DESIGN.md. |
| `clipped` | Content is cut off by `overflow: hidden` or `clip` | Inspect the screenshot. A clipped amount or label is a finding; a decorative clip is not. Visually hidden text (a box that clips to about 1 pt, or to an empty `clip` rectangle: the `.vh` and `.sr` pattern) is not reported. |
| `truncated` | Text ends with an ellipsis | DESIGN.md decides if the element can truncate. An amount never truncates. |
| `small-text` | Text under 11 pt. SVG text is measured as drawn (font size in user units times the screen scale of the text), so a chart label in a scaled `viewBox` counts at its drawn size | A finding unless DESIGN.md or the visual system sets the size. The tab bar labels (SF 10) are not checked; pass `{ chrome: '<selector>' }` for other measured chrome. |
| `text-overlap` | The line boxes of two texts overlap by at least a quarter of the lower box, in one container | Inspect the screenshot. Collided text is a finding. Text in floating chrome is in another container and is not compared. Visually hidden text is not compared. |
| `word-break` | A word, or a run of digits, wraps mid-word onto two lines ("categorie" and "s"). A word that `hyphens: auto` breaks with a hyphen is reported too | A finding when the break comes from `overflow-wrap: anywhere` or `break-word` on a short value or label: widen the column or let the label wrap between words. Judge a hyphenated long word by DESIGN.md. Only text that spans lines is examined. |
| `slop-phrase` | A marketing, praise, placeholder, or fake-data phrase in EN or RU | C1, C2, or C5 finding. The list is `slop` in `tools/screen-text-rules.json`; `tools/screen_text_lint.py` reads it in the static copy too. Open the RU state to check the RU text; read its meaning yourself (C4). |
| `emoji` | Emoji in the text | C6 finding, unless it is synthetic user content such as a payee name. |
| `bad-value` | The text "undefined" or "NaN" as a whole word (case-sensitive), also in visually hidden text | A finding in any state: a value leaked from the code (PC-01: "due 0 undefined"). Find the source of the value. |
| `exclamation` | An exclamation mark | C6 finding in system text. |
| `em-dash` | An em dash in text with no Cyrillic letters | C6 finding in English system text. Russian text keeps its dash. |

The slop list is a floor: text can pass it and still say nothing. Run taste review section C
on the strings.

The `advisory` list holds the measured tells of the [taste review](taste-review.md#measured-tells):
`off-scale-gap`, `group-gap-inversion`, `non-concentric`, `card-in-card`, `multiple-hero`,
`repeated-row-chip`, `card-wall`, and `tint-spread`. Each one is a measured fact, not a finding.
Confirm it on the screenshot, then report it under its section A check or DESIGN.md rule. The
audit options `tint`, `tintAllowed`, `tintBudget`, `tiles`, `heroSize`, and `steps` change what
it measures; name each option that you pass.

The script measures the element box and an absolutely positioned `::before` or `::after` box,
the pattern that enlarges a small glyph. It places the box against the padding box of the
nearest positioned ancestor, so `inset: 0` on a static button measures the positioned card
around it, and it reads a `translate` transform, so `left: 50%; top: 50%; transform:
translate(-50%, -50%)` measures a centered box. It does not see other ways to enlarge a hit
region. It checks visible targets in the current state only. Its findings are
evidence for the review, not a verdict.

Record each render finding in the taste review report as a render finding, with the address
and the screenshot path. Name each state that you did not render.
