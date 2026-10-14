# Validation evidence

The public boundary is `NativeRetainedNameInput` plus the four real native owner editor bindings. This change does not change financial commands, persistence, calculation or authority.

## Public red and green

Command:

```sh
build-gate -- swift test --package-path /Users/po4yka/GitRep/veyrandi/.local-output/native-inventory/owner-name-input-check --scratch-path /Users/po4yka/GitRep/veyrandi/.local-output/native-inventory/investment-check/.build --jobs 4 -Xswiftc -warnings-as-errors --filter 'NativeRetainedNameInputTests|NativeBudgetPreparationTests|NativeCashBudgetPreparationTests|NativeGoalPreparationTests|NativeDebtPreparationTests'
```

- `a-owner-name-input-red.log`: successful 98.39-second build, two methods with five parameter cases, 25 expected privacy issues.
- `a-owner-name-input-green.log`: successful 11.73-second build, eight methods in five suites passed, zero compiler warnings. This includes the unchanged Budget, cash budget, Goal and Debt preparation regressions.
- Portable tests cannot compile the iOS-only view bodies. No iOS acceptance is inferred from them.

## Installed native boundary

Root ran `NativeRetainedOwnerNameTests` in `audit-privacy-recovery-positive-2.xcresult`; the matching log is `.local-output/native-inventory/subscription-v2-native-commit/.local-output/audit-privacy-recovery-positive-2.log`.

| Scenario | Actual result |
| --- | --- |
| Hidden Budget Edit, replacement, Discard and relaunch | Passed, 66.144 seconds |
| Hidden cash budget Edit, replacement, Discard and relaunch | Passed, 70.427 seconds |
| Hidden Debt Edit, replacement, Discard and relaunch | Passed, 71.823 seconds |
| Hidden Goal Edit, replacement, Discard and relaunch | Passed, 64.024 seconds |

Each method creates a real EUR 500 account and accepted owner, proves that focus alone does not show the saved financial name, types a replacement, remasks on keyboard Done, waits for authoritative Discard dismissal, and verifies the original name and EUR 500 cash after relaunch. The owner-name suite passed. The full batch exited 65 because six other methods failed; it is not a full UI pass. Native logs also contain an `Invalid frame dimension (negative or non-finite)` screenshot warning for each of these methods, so no zero-warning native claim is made.

Root inspected the kept Debt `45E800A0` and Goal `13F7B333` renders: names remasked and no clipping at normal English size. Other sizes, Russian, iPad and complete VoiceOver behavior were not visually accepted by this change.

## Fresh integration snapshot

Rebased the accepted seven Swift paths onto fresh HEAD `c302033ae088f877c224e5419aba8ae0031c8ec4`. All four existing-form hunks applied without offsets or fuzz. Included the actual native-tested `@Environment(\.amountsHidden)` binding required by `NativeCashBudgetForm`. The native test file is byte-identical to the tested composite. Strict SwiftLint and swift-format passed for the seven owned Swift paths. Strict OpenSpec validation passed before behavior and again for the integration snapshot. No App, catalog, graph, schema or dependency changes are required.

Refreshed the integration baseline after the account-unit and Menu commits. Existing form patches applied cleanly; current graph entries remain intact and are outside owned paths.
