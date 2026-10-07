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

## CSS and semantics repair (audit item 5)

- Sub-agent owned the scratch CSS patch and semantics tests; the parent reviewed and integrated it.
- Red: `python3 -m unittest tools.tests.test_root_mockup_semantics -v` exposed eight appearance/surface cases where the normal row color won. A later generated-node check exposed 12 filtered/Flow cases without positive classes or a plus sign.
- Green: `MOCKUP_PATH="$PWD/.local-output/p2-fixes/css/root-screens-v2.html" python3 -m unittest tools.tests.test_root_mockup_semantics -v`: three passed.
- Integrated: state, semantics, security, exact-data, actions, and periods modules passed 32 tests with `python3 -m unittest tools.tests.test_root_mockup_state tools.tests.test_root_mockup_semantics tools.tests.test_root_mockup_security tools.tests.test_root_mockup_data tools.tests.test_root_mockup_actions tools.tests.test_root_mockup_periods -q`.
- Positive amounts use the ordinary or lead income token. Salary, Freelance, filtered income, and pooled Flow income retain a plus sign and a label. Difference and account balances keep their normal style.
- CSS checks evaluate source specificity and actual generated ancestor classes. They do not establish computed browser style or rendered contrast.
- The existing P1 checks passed for inherited URL-key fallback and controls without nested interactive ancestors. Those subitems needed no new implementation.
- Scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at its default P0 threshold.

## Annotation repair (audit item 6)

- Sub-agent owned scratch notes, handoff edits, and annotation checks; the parent integrated them and added the P2 evidence link and state/color handoff.
- Red: `python3 -m unittest tools.tests.test_root_mockup_annotations -v`: two checks exposed missing proposal status and stale Overview lead notes.
- Green: `MOCKUP_PATH="$PWD/.local-output/p2-fixes/annotations/root-screens-v2.html" python3 -m unittest tools.tests.test_root_mockup_annotations -v`: two passed.
- Integrated: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup*.py' -q`: all 34 artifact checks passed.
- Notes separate Shown, Proposed, Checked, and Unrun. Proposal selection follows the effective appearance and does not grant owner acceptance. Overview notes follow customization and hidden state. The footer separates actual ledger summaries from planning and capital illustration fixtures.
- A final Node VM sweep generated 800 stage and note templates across five screens, five palettes, both appearances, text sizes, languages, lead treatments, and chip treatments without NaN, undefined, or missing symbols. All notes and handoff links resolve. The ledger, budgetDays, and paceChart remain byte-for-byte unchanged from P1 commit 82fe202.
- `./tools/openspec.sh validate fix-root-mockup-p2 --strict --no-interactive` and `git diff --check`: passed.
- `./tools/check.sh`: strict specs and archive checks passed, actionlint and zizmor passed, and the Python suite ran 62 tests with 60 passed and two pre-existing skill-integrity failures. Both report `Skill content differs from lock: ios-html-mockup`. Before P2 changes, `python3 tools/verify-skills.py` reproduced that mismatch in the clean isolated baseline. No skill or lock change is included.
- The repository gate stops at those failures, so its later checks did not run in this invocation. Swift code and the app graph are unchanged. Browser rendering, scrolling/clamping, computed color/contrast, real-browser focus, VoiceOver, and native checks remain unrun. No alternate browser surface was used to bypass the local-file denial.
- Concurrent DESIGN.md and widgets.html edits remain outside all P2 commits.
- Final scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at its default P0 threshold. All 34 artifact checks also passed in that snapshot.
