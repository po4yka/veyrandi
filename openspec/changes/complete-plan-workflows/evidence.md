# Evidence

Scope: executable HTML plan workflows. Synthetic in-memory data uses 24 September 2026, date-only UTC and captured EUR reporting. Native UI, persistence, system notifications and provider execution are deferred.

Public boundary: existing Plans list/detail and dispatched editor/review commands. TDD results and independently checked examples follow per slice. Screenshots and logs stay in ignored .local-output.

## Discovery

`PYTHONPATH=tools/tests python3 -m unittest test_plan_workflows.PlanDiscoveryTests` first failed both tests because search was absent, then passed both. Case-insensitive name search, combined status/category/date filters, clear recovery and invalid-date Cancel leave cash 1000 and zero actuals. The book filter is the current fresh-personal key, with no foreign collection read. RU keeps typed names.

## Lifecycle and scenarios

- Three lifecycle tests first failed for missing commands; all five discovery/lifecycle tests passed after implementation. Delivery leaves required payment and milestone unmet. A reasoned stage waiver and a completed milestone permit completion without creating money. Hold/reopen/archive retain dates and reasons. Failed booking retry creates one history entry and no payment. The minimal DOM caches an ancestor's text after a soft field update, so the test reads the live reason element rather than its stale ancestor.
- Three affordability tests first failed for the missing route. All eight current workflow tests passed after implementation. Starting cash 100, another obligation 30 and purchase 90 reach -20 before receipt 50 on 1 October. Moving only the scenario payment after the receipt yields minimum/end 30. Saving either leaves cash 100 and the original 26 September deadline. Applying a current reviewed scenario changes deadline/priority only. Undated receipts qualify coverage; a failed/stale command keeps its input and cash. An incorrect helper name was an implementation error, not TDD red.

## Comparison and source integrity

- Three comparison tests first failed for absent option routes. Repair 100 plus monthly 10 over 12 months gives 220; replacement 200 plus monthly 2 gives 224. At explicit net hourly 10 the equivalents are 22 and 22.4. Choosing a reviewed option creates no expense. Differing horizons require alignment; missing resale/wages stay unavailable. Included delivery and an excluded optional unpriced cost do not add another charge. A changed quote marks the retained comparison stale.
- Moving a deadline first made a recorded payment disappear: public source test observed paid 40 becoming zero. Plan stages now retain lifetime payment identity; the same test passed with forecast ending cash 900, current cash 960 and one actual. Current stage reads exclude future actuals; forecast counts accepted future movements and the remaining obligation separately. Cancel releases only unused purpose, retaining consumed allocation 40 and the actual payment.
- Menu cancellation and reopening now use the same reviewed status command. Retired confirm/release handlers and duplicate write paths were removed; related existing tests assert reasons, confirmation, release policy and recovery.
- Five recovery/privacy tests found two further defects: fresh goal fields lacked a binding, and late input could change a reviewed command. Current funding sources now bind dynamically; reviewed input is captured and compared before acceptance. RU refundable-exposure copy was added. All 19 new plan tests passed. Shared Viewer/removed/foreign confirmation keeps input and applies nothing; stale refresh and failed retry save one fact; dirty dismissal retains input. Goal funding is not an extra forecast receipt.
- Source/editor regression repair passed 62 new/existing lifecycle, funding and scope tests; earlier broad run passed 219 of 220, identifying the default Item localization defect, now repaired through the existing component formatter. Privacy-safe state/fact/filter forms retain masked values; money-entry forms still use the existing reveal boundary.

## Final source and layout review

- A candidate scenario first failed to apply its selected candidate. `PlanScenarioVariantTests` supplied red, then passed: current estimate 50 remains until review, then selected repair costs 100 plus 12 monthly 10 yield target 220 and thirteen scheduled stages, with cash 1000 and zero actuals. Review now reports the resulting estimate from the selected application flags.
- The targeted new/legacy lifecycle/readonly/offline run passed 32 checks. The earlier broad run had a wrong test-class name and one outdated readonly fixture; neither was feature red, and both calls were corrected.
- Initial compact browser renders found an unstyled inline search field and a footer-style scope caption clipped by the sheet header. Search now uses an existing-token native-style 44 pt field; the caption uses its own top margin. Final compact search and hold review were rendered and inspected. Focus entered Confirm and save; the scope and all review rows were visible.

- Final larger RU/dark iPad comparison review showed 220/224 and difference 4, with Confirm reachable and focused. The saved result retained 22/22.4 hours plus the 10 EUR hourly basis, source and date. Hidden views exposed no money/equivalent values and had no horizontal overflow. A bottom-of-page audit measured 11 targets with no findings.
- The larger RU scenario review and dated result were inspected. Missing Family loan commitment dates produced incomplete coverage rather than a safe-affordability claim. Its audit measured three controls and the scrim; only the intentionally clipped .vh Close label appeared.
- The required milestone review/detail remained readable with notification unavailability. Rendering found Pending untranslated; `PlanMilestoneLocaleTests` observed red for that label and the Russian copy was corrected. Logs/screenshots are .local-output/plans-*. Native VoiceOver, keyboard/materials, durable storage, sync and notifications remain unrun.

- The first gated repository run observed 2012 Python tests with one failed worker: the existing slider scrub motion render timed out after 120 seconds. No behavior assertion failed in that run. The new milestone localization test was added after its discovery, so that run is not final acceptance. The affected test is being rerun alone, then the final gate will discover all 21 new workflow tests.

- `PYTHONPATH=tools/tests build-gate -- mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_the_slider_scrub_moves_the_band_and_crossfades_the_readout_without_touching_the_columns` passed alone in 4.920 seconds without a source or test change. All 21 new workflow tests passed in 22.076 seconds. Final frozen-source repository run is .local-output/plans-repository-final.log.
- Staged review contains only the 14 intended plan mockup/doc/spec/test paths. Embedded font and symbol tables and the historical audit matrix are unchanged. Separate skill commits on main were preserved.

- The second full run discovered 2015 Python tests (including concurrent skill-test additions) and stopped on one unrelated catalog-render timeout: `UnacceptedSentenceChipTests.test_every_board_with_an_unaccepted_sentence_chip_is_tagged_not_accepted`, English, after 120 seconds. Its isolated gated rerun passed in 8.161 seconds without a source/assertion change. Inspection found no active external headless/Python suites before a final terminal run. No harness or timeout was weakened. Final log is .local-output/plans-repository-terminal.log; prior failed runs are not credited as gate passes.

## Terminal validation

`build-gate -- mise exec -- ./tools/check.sh` completed with exit 0 on the final implementation: all 2015 Python tests passed in 126 batches with zero failed workers/import errors; all 2150 Swift package tests passed across seven targets. Production Swift coverage is 93.13 percent (21178/22740), above the 93.08 percent floor. Project, skills, privacy, lint, security and specification checks passed. The exact terminal log is .local-output/plans-repository-terminal.log.

All 21 new plan regressions passed; sampled compact/larger RU/dark iPad and hidden browser states were inspected as recorded above. Strict change validation and staged whitespace/scope review passed. Only 14 intended mockup/doc/spec/test paths are staged; incoming skill commits and unrelated color-research files are preserved. Native UI, device tests, durable storage and notification/provider execution remain unrun. Commit is on main; no push.
