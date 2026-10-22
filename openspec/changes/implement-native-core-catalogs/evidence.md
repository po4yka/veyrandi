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
