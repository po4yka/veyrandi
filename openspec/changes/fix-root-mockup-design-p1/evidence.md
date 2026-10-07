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

## Cash flow income magnitude (design audit item 8)

- An income worker owned its scratch chart patch and cash-flow tests. The parent integrated it with the budget repair, corrected a test to activate the supported xxL control, and reviewed notes, source escaping, and handoff.
- Red: `python3 -m unittest tools.tests.test_root_mockup_cashflow -v`: eight new checks exposed missing scaled income, selection, list/source routes, and hidden tracks.
- Green scratch: `MOCKUP_PATH="$PWD/.local-output/design-p1-fixes/income/root-screens-v2.html" python3 -m unittest tools.tests.test_root_mockup_cashflow -v`: eight passed; all 42 non-budget root checks also passed on that scratch copy.
- Integrated: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup*.py' -q`: 49 passed. The larger-text test uses the actual xxL panel control and checks that the xl class is active; it does not prove overflow or render height.
- Independent Decimal expectations from the unchanged source ledger verify both series against one maximum, income 3200.00 versus 210.00, current covered expense 137.97, exact source records, and September totals. Selection, Clear selection, list/chip equivalence, focus state, scroll, Flow round-trip, future unavailability, and privacy are checked.
- Hidden Over time keeps ten neutral tracks and removes financial marks, values, and derived cues; tracks respect Customize visibility and the selected mode. Lead and page chart colors use their surface tokens. CSS source and generated events do not establish browser color, focus, or clipping.
- A final Node VM sweep generated 800 stage and note variants for five screens, five palettes, both appearances, text sizes, languages, lead treatments, and chip treatments without NaN, undefined, or missing symbols. Notes and handoff links resolve. The 23-record actual ledger remains byte-for-byte unchanged.
- Strict change validation and `git diff --check` passed.
- Final `./tools/check.sh`: spec/archive checks, actionlint, and zizmor passed; 77 Python checks ran, 75 passed, and two pre-existing skill-integrity checks failed with `Skill content differs from lock: ios-html-mockup`. `python3 tools/verify-skills.py` reproduced that mismatch in a clean isolated baseline before these repairs. No skill/lock edit is included. The gate's later commands did not run in this invocation.
- Browser layout, clipping, readout height, rendered contrast, real focus, touch-and-hold scrubbing, VoiceOver, and native acceptance remain unrun. The prior local-file restriction was not bypassed. No native source or graph changed. Concurrent DESIGN.md and widgets.html work stays outside these commits.
- Final scope check found a false future label: planned September payments exist, although this chart includes actual records only. The focused future-selection test failed on that label, then passed after the caption and list stated that planned payments are outside this chart. The 49-check suite passed again.
- Final scoped source review: `autoreview --mode local --no-web-search` on the isolated staged snapshot passed with no accepted findings at the default P0 threshold. All 49 root checks also passed in that final snapshot.
