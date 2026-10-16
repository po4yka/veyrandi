# Design

## Context

The text-size system of the root mockup is `.app.ax3` and `.app.ax5` (class `a11y` on the xxL layout). `axScale()` multiplies every text size, and `fitFigures()`, `fitHeroes()`, and `fitTitles()` shrink a figure or a word that does not fit. SVG chart text, toolbar, tab bar, and icons do not scale.

## Decisions

- One mechanism for words: at an accessibility size the CSS stops breaking inside a word (`overflow-wrap: normal`, no hyphenation, per DESIGN.md section 11) and `fitFigures()` shrinks the one word that does not fit, down to the body size.
- Rows stack at an accessibility size: the text takes the full width beside the glyph, the trailing figure and the Cover action go under it, and the chevron sits in a trailing slot.
- Sheets use the native pattern for AX: Cancel and Done on the first row, the title on its own row. A stepper shows the current step only. Grids become one column.
- Chart text: value-bearing callouts scale with Dynamic Type; axis ticks are dropped at AX because the list equivalent carries the values.
- Declined or limited findings are recorded in evidence.md with the reason.
