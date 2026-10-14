# Evidence

Production TDD is not applicable: the change edits a review script of a skill. The script tests run the real `render-audit.js` against a stub layout (`python3 -m unittest tools.tests.test_mockup_review_scripts`). Real layout is checked with headless Chrome through the design audit harness, with a copy of the edited script injected. No native, VoiceOver, or Simulator check applies.

Harness note: the harness runs under virtual time, so a sheet that animates in stays at its first frame and shows `targets: 0`. The baseline of the audit had that blind spot. Render sheet states with `motion=reduced` or read the new `animating` count.
