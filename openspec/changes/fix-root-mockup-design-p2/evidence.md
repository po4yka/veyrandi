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

## Audit 14: Difficult-data fixtures

`python3 -m unittest tools.tests.test_root_mockup_scenarios -q`: six tests failed
on the original worker baseline, then passed. Three extended assertions reproduced
missing Incomplete total labels and the negative account Deficit label before
their fixes. Parent integration passed 76 current mockup tests.

Seven review-only controls choose normal, empty actual period, expense-only
negative difference, unavailable current GEL rate, unavailable investment value,
hidden amounts, and long names. All use cloned immutable ordinary inputs and
`deriveFixture`; no scenario is saved or added to the URL. Normal restores all
derived data and the original 23-record ledger. The negative case gives Income
EUR 0, Expense EUR 1378.22, Difference EUR -1378.22, Everyday EUR -1230, and
Net worth EUR 7649. Missing current quotes keep accepted historical expense
EUR 52.75 and original GEL 150.71 unchanged; incomplete current totals stay null.
The history stops before the missing current point and retains exact historical
snapshots. The basis sheet names the missing input and offers a normal-fixture
reset; it does not claim a provider or saved correction.

Independent review found two valid-zero crashes: equal weekly category expense
and an income-only period. Two new boundary tests failed before their guards and
pass after them. No category change is a valid zero; no expense category is
invented for income-only data. Eight scenario tests now pass. A worker template
sweep exercised 105 scenario/root/range combinations without NaN or undefined;
this is not browser layout evidence.
Default P0-only structured autoreview passed for the scenario change in an
isolated staged snapshot. No browser or native recovery is claimed.

## Audit 12: Russian application text

`python3 -m unittest tools.tests.test_root_mockup_localization -q`: nine tests
failed on the live baseline and passed on the worker copy. Parent integration
passed 85 mockup tests. Explicit keys and typed messages generate Russian copy;
Intl formats dates, numbers, and currency. Canonical record IDs, decimal source
values, ISO dates, and user-entered names stay unchanged. Tests cover all roots,
forms and validation, scoped chart sources, details, privacy, AI examples, locale
grouping, signed/currency search, and EN/RU switching with open tasks and drafts.
An independent sub-agent inspected five roots, accessible labels, and 24 routes;
only fixture names and ISO codes remained in English. A worker scan covered 131
root/routed/state samples. Planning uses a full month to avoid doubled punctuation.

Parent template sweep: `node .local-output/design-p2/template-sweep.cjs
docs/design/mockups/root-screens-v2.html` passed 280 cases (two languages, widths,
and sizes; seven scenarios; five roots), including private financial-cue checks.
The immutable normal fixture retained 23 records. This is template evidence only.

## Repository validation

`./tools/check.sh` passed spec checks (33 active/spec items and 13 archived
changes), actionlint, and zizmor. The Python suite ran 113 tests: 111 passed and
two existing skill-integrity tests failed with
`Skill content differs from lock: ios-html-mockup`. `python3 tools/verify-skills.py`
reproduced the same error before implementation. The skill and verifier have no
diff from the initial 7b6d287 baseline. No lock or quality gate was changed.
The later verify-project, privacy, lint, and Swift stages did not run in this gate.
No Swift or Xcode graph changes require native build or Simulator execution.
Browser layout and native accessibility acceptance remain unrun.

Parent final review reproduced a new detail-cache regression: Everyday opened
Savings because both rows used the generic `detail` action as their cache key.
Three added tests failed before the fix. Explicit stable keys now separate
accounts, occurrences, subscriptions, envelopes, goals, contexts, reports,
drafts, flow values, and debts. Public click tests cover the selected amounts
and descriptions through EN/RU changes. All 12 locale tests and all 88 mockup
tests pass on the final live file. The 280-case template sweep passes again.
The original normal ledger and all financial totals match the initial baseline.
Local artifact links resolve, `git diff --check` passes, and strict OpenSpec
validation passes. The default autoreview threshold is P0 only.

The final repeated repository gate ran 116 tests: 114 passed; the same two
skill-integrity tests failed. Spec, actionlint, and zizmor checks passed again.
A final annotation regression test then reproduced incorrect 48 pt hero proposal
flags for the nonnumeric incomplete status, compact Transactions, and a covered
previous Analytics week. The flag now reads the generated numeric hero presence.
All 13 locale checks and all 89 mockup checks pass after this last code fix.
Structured review is repeated because code changed after its first clean result.
The repeated default P0-only structured autoreview passed after the last code
fix in an isolated staged snapshot. All six fixes had separate pre-commit
structured reviews; these reviews do not claim a P2 visual acceptance result.
