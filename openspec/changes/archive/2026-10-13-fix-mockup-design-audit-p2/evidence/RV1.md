# RV1 — Sheet action-button rule keeps its specificity (review of R2)

Review finding (high): R2 changed `.preview-sheet button` to
`.preview-sheet button:not(.row-main, .cell, .seg > button)`. The `:not()` list raised the
specificity from (0,1,1) to (0,2,2), so the rule beat component rules such as
`.preview-sheet button.rec-tile` and `.preview-sheet .rec-link`. The Add chooser tiles lost
their 96 pt height and radius 20, and text links became fill pills.

Fix: `.preview-sheet button:where(:not(.row-main, .cell, .seg > button))` keeps the
exclusions at the old specificity.

TDD: `SheetButtonScopeTests.test_component_buttons_in_sheets_keep_their_own_look` (Chrome).
Red: Add tile `{'tileH': 92, 'tileR': '14px', 'tileBg': 'rgba(118, 118, 128, 0.12)'}`.
Green: height 96 or more, radius 20, not the fill. The other sheet, list, segment, and
entry-form tests stay green.
