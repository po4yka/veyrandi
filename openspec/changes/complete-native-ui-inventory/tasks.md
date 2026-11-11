# Tasks

Status lines dated 2026-11-05 come from static analysis. They do not complete a task. Gap details: `mockup-gap-audit-2026-11-05.md`.

## 1. Durable setup and financial write boundary

- [x] 1.1 Observe expected red for persistent setup, transfer/fee, failure, replay, restart and invalid restore at the public repository boundary.
- [x] 1.2 Implement the checked local adapter and Application commands; prove atomicity, rollback, receipt recovery and relaunch, record evidence and commit the behavior on main.

- [x] 1.3 Implement first native private-account setup and scoped account detail; verify no preselected currency, durable opening/relaunch and full row activation, then commit the behavior.

## 2. Native entry and capture

- [x] 2.0 Implement exact locale-aware native amount entry; observe Russian separator red, run EN/RU ambiguity and currency precision regressions, record evidence and commit the behavior.

- [x] 2.1 Observe UI red for first account setup and manual Add through durable Saved, failure retention and relaunch.
  Done 2026-11-08: earlier reds and the new failed-save recovery test; see evidence.
- [x] 2.2 Implement account setup, manual Expense/Income/Transfer, chooser/defaults, scoped draft review and cancellation; run regression and Simulator checks and commit each behavior.
  Done 2026-11-08: the parts map to earlier evidence and 2.4, and the Entry and setup UI regression passes on current main; see evidence.
- [x] 2.3 Observe red and implement voice, receipt/photo, file mapping/import, uncertainty/duplicate review and attachment protection; verify positive and denied/retry paths and commit each behavior.
  Status 2026-11-08: done. Capture runs ("Task 2.3 native capture runs") and the Repeat column of Import a bank file with its Simulator run ("Task 2.3 Repeat column of Import a bank file"). Physical-device checks of the microphone, speech model and document camera are recorded as device-only and not run.
- [x] 2.4 Observe red and implement foreign-currency expense and income, planned payment and refund types, Record payment, Save as template and the Undo notice; verify exact values, failure retention and relaunch and commit each behavior.
  Status 2026-11-07: Done, with the planned payment type and plan-page Record payment. Limits are in `evidence.md`. Undo covers Trash and metadata edits, not full Edit-form saves.

## 3. Native transactions investigation

- [x] 3.1 Observe red and implement results/search/filters with retained context; verify locale-aware amount and hidden search and commit the behavior.
  Status 2026-11-06: Tag, Payee, Amount, State and Day filters with tokens, day groups, summary, Drafts block, plan rows and recent searches have package and Simulator evidence. Remaining gaps are in `evidence.md` ("Transactions filters and day groups").
- [x] 3.2 Observe red and implement detail/Edit, inline classification/context/note/tags/payee, selection, split, attachments, location and grouped Trash/restore; verify correction/replay/authority and commit each behavior.
  Status 2026-11-06: split, in-place category and tags, row swipe and menu, batch Edit, linked refund, the deposit sheet and record location have package and Simulator evidence. Open: the gaps listed in `evidence.md` ("Native record page actions" and "Record location and task 3.2 status"). The entry form Location row and Use current place landed with 4.4b, so the location part of this task is closed. Status 2026-11-08: split part notes, Split and Refund while hidden, and the Russian, largest text and iPad checks of the record screens are done; see "Split part notes, hidden Split and Refund, and record screen checks". Open: the Transfer to account part (owner decision), a refund of a foreign purchase, the split refund category default, shared records at runtime, and the largest text income test. Later 2026-11-08: the income test passes (the defect was in the test) and the Category row wraps at the largest text; see "Record screen largest text follow-up". Still open: the Transfer to account part, a refund of a foreign purchase, the split refund category default, and shared records at runtime. Later 2026-11-08: the owner decided the three rules, and the foreign refund, the split refund shares and the transfer part are built; see "Owner record rules: foreign refund, split refund shares, transfer part". Still open: shared records at runtime, which depend on real 5.2c sharing on two iCloud accounts. Status 2026-11-11: done. Shared record trash, restore and note edits pass against the share test double behind the Application boundary; see "Task 3.2 shared records and the Overview and entry gaps". A live check on two iCloud accounts stays with 5.2c.

## 4. Populated roots and integrated components

- [x] 4.1 Observe red and implement Overview with accepted accounts/cash flow and Difference card source navigation; verify exact values, incomplete/hidden states, iPhone/iPad and commit.
  Done 2026-11-08: the native incomplete Difference, hidden state, iPhone and iPad are observed; 4.5 closed the block columns. See evidence.
- [x] 4.2 Observe red and implement Planning owner commands for budgets/funding, subscriptions/recurrence, goals and plans; verify positive, held/completed/archive, affordability and recovery and commit each behavior.
  Status 2026-11-08: every part maps to evidence in 4.2a to 4.2h; plan, subscription and repeating-payment lifecycle UI tests added; see evidence "Planning owner commands rollup (task 4.2)".
  Status 2026-11-05 (static): budgets, goals and subscriptions exist. See 4.2e to 4.2h for the remaining work.
- [x] 4.2a Observe repository and native boundary red for expense-limit budget create/edit/relaunch; retain custom cycle, anchor, explicit horizon, exact period identities and rollover, use accepted same-generation Core calculations, verify save failure/stale correction/replay and hidden presentation, then commit this bounded behavior. Cash funding, goals, subscriptions and plans remain separate open work. Done (bookkeeping 2026-11-02): see evidence "Native expense-limit budgets"; `NativeBudgetDetail.swift` and `NativeCashBudgetForm.swift` exist.
- [x] 4.2b Observe public and native red, persist savings goals/shared funding targets, implement create/edit/relaunch and exact current progress; then explicit received-cash assignment with trusted authority, shortage/save failure/replay recovery and hidden presentation. Commit owner and assignment behaviors separately; broader Planning remains open. Done (bookkeeping 2026-11-02): see evidence "Native savings goal owners and progress" and "Native explicit goal cash assignment"; `NativeGoalForm.swift` and `NativeGoalDetail.swift` exist.
- [x] 4.2c Observe public and native red, implement cash-assignment category-budget owner creation/correction, explicit period assignments, accepted expense-category selection and reviewed actual consumption/release; verify two-period attribution, unassigned pool, shortage/partial recovery, current authority/day, storage failure, replay, hidden presentation and relaunch, then commit each complete behavior separately.
  Status 2026-11-08: two-period attribution, recovery, failed save and hidden amounts confirmed; see evidence task 4.2c, end.
- [x] 4.2d Persist scoped typed incomplete Planning drafts and exact common-review pointers with revision comparison; verify pause/relaunch, storage failure, stale editor, receipt recovery and safe abandonment through public and native owner routes.
  Status 2026-11-08: denied and stale draft writes, abandonment and recovery confirmed; see evidence task 4.2d, end.
- [x] 4.2e Observe red, persist occurrences and repeating payments, and implement Approve, Skip, Postpone, Record early and record links; verify recovery and relaunch and commit each behavior. Done 2026-11-06: see evidence; native Link, Pause, End and failed-save flows are package-level only.
- [x] 4.2f Observe red and connect the Core plan model to Application, Persistence and UI: components, stages, deposits, funding, lifecycle, scenarios and option comparison; verify exact values and relaunch and commit each behavior.
- [x] 4.2g Observe red and implement budget target rules, reserves, funding proposals and reassignment through Application; verify review, shortage and replay and commit each behavior.
- [x] 4.2h Observe red and implement the calendar Planned view, forecast and Planning agenda from persisted occurrences; verify week start, hidden state and source routes and commit each behavior. Done 2026-11-06: see evidence; category marks, the share strip and the transition remain open.
- [x] 4.2i Observe red and implement the open Planning and calendar rows of the mockup gap audit (rows 9 and 16 to 36): estimate sheet, purchase form details, Duplicate and plan templates, the Planning lead with the pace chart and the planned-aware even-pace line, the cash pool breakdown, Use for plan funding, the Planning entry points, the subscription list, page, cancel flow, Undo, Delete permanently, Price varies, Fixed term and Apply from, Could save actions, the review count, By type columns, the one-cycle budget, typed envelope categories, and the Trips and events block; verify each behavior with focused checks. Done 2026-11-11: see evidence; rows 9 and 35 were already on main.
- [x] 4.3 Observe red and implement Capital account/debt/investment/valuation and linked life-tool commands; verify original values, source correction and sparse history and commit each behavior.
  Status 2026-11-08 (later): done with evidence: the debt row text, corporate action reversal, noncash valuation correction, the holding linked account and net worth choice, price history and the selected price, the full valuation basis page, and the RU largest-text audits on iPhone. Done 2026-11-08 after the owner decisions: noncash archive and the capital growth scenario. Done 2026-11-08 after the last owner decisions: manual price freshness, holding and goal images, retained Capital snapshots (month end and on request), and the two iPad findings (pushed currency list, page-sized forms). Follow-up outside 4.3: RU, largest text and iPad checks of the growth, image and snapshot screens.
- [x] 4.3d Observe public and native red; implement reviewed native asset metadata correction, retain asset/quote/holding identities and original financial facts, validate shared precision, verify scoped failure/replay/discard, hidden projection and relaunch, then commit the complete behavior.
  Done 2026-11-07: native fault, retained common review, discard, hidden, RU, largest text and iPad are observed; see evidence.
- [x] 4.3e Reconstruct retained investment opening/trade review facts from the exact command and full trusted basis without new identities; preserve original/account/policy/selected-lot context and exact projected cost/gain; verify public recovery rejection and native rendering.
  Done 2026-11-08: native trade and metadata common recovery, hidden, VoiceOver labels, RU and larger text are observed; see evidence.
- [x] 4.3f Observe red and implement interest-bearing debt, payoff plans, waiver, dated fee and terms, and settlement reversal; verify exact schedules and relaunch and commit each behavior.
  Status 2026-11-05: the Capital debt row text (next payment and payments left) stays open because `CapitalRoot.swift` has another owner. `NativeDebtPaymentTimeline` supplies its values.
- [x] 4.3g Observe red and implement noncash liabilities and valuations, portfolio review, stock split and distribution, and the Capital root lead; verify original values and recovery and commit each behavior.
- [x] 4.3h Observe red and connect jobs and shifts, habits, and owned items and warranties to Application, Persistence and UI; verify corrections and relaunch and commit each behavior.
- [x] 4.4 Observe red and implement Analytics reports, contexts, comparison inputs, statistical facts and purchase decisions; verify source navigation, unavailable inputs and retained facts and commit each behavior.
  Status 2026-11-05 (static): the Analytics root has a header, cash flow panel and story rows. Purchase decisions exist and persist, with one entry from Planning. See 4.4a and 4.4b.
  Status 2026-11-08: 4.4a, 4.4b and 4.4c are done with evidence. This rollup stays open: comparison inputs, statistical facts and retained facts have no implementation, because they wait until the owner approves a statistical series (`docs/product-decisions.md`, Personal facts entry).
  Status 2026-11-11: the owner chose the sources (Geostat, Eurostat, Rosstat, each opt-in). Settings › Privacy › Personal facts has Sources, Income comparison and Saved facts; Rosstat has no readable channel and cannot be turned on. The open Analytics and purchase rows of the gap audit are implemented, with the gaps in evidence "Task 4.4 rollup".
- [x] 4.4a Observe red and implement the Analytics lead and report routes, week over week, insights and purchase review entries; verify source navigation, hidden state and iPhone/iPad and commit each behavior.
  Status 2026-11-06: the lead, the Cash flow and Categories reports, filter chips, week over week, Compare periods, Subscriptions a year and the purchase entries are in. Open: the Personal facts row (no destination before 4.4) and New marks on insights (no saved opened state).
  Status 2026-11-08: each unopened insight carries a New mark until its page opens; the opened state is kept per space and survives a restart (evidence). The owner placed the Personal facts row only in Settings › Privacy (2026-11-08), and the hub is built in first release. Open: no statistical series is approved, and the hub depends on one (owner question in evidence).
  Status 2026-11-08 (done): the owner chose a small hub. Settings › Privacy opens Personal facts with only Earning and saving equivalents; Analytics has no row. The comparison parts wait until the owner approves a statistical series (`docs/product-decisions.md`). iPad Analytics root tests pass 6 of 6 (evidence).
- [x] 4.4b Observe red and implement the Places report with location entry through MapKit and when-in-use location; verify denied access, privacy and places that are not on the map and commit each behavior.
- [x] 4.4c Observe red and connect purchase decisions to plans, record detail, the Add chooser and pay-in-parts saving; verify plan and forecast effects and commit each behavior.
- [x] 4.5 Observe red and implement the iPad list and detail panes, keyboard commands, readable columns and block columns; verify resizable windows, hidden state and larger text and commit each behavior.
- [x] 4.6 Observe red and implement the accepted card system beyond Overview, entity marks, category glyphs, calendar tiles and restrained stickers; compare with `DESIGN.md`, inspect both appearances, RU and larger text and commit each behavior.
  Status 2026-11-08: the month sheet opens from the week strip with a zoom, Reduce Motion keeps the default sheet; snapshot baselines are recorded and compared on the registered profile `xcode27.1-ios27.0`. Subscription categories are done (owner decision 2026-11-08; evidence "Subscription category (task 4.6)"). Merchant logos: none in the first release (owner decision 2026-11-08). The subscription category mark and Details row are inspected in Russian, dark and the largest text size (2026-11-09); all parts have evidence, see "Task 4.6 rollup and merchant logos".

## 5. Scoped native Settings

- [x] 5.1 Observe red and implement durable appearance/palette, entry defaults/default account, language/region, currency/rates and notification commands; verify scope and restart and commit each behavior.
  Status 2026-11-08: lock timing, week start, and reminder kinds and timing exist. Restart and scope across two real spaces are observed natively (evidence). Open: the exchange-rate source waits for an owner decision, so this task stays open.
  Status 2026-11-09: the exchange-rate source is built by the owner decision (opt-in central banks, with a disclosure and the ECB attribution); see evidence "Opt-in central-bank rate feeds". Open release item, not blocking: each feed needs a rights check before release.
- [x] 5.2 Observe red and implement data export/backup/restore/deletion, membership, sync, connections and entitlement routes with actual positive delivery and authority/unknown recovery; verify private scope and protected data and commit each behavior.
  Status 2026-11-11: the open rows of the Settings, connections and services audit section are built and tested (evidence "Settings, sync, backup and connections rows (tasks 5.2 and 5.2c, 2026-11-11)"). Read connections and provider actions stay deferred by the owner decision of 2026-11-11.
  Status 2026-11-08: each part maps to evidence (see "Data, membership, sync, connections and access rollup (task 5.2)"). Open: connections are deferred for the first release, and real CloudKit sharing (5.2c) is not observed.
  Status 2026-11-05 (static): export, backup, restore, local deletion and iCloud sync exist. Membership, connections and entitlements have no reachable route. See 5.2a and 5.2b.
- [x] 5.2a Owner decision 2026-11-05: encrypted backups include attachment content. Observe red and include the content, restore it to the same restored records in the new private space, refuse tampered or partial data, and state the actual contents in export and restore reviews; verify restore without silent loss and commit.
- [x] 5.2c Observe red and implement members, roles, invitation, revocation, join and leave through a CloudKit share behind an Application boundary, with enforced Viewer read-only and access-changed states; observe real CloudKit sharing on two accounts and commit.
  Status 2026-11-05: application boundary, adapter, Members screens and tests landed. Real CloudKit sharing is not observed, so this task stays open. Status 2026-11-08: a Viewer sees no change controls, and the access-changed states are tested with a local fake share on iPhone and iPad; see "Enforced Viewer read-only and access-changed states". Open: real CloudKit sharing on two accounts.
  Status 2026-11-11: by the owner decision of 2026-11-11, the CloudKit share behind the Application boundary is checked against a test double, and the author of a shared record is shown. Open release item, not blocking: the live check with two iCloud accounts before release.
- [x] 5.2b Observe red and make space deletion reach iCloud and other devices with per-copy outcomes, or state the exact limit before confirmation; verify unknown results and commit.
- [x] 5.2d Observe red and implement StoreKit 2 purchase, restore, verification, expiry, grace, refund and family states behind an Application boundary, with a reachable Purchases and access page; verify with local StoreKit tests, gate no capability until the owner decides products, and commit.

## 6. Native analysis and processing components

- [x] 6.1 Observe red and implement configured model readiness/profile, context/recipient consent and real analysis service status; verify cancelled and unsupported states and commit each behavior.
  Status 2026-11-05: done for Ask AI; see evidence "Task 6.1". Limits: AI-assisted entry does not check the model list, and providers report no workspace.
- [x] 6.2 Observe red and implement conversations/evidence/apply, follow-ups, reviews, usage/limits and history; verify durable completed history and separate reviewed financial acceptance and commit each behavior.
  Status 2026-11-06: conversations, evidence chips, follow-up threads, reviewed Apply and history are done; see evidence "Ask AI free conversation". Open: periodic reviews, the usage and limits page, and proposal types other than category. The task stays open for these.
  Status 2026-11-08: owner decisions recorded (`docs/product-decisions.md`). Tag and account proposals, manual periodic reviews, the monthly spending limit and per-run usage are done; see evidence "Ask AI proposals, periodic reviews and the monthly limit". Still open: run delete, export and Trash in history, the microphone in the composer, the Data scope of spaces and domains, entry from cards, streaming, and the receipt lookup for an unknown charge.
  Status 2026-11-08 (later): history delete, Trash and export, the voice question, card entry and the OpenRouter lost-charge lookup are done (owner decisions recorded; evidence "Ask AI history Trash, voice question, card entry and lost charge"). Still open: the Data scope of spaces, currencies and domains, and streaming answers.
  Status 2026-11-09: the Data scope (open space only, by owner decision; Records always on; Budgets, Subscriptions and Planned payments) and streaming answers are done; see evidence "Ask AI Data scope and streaming answers". Every part of 6.2 has evidence.

## 7. Optional native lock and external privacy

- [x] 7.1 Observe red and implement system authentication with fallback, retained destination/draft and immediate background cover; verify cancelled/failed unlock and actual native projection and commit.
  Status 2026-11-07: done; see evidence "Task 7.1". Limits: the system passcode entry and a `failed` reply from the system were not observed on the Simulator.
- [x] 7.2 Observe red and implement populated hidden/accessibility and external-surface privacy; inspect both appearances, RU, larger text and spoken values and commit.
  Status 2026-11-05 (static): hidden mode and external projections exist. This audit did not check rendered or spoken output.

## 8. Native system surfaces

- [x] 8.1 Observe red and implement widgets and configuration with minimal dated protected snapshots; verify native extension rendering/freshness and host-app routes and commit each behavior.
  Status 2026-11-05: App Intent configuration, the palette, large budget envelopes, and period links are implemented, and native rendering and freshness are observed. Even pace waits for an owner decision, so this task stays open. On 2026-11-08 the Upcoming link opens the Planning agenda, and a native link to another real space (a restored backup) was observed (evidence). The native Live Activity palette was observed on 2026-11-07 (task 8.3 evidence).
  Status 2026-11-09: even pace is built by the owner decision (planned-aware line): the Core calculation, the widget tick, the pace status and the Even pace line, natively rendered; see evidence "Budget even pace on widgets". Every part of 8.1 has evidence. Limit: the medium status fix in whole units is not observed natively.
- [x] 8.2 Observe red and implement Siri/Shortcuts/App Intents entity selection, protected review, interruption and host write handoff; verify actual system execution and commit each behavior.
  Status 2026-11-08: a Record request now survives the end of the app until its draft is saved, and the App Shortcut phrases have Russian text; see "Task 8.2 Simulator parts". Open: system execution through AppIntentsTesting needs the iOS 27.2 Simulator runtime; Siri speech and device authentication need a physical device; no parameterSummary.
  Status 2026-11-11: the record actions have a parameter summary, and "When is <payment> due" is a new App Shortcut; see evidence "System surfaces, visuals and iPad rows, and task 8.2". Still open: system execution through Shortcuts in the Simulator (the iOS 27.0 runtime has no Shortcuts app; AppIntentsTesting needs the iOS 27.2 runtime). Open release item by the owner decision of 2026-11-11: real Siri on a physical device before release.
  Done 2026-11-11: Shortcuts in the iOS 27.0 Simulator ran a read-only action, the entity selection, a cancel,
  and the record handoff to the review form; a missing amount now asks again. See evidence "Task 8.2 Shortcuts
  system execution". Real Siri on a physical device stays an open release item.
- [x] 8.3 Observe red and implement Live Activity start/update/end with protected values and safe deep links; verify lifecycle/native surfaces and commit.
  Status 2026-11-07: done; see evidence "Trip Live Activity on the native system surfaces". The Lock Screen banner now opens its trip. Limits: a passcode Lock Screen and the expanded Dynamic Island were not observed.

## 9. Combined acceptance

- [ ] 9.1 Run repository/analyzer/unsigned build and full dedicated iPhone/iPad Simulator gates, inspect native/mockup comparisons and independent critique; update inventory with exact completed and remaining boundaries.
  Status 2026-11-10: open. Gate results, fixed defects, open failures and blocked tasks are in evidence "Task 9.1 final gates". It waits for 3.2, 4.4, 5.2, 5.2c and 8.2 (owner resources), a complete analyzer and iPhone UI lane, and the two open UI test failures.
