# Evidence

This change affects the HTML review artifact only. TDD uses its generated markup
and action boundary. No Swift behavior changes; native TDD is not applicable.
Browser execution was denied earlier in this chat; no alternate browser or local
server is used to bypass that denial. The Node harness does not measure layout.

## Audit 9: Capital history

`python3 -m unittest discover -s tools/tests -p 'test_root_mockup_capital.py' -q`
failed four tests before the fix. The same command passes four after the fix.
The 49 existing mockup checks plus these four pass on the worker copy. Exact
synthetic snapshot dates, covered ranges, read-only values, and private history
were exercised. The current snapshot is as of 24 Sep, not a completed month end.

Parent integration: 53 mockup tests passed on the live file. Default P0-only
structured autoreview passed in an isolated staged snapshot; this is not a P2
visual audit. Strict OpenSpec validation passed before implementation.

## Audit 10: Chart equivalents

`python3 -m unittest tools.tests.test_root_mockup_categories -q`: five red tests
on the original worker baseline, five green after implementation. Parent integration
passed all 58 current mockup tests. Independent Decimal sums check all seven
category amounts and shares; tests dispatch current/previous week source routes,
full-list navigation, and private-mode attempts. Color strips reference the visible
semantic list with exact amounts, denominator, period, and scope.
Default P0-only structured autoreview passed for the category change in an
isolated staged snapshot. This does not establish visual or VoiceOver acceptance.

## Audit 11: Adaptive artifact

`python3 -m unittest tools.tests.test_root_mockup_adaptive -q`: four tests failed
on the original worker baseline, then passed. Parent integration passed 62
mockup tests. Profiles set actual 375 × 812 and 440 × 956 content sizes without
a scaling transform. Tests cover allowlisted URL profiles, restored scroll state,
critical wrapping/growing CSS, and the chip fit numeric boundary with punctuation.
The browser uses measured capsule width, ResizeObserver, and font readiness.
The VM has no layout engine: actual chip fallback, clipping, font layout, keyboard
insets, responsive geometry, and iPad behavior remain unrun.
Default P0-only structured autoreview passed for the adaptive change in an
isolated staged snapshot. Actual visual inspection remains required.

## Audit 13: Distinct root tasks

`python3 -m unittest tools.tests.test_root_mockup_composition -q`: the initial
four tests produced three failures before the fix. All six final tests pass.
Parent integration passed 68 current mockup tests. Transactions puts visible
search and filters before its compact matching-record summary. Analytics gives
7–13 Sep EUR 185.62 versus 14–20 Sep EUR 227.98, a EUR 42.36 increase, and
category contributions with scoped source expenses. Both periods are seven days.
The unsupported August 9 percent claim is removed. Full-list routes use section
headers; duplicate All controls are removed.

An independent sub-agent found and reproduced two broader-scope routes. They
were fixed: category contributions now show the two compared weeks, and Analytics
report rows and sheets retain the selected range. The regression test checks
14–20 Sep Difference EUR -17.98 and Eating out EUR 107.50. Privacy removes
comparison values and routes. Browser and native acceptance remain unrun.
Default P0-only structured autoreview passed for the composition change in an
isolated staged snapshot. All six composition tests passed on the staged source.
