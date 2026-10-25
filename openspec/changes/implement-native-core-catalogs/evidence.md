# Evidence

## Preparation

- Reference: root-screens.html / handoff and DESIGN.md at c235fb2c. Existing unrelated account/goal edits were present before work.
- Strict specification: `./tools/openspec.sh validate implement-native-core-catalogs --strict --no-interactive` passed.
- Dedicated iPhone 17 Simulator: 341BA5C8-ACD6-4412-9F5C-D60992DBE9B3, iOS 27.0.
## Category route red

- `build-gate -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi -configuration Debug -destination 'platform=iOS Simulator,id=341BA5C8-ACD6-4412-9F5C-D60992DBE9B3' -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile -derivedDataPath .local-output/core-catalogs/DerivedData -resultBundlePath .local-output/core-catalogs/catalog-red.xcresult CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -only-testing:VeyrandiUITests/NativeCatalogTests test`
- Observed `testCategoriesAndTagsAreReachableFromSettings` fail at the missing `native.settings.catalog` button after real first-account setup and Settings opening (66.313 seconds). This is the expected missing-route failure, not a compile or setup failure. Log: `.local-output/core-catalogs/catalog-red.log`.
- Mockup Settings, Categories, Payees and Templates rendered through local HTTP. Inspected category EN/light and template RU/dark/xxL renders. Browser console reports only a favicon 404.

## First category green

- Same native command with result `catalog-green.xcresult` passed `testCategoriesAndTagsAreReachableFromSettings` (26.889 seconds), `TEST SUCCEEDED`.
- `build-gate -- mise exec -- swift test --jobs 4 --filter NativeCatalogRepositoryTests` passed one real-store test (0.085 seconds); source after the catalog history extraction needs a regression rerun. Expected read-only save diagnostics belong to the failure injection.
- Initial repository compilation found one missing closed-enum scope case; fixed before the pass. It is not TDD red evidence.
- The first red runner was interrupted after the observed case failure while Xcode was reloading its package graph; the individual red result is retained in the raw log, not claimed as a completed aggregate run.

## Lifecycle red and regression checks

- Native lifecycle run: EN failed after restart because the Archive switch gesture did not produce archived UI state; the inspected list screenshot also had no Archived label. RU AX5 failed at Review readiness with the action frame `(16,745.33,370,167.33)` under keyboard `(0,590,402,226)`. The source assertions are retained. Bundle: `catalog-lifecycle.xcresult`.
- Implement the mockup's explicit Archive/Restore command with a visible state, and place Review in the bottom safe area above the keyboard. Do not infer a storage or platform defect from the switch failure.
- Public catalog regression after history extraction passed 3 tests / 2 suites in 0.064 seconds: actual-store failure/restart/replay/new-space restore, order/duplicates/cycles/scope and archived category use/correction. Log: `catalog-regression.log`.

## Independent native critique, round 1

The same read-only critic will review the next renders. Source changes wait until the critic finishes.

| Criterion | Score | Visible evidence / next change |
| --- | --- | --- |
| Main question | 3 | Groups are clear but the current space is absent. Add its actual name. |
| Character | 5 | No decorative financial hero or unrelated tiles. |
| Hierarchy | 4 | The disabled Edit has no available operation in this one-category state. Hide it. |
| Typography | 4 | Normal EN reads cleanly; inspect RU and large text. |
| Color | 4 | Tint marks commands; inspect dark appearance. |
| Rhythm | 5 | Related rows form groups; a short list can have empty space. |
| Craft | 5 | Shared alignment and clear disclosure indicators. |
| Native fluency | 5 | Native grouped List, navigation and commands. |
| Copy | 5 | Short specific group and command labels. |
| Financial clarity | 5 | No invented amounts or periods. |

Next five changes: show the current space; hide unavailable Edit; inspect larger text; inspect RU; inspect dark. No unnatural product strings were found. Test-data names do not need product copy changes. No asks were declined. Result: Not done (criterion 1 is below 4).

After the critic completed, added the privacy-projected current-space name and made Edit conditional on at least two categories. Updated renders and round 2 are pending.

## Catalog lifecycle green

- `catalog-lifecycle-2.xcresult`: all three selected installed-app cases passed, `TEST SUCCEEDED` (EN lifecycle 105.072 seconds; RU AX5 lifecycle 87.774 seconds; route 21.946 seconds). Creation, explicit archive and accepted state after process restart were exercised.
- `catalog-regression-2.log`: all three public repository/validation tests passed in 0.051 seconds, including same-identity tag restore and rejection of a stale source without a partial write.
- Inspected the EN and RU AX5 list attachments. Added an accessibility-size vertical name/status layout to avoid compressing archived names. Inspected a RU AX5 review capture and removed a duplicated state, shortened Save, and added category parent/applicability to the exact review. These last visual changes require the next native run.
- Added hidden-name assertions and a real saved dark preference to the RU journey; the test does not override app success or use a fixture receipt. Full repository check is queued through build-gate. The first-slice commit is pending the updated native run and critique.

## Independent native critique, round 2

| Criterion | Score | Visible evidence / remaining check |
| --- | --- | --- |
| Main question | 5 | Personal / Личное identifies the space before the catalogs. |
| Character | 5 | Neutral scoped catalog without unrelated financial decoration. |
| Hierarchy | 5 | Space, group, item and add command read in order; no unavailable Edit. |
| Typography | 4 | RU AX5 title and category/action wrap between words; full archived tag remains to inspect. |
| Color | 4 | Tint marks actions and Archived is written; dark and measured contrast remain. |
| Rhythm | 5 | Groups and growing rows stay separate in the visible part. |
| Craft | 5 | EN alignment and disclosure are clear; no clipping in the visible AX5 top. |
| Native fluency | 5 | Native navigation, groups and scaling rows remain coherent. |
| Copy | 5 | Specific catalog, action and state names. |
| Financial clarity | 5 | No invented financial values or conclusions. |

Both composition asks landed. The critic found no new confirmed defect in the shown frames. Next five checks: full RU AX5 archived tag; its Add a tag action; scrolling access; dark list; actual text/header contrast. No strings or asks were declined. Result: Done for the shown frames only. The hidden bottom, dark, semantic accessibility and interaction are not certified by this score. The updated accessibility-size tag layout has not yet been scored.

## Checkpoint and data flow

- Commit `5e79b3a9` contains the category/tag implementation and its tests. Later planned route reds remain unstaged; unrelated account/goal work is not included. Task 1.2 remains open until the updated native run.
- The first `check.sh` attempt was stopped (exit 143) after artwork hydration verification, before completion. It is not a pass. Run the combined check after the remaining feature slices.
- Privacy source review: category/tag names, hierarchy, applicability, order and archive state come from explicit local input. They use the existing local ledger and retained command stores and are included in current-format ledger backups. Archive retains identity/history; existing local-book deletion and explicit backup destinations control later retention and recipients. This slice adds no network flow, SDK, entitlement or protected-resource API.
- No logging calls were found in the new catalog UI, preparation or tag codec. Hidden list/review/editor branches mask saved names; the hidden-name UI assertions are still pending. New-space restore remaps tag identities and is covered by the public repository test. No App Store declaration, VoiceOver or live external-service acceptance is claimed.

## Payee route red

- `payees-red.xcresult`, `payees-red.log`: the installed `NativePayeeRuleTests.testPayeesAndRulesAreReachableFromSettings` reached Settings after real first-account setup and failed at the absent `native.settings.payees` button (51.007 seconds). This is the expected missing route, not a compiler/setup failure. Aggregate completed with exit 65, `TEST EXECUTE FAILED` and that named case.
- The two drafted public repository/suggestion tests were then added to the source inventory. `build-gate -- mise exec -- swift test --jobs 4 --filter 'NativeRule(Repository|Suggestion)Tests'`: compilation passed (115.98 seconds); 2 tests failed with 4 expectation issues in 0.118 seconds. The initial suggestion returned no result, so expected equal-rank conflicts, a lowest-rank winner and a saved payee's category were absent. Log: `rules-public-red.log`. This initial no-result body was replaced after the observed red; it is not completion evidence.
- Source review also found that an existing archived parent was omitted from the category picker. Retain the selected parent as an option while filtering archived parents for new choices; native validation of that branch is not yet observed.

## Rule slice in progress

- Added typed rule commands, current-format codecs, restore mapping and reference validation; no old-format fallback. New raw draft fields retain payee, tags, exclusion and explicit conflict choice. Native payee/rule forms use the retained review boundary and preserve every condition as an individual editable row.
- The queued `rules-public-green.log` command includes regression assertions for accepted tags/exclusion, rejection of Save without a conflict choice, conflicting account actions and clearing money input when a rule changes currency. Implementation continues from the observed missing-suggestion red. These additional assertions have not yet executed; no separate red or green is claimed for them. Do not treat the log filename as a pass.
- Rule actions now retain an explicit account unit and merge it only when equal-rank actions agree. Applying a different currency clears the four raw money/conversion fields. Entry preparation writes typed tag links and exclusion, preserves retained component/split tag context, and rejects unresolved rule conflicts. Semantic recent-entry deduplication includes tag level and identity. Public and native execution remain queued behind other machine-wide gate holders.
- Added a native creation/restart/unsaved-rule-use journey and 31 EN/RU entries. These have not yet run on Simulator. The category final runner was canceled while waiting for build-gate (exit 143), so it did not run. Its updated coverage will run with the rule slice.

## Current validation blocker

- `rules-public-green.log`: build-gate exhausted its 3600-second wait and exited 75 without starting Swift. Both machine-wide slots were held by other tasks. This is neither a compiler failure nor a test result.
- A bounded retry (`rules-public-retry.log`) and the combined native runner (`catalog-rules-native.log`) were stopped while still queued (exit 143). No other task's process or lock was changed. No queued validation from this slice remains running.
- Final lightweight checks passed: strict OpenSpec validation; swift-format and strict SwiftLint for the owned Swift paths; generated-project verification; skill integrity (44 skills); `git diff --check`. The string catalog adds 34 EN/RU entries without modifying existing entries.
- The extra native inspection attempt could launch the previously installed app, but both accessibility snapshots timed out creating a remote automation session. Its screenshot shows the old demo Overview and is not evidence for these new screens. The dedicated Simulator was shut down afterward.
- Payee/rule changes remain uncommitted until compilation, public positive behavior and native interaction/render checks run. Templates and Settings scope tests remain drafted missing-route tests, without an observed run. Tasks 1.2, 2.2, 3 and 4 remain open.

Next public command after a slot is available:

```sh
build-gate -- mise exec -- swift test --jobs 4 --filter 'Native(Rule(Repository|Suggestion)|Catalog(Repository|Validation)|EntryTag)Tests|LedgerRuleAuditTests'
```

Next native command (the bundle path is unused because the queued command never started):

```sh
build-gate -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi -configuration Debug -destination 'platform=iOS Simulator,id=341BA5C8-ACD6-4412-9F5C-D60992DBE9B3' -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile -derivedDataPath .local-output/core-catalogs/DerivedData -resultBundlePath .local-output/core-catalogs/catalog-rules-native.xcresult CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= -only-testing:VeyrandiUITests/NativeCatalogLifecycleTests -only-testing:VeyrandiUITests/NativeCatalogTests -only-testing:VeyrandiUITests/NativePayeeRuleTests -only-testing:VeyrandiUITests/NativeTemplateTests -only-testing:VeyrandiUITests/NativeSettingsScopeTests test
```

Template and scoped Settings cases are expected missing-route reds in that combined baseline; inspect individual results instead of treating its aggregate as a completed rule green. Full check, semantic analysis, full Simulator gate and final native critique remain unrun.

## Resume attempt

- Rechecked `main` after the follow-up request. Foreign commit `28b2461b` and the unrelated account/goal working-tree edits remain intact.
- `rules-public-resume.log`: the public command above waited 300 seconds, then build-gate exited 75 before starting Swift. The previous fleet-health holder finished, but another task acquired its slot; no foreign process was stopped.
- Added regression assertions for an explicit manual choice accepting a conflicted draft without silently assigning a category, case/accent-insensitive payee-text matching, and archived category results remaining unavailable. Strict SwiftLint and `git diff --check` passed. These assertions have not executed.
- The pending user question asks for a free machine-wide gate slot or explicit authority over a named foreign process. No new commit, template implementation or Settings behavior is claimed. The previous public and native commands remain the next checks once the resource is available.

## Authorized dedicated gate and public green

- The user authorized one extra build-gate slot for this task. The installed gate now reserves slot 3 for `BUILD_GATE_DEDICATED_SLOT=core-catalogs`; ordinary callers retain slots 1 and 2. The dedicated slot clamps Cargo/CMake jobs to four, and Swift/Xcode commands use four jobs. Shell syntax and a gated probe reported slot 3 and both four-job ceilings; foreign holders were untouched. The previous script is retained in ignored local output.
- Compiler checks found missing defining-module imports in tag preparation and the extracted category picker, an ambiguous Testing/Core `Tag` type in tests, and the new `Type` string key rejected by generated Swift symbols. Fixed the imports and qualified test types; rule fields reuse the existing `Record type` key. Compiler failures are not behavior reds.
- `rules-public-dedicated-4.log` reached tests: eight persistence/catalog/rule tests passed, while the new component-tag test threw conflict because its fixture attempted an update without a revision. Its archive now uses the public reviewed catalog preparation, retaining the same behavioral assertions.
- `BUILD_GATE_DEDICATED_SLOT=core-catalogs build-gate -- mise exec -- swift test --jobs 4 --filter 'Native(Rule(Repository|Suggestion)|Catalog(Repository|Validation)|EntryTag)Tests|LedgerRuleAuditTests'` passed in `rules-public-dedicated-5.log`: nine tests in five persistence suites (0.082 seconds), plus six Core rule-audit tests (0.004 seconds). The deliberate read-only-store save error belongs to the passing failure-recovery case.
- Positive coverage includes durable rule restart/replay/archive/restore, category/account conflict and manual choice, unchanged history, case/accent matching, accepted tags/exclusion without extra movements, money-field clearing on currency changes, and correction/repeat tag target identity.

## Native rule diagnosis and visual corrections

- `catalog-rules-native-2.xcresult`: Categories and Payees routes passed. The template route and scope header failed at their absent controls, as expected. These are observed future UI reds. The other three failures exposed test-query/visibility issues: duplicate inherited discard identifiers, a lazy review Save below the viewport, and a rule action under the entry Save footer. Updated the tests to target the intended control and require a fully visible action; no accepted-state assertion was removed.
- `catalog-rules-native-3.xcresult`: EN catalog lifecycle (123.832 s), RU AX5 dark lifecycle (121.491 s) and Payees route (31.380 s) passed. Both lifecycle tests now prove hidden-name projection after restart. The rule journey applied the category and account, then failed to find the selected tag by identifier.
- `rules-native-5.xcresult`: the tag screenshot and AX attachment show `Rule work`, value 1. The containing DisclosureGroup identifier had replaced the child's explicit identifier. Moved it to the label. The run still failed; it is diagnostic evidence, not green. Its long post-failure simctl diagnostic collection was interrupted after the test completed so xcodebuild could finalize the result. Subsequent focused runs disable automatic sysdiagnose collection, retaining normal assertions, screenshots and result bundles.
- Independent critique round 3 scores: 4, 5, 3, 4, 2, 4, 2, 5, 3, 5. Result: Not done. Measured active rule values were 3.44:1 and the Categories header was 3.29:1. Applied primary semantic text to these values and headers. Added a persistent Priority label, an explicit Tags group and separate condition/result groups. Replaced technical rank copy with “If several rules match, use the one with the lowest number.” No asks were declined. RU AX5 rule editor and exact review remain the next render checks.
- Source review removed implicit conflict confirmation from the category binding. Selecting a category alone does not confirm a contradictory account result; the existing public boundary continues to require explicit `ruleChoiceConfirmed` for a conflict.
- Strict OpenSpec, owned SwiftLint/swift-format, project verification, skill integrity (44), and staged diff whitespace checks passed before the template slice scaffold. Full repository/semantic/Simulator integration checks are still pending.

## Next-slice red and rule render follow-up

- `templates-public-red.log`: compilation completed (105.07 s), then `NativeTemplateRepositoryTests.savedTemplateCreatesFreshUnsavedDraftsAfterRestart` failed at the public preparation boundary with `invalidState("template command unavailable")` (0.044 s). The temporary boundary bodies are not implementation or completion evidence. The test/scaffold is kept outside the source inventory while the preceding payee/rule slice receives its final check and commit; it will return for the green step.
- `catalog-rules-native-6.xcresult`: catalog EN 99.436 s, catalog RU AX5 dark 121.851 s, Payees route 31.266 s, and full EN rule restart/unsaved-use journey 160.765 s passed. The RU rule case failed before opening its editor: the new scroll helper required the complete control frame and oscillated around the theme picker. The failure video shows that setup control. Replaced full-screen swipes with bounded geometry-based drags and a clear 44-point activation target, including the entry Save footer and keyboard. Product result assertions remain unchanged.
- Critique round 4 scores: 5, 5, 5, 4, 2, 4, 4, 5, 5, 5. Result: Not done. Rule values now measure 21:1; dark Add measures 4.56:1. Light section headers still measured 3.29:1 because hierarchical `.primary` retained the section context. Changed them to explicit semantic `Color.primary`. Placed the selected rule account below its persistent label to separate long names. All prior hierarchy/copy/review asks were accepted; RU rule renders remain pending.
- `rules-native-7` was stopped during its superseded build after that critique. No native result is claimed for it. The updated source is being exercised by `rules-native-8`.
- Repository-wide `./tools/lint.sh` passed before the final header/spacing run. Full `check.sh` is queued in the dedicated slot after the native run.

## Payee/rule implementation commit boundary

- `rules-native-8.xcresult`: catalog EN passed (106.269 s); full EN rule creation, exact review, restart and unsaved entry use passed (132.535 s). RU reached the rule editor but its Account tap was covered by the pinned Review button; video frames show entry into review, not an account menu. The next test helper accounts for all pinned action footers. That RU case remains outside the implementation commit until green.
- Critique round 5 scores: 5, 5, 5, 4, 5, 5, 5, 5, 5, 5. Result: Done for shown EN frames. Categories and When headers measure 18.82:1; Account/value spacing is clear. No new visible defect or copy ask. RU rules/editor/review and semantic accessibility remain unverified.
- The implementation commit contains the already-green public rule/tag tests and EN native journeys. The added payee correction/archive/restart regression and RU native case remain working-tree tests pending their runs. No expected-red template or Settings route case is staged. Repository check is running; strict specs, artwork, workflow security, secret scan and browser verification have passed so far. This is not a full check pass or completion of task 5.1.

## Template public TDD and payee lifecycle regression

- Commit `497730a6` contains the payee/rule implementation. No push was requested or performed. Task 2.2 remains open for the RU native check.
- `check-payees-rules.log`: all 3169 Python tests passed (199 batches, zero failed workers/import errors). Strict specs (112 items), workflow security, secret scan, browser, project and 44-skill verification passed. The script exited 2 at three lint findings in the then-current template files, before package tests. Those findings are fixed; this is not a complete check pass.
- `templates-public-green-1.log`: all four selected public tests passed (0.086 s), including the first durable-template green (0.067 s) and the added payee correction/archive/restore regression (0.084 s). The latter retains roles, identity and history after restart, rejects stale metadata and new use of an archived payee, and permits unchanged historical correction.
- `templates-currency-red.log`: the original template test passed and the new optional-currency/account-precedence case failed with 12 expectation issues (0.451 s). Raw drafts lacked their explicit input currency and named-template context; account changes/defaults did not clear incompatible monetary input.
- Added the current input-currency/context fields, strict typed draft codecs and explicit account selection that clears incompatible amount/received/fee/rate input. Renamed the repeated accepted event to `repeatedEvent`; all current callers change directly, without a compatibility path. Compilation first found one remaining data-archive caller; fixed it and validated new raw association scopes there.
- `templates-currency-green-2.log`: 14 persistence tests plus 7 Application tests passed. These include both template cases, durable draft restart with original context, money clearing, explicit account precedence, rule regression, repeat/correction tags and entry defaults. Host execution does not cover the iOS-only entry-session suite.
- `rules-native-9` failed before rule editing because the visibility helper queried the identifier of a not-yet-materialized control. It now checks existence before reading that identifier. No RU rule green is claimed.

## Supported native rule purposes

- `rule-purpose-red.log`: the parameterized public preparation/matching test failed once (0.018 s). Expense, income and transfer principal matched new drafts; preparation incorrectly accepted fee, which no current manual draft can match.
- The native picker and preparation now share the three supported purposes. The Core rule model remains generic.
- `rule-purpose-green.log`: seven rule tests in two suites and six Core rule-audit tests passed. The positive cases produce suggestions without financial events.
- The new native menu case saw the three supported choices and no Fee, then failed when it read the selection from value alone. Its next run checks the full native control label and value. No full native menu pass is claimed here.
