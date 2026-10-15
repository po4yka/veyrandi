# Evidence

Production TDD is not applicable: the artifact is an offline HTML mockup. Red-green evidence comes from template tests and Chrome geometry checks; renders go to the ignored `.local-output/fix-r2-followups/`.

## 1. AX3 and AX5 overflow (task 1.1)

- Red: `python3 -m unittest test_root_mockup_audit_r2_followups` (in `tools/tests`) failed in 14 of 40 cases before the change: the summary amounts (`.sent .v`), the Cash flow facts, the ring tile text (`.b` of the row amounts and `.tile-left`), the long words «Обязательства» and «Запланированные», and chevrons of 32.2 pt, at AX5 in EN and RU and at AX3 in Capital.
- Green: the same test passes for the 5 screens, AX3 and AX5, EN and RU, large and compact (40 cases): no text or control reaches past the right edge of the scroll area, the scroll area does not scroll sideways, and every period chevron is 44 by 44 pt or more.
- Renders `.local-output/fix-r2-followups/ov2.png` and `ov3.png` (Overview, RU, compact, AX5): the sentence amounts and the Cash flow facts fit the line; the Week tile text wraps.
- Decision: the fit is a shrink-to-fit pass (one unit, down to the Body size) after a layout step that gives the figure the whole line (own line for each Cash flow fact and for the ring tile text). DESIGN.md section 2 says a figure never truncates or wraps and shrinks to 0.7, then keeps shrinking on a lead or a detail; section 11 says a figure that does not fit moves to its own line.

## 2. Sheet titles (task 2.1)

- Red: `test_root_mockup_audit_r2_followups.SheetTitleTests` failed in all 12 cases (xxL, AX3, AX5; EN and RU; large and compact) because the title had `hyphens: auto` and `overflow-wrap: break-word`.
- Green: after `hyphens:none`, `overflow-wrap:normal`, and the title fit in `fitTitles()`: no word broken, the title fits its line, and the size is at least 0.7 of the size before the fit.
- Render `.local-output/fix-r2-followups/sheet-ru.png` (Add sheet, RU, compact, AX5, `motion=reduced`): «Добавить» on one line, no render-audit finding.
