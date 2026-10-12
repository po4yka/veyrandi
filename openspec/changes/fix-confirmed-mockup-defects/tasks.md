# Tasks

## 1. Wage equivalents

- [x] 1.1 Observe a failing source-correction regression and cover invalid/hidden-basis states through displayed mockup views.
- [x] 1.2 Derive equivalent views from current source pay, pass the regressions, and update the root handoff.

## 2. Profile replacement

- [x] 2.1 Observe a failing replace/cancel event regression and cover reject/confirm states.
- [x] 2.2 Retain the active profile until confirmed replacement, pass the regression, and update the handoff.

## 3. Ledger search

- [x] 3.1 Observe and fix note/payee/tag/current-category lookup regressions; verify displayed result IDs.
- [x] 3.2 Observe and fix original-currency and transfer-leg amount regressions; verify hidden mode and unchanged accounting totals.
- [x] 3.3 Observe and fix historical-date lookup regressions; verify selected scope and other-space exclusion, then update the handoff.

## 4. Capital hit regions

- [x] 4.1 Observe a failing browser measurement for Capital history and range controls.
- [x] 4.2 Enlarge effective targets without adjacent interception, pass browser regressions, and update the handoff.

## 5. Goal catalog scope

- [x] 5.1 Correct stale exclusion wording, verify catalog scope consistency, and update its embedded handoff; production TDD is not applicable to this wording correction.

## 6. Integration

- [x] 6.1 Render affected flows in EN/light and RU/dark, normal/larger text, compact/iPad; inspect screenshots and record observed limits.
- [x] 6.2 Pass build-gate -- mise exec -- ./tools/check.sh, strict change validation, and diff/link checks; update audit resolution and evidence.
- [x] 6.3 Review and stage only audit/fix files; verify the staged diff has no native or unrelated paths before the authorized main commit.

Git delivery: after validation, commit all task files on main and report the observed SHA and final status. Push is not requested.
