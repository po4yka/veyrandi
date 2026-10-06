> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Combined acceptance evidence

## Implemented outcome

Core implements the complete remaining pure financial calculation catalog:
budgets, goal progress, plan costs/actuals/completion/comparison, subscription
cost/discovery, cards, debt/payoff/installments/deposits, holdings/cost basis,
valuation/allocation/net worth, TWR/MWR, growth, equivalents, CPI/PPP,
distributions/statistical comparison/population, FIFO cash retention, reports,
contexts, work/business/user tax, bills, shopping, habits, warranty dates and
reviewable evidence candidates. No provider, payment or trade is executed.

The common result retains full read identity, cutoff, FX, formula revision,
scoped input revisions, typed request and coverage. Exact outputs retain rational
money until an explicit boundary. Missing evidence does not assert zero.

## Scenario evidence

The bounded workers and parent record actual commands, compiling red/green
observations, worked vectors and failure boundaries:

- [Parent integration](evidence-parent.md).
- [Planning](evidence-planning.md) and [formulas](planning-formulas.md).
- [Capital](evidence-capital.md) and [formulas](capital-formulas.md).
- [Analytics](evidence-analytics.md) and [formulas](analytics-formulas.md).
- [Reports](evidence-report-review.md).
- [Bill relations](evidence-bill-review.md).
- [Card stored-action boundaries](evidence-card-boundaries.md).

The initial capital bodies preceded the full worked-vector matrix. The initial
work-pay test did not compile before implementation. These are disclosed
process gaps; no initial runtime red is invented. Later compiling regressions,
complete combined checks and final source review are observed evidence.

## Observed complete checks

- `xcodegen generate`: passed. Generated changes add the new unit-test inventory;
  target, signing and entitlement settings did not change.
- `./tools/check.sh`: passed. Strict active/canonical/archive specification checks,
  25 tool tests, manifest/skill/privacy checks, strict lint/format and warnings-as-errors
  package run passed. Package result: 429 tests in 120 suites.
- `./tools/build.sh`: passed; unsigned Simulator compilation.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh`:
  passed in normal comparison mode. Dedicated iPhone 17, iOS 27.0 build 24A434.
  All five targets ran across unit/UI/e2e/screenshot layers. xcresult summary:
  438 tests passed, 0 failures, 0 skips; dynamic parameters make 478 device runs.
  Result: .local-output/tests-all-20261004T101132Z-86149.xcresult.

`./tools/analyze.sh` passed on the final source read. A fresh unsigned
build-for-testing covered all 369 first-party Swift files; semantic analysis
reported 0 violations and 0 serious violations. Evidence is in
.local-output/remaining-analyze-current-final.log and static-analysis.l0OmGx.
An earlier complete analysis also passed; the second run used the final read
capture formatting and compiler log.

## Structured review

The final helper ran in an isolated local clone with only intended source,
tests, contract and calculation documents overlaid:

```sh
~/.codex/skills/autoreview/scripts/autoreview --mode local \
  --output ../review.md --json-output ../review.json
```

Observed exit 0. TruffleHog passed; three complete bounded review passes returned
no accepted/actionable findings. The default blocking-priority review scope was
used. Logs/results remain in .local-output/remaining-review. No wider-priority or
second review panel was requested. The parent separately inspected the additive
generated graph. An earlier invocation in the source checkout was interrupted
because it included owner work; its result is excluded from acceptance.

## Limits

These are Core value APIs. Tests do not prove durable posting/reopen, encrypted
sync, provider access, financial UI, bank authority or statutory tax correctness.
Manual rates/scenarios remain user input. Numerical caller error assumptions and
trusted economic/source identity assertions stay explicit in the runtime docs.
No database migration, legacy decoder, compatibility adapter, release, signing,
external financial connection or production dependency was added. Owner changes
in DESIGN.md, .omc and add-root-screen-wireframes remain outside this commit.

## Final contract closure

The wrapper strictly validated the completed change. The CLI observed 18/18
completed tasks and archive synchronized 28 added requirements across the five
canonical capabilities with no requirement removals. The change was archived as
2026-10-04-complete-financial-calculations. The warning to consider a smaller
change with more than ten deltas is non-blocking; the user explicitly requested
the complete remaining financial catalog in one stage. Final link, spec and
staged-diff checks apply after this closure.

After archive, `./tools/check-specs.sh` passed for the active changes, all 25
canonical specifications and all eight archived changes. Markdown links, trailing
whitespace, final newlines and paired fences passed for 35 intended Markdown
files. The staged inventory contains only the 207 intended paths.
