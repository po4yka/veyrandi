> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Financial engine implementation evidence

## Scope and ownership

The user requested accounting, obligation calendar, forecast and funding, with
sub-agents and publication on main. The approved public seams are immutable Core
values. This stage does not add financial UI, persistent transactions, cloud sync,
notification delivery, payment authority or provider calls. No production
package was added. The pre-release data policy remains in force.

Three workers owned Ledger, Calendar, and Forecast/Funding source and tests. The
parent owned common-read integration, contribution edge cases, daily allowance,
contracts, documentation, review and final gates. All shared the checkout. Worker
mirrors isolated real red/green loops from unfinished concurrent compiler inputs.

## Scenario map

| Contract scenario | Public tests and evidence |
| --- | --- |
| Atomic creation, replacement, retry and grouped recovery | `LedgerBookExecutionTests`, `LedgerBookCommandSafetyTests`, `LedgerBookTransferExecutionTests`; evidence-ledger.md |
| Financial anchors, selected-date activity and reconciliation | `LedgerBookProjectionTests`; evidence-ledger.md |
| Stable monthly, weekly, interval and annual phase | `ObligationCalendarTests`, `ObligationCalendarBoundaryTests`; evidence-calendar.md |
| Local clock, stable preparation and coverage limits | The same calendar suites; evidence-calendar.md |
| Future payment replaces paid stage once | `ForecastRunTests`, `FinancialForecastIntegrationTests`; evidence-forecast-funding.md and evidence-integration.md |
| Cash backing, shared sources, shortage and protected acceptance | `FundingEngineTests`, `FundingEngineBoundaryTests`, `FundingConsumptionTests`, `FundingAcceptedUseTests`; evidence-forecast-funding.md |
| Exact contribution residuals and inclusive daily allowance | `FundingContributionTests`, `FundingContributionEdgeTests`, `DailyAllowanceTests`; evidence-forecast-funding.md and evidence-integration.md |
| Common read, stale identity and linked correction/trash/restore | `FinancialEngineReadTests`, `FinancialPlanningReadTests`, `FinancialLinkedLifecycleTests`, `ForecastTransferCoverageTests`; evidence-integration.md and evidence-linked-lifecycle.md |

## Test-first evidence and process limits

Worker and integration evidence files record commands, test names, observed reds,
implementation and greens. Compiler errors are not behavior reds. No correct
implementation guard was removed to fabricate a red. Ordinary DST handling had
concurrent compilation interference before its initial implementation, and the
first outside-horizon fixture was incorrect. Both have passing runtime regression
coverage but no valid historical red claim. Later clock and forecast slices have
real public-boundary reds. These process gaps remain explicit.

Documentation has no executable behavior; TDD does not apply to prose. The Xcode
project was regenerated for the new test inventory with `xcodegen generate`.

## Observed combined gates

- `./tools/check.sh`: passed. Strict OpenSpec, tooling tests, generated project,
  skill and privacy checks, SwiftLint, swift-format and warnings-as-errors package
  tests passed. Swift Testing reported 257 tests in 69 suites. This also reran the
  ledger-derived funding adapter test after the earlier compiler interruption.
  Logs: `.local-output/financial-engines-final-check.log` and `financial-engines-final-check-2.log`. The second pass includes the final test-import cleanup and synchronized canonical specs.
- `./tools/build.sh`: passed, unsigned Simulator compilation. Log:
  `.local-output/financial-engines-final-build.log` and `.local-output/build.log`.

- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh`: passed all four layers on the dedicated iPhone 17, iOS 27.0 (24A434). The xcresult summary reports 266 tests, zero failures and zero skips; dynamic parameters produced 290 runs. Snapshot comparison passed without recording. Results: `.local-output/tests-all-20261004T081628Z-46355.xcresult`; log: `.local-output/financial-engines-final-ios.log`.

- `./tools/analyze.sh`: final repeat passed. A clean unsigned build-for-testing covered all 209 first-party Swift files. Semantic analysis found zero violations. Log: `.local-output/financial-engines-final-analyze-2.log`; compiler and analyzer logs: `.local-output/static-analysis.9jEaMQ/`.
- Canonical `ledger-models` and `planning-models` specs retain all prior content and exactly match the added executable contracts. `./tools/openspec.sh validate --specs --strict` passed all seven specs. Pre-release warnings remain in README.md, AGENTS.md and CLAUDE.md. `git diff --check` passed.

## Review

The parent froze the intended scope at main base
`5798d3cf9fd1a4d9928ced7c98a25660163072be`: 73 files and 2,629 new production
source lines. The review clone contained only intended changes, excluding the
user's DESIGN.md, .omc and root-wireframe change. Scope manifest:
`.local-output/financial-engines-scope.json`.

Command: `~/.codex/skills/autoreview/scripts/autoreview --mode local
--output ../review.md --json-output ../review.json` in the scope clone.
TruffleHog passed. The default gpt-5.6-sol/high review exited zero with no accepted
or actionable P0 findings; it was not an all-severity review. Reports are copied
to `.local-output/financial-engines-review.json`, `financial-engines-review.md`
and `financial-engines-review-helper.log`. No review finding required a fix.

Parent inspection checked linked payment direction and lifecycle, future-payment
replacement, exact funding capacity, release under shortage, source conservation,
contribution residuals, missing coverage, and documentation boundaries. Earlier
worker and parent fixes have their focused red/green evidence. Public values and
read generations are assertions from a trusted adapter, not access authorization.

## Final cleanup

The first complete semantic analysis found one unused Foundation import in
`ObligationCalendarBoundaryTests.swift`. Removed that import without changing
behavior. The repeated repository check passed 257 tests. The earlier Simulator
pass covers the same assertions; this import-only test edit changes no runtime
contract. No production source changed after the structured review.

The completed change was archived with all 11 tasks checked. After archival,
`./tools/openspec.sh validate --all --strict` passed 23 items with zero failures.
Existing informational hints about long requirement text are not validation errors.

## Evidence limits

Value reconstruction proves retained command replay, not saved-store restart or
crash recovery. Simulator shell tests do not prove financial screens. No cloud,
E2EE, sharing, provider, physical device, signing or publication behavior is claimed.
