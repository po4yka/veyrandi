# Evidence

Production TDD is not applicable: the change edits a review script of a skill. The script tests run the real `render-audit.js` against a stub layout (`python3 -m unittest tools.tests.test_mockup_review_scripts`). Real layout is checked with headless Chrome through the design audit harness, with a copy of the edited script injected. No native, VoiceOver, or Simulator check applies.

Harness note: the harness runs under virtual time, so a sheet that animates in stays at its first frame and shows `targets: 0`. The baseline of the audit had that blind spot. Render sheet states with `motion=reduced` or read the new `animating` count.

## 1.1 Hit region

- Red: `python3 -m unittest tools.tests.test_mockup_review_scripts.RenderAuditTests`: three expected failures (static control with an `inset: 0` pseudo box in a positioned tile, a bordered containing block, a translate transform).
- Green: `python3 -m unittest tools.tests.test_mockup_review_scripts`: 35 passed. The old test that expected a static control to ignore its pseudo box encoded the defect; it now checks a control without a pseudo box and a pseudo box with `pointer-events: none`.
- Mutants killed: translation fixed to 0 (`test_pseudo_box_follows_its_translate_transform`), containing block replaced by the element box (`test_pseudo_box_of_a_static_control_is_placed_against_the_positioned_ancestor`), border width ignored (`test_pseudo_box_starts_inside_the_border_of_its_containing_block`).
- Render: `root-screens.html#screen=overview&mode=light&lang=en&frame=1` with the edited script (`.local-output/fix-audit/base-overview-light-top.json`): the two `small-target` findings of the baseline (`.tile-h` "Week" and "Top spending", 166 x 32) are gone; the hit region is the whole positioned tile.
