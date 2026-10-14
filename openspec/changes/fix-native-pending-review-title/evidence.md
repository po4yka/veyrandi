# Evidence

Baseline: `e231c3d2c87a2d3526fb8419c78120cc23249f00`.

Observed visual red: inspected the actual installed-app `.local-output/native-inventory/b/retained-quote-failure-last.png` (1206 by 2622 pixels). The normal English large navigation title visibly reads “Review unfinished cha…”. This is actual affected-screen evidence, not a new automated-test execution. The image predates this fix and remains unmodified.

Strict OpenSpec validation passed before the production change and again after the narrow candidate fix. Exact command: `./tools/openspec.sh validate fix-native-pending-review-title --strict --no-interactive`.

Strict SwiftLint and swift-format each passed for `Sources/VeyrandiUI/Finance/NativePendingReviews.swift` and `UITests/NativePendingReviewTests.swift`.

The existing real failed-goal-save/relaunch journey now checks the exact title at the retained detail before confirming the original command. Its reusable helper requires one native title, one containing native navigation bar, complete title bounds within the bar and window, and exact complete-phrase Vision OCR. Existing financial/replay/relaunch assertions remain intact. No fuzzy text acceptance, fixed font, scale reduction, title rewrite, command recreation or catalog change is introduced.

Root owns Simulator execution. No automated visual green or iOS compilation is claimed by this handoff. Inline mode is a minimal candidate; the required regression must still fail if the native Done control leaves insufficient title width. Normal and larger-text rendering, Russian and iPad remain unverified until their actual native checks run.

Root installed testRealFailedGoalSaveCanResumeReviewedCommandAfterRelaunch passed67.486s in audit-quotes-books-title-subscriptions-6.xcresult, with full exact rendered title OCR and complete native bar/window bounds. Root inspected3692F98F full phrase and retained price screenshot08A067CA: full inline heading and Done fit without ellipsis. Source hashes remained unchanged. Aggregate5case batch had2otherfailures; no full-gate pass claimed. SDK7 passed.
