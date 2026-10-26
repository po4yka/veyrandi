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
- `templates-currency-green-2.log`: 14 persistence tests plus 7 Application tests passed. These include both template cases, durable draft restart with original context, money clearing, explicit account precedence, rule regression, repeat/correction tags and entry defaults. The same log also records 26 entry-session tests passing (0.049 s), for 47 selected tests in total.
- `rules-native-9` failed before rule editing because the visibility helper queried the identifier of a not-yet-materialized control. It now checks existence before reading that identifier. No RU rule green is claimed.

## Scoped Settings TDD

- `settings-scopes-red.log`: the real SwiftData preference store compiled, then `NativeScopedEntrySettingsTests.independentPagesRetainOtherScopesAndRejectStaleWrites` failed with seven expectations (0.104 s) at the new independent session mutations.
- Replaced the combined mutation with `applyMode` and `selectAccount`. Each retains unrelated accepted fields and uses the loaded revision. The account page captures its space and refuses to save against another current space.
- `settings-scopes-green.log`: three session tests passed (0.075 s), including the real-store cross-space/stale-page case; four existing durable/default-store tests passed (0.047 s), including concurrent and read-only failures. The injected Cocoa 513 save error is expected by the passing read-only case.
- `lint-templates-settings.log`: repository SwiftLint and swift-format passed. Full repository, native scoped navigation and semantic gates remain pending.

## Native templates and scoped navigation follow-up

- `core-native-13`: template EN create/review/restart/unsaved-use passed (91.250 s), template route passed (30.012 s), scoped Settings/Appearance/Back passed (33.810 s). The rule text/rank case entered both values correctly but queried a lazy offscreen field; RU failed at the missing Close on a pushed preference page. No full run pass is claimed.
- `core-native-14`: moving toolbar content outside NavigationStack removed the root Close. The run failed (38.161 s). Replaced this with a shared modifier using the sheet's actual dismiss action, applied on the root and new preference pages.
- Critique round 6 scores: 5, 5, 4, 4, 2, 3, 2, 5, 5, 5. Not done. List metadata measured 5.46:1, Review changes 5.62:1, but the entry currency suffix measured 4.00:1. Added persistent Amount/Note labels, omitted an empty Tags section, and used primary semantic ink for the currency suffix. New renders are pending critique.
- `templates-lifecycle-green.log`: three template tests passed (0.116 s), plus the real-store scoped preference case. Archive retains template identity/currency, restart retains the archived value, stale review and new use fail, and restore returns an editable unsaved draft without a financial event.

- `core-native-15`: EN template flow passed (134.338 s), template route (47.388 s), scoped Settings Back/Close (42.045 s), hidden default account/reveal/restart (87.999 s), independent mode/account native save (58.865 s), RU AX5 scope headers (146.799 s). Three cases failed in test positioning: reading a lazy earlier text field and finding current-space rows after retained Settings scroll. Added direction-aware positioning and dismissed the keyboard before inspecting the earlier field; product assertions remain.
- Critique round 7: templates EN Done, scores 5,5,5,4,5,5,5,5,5,5. The entry currency suffix now measures 21:1; all four template asks are closed. Settings Not done, scores 4,5,5,4,2,5,5,5,3,5. Appearance/default account headers measured 3.29:1; the Hide amounts footer passed at 5.11:1. Applied explicit primary ink to the new preference-page headers and renamed the account reveal action to Show amounts, matching its existing global explanation. Updated native renders are pending.

## Current preference read and supported rule purposes

- `template-defaults-red.log`: `templateWaitsForCurrentPreferencesAndCanRetryWithoutLosingItsSelection` failed (0.058 s): a failed read still created a draft from cached preferences. The template path now requires a successful current preference read, then reads the current ledger. Retry retains the selected template. `template-defaults-green.log`: 30 session/preference tests plus three template persistence tests passed, including the regression (0.054 s).
- The first integration check was stopped in its Python phase to run this boundary first. `check-core-final-2.log` stopped at the pinned Node version guard: the current global PATH placed Homebrew Node 26 before mise Node 24. The next command supplies the installed `.mise.toml` tool paths explicitly; no machine configuration or gate was changed.
- `check-core-final-3.log`: 3169 Python tests passed (199 workers), with zero failed workers/import errors. Integrity, specs, security, project, skill, token and lint stages passed. Its package run exposed only the new expected unsupported-purpose regression. This is not a complete aggregate pass or coverage verification.
- `rule-purpose-red.log`: expense, income and transfer principal matched new manual drafts, but preparation also accepted the unreachable fee purpose. The parameterized case failed once (0.018 s). Native preparation and the picker now share the three supported purposes. `rule-purpose-green.log`: seven rule tests in two suites plus six Core audit tests passed. History remains unchanged.
- The first fresh semantic run compiled all 1534 first-party files. Its unfinished analyzer was stopped before this final rule API edit; it is compilation evidence, not semantic acceptance.
- `core-native-16`: both native header contrast checks passed at 18.819381454911877:1; hidden/default preference journeys, EN rule journey, independent text/rank input, optional-amount template currency/restart, EN template use and RU AX5 scope headers passed. The RU rule/template cases failed before entering their editors: the obsolete helper searched upward on a fresh root. The failure PNG shows the large privacy footer above the catalog. The helper now chooses direction from actual visible Settings rows.
- Critique round 8: shown Settings EN states Done, scores 5,5,5,4,5,5,5,5,5,5. Both previous asks are closed. A scrolled Local data capture and RU nested flows remain to be inspected.


## Final native input and integration checks

- Commit `1d9ca6fe` contains the supported native rule-purpose fix. `core-native-18`: the native purpose menu passed (46.093 s), with Expense, Income and Transfer and no Fee. Settings page, Local data, Back and Close passed (53.052 s).
- `template-input-red`: the installed AX5 test failed (47.539 s) because Review remained above the keyboard during focused template input. The template editor now removes that footer while an input has focus. Done ends input and retains raw values without Save. The corresponding green is pending.
- `core-native-19` reached accepted RU AX5 dark rule creation and review. Its later new-entry assertion searched downward for the earlier Category row and failed. The test now searches upward for Category and Account; its result assertions are retained. No RU journey pass is claimed for this run.
- Critique round 9: Local data capture Done, scores 5,5,5,4,5,5,5,5,5,5. Its entire row is visible in You across all spaces, between Notifications and On this device. The previous capture gap is closed; the frame alone does not prove the destination behavior.
- `package-core-final.log`: all 2814 tests passed across eight targets. The coverage export failed with 0/42756 production lines. All recorded production counters are zero, including after a separate merge of all raw profiles. An isolated package build with the supported native build engine is pending to distinguish a collection problem from actual uncovered code. The 94.02 percent floor is unchanged.

- `core-native-19`: focused-template Done regression passed (48.207 s), and RU AX5 dark template creation/review/restart/editable use passed (197.577 s). `core-native-20`: the full RU AX5 dark rule journey passed (340.707 s), including the accepted category/account/tag defaults and no record Save.
- Critique round 10: scores 3,5,4,2,2,4,3,4,3,3, Not done. New RU frames show a partly covered raw amount, untranslated Add a template, a two-line docked Review action, truncated account names and white chooser ink with 2.03:1 contrast. These remain open for the next UI correction; implementation commits do not claim final visual acceptance.
- Autoreview could not run: the required TruffleHog executable is absent. The helper stopped before model review. No automatic review result is claimed. The parent inspected the staged source and excluded all foreign paths and co-owned foreign hunks.


## RU accessibility input correction

- `23df80f7` commits the working template and scoped Settings implementation. Integration task 5.1 remains open.
- `template-viewport-red`: the RU AX5 native journey failed (168.417 s) at the full raw-amount frame assertion. Its value remained correct but the keyboard and Done covered part of the field. The editor now scrolls to stable input identities after focus and safe-area changes; its next native green is pending.
- Native account choices now share a wrapping Menu label with the existing native Picker options. The control retains the accepted account/currency label and each caller's hidden-name projection. Catalog and rule docked actions use the short localized Review label; Add a template now has EN/RU values.
- `templates-validation-green.log`: one real-store scoped preference test and four template tests passed. The added negative public test rejects transfer-purpose templates and income with an expense category before ledger changes. This is added coverage of existing validation, not a new red/green claim.
- The isolated native-engine package run failed with 337 localization issues: its resource path returned English keys for Russian strings. Its coverage has live production counters (40198/42756 lines), while the default Swift Build engine recorded zero counters. Neither run is a full repository pass. No build-engine setting or coverage floor was changed.


## Native readability and iPad follow-up

- `core-native-21`: full RU rule journey passed (482.294 s) and focused-template Done passed (61.852 s). The first scroll probe did not fix the raw-amount frame. The run was interrupted after a separate system-appearance test stalled during launch; a sample showed an idle main loop and activity in AXBinaryMonitorQueue. No product cause is proved. Original system-appearance tests remain unchanged.
- `core-native-22` still failed the amount viewport and vector glyph checks. The final amount uses a native field row and a stable Form section anchor. The toolbar now reuses the existing Add symbol raster renderer with the selected palette, appearance and scale. UIKit remains inside the iOS UI boundary.
- `core-native-24`: the amount viewport passed; later reuse stopped at an offscreen lazy field queried before scrolling. The test now reveals the real field before the same existence/value assertions. Dark entry-method ink passed (56.833 s). Its result bundle was externally removed before attachment export; the log remains.
- `core-native-25` passed all four cases: RU AX5 template creation/review/restart/unsaved use (307.398 s), EN Light equivalent (162.374 s), full selected rule account (96.221 s), and Light entry-method ink (52.964 s). Full account and active amount frames are captured explicitly.
- Critique round 11: shown fixes Done, scores 5,5,5,4,5,5,4,5,5,4. The amount, translated Add, one-line Review and full editor/entry account asks are closed. Actual glyph contrast is 7.01:1 in Light and 8.73:1 in a Dark full entry image. A fresh complete rule review remained a capture request.
- `core-native-ipad-26b` reused the existing iPad Pro 11-inch M5, iOS 27.0, without erase: scoped Settings/Back/Local data passed (100.655 s), EN Light template journey passed (159.696 s), Dark entry-method ink passed (55.983 s). The added four-type semantic audit failed with elementDetection and no reported element. Its full screenshot and diagnostics are retained; this is not an accessibility pass. The ready-state probe in `core-native-ipad-audit-27` reported the same issue (46.211 s).
- `core-rule-review-name-red` passed (107.633 s), including OCR of Shell, fixture, account and EUR in the actual review text. No expected red was observed and no review layout fix is claimed. A follow-up checks the complete category/tag/payee rule context.
- `core-native-audit-review-28` failed compilation in foreign `NativeGoalTests` at missing NativeGoalInputArrangement. No native result is claimed. Final checks now use an isolated worktree with only this change's patch.

- Final capture critique: the fresh rule review shows the full account and currency, the iPad editor keeps the whole amount above the keyboard, and the iPad draft retains the full account. Dark iPad chooser ink measures 8.43:1. All ten critique criteria are now 5/5 for the shown states. The complete payee/category/tag review still has its separate native test; image review is not that test.
- The first isolated build stopped at unresolved local LFS pointers. `git lfs checkout` hydrated all 2062 existing objects; artwork and skill-lock checks then passed. No asset or dependency contract changed. An unrelated Inspector-pause edit in the shared audit file is excluded from this patch; only the catalog/preference audit is included.

- `core-clean-audit-review-30`: the four-type catalog/preference accessibility audit passed on iPhone (134.223 s). The RU rule journey failed (130.663 s) while creating its tag: the name retained keyboard focus after a single Done tap. The public hierarchy shows the correct raw tag and a separate keyboard-toolbar host. The catalog editor now uses a form-owned Done action; green remains pending.

- The form-owned Done candidate did not fix the failure: `core-form-done-green-32` failed at category keyboard dismissal (110.457 s) and reduced the template input viewport by 11 points (132.327 s). The separate focused-template case passed (47.442 s). The candidate is removed. The retained native toolbar now has the existing public action-readiness check before its single tap, with before/after diagnostic captures. All value and keyboard assertions remain. No product cause is claimed from these runs.

- `core-input-readiness-33` reached the complete RU AX5 rule review after single-tap category, tag and payee input completion. The account OCR failed (265.506 s): its actual account text frame remained one line, unlike the earlier minimal review case. The complete-account regression is now an observed behavior red, not a capture-only gap.

- The immutable full review image confirms `Shell fixture a...`; Vision read those same pixels and failed at `account`. The account value now keeps its intrinsic multiline height inside the native labeled row. The RU template journey in `core-input-readiness-33` passed (245.981 s), including the complete amount viewport, single-tap Done, review, restart and editable unsaved use.

- `core-review-wrap-green-34`: the full RU AX5 Dark rule journey passed (412.143 s), including all four account words in the complete review, save, restart and accepted defaults in an unsaved draft.
- The full semantic run found one unused Foundation import in this change's NativeRuleSuggestionTests. Removed that import; behavior is unchanged. Its focused analyzer confirmation remains pending.

- `core-ipad-review-wrap-35`: the same complete RU AX5 Dark rule journey passed on the reused iPad (297.997 s), with the complete account OCR, save, restart and unsaved use. Independent critique of the immutable phone review confirms the full two-line account/currency without ellipsis, clipping or overlap; no new asks.
- Main advanced to `63aa9e34` while the isolated checks ran, merging other shared-module and workflow changes. The recorded native results cover this change on `23df80f7` plus its patch. Final aggregate checks will use the combined committed tree. Integration task 5.1 stays open; no aggregate pass is claimed.

## Combined-tree acceptance at 06dfb96e

- `check-integrated-38.log`: `./tools/check.sh` passed on the isolated committed tree. Strict validation passed for 112 items; 3165 tooling tests passed with no failed worker or import error; all 2811 package tests passed. Production line coverage was 94.03% (40200/42752), above the 94.02% floor. Artwork, project, 47 skills, security, secret scan, tokens and lint checks passed. Earlier cache and coverage failures are not current blockers.
- `analyze-integrated-40.log`: `./tools/analyze.sh --changed-since 5e79b3a9` selected the full 1535-file inventory because shared compiler inputs changed. Fresh unsigned test and host builds and all semantic groups passed, with zero violations. The removed unused import is covered by this pass.
- `all-integrated-39.log`: the full dedicated phone gate passed the shared tests and reached native UI tests. The RU catalog lifecycle failed after successful creation, archive and restart: its test helper swiped away from the unmaterialized Hide amounts control after Back. The EN lifecycle passed. This is a fixture failure, not an observed persistence failure. The run was cancelled to repair the fixture; its interrupted result bundle has no Info.plist and is not an aggregate pass. The complete text log remains in `full-integrated/`.
- The lifecycle fixture now uses the existing asserted Settings return and direction-aware control helper. Saved names, archive state, restart and hidden-name assertions remain unchanged. No product behavior changes in this repair. `core-catalog-root-green-41.xcresult` passed both EN (132.073 s) and RU AX5 Dark (166.149 s) creation/archive/restart/hidden-name journeys, with no skipped case; repository lint and diff checks passed. The result also contains two invalid-frame runtime warnings without a source location. A clean full gate remains pending.

- Committed the scroll repair as `b37fd12a` and started `./tools/test-ios.sh all` on that isolated tree (`all-fixed-42.log`). All eight shared groups passed (2784 tests). Forty-seven UI cases passed, including the RU catalog lifecycle (166.613 s) and catalog route (21.517 s). The EN lifecycle failed at 39.771 s: XCUITest could not compute the keyboard Done activation point in `waitForNativeAction`, before any category Save. The failed run was cancelled; it is not an aggregate pass.
- The readiness helper queried hittability before validating the action frame. Its repair checks finite geometry inside the window and above the keyboard first, then requires hittability. The timeout, one native tap and keyboard-dismissal assertion remain. Diagnostics no longer make a second unguarded hittability query. No product behavior changes. Lint and diff checks passed. `core-frame-readiness-green-43.xcresult` passed the same EN (134.724 s) and RU AX5 Dark (172.698 s) lifecycle cases, with zero failures or skips. Both existing invalid-frame runtime warnings remain; their source URLs are empty. This repair does not claim to fix their SwiftUI cause. The full gate will restart on the committed repair.

## Full gate at 3d8ddbbf

- Committed the readiness repair as `3d8ddbbf`. `all-ready-44.log` runs the full dedicated phone gate on that compiled tree. All eight shared groups passed (2784 tests). Both catalog lifecycles passed in full-run order, including the earlier Done and Settings-scroll failure points.
- `NativeCurrencyTests.testDailyLoggingExplanationMeetsLightContrastFloor` failed (101.627 s) before measuring contrast: its shared helper opened Currency for the notification explanation. The notification page contains the exact expected text. The helper now takes its page explicitly: Currency for reporting, Notifications for daily logging. Text, complete-frame and 4.5:1 assertions remain. This test-only patch was written after the current run compiled; its native green is pending. The full run continues to collect the remaining results and is not an aggregate pass.
- `NativeEntryTests.testKnownFailedPreparedSaveCanBeExplicitlyDiscardedAndStaysDiscarded` failed (52.082 s) because the failure section did not become available after the injected real read-only save failure. The form places feedback after its lazy input/review sections without revealing it. The updated, strictly validated plan adds visible failed-save feedback. The four-line implementation anchors that section and scrolls to it when a finished failure is present. The regression observes full feedback bounds without scrolling from the test, then retains its original discard/restart/unchanged-cash assertions; a largest-text variant uses the same journey. Only the normal-size case has an observed red so far. Both native greens remain pending.
- The feedback regression reuses the existing core form viewport through a passive wait/assert helper; it does not scroll the test to the error. This keeps the Entry fixture within its existing 800-line limit without a new file or graph change. `lint-feedback-batch-45b.log` and diff checks passed. Bounded semantic analysis is queued after this full run for the changed Swift inputs.
- `NativeGoalFundingTests.testExplicitGoalAssignmentIsRetainedAndDoesNotMoveCash` failed (58.663 s) at its retained-value AX assertion. The Goal files are unchanged between this change's base and `3d8ddbbf`. Their separate working change `fix-native-goal-spoken-fixtures` already records the visible-symbol versus full spoken-currency expectation mismatch and owns the affected files; its native qualification is still open. Those unrelated edits remain untouched and are not included in this validation tree. This run does not prove the retained Goal value or a full aggregate pass.


## Focused repairs after the full run

- `full-ready/tests-all-20261025T212815Z-76942.xcresult` finalized with 2862 passed, five failed and zero skipped. These totals include 2784 shared tests and 78 passed UI cases. Four UI assertions failed: daily logging, entry failure feedback and two Goal retained-value cases. The fifth result is the cancelled Investment opening case, which repeatedly waited for app animations for over ten minutes. Only this session's test process was interrupted. The Goal assertions belong to the separate `fix-native-goal-spoken-fixtures` change; its native qualification remains open. E2E and snapshot lanes did not run. Task 5.1 remains open; no full gate pass or archive is claimed.
- `core-final-native-45.xcresult`: 16 passed, two failed. Both Currency/Notifications explanation contrast cases passed (68.374 s and 72.460 s). All six payee/rule cases, both scoped Settings cases, four template cases and the phone catalog/preference accessibility audit passed. The ordinary failed-save/discard/restart case also passed. The remaining failures were the largest-text feedback check and the RU largest-text template scroll.
- The feedback viewport had selected the background Overview navigation bar. It now selects the entry navigation bar through its Cancel control. The test still passively requires the complete message above the actual actions, with no test scroll. `core-feedback-red-47.xcresult` then observed the actual feedback contrast red: 4.004:1 against the required 4.5:1. Independent image review also found the two-line Retry original save title. The form now uses its existing ShellSecondaryLabel token and the existing short Retry translation; the retained-command handler is unchanged.
- `core-feedback-red-47.xcresult`: the RU largest-text template journey passed (200.438 s) after scrolling its own native Form to materialize the amount field. Exact raw input, restart and unsaved-use assertions remain. This fixture repair is committed as `93ac615a`. The Settings route fixture repair is committed as `71b054cf`.
- `core-feedback-green-48.xcresult`: ordinary EN failure/discard/restart passed (97.768 s), and largest-text EN passed (121.362 s), including measured contrast and the short Retry label. RU largest text passed contrast and the short title but failed full visibility: its message was 651.33 points tall in a 630.67-point viewport. The existing RU translation is shortened to “Сохранить не удалось. Проверьте счёт или операцию.” No text-size limit or visibility assertion was relaxed.
- The recovery cases remain on NativeEntryTests and share its original cash/discard journey. Their implementation is in the existing NativeRecordRecoveryTests file to keep the Entry file below its 800-line limit. No source file or Xcode graph was added.
- `analyze-final-feedback-49.log`: fresh unsigned compiler inventory and semantic analysis passed for all seven changed Swift inputs, with zero violations. The RU-only catalog edit changes no compiler contract. `lint-feedback-green-48b.log` passed. The earlier full `check-integrated-38.log` pass is reused for unchanged shared code, tooling, assets, graph and dependencies; this is not a claim that the unrelated dirty primary checkout passed.
- `core-feedback-ru-green-51.xcresult`: RU largest-text failure/discard/restart passed (127.731 s), with the complete shortened message, one-line Повторить, 5.4596:1 native text contrast, no retained draft or unfinished operation, and unchanged 500,00 cash. The final EN AX5 capture also measures 5.4596:1 and has a one-line Retry. Both immutable phone captures were inspected.
- The existing independent critic rechecked only the two open error-feedback findings on those final EN/RU AX5 images: both messages are fully visible above actions, the text measures #69696E on #FFFFFF at 5.4596:1, and Retry/Повторить stays on one line. Both findings are closed. Earlier accepted screens were not reopened.
- `core-feedback-ipad-52.xcresult`: the same EN largest-text failure/discard/restart journey passed on the existing iPad Pro 11-inch M5 (154.748 s), with full visible feedback and 5.4596:1 contrast. Its final screenshot was inspected. No Simulator was created or erased. The earlier separate iPad semantic-audit elementDetection diagnostic remains unresolved; this functional journey does not turn that audit green.
- `catalog-resource-53.log`: `BUILD_GATE_DEDICATED_SLOT=core-catalogs build-gate -- .local-output/core-catalogs/validation-tool-run.sh swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter ShellCatalogTests` passed all 12 tests. Source catalog JSON and equality with the isolated resource input were also checked.
- Native commands used the dedicated slot and `.local-output/core-catalogs/validation-native-run.sh <validation-root> <existing-simulator-UUID> <result-name> -only-testing:VeyrandiUITests/NativeEntryTests/<method>`. Runs 48, 51 and 52 retain the actual commands in their logs and exercise normal EN, AX5 EN/RU and AX5 iPad, respectively. TDD applies to visible failure feedback and its contrast. The route and scroll fixture repairs change no product contract and retain the original behavior assertions.
- Task 5.2 is complete with the accompanying fix commit. Task 5.1 stays open. After the separate Goal and Investment failures are resolved and integrated, rerun `BUILD_GATE_DEDICATED_SLOT=core-catalogs VEYRANDI_SIMULATOR_ID=A0632AC0-CF8D-4FF3-A4F8-DA52C9A29B0B build-gate -- ./tools/test-ios.sh all` on the combined tree. Existing unlocated invalid-frame warnings are not claimed as fixed. No push, archive or full integration pass is claimed.


## Goal and Investment integration blockers

- Base `6ca3b766` includes the committed Account corrections. The isolated worktree retained the eight already committed catalog/entry files, then advanced without discarding foreign primary work. The broader Goal input/rotation and Investment accessibility candidates remain outside this bounded repair.
- The original full-run Goal failures matched visible symbol strings against the full-currency spoken labels. Four fixtures now use independent full positive spoken amounts on unique native owners with strict numeric/currency boundaries. Original target, funding, cash, correction, restart and contrast assertions remain. This reuses the relevant oracle correction from the ongoing spoken-fixture work; it does not claim its separate qualification tasks complete. Commit `5c5f8175` retains all four foreign working files byte for byte.
- The original full-run Investment log stalls on keyboard-toolbar Done at41.83seconds, with repeated60-second app-animation waits through650.52seconds. The same Done handlers now use native confirmation toolbar items while a field is focused, in creation and opening correction. Save/Review handlers, eligibility, parsing, retained commands and failure authority remain unchanged.
- `core-goal-investment-54` was stopped during preparation after an unintended dependency on a separate Goal arrangement helper was found. That helper call was removed before the replacement build. This is not a behavioral red or a test pass.
- `core-goal-investment-55.xcresult`: all eight original methods passed, no failures or skips. GoalFunding78.402seconds; Goal target85.615seconds; exact sub-cent creation86.327seconds; full opening correction/relaunch172.667seconds; reachable opening editor78.999seconds; real-failure retained review/recovery168.984seconds; near-complete Goal54.826seconds; Light Goal values/contrast69.422seconds. The complete opening editor capture retains quantity12, ownership50 and cost0.0001 and was inspected. The exact original review, financial and restart assertions are unchanged.
- The SDK result has four unlocated Invalid-frame warnings: GoalFunding, Goal target, near-complete Goal and Light Goal contrast. The last warning was absent from the console log but is retained in the SDK issue summary. No Investment invalid-frame warning or repeated app-animation wait appears in this run. This is not a claim that the separate Goal runtime/layout work is complete.
- Native command: `BUILD_GATE_DEDICATED_SLOT=core-catalogs build-gate -- .local-output/core-catalogs/validation-native-run.sh <validation-root> A0632AC0-CF8D-4FF3-A4F8-DA52C9A29B0B core-goal-investment-55` with the four original Investment methods and the four named Goal methods. The result summary confirms exactly8 passed. Subsequent capture-only additions retain each focused Investment screen before Done for final visual inspection; they change no action or assertion.


## Full acceptance and retained Restore fixture

- `check-goal-investment-56.log`: full `check.sh` passed: 112 strict items, 3165 tooling tests in 198 workers with no worker/import failure, 2811 package tests, and 94.03% production coverage (40203/42755; floor 94.02%). Source, artwork, project, all 47 skills, security, color tokens and lint checks passed.
- `analyze-goal-investment-57.log` passed all 18 changed inputs on fresh compiler evidence. Before the planned full run, its source guard found the new committed Money/Restore updates, `eaf98535` and `1f6f811f`; run58 never started. The worktree then advanced to 1f6f811f without discarding primary work. Tooling, host package, asset and dependency inputs stayed unchanged, so their passed results are reused.
- `combined-analysis-59.log`: strict specs, generated project and lint passed on 1f6f811f. The added UI test source changed the generated graph, so `analyze.sh --changed-since e0ef97f4` selected all 1536 files. Fresh iOS and host builds and complete semantic analysis passed, with zero violations. The platform plan covered 11 host and 1525 iOS files.
- `full-goal-investment-60/tests-all-20261026T051132Z-5409` is the unfiltered `test-ios.sh all` run on committed 1f6f811f. It compares snapshots without recording. Its first observed failure is NativeBackupTests.testLostAcknowledgementRestorePreparationCanReviewOriginalAgain at old line 223: dismissRestoreInput queried the new destination field while resuming an original operation. The product intentionally removes backupFields when pendingID is set. The full run continues to collect the other layers; it is not an aggregate pass.
- The test-only repair keeps exact new destination assertions before and after Done in prepareOriginalRestore and stops on a mismatch. The common completion helper still checks the secure value, keyboard/action dismissal, explicit Review and absence of accepted restore. Resume now requires no new destination field and keeps the existing original-name Review, restart and 500 cash assertions. Production Restore is unchanged. This is a fixture repair, with the actual full-run red retained; no synthetic red or weaker acceptance is claimed.
- `restore-fixture-analysis-61.log`: fresh compilation of all 1536 inputs and semantic analysis of the one changed test file passed. Scoped format/lint and artwork checks passed. A separate worktree kept the source of the concurrent full run and analysis immutable.
- `core-restore-green-62.xcresult`: the same complete failed public method passed (178.648 seconds) on the existing iPhone 17e, iOS 27.0: 1 passed, 0 failed or skipped, and 0 SDK runtime warnings. The destination, original review, secure input and cash assertions all ran. This phone had no installed app bundles and was Shutdown before the run; it returned to Shutdown afterward. No Simulator was created or erased. The main all run keeps its dedicated iPhone 17 and separate DerivedData. Task 5.1 remains open.


## Interrupted aggregate and retained-opening regression

- The unfiltered run `full-goal-investment-60` stopped without an Xcode terminal result or a finalized SDK bundle. Its log records 2784 shared passes, 198 XCTest passes and 11 XCTest failures. It does not prove E2E, snapshots or the full gate. Both affected Goal methods passed; three Investment methods passed, while retained-opening failure feedback was not found.
- `diagnostic-64.xcresult`, iPhone 17 / iOS 27.0, Xcode 27.1: 4 failed, 0 passed or skipped. It reproduces the retained-opening feedback and lazy hidden-account failures. Both notification cases reached the permission command but incorrectly expected another first-grant alert. The Russian AX attachment explicitly shows the already-authorized status before that command. No Simulator or permission store was erased.
- The original Investment failure screenshot shows reviewed facts and a pinned Save, with no visible outcome message. Reuse the Overview branch's status/recovery placement and its whole retained-review and largest-text checks. Preserve all original financial, restart, ownership and single-operation assertions. The two input-before-Done captures also show raw quantity 12 and cost 0.0001 with the native confirmation Done above the keyboard.

- `green-65.xcresult`: terminal exit 0, 8 passed, 0 failed/skipped/expected failures, no SDK runtime warnings on the same dedicated iPhone 17. All five Investment methods passed, including largest-text failure visibility (133.687 s), correction/restart (167.739 s), and retained-review recovery (206.380 s). Hidden populated account/transaction privacy passed (75.725 s). Actual notification authorization, pending readback, restart and disable passed in EN (154.452 s) and RU (149.601 s).
- Inspected the normal and AX5 opening-failure PNGs from `green-65`: the complete failure message, Review again and Save are visible above the sheet bottom. At AX5, native text and actions wrap without clipping. No financial command or input-completion handler changed.
- `tests-snapshot-20261026T144803Z-8991.xcresult`: normal comparison lane passed 34/34, no skipped or expected failures. Profile `xcode27.1-ios27.0`, recording disabled. This is snapshot acceptance only; the unfiltered gate remains open.

- `shell-66.xcresult`: 2 passed, 4 failed, no skips. RU menus passed (63.169 s). The complete AX5 empty-result phrase passed in Light/Dark and portrait/landscape (148.477 s), retaining OCR and exact icon checks for each size class; this fixture correction is on Main at `7ba40ed3`.
- The EN first-account failure is a readiness-wait false negative: one AX discovery took 12.5447 s, then returned enabled, hittable and fully above the keyboard, with `ready: true`, after the 10-second transition waiter expired. The helper now checks initial readiness before starting that waiter. All frame, window, enabled, hittable and keyboard-clear guards remain.
- The Search failure PNG shows the complete native Close, but its immediate hittable assertion fails after focus. The next candidate retains that assertion and waits for the existing action's readiness before its one normal activation. The RU AX5 landscape diagnostic separately proves an impossible full-row position: its 218-point transaction row exceeds the 126-point viewport. Reuse the committed Overview compact-row layout rather than weaken whole-frame visibility.
- `tests-e2e-20261026T150621Z-21373.xcresult`: the normal E2E lane passed 12/12 with terminal exit 0, no skipped or expected failures, and no SDK runtime warnings. These products precede the compact-row and readiness-helper edits. The final unfiltered gate still remains open.
- Independent Investment follow-up found the AX5 pinned Save title on three lines, contrary to DESIGN.md line 1629. The next candidate uses the existing localized Save key and retains its handler and eligibility. Its native recheck is pending.

- `short-67.xcresult`: 4/4 passed, no skipped tests or SDK runtime warnings. The final short Save title passed at AX5 (124.582 s); full retained-review recovery passed (192.761 s). EN/RU menu audits passed (60.381/61.207 s). Independent follow-up closed the Save wrapping finding after inspection of `FD0B5CD9-5F6E-4BAC-8A41-507EAB6F20E1.png`. Main commits: `3b79aa29` and `7b195f11`. Overlapping foreign working files were byte-identical after both commits.
- Native69 confirms the compact row's full exact content and a remaining positioning failure: after eight gestures the 93.333-point row ends 11 points below the clear viewport. The last requested 100.8-point pan moved 90.667 points; the scrollbar is at 96 percent, so this is not the content boundary. Preserve this clipping as a negative geometry case and use the existing calibrated pan helper. Native69 is failed, not acceptance.
- `check-70` stopped at a missing private browser cache after strict specs and Git secret checks passed. The standard installer verified the pinned browser in the final worktree. The repeated `check-71` and its dependent native navigation run are still pending.

- Independent row critique rejects the AX5 horizontal candidate against DESIGN.md line 1625. It also identifies the pre-existing missing expense sign and low-contrast date. Purpose, amount/currency and full date are visually complete in the captured candidate; that alone is not design acceptance. The owner question about the incompatible whole-row test and stacked accessibility layout is pending.
- `check-71` reached all package tests but failed the newly added captured-overflow vector: raw CGFloat arithmetic returns 10.999999999999943, rather than the rounded 11.0 literal. The corrected vector preserves exact point comparison and adds the independent 33-pixel overflow assertion. `check-72` repeats the full check; no native71 run was launched after the failed check.

- `check-72.log`: terminal exit 0 in the final qualification checkout with the pending geometry candidate. Strict specs passed 112/112; tooling tests passed 3165 in 198 workers, with no worker or import failure. All 2823 package tests passed, including the new geometry suite and Main b7914943's adjacent-boundary cases. Production coverage is 94.03 percent (40203/42755), above the 94.02-percent floor. Project, lint, assets, skills and token checks passed.
- Task 5.1 remains open. The latest full unfiltered run is interrupted; focused native, E2E and snapshot passes do not replace it. The provisional AX5 row and navigation candidate remain outside Main pending the owner decision and final native/semantic acceptance. No archive or push was performed in this continuation.

- The owner selected the vertical AX5 design and the corrected field-visibility/activation contract. The horizontal NativeTransactionRow candidate was removed. The fixture now keeps complete field frames, a measured complete 44-point activation region, real record opening, unchanged detail facts, Back, exact query, unique result and selected-root checks. Its next native run is pending.

- `vertical-73` failed at complete field positioning after discovery consumed six of eight movements. Target the visible interior rather than the clipped boundary; keep the eight-movement bound and exact containment. `vertical-76` then read all three complete facts, but its measured 44-point row activation did not open detail. The native hierarchy retained Transactions after the tap: the label HStack content shape does not fill the accessible button width. This is a native hit-region red, not a detail selector failure.

- `vertical-80` proves the expanded label opens the real detail from the same measured region and retains all three facts. Its only failure is the new Back selector using an incorrect Russian detail title: the catalog value is `Операция`, not `Запись`. Use the actual catalog title and retain the unique Back, exact query, selected root and record checks. The next run also captures each complete field and the opened detail for native review.

- `vertical-84` passes real opening, original detail facts and Back/query retention. It later fails positioning the expanded banner disclosure after checking the result: six slow discovery drags consume most of the eight-movement bound. The last measured disclosure frame is y=145.6667, above the clear viewport y=212. Use the standard fast native fling for unrealized controls, then retain slow measured positioning. No bound or visibility assertion is reduced.

- `vertical-88.xcresult`: terminal exit 0, 1 passed, 0 failed/skipped/expected failures and 0 runtime warnings. The original RU AX5 landscape public case now completes the full record, banner, Search, exit and relaunch sequence. Native84 renders show all three complete individual fields and the opened detail, with the vertical layout retained. The final class run also adds explicit failures if the activation viewport or matching record is absent; those conditions cannot silently return.

- `navigation-92` is still running. Its original EN public method passed both orientations in 471.729 seconds on the final candidate, including full-width record activation, unchanged detail facts and Search return. RU AX5 remains in progress. Full semantic and unfiltered all gates have not completed; task 5.1 remains open.
