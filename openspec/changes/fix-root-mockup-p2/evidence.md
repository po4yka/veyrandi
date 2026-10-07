# Evidence

Production TDD is not applicable: this change repairs an offline HTML artifact.
Runtime checks use templates and dispatched events; CSS checks inspect the cascade.
Neither provides browser layout, visual contrast, VoiceOver, or native evidence.

The browser tool denied local-file navigation earlier in this conversation.
No alternate automation surface is authorized as a workaround.

## View-state repair (audit item 4)

- Sub-agent owned the scratch runtime patch and state tests; the parent reviewed and integrated it.
- Red: `python3 -m unittest tools.tests.test_root_mockup_state -v`: six expected failures because navigation and render reset the scroll to zero.
- Green: `MOCKUP_PATH="$PWD/.local-output/p2-fixes/state/root-screens-v2.html" python3 -m unittest tools.tests.test_root_mockup_state -v`: six passed.
- Integrated: `python3 -m unittest tools.tests.test_root_mockup_state tools.tests.test_root_mockup_security tools.tests.test_root_mockup_data tools.tests.test_root_mockup_actions tools.tests.test_root_mockup_periods -q`: 29 passed.
- State checks cover independent tabs, review-panel selection, six appearance/text options, detail dismissal, the registered hash handler, restored chrome, and separate AI-page scroll.
- Strict change validation passed. The browser will clamp positions if content becomes shorter; real layout and clamp behavior remain unrun.
- Scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at the default P0 threshold.
