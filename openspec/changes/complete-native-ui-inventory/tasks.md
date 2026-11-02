# Tasks

## 1. Durable setup and financial write boundary

- [x] 1.1 Observe expected red for persistent setup, transfer/fee, failure, replay, restart and invalid restore at the public repository boundary.
- [x] 1.2 Implement the checked local adapter and Application commands; prove atomicity, rollback, receipt recovery and relaunch, record evidence and commit the behavior on main.

- [x] 1.3 Implement first native private-account setup and scoped account detail; verify no preselected currency, durable opening/relaunch and full row activation, then commit the behavior.

## 2. Native entry and capture

- [x] 2.0 Implement exact locale-aware native amount entry; observe Russian separator red, run EN/RU ambiguity and currency precision regressions, record evidence and commit the behavior.

- [ ] 2.1 Observe UI red for first account setup and manual Add through durable Saved, failure retention and relaunch.
- [ ] 2.2 Implement account setup, manual Expense/Income/Transfer, chooser/defaults, scoped draft review and cancellation; run regression and Simulator checks and commit each behavior.
- [ ] 2.3 Observe red and implement voice, receipt/photo, file mapping/import, uncertainty/duplicate review and attachment protection; verify positive and denied/retry paths and commit each behavior.

## 3. Native transactions investigation

- [ ] 3.1 Observe red and implement results/search/filters with retained context; verify locale-aware amount and hidden search and commit the behavior.
- [ ] 3.2 Observe red and implement detail/Edit, inline classification/context/note/tags/payee, selection, split, attachments, location and grouped Trash/restore; verify correction/replay/authority and commit each behavior.

## 4. Populated roots and integrated components

- [ ] 4.1 Observe red and implement Overview with accepted accounts/cash flow and Difference card source navigation; verify exact values, incomplete/hidden states, iPhone/iPad and commit.
- [ ] 4.2 Observe red and implement Planning owner commands for budgets/funding, subscriptions/recurrence, goals and plans; verify positive, held/completed/archive, affordability and recovery and commit each behavior.
- [x] 4.2a Observe repository and native boundary red for expense-limit budget create/edit/relaunch; retain custom cycle, anchor, explicit horizon, exact period identities and rollover, use accepted same-generation Core calculations, verify save failure/stale correction/replay and hidden presentation, then commit this bounded behavior. Cash funding, goals, subscriptions and plans remain separate open work. Done (bookkeeping 2026-11-02): see evidence "Native expense-limit budgets"; `NativeBudgetDetail.swift` and `NativeCashBudgetForm.swift` exist.
- [x] 4.2b Observe public and native red, persist savings goals/shared funding targets, implement create/edit/relaunch and exact current progress; then explicit received-cash assignment with trusted authority, shortage/save failure/replay recovery and hidden presentation. Commit owner and assignment behaviors separately; broader Planning remains open. Done (bookkeeping 2026-11-02): see evidence "Native savings goal owners and progress" and "Native explicit goal cash assignment"; `NativeGoalForm.swift` and `NativeGoalDetail.swift` exist.
- [ ] 4.2c Observe public and native red, implement cash-assignment category-budget owner creation/correction, explicit period assignments, accepted expense-category selection and reviewed actual consumption/release; verify two-period attribution, unassigned pool, shortage/partial recovery, current authority/day, storage failure, replay, hidden presentation and relaunch, then commit each complete behavior separately.
- [ ] 4.2d Persist scoped typed incomplete Planning drafts and exact common-review pointers with revision comparison; verify pause/relaunch, storage failure, stale editor, receipt recovery and safe abandonment through public and native owner routes.
- [ ] 4.3 Observe red and implement Capital account/debt/investment/valuation and linked life-tool commands; verify original values, source correction and sparse history and commit each behavior.
- [ ] 4.3d Observe public and native red; implement reviewed native asset metadata correction, retain asset/quote/holding identities and original financial facts, validate shared precision, verify scoped failure/replay/discard, hidden projection and relaunch, then commit the complete behavior.
- [ ] 4.3e Reconstruct retained investment opening/trade review facts from the exact command and full trusted basis without new identities; preserve original/account/policy/selected-lot context and exact projected cost/gain; verify public recovery rejection and native rendering.
- [ ] 4.4 Observe red and implement Analytics reports, contexts, comparison inputs, statistical facts and purchase decisions; verify source navigation, unavailable inputs and retained facts and commit each behavior.

## 5. Scoped native Settings

- [ ] 5.1 Observe red and implement durable appearance/palette, entry defaults/default account, language/region, currency/rates and notification commands; verify scope and restart and commit each behavior.
- [ ] 5.2 Observe red and implement data export/backup/restore/deletion, membership, sync, connections and entitlement routes with actual positive delivery and authority/unknown recovery; verify private scope and protected data and commit each behavior.

## 6. Native analysis and processing components

- [ ] 6.1 Observe red and implement configured model readiness/profile, context/recipient consent and real analysis service status; verify cancelled and unsupported states and commit each behavior.
- [ ] 6.2 Observe red and implement conversations/evidence/apply, follow-ups, reviews, usage/limits and history; verify durable completed history and separate reviewed financial acceptance and commit each behavior.

## 7. Optional native lock and external privacy

- [ ] 7.1 Observe red and implement system authentication with fallback, retained destination/draft and immediate background cover; verify cancelled/failed unlock and actual native projection and commit.
- [ ] 7.2 Observe red and implement populated hidden/accessibility and external-surface privacy; inspect both appearances, RU, larger text and spoken values and commit.

## 8. Native system surfaces

- [ ] 8.1 Observe red and implement widgets and configuration with minimal dated protected snapshots; verify native extension rendering/freshness and host-app routes and commit each behavior.
- [ ] 8.2 Observe red and implement Siri/Shortcuts/App Intents entity selection, protected review, interruption and host write handoff; verify actual system execution and commit each behavior.
- [ ] 8.3 Observe red and implement Live Activity start/update/end with protected values and safe deep links; verify lifecycle/native surfaces and commit.

## 9. Combined acceptance

- [ ] 9.1 Run repository/analyzer/unsigned build and full dedicated iPhone/iPad Simulator gates, inspect native/mockup comparisons and independent critique; update inventory with exact completed and remaining boundaries.
