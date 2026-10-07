# Evidence

Production TDD is not applicable to this offline artifact. Node VM tests exercise
templates and events, and independent Decimal calculations check source amounts.
Browser layout, contrast, touch/scrub behavior, VoiceOver, and native checks are
unrun; the previous local-file denial must not be bypassed.

Mobbin and 60fps tools are unavailable. This repair follows the existing accepted
DESIGN.md budget and chart contract; it does not claim new reference research.

## Budget scope (design audit item 7)

- A budget worker owned its scratch patch and budget/action tests. A read-only contract agent independently checked the scope and exact expectations. The parent reviewed and integrated the result.
- Red: `python3 -m unittest tools.tests.test_root_mockup_budget -v`: seven expected failures on the original budget.
- Green: `MOCKUP_PATH="$PWD/.local-output/design-p1-fixes/budget/root-screens-v2.html" python3 -m unittest tools.tests.test_root_mockup_budget tools.tests.test_root_mockup_actions tools.tests.test_root_mockup_data tools.tests.test_root_mockup_security -q`: 27 passed.
- Integrated budget plus all prior root checks: `python3 -m unittest tools.tests.test_root_mockup_budget tools.tests.test_root_mockup_actions tools.tests.test_root_mockup_data tools.tests.test_root_mockup_security tools.tests.test_root_mockup_periods tools.tests.test_root_mockup_state tools.tests.test_root_mockup_semantics tools.tests.test_root_mockup_annotations -q`: 41 passed.
- Independent Decimal results from the unchanged 23-record ledger: category spending 243.10 / 168.40 / 96.22; selected expense 507.72, Remaining -107.72, excluded expense 870.50. Scope detail opens the actual Bus pass record, EUR -30.00, rather than a separate budget record.
- The separate budgetDays money fixture is removed. Daily X step geometry remains; Y now contains overspend. Scope, negative Remaining, no tick on over envelopes, hidden values, and unsaved Cover are checked. Cover success uses an explicit 5.00 move from Groceries with 250→245 and 120→125 limits; assertions remain exact.
- The original actual ledger remains byte-for-byte unchanged. Handoff links resolve. Strict change validation and whitespace review passed.
- The 24/30 even-pace basis is an explicit synthetic illustration; the native policy remains unresolved. Browser layout and actual pace-plot rendering remain unrun.
- Scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at the default P0 threshold. All 41 root checks also passed in that snapshot.
