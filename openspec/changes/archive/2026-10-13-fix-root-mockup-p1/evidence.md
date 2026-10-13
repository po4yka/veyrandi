# Evidence

Production TDD is not applicable: this change repairs an offline design artifact.
Artifact regression tests use URL, template, and dispatched-event boundaries.
Browser render and native interaction checks are unrun.

## URL repair

- Red: `python3 -m unittest discover -s tools/tests -p test_root_mockup_security.py`: four expected failures (markup insertion, inherited keys, invalid mode, and unescaped metadata).
- Green: `python3 -m unittest tools.tests.test_root_mockup_security -v`: four passed after integration.
- Strict planning validation: `./tools/openspec.sh validate fix-root-mockup-p1 --strict --no-interactive`: passed.
- The original budget-chart edits were committed by concurrent work as `3a73726`; they remain intact.
- Scoped source review: `autoreview --mode local --no-web-search` in the isolated staged snapshot passed with no accepted findings at its default P0 threshold.

## Ledger repair

- Red: `python3 -m unittest tools.tests.test_root_mockup_data -v`: two expected failures because no common actual ledger existed.
- Green: `python3 -m unittest tools.tests.test_root_mockup_security tools.tests.test_root_mockup_data -v`: six passed after integration.
- Independent Decimal expectations: 23 records, income 3410.00, expense 1378.22; expenses on 22–24 September and the current week are both 137.97.
- The user's budget fixture and pace chart remain unchanged.
- Scoped source review: `autoreview --mode local --no-web-search` passed on the isolated staged snapshot with no accepted findings at the default P0 threshold.

## Review-action repair

- Sub-agents owned URL security, actual-ledger reconciliation, and action routes in separate scratch copies. The parent integrated and reviewed their results.
- Red: `MOCKUP_PATH=.local-output/p1-fixes/actions/baseline.html python3 -m unittest tools.tests.test_root_mockup_actions -v` exposed missing routes and states. Later focused tests exposed stale filtered totals, implicit budget donors, missing pooled-flow output, reset entry dates, and incorrect analytics period stepping and coverage labels.
- Green: `python3 -m unittest tools.tests.test_root_mockup_security tools.tests.test_root_mockup_data tools.tests.test_root_mockup_actions tools.tests.test_root_mockup_periods -v`: 23 passed (4 URL, 2 exact-ledger, 14 action, 3 period checks).
- Action checks cover entry choice, invalid input, unsaved review, search, filters, details, chart modes, period steps, customization, hidden values, Escape, and return-focus state. The Node harness dispatches events but does not implement browser layout or an accessibility engine.
- Analytics reports missing periods without a fabricated zero and labels partial fixture coverage. Source records, budget limits, and account balances remain unchanged by preview actions.
- Template sweep: 800 combinations of five screens, light/dark, five palettes, two text sizes, two languages, two lead treatments, and two chip treatments generated without missing symbols, NaN, or undefined values.
- The user's original `budgetDays` fixture and `paceChart` function remain byte-for-byte unchanged. Handoff local links resolve.
- `./tools/openspec.sh validate fix-root-mockup-p1 --strict --no-interactive`: passed.
- `./tools/check.sh`: blocked by two pre-existing skill-integrity failures. `python3 tools/verify-skills.py` reproduces `Skill content differs from lock: ios-html-mockup` on the isolated baseline before these repairs. No skill or lock edit is included.
- Remaining gate components: `python3 tools/verify-project.py`, `plutil -lint App/PrivacyInfo.xcprivacy`, `./tools/lint.sh`, and `swift test -Xswiftc -warnings-as-errors`: passed. The Swift run passed eight tests in three suites.
- Browser rendering and native checks remain unrun because the browser tool rejected local-file navigation. No alternate surface was used to bypass that restriction. The handoff names these limits and proposes native validation separately.
- Final scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at its default P0 threshold. All 23 artifact regression checks also passed in that snapshot.
