# Evidence

Native work is in progress. No mockup, fixture, plan or refused route proves completed native delivery. Unchecked tasks remain open.

## Exact native amount entry

`build-gate -- mise exec -- swift test --jobs 4 --filter LocalizedMoneyInputTests`: expected runtime red in `amount-red-graph.log` (`Russian decimal separator is exact`, `.invalidValue("decimal")`). The earlier `amount-red.log` linker failure occurred while the dependency graph changed and is not TDD red evidence.

The same public parser now accepts exact EN/RU forms and checked locale grouping. It rejects ambiguous separators, malformed groups, empty/partial input, scientific notation, non-ASCII digits and excessive currency fraction digits. It never uses binary floating point or a lenient system numeric parser. `amount-green-complete.log`: exit 0, four Swift Testing methods, including eight accepted and fourteen rejected table cases plus currency-specific precision checks. The first green attempt was blocked by a concurrent unfinished Persistence mapping; that compilation error is not green evidence.

## First native setup baseline

Dedicated Simulator created for this chat: iPhone 17, iOS 27.0, `35497D69-484F-4D01-8E3F-C74D9218214E`. The original app compiled and launched. `NativeSetupTests/testFirstLaunchRequiresCurrencyAndAccountBeforeDashboard` failed because `native.setup.currency` did not exist (24.292 seconds, xcodebuild exit 65); `setup-red.log` and `setup-red.xcresult` retain the observed runtime red. The test uses an isolated fresh-store UUID; it does not erase personal or unrelated stores. Native setup implementation and its save/relaunch checks are still in progress.

## Platform and privacy references

SwiftData local `ModelConfiguration` URL, `allowsSave`, `.none` CloudKit and explicit save/transaction contracts were retrieved from Apple documentation through Context7. Local UserDefaults use is restricted to app-owned identity and preferences. Its privacy declaration follows [Apple required-reason documentation](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons). Live iCloud and financial provider configuration was requested from the user; those dependent routes are not yet enabled or accepted.

## Durable local ledger acceptance

The public repository first failed at runtime with `LedgerPersistenceError.unavailable` after a successful build (`a/repository-red.log`). The adapter now stores one typed validated current-format ledger snapshot, including command receipts, revisions and grouped Trash. Every call uses an isolated non-autosaving SwiftData context; local CloudKit synchronization is explicitly disabled.

Real SDK checks cover source EUR 500 minus EUR 100 transfer and EUR 2 fee = EUR 398, destination EUR 100 plus EUR 100 = EUR 200, expense EUR 2; reopening and original-operation replay; real read-only `ModelContext.save()` failure (Cocoa 513); rollback after mutation; lost acknowledgement; stale revisions and changed payload; invalid/scoped archive inputs; full 38-digit exact values and grouped recovery.

A two-instance test confirmed a lost-update race: both actors accepted the same reviewed generation and one event was overwritten (`a-entry/concurrency-red.log`). A per-store synchronous `Synchronization.Mutex` critical section now covers fresh read, original receipt lookup, generation comparison, Core application and explicit save. The unchanged test passes with one acceptance, one conflict, one retained event and successful original replay. This proves same-process serialization; the host app remains the sole financial writer across processes.

`build-gate -- mise exec -- swift test --jobs 4 --filter NativeLedger` ran in an isolated source snapshot containing only the intended foundation change. `foundation-isolated-green.log`: exit 0, 11 tests across five suites. Its Xcode graph was generated from its manifest; the native unit lane includes the new Persistence test target. This validation does not claim any later UI, sharing, capture or live-service behavior.

## Durable manual command and raw draft boundary

Application preparation first failed after compilation (`a-entry/preparation-red.log`); raw draft reopen separately failed at runtime (`a-entry/draft-red.log`). Typed command preparation now supports Expense, Income and Transfer with a separately retained fee, original currencies and dated conversion evidence. A correction retains its original event identity, recorded/bank dates and supported source annotations. The classified-fee correction regression failed with Core category applicability (`a-entry/edit-fee-red.log`) and passed after matching the original fee component instead of retargeting it to the principal.

The independent SwiftData draft store preserves incomplete raw text, original input locale, operation identities, scoped original units and the reviewed command across reopen. It validates reconstruction before save, uses explicit rollback, and retains the prior draft after actual read-only SDK save/remove failures (Cocoa 513). These are local adapter tests, not live shared delivery or capture evidence. Native defaults, capture, extended record tools and full UI acceptance remain open.

`build-gate -- mise exec -- swift test --jobs 4 --filter NativeEntry` ran in an isolated source snapshot containing only this command and draft change (`draft-isolated-green.log`): exit 0, 11 methods across three suites. No later native composition, defaults or lock code was included.

## Native first account and scoped account detail

The original first-run app failed because currency selection did not exist (`setup-red.log`). Native setup now requires an explicit supported currency, account name, original opening amount and balance date. A command keeps its identity, reviewed generation and save instant for retry. The dashboard changes only after durable acceptance; startup/save/conflict/unknown states retain entered values and offer original receipt lookup.

The accepted account reopen test confirmed a visible row whose center did not activate navigation (`b/lock-ocr-red.xcresult`). The plain row label contained an empty spacer; its full-width rectangular content shape now includes that visible row center. The unchanged `NativeSetupTests/testAcceptedOpeningSurvivesRelaunchAndOpensScopedDetail` passed in the valid nine-method run: a fresh EUR 1,000 opening survives relaunch, the current scoped row opens detail and the opening balance remains available. `b/native-nine-green.xcresult`: terminal 0, Passed, nine methods, no failed/skipped methods or runtime warnings. This one method proves setup/account navigation; the other eight methods are later entry, lock and transaction evidence.

An isolated setup source snapshot excludes the later Add, Transactions and lock implementation. `build-gate -- mise exec -- xcodebuild -jobs 4 -project Veyrandi.xcodeproj -scheme Veyrandi -configuration Debug -destination 'generic/platform=iOS Simulator' -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile -derivedDataPath ../setup-DerivedData CODE_SIGNING_ALLOWED=NO build-for-testing`: terminal 0, TEST BUILD SUCCEEDED (`setup-isolated-build.log`). The manifest generated its project. Private local configuration uses a separate explicitly named synthetic store for UI tests and preserves other stores.

## Durable scoped entry preferences

A public disk-reopen test first returned chooser/unassigned and revision zero instead of the saved Amount-first/scoped unit and revision one (`a-defaults/store-red.log`). The dedicated local SwiftData preference store now validates its current-format typed value, compares the expected and stored revisions, saves under the per-file gate, and rolls back actual failed saves. `a-defaults/store-first-green.log`: terminal 0, eight methods in two suites, including a real read-only failure (Cocoa 513), stale snapshots, two-instance serialization, archived/unassigned selection, no inferred account or currency, and preservation of other-space choices.

An isolated source snapshot ran `build-gate -- mise exec -- swift test --jobs 4 --filter NativeEntry` (`defaults-isolated-green.log`): terminal 0, 22 methods across six suites. Eight methods cover this preference contract; the remaining draft/repeat methods are separate later behavior evidence. The native Settings and mode/default-entry routes remain in progress, not accepted by these adapter tests.

## Reviewed recent-operation inputs

Recent accepted simple entries now produce distinct reviewed repeat inputs with new operation/event identities and today’s date. Repeats retain original currencies, fee payee/category, note, exclusion and place context; they create no financial effect before acceptance. Complex multi-fee or multi-split sources require detailed review and cannot be silently reduced by the simple form. The public complex-source regression failed with six issues and passed after representability checks. `build-gate -- mise exec -- swift test --jobs 4 --filter NativeEntry` in the isolated repeat source snapshot (`repeat-isolated-green.log`): exit 0, 13 methods in three suites. Native repeat presentation remains in progress.

## Reviewed grouped record removal and restore commands

The public transfer-removal test first failed at runtime (`record-actions-red.log`). The independent restore test failed at runtime after compilation (`record-restore-red.log`). Reviewed commands now validate scoped unique current records, retain all source revisions and one operation identity, and use Core grouped Trash/restore rules. Native presentation is separate unfinished work. `build-gate -- mise exec -- swift test --jobs 4 --filter NativeRecordActionTests` in the isolated snapshot passed removal first; the combined `NativeRecordActionTests|NativeInterfaceShellTests` run (`record-interface-shell-green.log`) passed all four record methods, including transfer/fee restoration, exact replay, foreign/empty/duplicate/missing selection and stale correction rejection. Exact owned SwiftLint passed. The earlier shared-tree green attempt failed to compile while another agent was extending exhaustive planning mappings; it provides no acceptance evidence.

## Durable native appearance and palette

Appearance and palette choices use a separate checked SwiftData preference store. CAS/save failures retain the last accepted choice; native commands are disabled until loading succeeds. Five focused store/session methods passed (`b/appearance-combined-green.log`, handoff exact commands in `b/appearance-handoff.md`). The valid `appearance-lock-green-entry-settings-red.xcresult` includes the positive Appearance method (54.335s); its aggregate remained Failed because three other selected methods failed. Parent inspected the actual Copper dark and Harbor dark-ink captures. Lock integration is a later behavior, not acceptance credited to this commit.

The bounded source snapshot excludes Interface, native Entry and Lock. Its manifest-generated unsigned Simulator `build-for-testing` passed (`appearance-isolated-build-2.log`, terminal0, TEST BUILD SUCCEEDED). The first isolated build omitted an owned wire file and failed compilation; it provides no behavioral-red evidence. Exact owned SwiftLint and three canonical color-asset parity tests passed. All five palette pairs use existing design-index values; larger text, iPad, full visual comparison and corrected legacy Add-ink UI checks remain open.

## Additional native accounts

The accepted account list now opens an explicit-currency additional-account sheet. Cancel preserves the ledger; save invokes dismissal only after durable acceptance. While save or original-outcome lookup is unresolved, fields, Back and dismissal cannot change the reviewed command. The missing account command failed in `additional-account-red-test.log`; `NativeAdditionalAccountTests/testSecondAccountIsCreatedAndRetainedWithoutReplacingTheFirst` then reported Passed36.743s in `b/account-entry-green-interface-red-test.log`. That run’s aggregate result remained incomplete after a stalled finalizer and is not credited as combined acceptance. The earlier first-account reopen remains covered separately.

The isolated bounded account source, excluding later Entry/Transactions/Lock/Interface changes, completed its manifest-generated unsigned Simulator build-for-testing (`account-isolated-build.log`, terminal0, TEST BUILD SUCCEEDED). Further combined native and iPad checks remain required.

## Trusted local calculation identity and accepted generation

The read API now returns Core FinancialEngineRead. Commit returns LedgerCommitAcceptance with the financial application and matching trusted read from one persisted snapshot; presentation does not invent or advance a calculation basis. The private adapter retains a store identity and a separately configured LocalIdentity, rejects another owner, and rejects headerless financial payload without changing its bytes or assigning ownership. The required read/commit contracts and all callers changed directly; no compatibility aliases or migration decoder were added. The app uses Veyrandi/local-ledger.sqlite for fresh development storage and preserves Veyrandi/ledger.sqlite.

Public identity tests first failed after compilation with five issues (`a-defaults/identity-red.log`). Four final identity methods passed, including real headerless-payload retention. The isolated header snapshot excludes Budget, new Entry UI, Lock and Interface. `build-gate -- mise exec -- swift test --jobs 4 --filter NativeLedger|NativeEntry` (`header-isolated-green.log`): terminal0,41methods13suites, including actual read-only rollback, two-instance CAS, original receipt/replay and UI accepted-snapshot failure boundaries. Manifest-generated unsigned Simulator build-for-testing passed (`header-isolated-build.log`, terminal0, TEST BUILD SUCCEEDED). This is a private local read assertion and grants no provider execution authority.

## Native first-create and correction journey

Manual Expense, Income and Transfer now use exact original-locale input, explicit scoped account choices, retained raw drafts and reviewed durable commands. Entry mode/default-account choices publish only accepted preferences. Rapid input first retained12. after12.50; synchronous publication and serialized/coalesced draft writes fixed that actual runtime loss. Pause/save flush the latest input, discard cannot resurrect an older queued draft, and unsupported complex edits cannot drop original parts. The native footer now stays above the keyboard; its identifier belongs to the footer instead of the form ancestor.

Transactions now show accepted results with intersecting typed filters, localized original-value search, scoped detail and correction; result context remains after Back. Hidden projections suppress original notes/direction and prefilled amounts; only active newly typed input is visible, blur masks without clearing input. This bounded journey excludes native grouped Trash, split, attachments, location, extended classification and shared-space operations.

The isolated records source snapshot passed `build-gate -- mise exec -- swift test --jobs 4 --filter NativeEntry|NativeTransaction` (`records-isolated-green.log`): terminal0,44methods10suites. Exact owned strict SwiftLint passed, and its manifest-generated unsigned Simulator build-for-testing passed (`records-isolated-build.log`, terminal0,TEST BUILD SUCCEEDED). Native observed methods: Expense31.266s and search/detail/Edit with actual Select All52.524s in the valid2passed/6failed `interface-entry-green-record-privacy-red-3.xcresult`; modes/defaults66.680s/40.169s in the earlier incomplete aggregate are bounded individual evidence only. The current native log reports Transfer60.367s, hidden Edit54.489s and Repeat51.208s passed; its final aggregate and full iPad/appearance acceptance remain pending. No compiler error or missing precondition was credited as behavioral red.

## Native reviewed grouped Trash and restore

Scoped record detail now opens a removal review; Transactions opens grouped Trash with original records and a separate restore review. Both retain one command, generation and acceptance time for original retry. Cancel/swipe is blocked only while this review submits or its own outcome is unknown. An independent source review found that shared Session errors initially locked a new unsubmitted review; per-review submission/failure ownership fixed that confirmed defect. No optimistic effect or provider execution authority is introduced.

The native missing Trash command failed after a real saved Expense (`footer-context-green-budget-currency-record-privacy-red-test.log`, NativeRecordRecoveryTests16,43.325s). The first confirmation selector matched both underlying detail and review labels; the test now selects the owned review identifier. `NativeRecordRecoveryTests/testReviewedTrashAndRestoreSurviveRelaunch` reported Passed63.389s (`native-budget-rate-trash-green-2-test.log`): remove, reopen grouped Trash, explicitly confirm restore, reopen one restored record. Its aggregate result is still finalizing and provides no combined acceptance credit. Existing public command tests cover all transfer sides/fee, replay, scope and stale source. The bounded isolated native recovery source passed exact owned strict SwiftLint and manifest-generated unsigned Simulator build-for-testing (`recovery-ui-isolated-build.log`, terminal0,TEST BUILD SUCCEEDED). Selection, attachments, location and extended source correction remain separate open native behavior.

## Native interface language and region

- Durable person preferences use typed language/region values and a checked compare-and-swap store. Display locale preserves calendar and time zone; draft parsing retains its original locale.
- Public red and green were observed in `b/interface-red.log` and `b/interface-green-2.log`. The isolated final `build-gate -- mise exec -- swift test --jobs 4 --filter NativeInterface` passed 10 methods in 4 suites, including scoped shell retention.
- The native Russian-language, Russia-region and retained paused-English-draft journey passed individually in `native-budget-currency-record-privacy-green-test.log` (75.860 seconds). That combined run did not finalize; no aggregate pass is claimed.
- `build-gate -- xcodebuild ... CODE_SIGNING_ALLOWED=NO build` in the isolated interface snapshot succeeded for the unsigned Simulator SDK. Settings uses stable language/region anchors after localization reflow.
- Full Settings, full iPad acceptance and the full inventory remain open.

## Native reporting currency and manual rate facts

- Runtime public red was observed for absent retained currency facts and session saving (`b/currency-store-red.log`, `b/currency-session-red.log`). The isolated final `build-gate -- mise exec -- swift test --jobs 4 --filter NativeCurrency` passed 8 methods in 2 suites.
- Real SwiftData storage retains explicit reporting choice, provenance, dated manual rates, corrections and immutable history; failed writes, duplicate replay and stale compare-and-swap are covered. First private-account setup explicitly chooses its account and reporting currency. Original ledger money remains unchanged.
- The native save/relaunch journey passed in `b/native-budget-rate-green-4.xcresult`: one Currency method passed in 63.968 seconds, while the separate Budget method failed. Parent inspected both the empty rate editor and accepted USD/1 EUR=1.25 USD render; no normal-size clipping was observed.
- The rate editor is presented by the stable Settings container, outside the lazy Form section. Its earlier unexpected dismissal was reproduced and corrected without changing the acceptance assertions.
- The isolated unsigned arm64 Simulator SDK build succeeded. Full Settings, automatic rate providers and full native inventory acceptance remain open.

## Native expense-limit budgets

- Public Core, repository, preparation and outcome ownership reds were observed before implementation. Final isolated `build-gate -- mise exec -- swift test --jobs 4 --filter "NativeBudget|BudgetPlanCommandTests|NativeEntrySessionTests"` passed 24 methods in 6 suites; the unsigned arm64 Simulator SDK build succeeded.
- Real accepted storage retains custom daily/weekly/monthly/yearly cycles, original anchor, explicit horizon, stable generated period identities, none/positive-only/signed rollover and optional cap. Core calculates accepted spending/carry/remaining; save failure, stale edit, immutable receipt replay and own unknown-outcome retention are covered.
- The native create EUR150, two-week signed-rollover, correct EUR200 and relaunch method passed in 91.664 seconds in `b/native-budget-report-goal-analysis-lock-green.xcresult`. Parent inspected the retained schedule and EUR200 detail screenshot. That combined run had 10 passed and 2 failed methods; no aggregate green is claimed. Its five invalid-frame runtime warnings remain under investigation.
- A real keyboard/focus defect was reproduced: Name retained focus after currency selection, and the pinned Save area could overlap the Stepper. Currency selection now releases the owned focus; keyboard Done preserves exact input. The test confirms keyboard absence, decimal entry, disjoint Increment/Save frames and retained two-week schedule.
- The unreleased format uses a fresh development `financial-ledger.sqlite`; older local files are preserved. No migration or legacy decoder is added.
- Cash budgets, category funding, broader Planning, iPad/RU/larger-text render comparison and full inventory acceptance remain open.

## Native savings goal owners and progress

- Public owner, preparation, progress and owned-outcome runtime reds were observed before their implementations (`a-defaults/goal-owner-*`, `goal-analysis-red.log`, `goal-own-outcome-red.log`). Final isolated Goal/Budget/entry regression lane passed 31 methods in 10 suites; the isolated unsigned arm64 Simulator SDK build succeeded.
- The native EUR300 target, correct EUR400, exact identity/relaunch and unchanged EUR500 account journey passed in 72.065 seconds in `b/native-budget-report-goal-analysis-lock-green.xcresult`. Parent inspected the retained EUR400, funded EUR0, needed EUR400 and overfunded EUR0 render; no normal-size clipping was observed. The combined run had 10 passed/2 failed and five unresolved invalid-frame warnings.
- Owner commands persist typed shared FundingTarget/SavingsGoal records and full revision/history/receipt mappings. Core supplies progress from one accepted read; stale source, lost acknowledgement, failed storage and own unknown outcome are covered. Saving or correcting a goal never assigns cash.
- The unreleased format uses a fresh development `planning-ledger.sqlite`; previous development files are preserved. No migration or legacy decoder is added.
- Explicit cash assignment is the next separate behavior. Broader goal lifecycle, native shared-target selection, iPad/RU/larger-text comparison and full Planning/inventory acceptance remain open.

## Native optional application lock and populated privacy

- NativeLockSessionTests public runtime reds and final isolated green cover authenticated/cancelled/failed/unavailable results, cancellation, stale callbacks, background interruption and retained scope. Final isolated green passed 12 methods in 2 suites. The rebased unsigned arm64 Simulator SDK build succeeded.
- Shipping authentication uses LocalAuthentication device-owner policy and passcode fallback; no production fake or financial authority is added. The opaque scene-local window covers source UI/AX before inactive snapshots, retains route/draft and forwards accepted appearance, palette and locale. Face ID purpose copy is localized.
- The valid 12-method native bundle `b/native-budget-report-goal-analysis-lock-green.xcresult` passed six lock methods, including populated hidden text/direction, both locales/appearances/largest type, canonical Harbor Ink and retained draft. The seventh background route failed on its obsolete AI selector. After that selector was corrected, the current native AI route lock/unlock method passed in 33.293 seconds in `b/native-ai-lock-green-capital-notification-funding-red.xcresult`.
- Hidden editing passed in 54.628 seconds: retained input is masked even at focus, only newly typed replacement shows while active, blur masks it and explicit Save retains its exact value. These Simulator authentication results use an explicitly isolated DEBUG test boundary, not real authentication proof.
- Actual hardware biometric/passcode success/cancel was not observed; no personal device, enrollment, private API or OS security setting was changed. Five invalid-frame runtime warnings in the broader bundle remain under investigation. Full native/iPad/external-surface privacy acceptance remains open.

## Native cash flow and Difference source navigation

- Public report red: two executed methods failed with unavailable before implementation. Final `build-gate -- mise exec -- swift test --jobs 4 --filter "NativeFinancialReportTests|FinancialReport.*Tests"` passed 63 methods in 16 suites, including exact income/expense/difference, original component sources, retained conversion evidence and missing conversion.
- Overview and Analytics compute dated reports with Core from one trusted accepted read and explicit saved reporting currency/rates. A cancellable background calculation never publishes a cancelled or mismatched source result. Difference maps Core totals through its currency quantization policy; missing conversion produces Incomplete, never a claimed complete zero.
- The native saved expense, Difference, source-detail, Back and hidden projection journey passed in 41.562 seconds in `b/native-budget-report-goal-analysis-lock-green.xcresult`. Parent inspected the correct EUR12.50 source detail and masked Difference/record/account render. The source-row transparent-gap hit defect was reproduced and fixed by matching the existing full rectangular transaction-row hit region.
- The isolated unsigned arm64 Simulator SDK build succeeded after rebasing the exact report slice onto the committed main snapshot. The combined native bundle had 10 passed/2 failed methods and five invalid-frame warnings whose source is not yet established.
- Category chips, advanced Analytics, charts, all larger-text/RU/iPad comparisons and complete inventory acceptance remain open.

## Native explicit goal cash assignment

- Actual assignment, authority, clock and preparation runtime reds preceded implementation. Combined worker regressions passed 56 methods in 21 suites; additional shared-target correction passed one method. The final isolated Goal/Budget/entry lane passed 38 methods in 14 suites and its unsigned arm64 Simulator SDK build succeeded.
- Received-cash review binds the exact persisted store/principal/access/generation, explicit cutoff/canonical timezone, original currency and selected pool/account source. Core funding acceptance advances the basis once; one grouped ledger acceptance adds one allocation without a cash movement. New-command backing checks include timezone/day freshness; original receipt replay precedes freshness and succeeds after midnight.
- The real native explicit EUR100 assignment to a EUR300 goal passed in 63.965 seconds in `b/native-capital-funding-ai-notification-green.xcresult`: restart retains funded EUR100, needed EUR200, unassigned EUR400 and unchanged EUR500 cash. Parent inspected the accepted progress/pool render. This bundle contains 3 passed/1 failed methods and two unresolved invalid-frame warnings.
- Scope/authority mismatch, missing choice, credit/investment/ineligible source, account/pool shortage, read-only/before-save failure, lost acknowledgement, changed payload and own unknown-outcome recovery are covered. Two goals sharing one target deduct its single allocation once; target correction retains its funding.
- The current bounded financial clock is explicitly captured local Gregorian TimeZone.current. No persisted book-clock model is claimed. The unreleased format uses fresh `funding-ledger.sqlite`, preserving previous development files without migration.
- Category cash budgets, consumed/released funding uses, native shared-target selection and full Planning/native acceptance remain open.

## Native grounded on-device account analysis

- Preparation, real SwiftData history and execution runtime reds were observed before behavior. Mandatory controlled service regressions cover readiness/locale, selected scope/consent, begin failure, cancel/late reply, no double dispatch, lost final acknowledgement/save-only retry, historical generation change and withheld changed principal/store/access. Strict final host lane passed 13 Application methods and 4 real-history methods. Session review/dispatch ownership passed one public method.
- `VEYRANDI_RUN_ON_DEVICE_ANALYSIS=1 build-gate -- mise exec -- swift test --jobs 4 --filter NativeOnDeviceAnalysisTests` executed one actual non-skipped Mac on-device model generation in 2.430 seconds, real SQLite history/reopen, unchanged ledger and original-result replay. Mac English model availability was observed; Russian was unsupported. No OS model provisioning, paid request, PCC or real user financial data was used.
- Native account selection and this-device recipient/context consent start empty. Explicit Review shows immutable exact Core facts before Generate; the earlier inaccessible lazy-list review was reproduced and corrected by a separate review state with Change context. Model input contains closed fact kinds/IDs only, no names, money, notes or ledger writer.
- The dedicated Simulator exact EUR100.25 review, generation, durable history and relaunch method passed in 48.090 seconds in `b/native-capital-funding-ai-notification-green.xcresult`. This native test uses a restricted isolated DEBUG controlled model and real ledger/history; actual model proof is the separate Mac lane. Parent inspected review/completed-history renders. The bundle had 3 passed/1 failed methods and two unresolved invalid-frame warnings.
- Shipping composition uses the real FoundationModels adapter; model readiness/locale/context budget and Core authorization are checked before dispatch, with receipt/history protection before and after asynchronous work. Current AI call sites include the new context marker in lock restoration. The rebased isolated unsigned arm64 Simulator SDK build succeeded.
- This is bounded read-only account analysis. Freeform conversation, multiple profiles/models, paid usage, proposals/apply, broader domains, follow-ups, periodic reviews and full native/iPad/visual acceptance remain open.

## Native Capital account correction

- Missing Capital account route executed red before implementation. Final public correction lane passed three Application methods and one real SwiftData repository method, including replay, stale revision, historical type, exact currency and before-save rollback/reopen.
- Capital now opens accepted account detail and a checked opening/name/date editor. Account type and currency remain read-only; hidden input preserves the original raw value and only reveals active replacement typing. Unknown outcome retries the original command.
- NativeCapitalTests passed in 46.326 seconds in `b/native-capital-green-cash-selection-red.xcresult`, retaining EUR450.25 after relaunch. The bundle also contains two expected missing-route failures. Parent inspected the accepted Capital render without clipping.
- The isolated unsigned arm64 Simulator SDK build passed before rebasing; the rebased unsigned arm64/x86_64 Simulator SDK build also succeeded. Debt, investments, valuation and broader Capital/native inventory remain open.

## Native daily logging notifications

- Actual runtime red preceded the native route. Four service and three real SwiftData preference methods passed, including denied permission, stale CAS, rollback and original unknown acknowledgement readback without replacing twice.
- Explicit Allow uses UserNotifications; Settings read does not prompt or schedule. Person preference is persisted before reconciling one owned daily request. Readback validates trigger/time/zone/content and reports pending, blocked, off or unknown without claiming delivery. Generic EN/RU content contains no financial names or values.
- The real Simulator OS Allow, opt-in, owned pending request, relaunch and disable method passed in 59.314 seconds in `b/native-capital-funding-ai-notification-green.xcresult`. Parent inspected pending time/zone render. This bundle contains three passed/one failed methods and two unresolved invalid-frame warnings. Actual OS Deny interaction and delivered notification were not observed.
- The isolated rebased unsigned arm64/x86_64 Simulator SDK build succeeded. Complete notification/domain rules, iPad and whole native acceptance remain open.

## Native selection and retained grouped review

- The real two-expense journey executed missing-Select red in 55.892 seconds. Selection now retains current scoped IDs, clears them when filters/search change, intersects them with accepted active records and opens one immutable source review with every selected record.
- The first positive attempt reached review but used an obsolete test confirmation identifier; the test was corrected to the existing common confirmation control. Selection passed in 53.253 seconds in `b/native-selection-green-category-metadata-red.xcresult` and in 53.680 seconds with an explicit kept review render in `b/native-record-metadata-capital-selection-green.xcresult`. The latter bundle also has a record-metadata assertion failure and runtime frame warnings; no aggregate pass is claimed.
- The real native review contains two selected rows, accepts one command, shows no matching active records and retains one Trash group. Existing public grouped action regressions cover mixed transfer/fee removal, replay, stale revision and invalid selection. The Source review also applies to grouped Restore and keeps hidden projection through NativeTransactionRow.
- Parent inspected the kept two-row EUR12.50/EUR20.00 review render; the rebased isolated unsigned arm64/x86_64 Simulator SDK build succeeded. Full selection accessibility/RU/iPad/motion and whole inventory acceptance remain open.

## Native cash-backed category-budget owner

- Application owner runtime red preceded implementation; real category correction red rejected accidental reuse of the old category identity and was fixed with a fresh identity and creation instant. Accepted funding analysis runtime red was fixed by passing one accepted Core FundingRun to all exact budget periods. Final worker lane passed 12 methods in eight suites.
- An explicit category/currency/custom cycle/horizon creates one category/envelope/budget owner atomically without assigning cash. Checked edits preserve period identities and funded-target constraints. NativeBudgetEvaluation exposes calculation and optional accepted funding; all four consumers use the changed contract.
- NativeCashBudgetTests passed in 82.939 seconds in `b/native-cash-owner-selection-green.xcresult`: explicit Groceries owner, restart, edit name, second restart, exact unassigned EUR500 and unchanged EUR500 cash. The bundle also has one selector failure in Selection and two unresolved invalid-frame warnings. Parent inspected the accepted category, periods, pool and shortage render. Its count/unit grammar defect was corrected with catalog plural agreement; the corrected native copy check follows.
- The unreleased required funding wire case uses fresh `cash-budget-ledger.sqlite`; previous files are preserved without migration. Native period assignment, Entry classification, consumed/released uses and shortage recovery remain separate open behaviors.

- Corrected localized cycle copy/create/edit/relaunch native method passed in 81.713 seconds in `b/native-entry-cash-record-green-assignment-red.xcresult`, including explicit `1 week` agreement. The rebased isolated unsigned arm64/x86_64 Simulator SDK build succeeded.

## Native explicit category entry and retained classification

- Actual public accepted-expense red preceded implementation. Final worker lane passed 58 methods in 18 suites with 0 warnings, including real raw-draft store/reopen, classification identity, edit/repeat/context/transfer and unknown outcome regressions. The earlier draft-fixture compile error received no runtime-red credit.
- Missing native category route executed red in 58.073 seconds. NativeEntryCategoryTests then passed in 101.569 seconds in `b/native-entry-cash-record-green-assignment-red.xcresult`: explicit Groceries choice, retained raw30/category after draft/relaunch, accepted Save, exact40 correction/category retention, second relaunch and unchanged single-effect account460.
- The closed current-format draft contains explicit category choice and stable classification identity. Fresh `category-entry-drafts.sqlite` preserves earlier development files without a legacy decoder. Unavailable/stale/foreign/incompatible choices cannot become an implicit no-category save.
- The rebased isolated unsigned arm64/x86_64 Simulator SDK build succeeded; parent inspected the retained single-effect account460 native render. Full capture/import/split/context and whole native inventory acceptance remain open.

## Native record payee, note and report review

- Runtime public preparation red preceded implementation; two Application methods and one real SwiftData repository method passed for preserved identities/amounts/dates/classification, exact payee/context, stale scope/source, changed replay, rollback and reopen. Native missing route executed red in 42.475 seconds.
- A separate native review freezes one command before Save, names current component/payee choices, retains own failure/unknown recovery and masks private note projection. Accepted detail exposes stable summary, payee and explicit report-inclusion state.
- The native real EUR12.50 expense→newReviewedshop/note/exclusion→review/Save→relaunch method passed in 67.753 seconds in `b/native-record-metadata-inner-switch-green.xcresult`, retaining excluded status/note and unchanged EUR487.50 cash. Earlier failures established the test tapped the 370 pt accessible label row rather than its nested 63 pt native switch; the selector now targets the actual switch, with unchanged off/on/persisted assertions. Keyboard absence/AX/render were captured before interaction.
- The isolated rebased unsigned arm64/x86_64 Simulator SDK build succeeded. The single native method had one unresolved invalid-frame runtime warning. Raw metadata draft/process-death recovery, complete context/tag/location/split flows and full native acceptance remain open.

## Native account disclosure and captured balance date

- Independent Capital critique round1 identified undiscoverable account navigation and an undated balance. The account list now shows native disclosure and one captured cutoff used by both each row calculation and the balance-date footer; detail retains the same date/value meaning. Existing full-row activation is preserved.
- NativeCapitalTests passed again in 48.068 seconds in `b/native-record-metadata-capital-selection-green.xcresult`, retaining one EUR450.25 correction after relaunch. Parent inspected the revised account/date render. Independent round2 confirmed both asks landed, no blocking visible defect for this bounded EN/dark/default account slice; craft/financial clarity scores improved 3 to 4. Full Capital and other appearance/RU larger text/hidden/iPad/motion remain unreviewed/open.
- This copy/disclosure change retains financial behavior; the rebased isolated unsigned arm64/x86_64 Simulator SDK build succeeded.

## Typed retained-ledger restoration foundation

- Core constructor runtime red: two methods/four issues after 50.22s successful build. Typed restore runtime red: one method/five issues after successful build. Final worker lane passed 21 methods in four suites with 0 compiler warnings, including real disk archive/reopen, exact EUR498/200 untrashed balances, corrected history, transfer Trash, repeated restore and rejected ancestor destination.
- LedgerRestore.rebuild reconstructs active identities through typed constructors, starts a fresh active journal/generation and retains original source commands/results/unit currency as immutable imported receipts with explicit same-kind destination bindings. UUID-looking note text is preserved as text. Imported receipts never enter active replay or financial dispatch.
- The required current-format importedReceipts field uses fresh `restored-ledger.sqlite` without migration; previous files remain preserved. This foundation supports the forthcoming complete native backup/registry/restore flows; it does not close Data or full inventory. Parent isolated current-source checks passed six methods in three suites, including the new restore and immutable receipt cases; unsigned arm64/x86_64 Simulator SDK build succeeded and after rebasing onto the independent disclosure commit.

## Checked immutable cash-budget consumption and release foundation

- Actual runtime use red preceded implementation. Worker real repository tests proved consumed30 out of two100 reservations gives first70/second100/pool300; an accepted unreserved400expense leaves shortage100; explicit unused70release leaves30shortage, then future30release clears it without a cash movement or changed allocation identities. Wrong category/period, duplicate actual coverage and stale basis reject without an accepted subset.
- ReviewedFundingUse carries exact accepted basis/budget/period/allocation and original classified actual. Generic FundingEngine alone does not authorize the category-period link; the checked repository command validates it. Uses are immutable records, replay occurs before freshness, and typed restore remaps use/actual/allocation references while keeping immutable source receipts separate. Named helper extraction retains existing header and funding basis guards.
- Worker7method foundation and3real repository method lanes passed; post-refactor7methods5suites passed with0warnings. Native consume/release and raw planning interruption are separate open behaviors. Parent rebased portable/SDK checks follow. Fresh `funding-use-ledger.sqlite` preserves previous development files without a legacy decoder.

- Parent isolated portable lane passed five methods in five suites. The rebased unsigned arm64/x86_64 Simulator SDK build succeeded. These checks cover the foundation; native consume/release acceptance remains open.

- Parent exact pre-authority regression snapshot passed five methods in three suites after a 53.28s whole-graph portable build: real consumed/reopen/replay, wrong category/period/duplicate/stale rejection, multi-period partial releases and public assignment/use preparation. All changed Swift files passed strict lint after wrapping the existing draft-store initializer.

## Native durable reviewed-command recovery and complete write basis

- Actual hot cached-authority runtime red preceded the fix. Every new write now checks captured space/store/principal/access/generation against an actual repository read and repeats the complete check under the repository gate. Exact original active receipts can replay after generation advance; imported receipts never grant execution. All Entry/Planning preparations and callers retain the original complete basis; fresh basis-entry-drafts.sqlite preserves earlier files without compatibility decoding.
- Actual SwiftData review retention red preceded implementation. Exact reviewed commands retain original units/identity/basis/instant before dispatch; storage failure blocks the financial write. Reads/relaunch only reconcile original receipts and never dispatch. Shared per-store serialization rejects concurrent changed payloads; retained input cannot restore authority.
- Parent final authority lane passed 43 methods in ten suites (25 Shell,11 Persistence,7 Application), including real SwiftData identity/replay/retention/concurrency and retained unknown/relaunch rules. The complete corrected iOS SDK test build succeeded.
- NativePendingReviewTests passed in 74.773s in b/native-durable-review-green-backup-red-7.xcresult: actual read-only SQLite Save failure, termination, retained exact goal review, explicit Save, Saved, second relaunch, one goal and unchanged EUR500 cash. Earlier native failure exposed selection invalidation after accepted acknowledgement; the sheet now retains the reviewed value. One later rerun used the old binary and was interrupted after assertions while Xcode stalled; it receives no corrected-source credit. The final bundle exits65 due a separate valid missing Data route red54.135s, not an aggregate pass. Native runtime invalid-frame warnings and full privacy/RU/iPad/visual acceptance remain open; explicit kept recovery renders are the next bounded check.

- Parent minimal commit snapshot was independently rebuilt after excluding unfinished cash UI: successful whole-graph portable build174.07s,43 methods in10suites terminal0; strict lint and isolated OpenSpec strict validation passed. Confirmed Discard needs exact pending-intent abandonment and raw Planning/metadata interruption remain required next states; no whole cancellation/inventory acceptance is claimed.

## Durable closed raw Planning inputs

- Actual NativePlanningDraftTests runtime red followed a successful28.91s graph build and real trusted ledger/header preconditions. SwiftData planning persistence then retained exact incomplete RU12,/9, original owner/operation/unit identities and original complete source basis without financial effects.
- Required CAS, readonly rollback, prepared-reference immutability and same-operation owner identity replacement were verified through real SwiftData reopen. Six closed owner/assignment/use input cases roundtrip through required current-format constructors without minted replacement identities or legacy decoding. Prepared operationID/digest references remain separate from execution authority and accepted financial receipts.
- Final worker lane B83469 passed21Shell methods and7Persistence methods in3suites with0 compilerwarnings (28.13s graph); only the separate Data deletion unavailable test failed. Raw inputs remain independent of committed financial data. Native pause/resume and interruption still require their actual UI route/positive checks; no whole Planning or inventory acceptance is claimed.

- Parent isolated exact foundation passed seven methods in three suites in `raw-planning-isolated-green.log`; scoped strict lint passed. The unsigned arm64/x86_64 Simulator SDK build succeeded in `raw-planning-commit/.local-output/build.log`. Native six-form pause/resume remains open.

## Native cash assignment route

- Missing native assignment route was observed in `b/native-entry-cash-record-green-assignment-red-test.log`. `NativeCashAssignmentTests` then passed in 84.907 seconds; the enclosing bundle also had separate missing consume/release routes and is not an aggregate pass.
- Current complete-basis SDK10 native consumption and release methods both create a real EUR100 period assignment before their separate effects; both passed with zero failures in `b/native-cash-focus-green-10.xcresult`.
- Explicit pool/account source, exact period, currency, cutoff and timezone are reviewed. An assignment reserves received cash and does not create a cash movement. Native UI uses accepted Core funding projections.
- The assignment path is committed separately. Full appearance, hidden values, RU, accessibility and iPad acceptance remain open. Confirmed pending-command abandonment is the separate next correction.

## Native reviewed actual consumption

- Actual missing consume route red preceded the implementation in `b/native-cash-use-red-2.xcresult`. `NativeCashUseTests` passed in 163.418 seconds in SDK10 with a real EUR500 book, explicit Groceries owner and EUR100 assignment, accepted classified EUR30 actual and exact matched consumption. Pool is EUR400, reservation remainder EUR70 and physical cash EUR470 after restart; no repeated effect.
- Amount input precedes the large context rows and pinned confirmation action. The test verifies field frame and keyboard readiness before one input. Owner, source, actual event/component, period, cutoff and financial timezone are retained for exact public preparation.
- SDK11 test build succeeded with kept review/accepted render capture added; the capture-only native rerun is running. Wider visual/localization/iPad acceptance remains open. Full tool check reached valid OpenSpec and secret scan, then the owned Python tool-test process was interrupted after a long run to allow targeted Swift/Simulator work; no complete check.sh pass is claimed.

## Native explicit reservation release

- Corrected missing Release route red: `b/native-cash-release-review-green-8.xcresult`; the earlier Add fixture failure was not feature red. Native release passed in 156.796 seconds in SDK10, then 165.800 seconds in SDK11. The two-method SDK11 bundle exits0: 318.153 seconds, no failures.
- An explicit future-period EUR30 release reduces multi-period shortage EUR130 to EUR100 after two EUR100 assignments and a real EUR430 unclassified expense. Physical cash remains EUR70 after restart. Release is available from each retained allocation; protected release requires separate confirmation.
- Parent inspected four kept SDK11 review/accepted PNG renders. Amount30/EUR, pool source, assigned/outstanding100 and shortage130 are readable. The focused captures do not prove full below-fold date/period review. Independent critique found Save and Funding use saved too vague; action/outcome labels now name reservation release and matched recorded spending. Corrected-source Simulator capture remains pending.

- Corrected-copy SDK12 build and native test execution succeeded: Release171.388s and Consumption168.029s, two methods/zero failures. Six kept PNG renders include keyboard-dismissed period/scope review and concrete accepted outcomes. Parent inspected all corrected period/accepted renders: future Oct21–27 vs current Oct14–20, reviewed day Oct14, Asia/Tbilisi and the total-reservation scope are visible. Wider states/reference comparison remain open.

## Atomic native reviewed execution and cancellation

- Original public executor2 runtime red compiled successfully in `review-executor-red.log` before implementation. Actual executor7 methods then passed in `b/review-executor-recovery-raw-books-access-green.log`: distinct actor execute/cancel race, cancellation before-save rollback, cancellation lost acknowledgement, read-only queue removal, saved-ledger replay and cancelled original re-retention rejection.
- Ledger/review/cancellation paths are locked in normalized order. Cancellation records only original operation/digest/basis/date and is durable before queue removal. A lost cleanup acknowledgement cannot revive execution. Active original journal receipts remain accepted; imported history grants no execution.
- NativeLedgerSession now requires executor injection for execution and abandonment. The uncommitted unsafe supplied-read reviewStore abandonment API is removed; superseded Root3 storage-only discard tests are preserved in ignored output and replaced by the actual coordinator tests. Previews remain explicit readonly; UI test doubles do not provide disk/race evidence.
- Root/A combined boundary verification passed39Shell methods4suites plus7real executor methods2suites in `a-defaults/planning-session-guards-executor-green.log`, with no compiler warnings. A minimal independent commit snapshot must still pass its public and SDK checks. Native race/relaunch and wider acceptance remain open.

- Parent minimal snapshot public lane passed29Shell methods2suites and7actual executor methods2suites after successful188.94s whole-graph build. Scoped strict lint passed; unsigned arm64/x86_64 Simulator build succeeded. Latest native cash UI is rebased into the minimal graph; final source check follows.

- Rebased latest cash UI/graph unsigned arm64/x86_64 Simulator build also succeeded in `executor-rebased-sdk-build.log`. The independent snapshot keeps Data UI and native raw-form integration separate; no native executor race/relaunch or combined inventory acceptance is claimed.

## Authenticated local backup artifact

- `b/backup-protection-red-3.log`: successful graph build and actual real-SwiftData archive reached encryption refusal. `b/backup-protection-green.log`: three methods passed with real CryptoKit AES.GCM, fresh key/nonce, disk roundtrip, wrong-code/tamper and bounds rejection. No OS delivery or complete backup scope is claimed.
- The recovery code is separate from the artifact and redacted in reflection. Current authenticated envelope records format/purpose/artifact identity. Native review, file delivery and restore remain separate open behaviors.
- Independent parent snapshot updated the regression setup to the current trusted `expectedBasis` contract; compile-only stale label failure received no behavioral credit. `backup-protection-tests-2.log` passed all three methods in 0.051s after a successful5.16s incremental build. Scoped strict lint/format and strict OpenSpec validation passed.

## Scoped raw Planning draft session

- A public session runtime red first rejected three unavailable actions; strengthened identity cases then produced five actual failures before the guard fix. Combined `a-defaults/planning-session-guards-executor-green.log` passed39Shell methods/4suites and7real executor methods/2suites.
- Typed incomplete fields publish immediately and retain exact scoped input with CAS on pause. Exact common reviews retain original operation, digest and full basis before dispatch. Unresolved pointers cannot authorize changed payloads; owner/kind/source/date/period identities are checked. Accepted receipts permit cleanup, while abandonment uses the required durable executor.
- The first integrated native attempt compiled but failed before setup because fresh registry bootstrap had no ledger header. This receives no UI acceptance credit. Native pause/relaunch and broader Planning remain open.
- Independent parent current-contract snapshot `raw-session-tests.log` passed5methods in0.008s. Scoped strict lint/format and OpenSpec validation passed; the integrated arm64/x86_64 Simulator build compiled these paths. Native acceptance remains blocked on separate registry bootstrap correction.

## Accepted personal debt owner foundation

- Core and real SwiftData public runtime reds compiled and reached unsupported debt commands. `a-defaults/owner-green.log` passed two methods/two suites after56.95s graph build. Noncash owed principal100EUR leaves cash500 unchanged; reopening retains exact trusted basis, original retry returns original receipt, and current-format archive/private restore remap identity without granting imported execution authority.
- An independent integrated arm64/x86_64 native debt/data SDK build compiled all owner sources. The native debt owner route and repayment remain open; this foundation does not close Capital or claim native acceptance. Fresh development book storage is required; existing earlier files are preserved without compatibility decoding.
- Parent isolated `debt-owner-tests.log` passed Core1 and real SwiftData1 methods in separate test bundles after86.58s build with no compiler warnings. Only owner creation/replay/restore is verified; repayment and native route acceptance remain open.

## Fresh development debt storage

- The unreleased debt catalog changes the current book format directly. App composition now uses a fresh debt ledger and space identity, preserves earlier development book files and retains the original person-preference stores. Isolated native test namespaces are unchanged. No migration or legacy decoder is added.
- Parent minimal owner snapshot unsigned arm64/x86_64 `debt-fresh-store-build.log` succeeded; scoped strict lint passed. This verifies compilation, not physical device or whole inventory acceptance.

## Durable local book registry

- Real SwiftData public tests exercise validated archive roundtrip, private restore, original receipt replay, source scope, selection, fresh creation, guarded retirement, before-save/read-only failure, unknown acknowledgement and deferred cleanup. Earlier lifecycle batches passed; the original fresh-creation path mismatch was fixed without loosening its contract.
- Registry-first startup had a runtime `invalidArchive` red for a never-created ledger. Bootstrap now installs a trusted empty header/book only when the registry has never been initialized and no ledger/WAL/SHM exists. An existing registry row, including no selected book after deletion, never bootstraps the old namespace. Existing invalid or wrong-scope ledgers are not overwritten.
- Parent isolated `registry-lifecycle-tests.log` passed15methods/8suites in0.229s with current debt format and full-basis contracts. Strict owned lint/format, OpenSpec validation and diff-check passed. This is storage/registry evidence; native chooser, restore, deletion and cleanup-retry UI remain open.

## Retired draft store isolation

- Original real-store retirement tests failed with six actual issues before guards. Entry and Planning draft constructors and read/write/remove/CAS operations now check the exact space retirement inside the keyed storage gate before opening or saving. Accepted retirement cannot let a previously mounted draft actor recreate a deleted book before cleanup finishes.
- Parent isolated `draft-retirement-tests.log` passed2methods in0.096s; strict scoped lint/format and OpenSpec validation passed. Source-level storage isolation is verified; broader native deletion/cleanup routes remain open.

## Native incomplete Planning pause and recovery

- Native missing Pause runtime red preceded the form routes. All six native Planning forms now retain typed incomplete inputs and exact common-review pointers before dispatch. Root-owned loading and item presentation fix two observed lazy-section failures; no empty lazy section owns required loading or sheet state.
- Actual iPhone relaunch journey passed76.347s: raw12. andEUR/name/cycle remain unchanged, correction20 saves once, another relaunch has one budget and cash500. Combined final lazy-source run passed5methods: encryptedfile delivery71.164s, explicit future release157.381s, matched actual consumption150.877s, goal funding66.521s and pausedbudget76.347s. Exact actions and financial results remain checked.
- Parent public minimal snapshot passed5draft +11durable review methods (16total) and18Entry/Planning submission methods. Three caller assertions were updated for the required async guarded-abandonment contract; the preceding compile-only failures have no behavior credit. Strict scoped lint/format, OpenSpec and diff checks passed; integrated arm64/x86_64 builds succeeded.
- Independent critique found indistinct cycle rows and empty Saved context. Cycle unit/Interval labels are distinct; Saved name/currency/limit come from accepted journal facts and matching current revision. Final create150/correct200/two-week relaunch native test passed106.715s. The old expectation for uppercase Weeks was corrected to exact localized2 weeks after readonly SQLite proved the accepted weeks2 schedule; kept AX confirms Repeat every,2 weeks. Parent inspected retained incomplete and accepted200 renders.
- Broader pause/unknown/storage/hidden/RU/light/iPad and full native inventory acceptance remain open. Native runtime invalid-frame warnings are retained for diagnosis, not suppressed.

## Reviewed local personal debt repayment

- Actual public unsupported repayment red preceded the typed compound operation. Core now accepts one immutable reviewed settlement with its linked actual event under current full basis, original debt owner, financial day/timezone, exact original currency and explicit overpayment confirmation. Parts remain separate principal/interest/fee facts; direct linked-actual changes cannot leave dangling effective debt settlement. This is local accounting and grants no provider execution authority.
- A real SwiftData/public suite passed10methods/4suites:70 from500 produces cash430/principal30; next40 rejects without explicit credit confirmation and then yields cash390/principal0/credit10. Before-save/read-only failure leaves accepted state unchanged; lost acknowledgement and next-day original replay resolve once. Stale/midnight/linked-actual Trash, current archive/private restore and separate portions are checked. An additional receivable70 public regression yields cash570/principal30.
- Parent isolated `debt-repayment-tests.log` passed4real repository +22Core/legacy +4Application methods after100.22s build. Scoped strict lint/format, OpenSpec and diff checks passed. The integrated unsigned arm64/x86_64 builds succeeded; installed native owner100/repayment70/relaunch passed original99.569s aggregate and corrected91.406s method.
- Parent and independent critique inspected debt review/detail; final review names owner/direction/account, original portions, date, cash430/principal30 and explicit Save repayment with canonical onTint ink. No native incoming/FX/dated terms/payoff/raw-draft or full Capital acceptance is claimed.

## Native personal debt owner and repayment commands

- Native missing New debt runtime red reached after accepted cash500. Capital now has typed noncash debt creation/correction, explicit currency/direction/opened date/accrual choice, saved detail/history and reviewed local repayment using existing Core calculation and required durable executor. The account-list supplementary section preserves Overview callers explicitly.
- Actual installed iPhone creation100 then repayment70/relaunch passed: cash500 remains unchanged on debt creation, review shows cash430/principal30, and restart retains one settlement. Original method passed99.569s aggregate; corrected owner/direction/Account/Save repayment/selected onTint ink method passed91.406s. Parent viewed final exact values/date/name/direction, readable contrast and retained settlement; independent critique drove those corrections.
- Parent minimal owner preparation/recovery snapshot passed real persistence2methods and Application1method after88.04s build. Strict scoped lint/format/OpenSpec/diff and integrated unsigned arm64/x86_64 builds passed. EN/RU catalog entries are included; actual RU/light/larger text/iPad/incoming and broader debt FX/dated terms/payoff/raw-draft recovery remain open. Capital/inventory is not closed.

## Full native semantic analysis and import cleanup

- Full corrected snapshot `current-native-reviewed-corrections` passed `build-gate -- mise exec -- ./tools/analyze.sh`, terminal0. The fresh unsigned test build covers all1086 first-party Swift files; four semantic groups cover1086/1086 with zero violations. Required imports are retained; no rule or compiler diagnostic was suppressed. The prior full run exposed13 unused imports. This bounded commit removes the11 imports in existing main files; the other two belong to app/Data work that remains separate.
- TDD is not applicable to this import-only refactor. It changes no financial or interface behavior. The compiler and semantic checks above supply validation; broader repository and native inventory acceptance remain open.

## Exact native quantity and unit-price entry

- Public parser runtime red passed compilation and reported5 expected issues. The final128-scale follow-up observed a valid tiny price being refused before the bound was corrected. Application now parses exact localized input with the caller's declared scale0...128 and Core significant-digit/exponent bounds. Quantity callers keep their declared precision; money entry still uses currency minor units and requires original cash precision. Ambiguous separators, incomplete text and malformed grouping are rejected without changing magnitude.
- Parent isolated `investment-number-commit` passed `build-gate -- mise exec -- swift test --jobs 4 --filter 'NativeLocalizedDecimalInputTests|NativeInvestmentUnitPriceTests|LocalizedMoneyInputTests' -Xswiftc -warnings-as-errors`, terminal0. Final128 source passed5Application +7Card methods in3suites after8.02s incremental build; existing22cash table cases remain green. Initial cold graph passed after124.63s. Scoped strict lint/format and generated project checks passed. Unit-price display is committed separately; native investment and full inventory acceptance remain open.

## Exact native unit-price display

- The unit-price formatter preserves the original exact fractional scale, including128 places, in the person's locale and original currency. Cash formatting remains unchanged. Actual public red preceded the formatter; sub-cent EN/RU, zero/negative, JPY and maximum decimal shape regressions pass.
- Parent combined exact-value regression passed7Card methods/2suites and5Application methods/1suite, terminal0. The22 existing cash-entry table cases remain green. Scoped strict lint/format and generated project checks passed. This is formatting evidence; native investment route, RU layout and full Capital acceptance remain open.

## Exact native ownership percent display

- Actual public runtime red reported4 issues across3 methods: tiny valid ownership rounded to zero and Russian percent spacing differed. The shared formatter preserves Core-supported original ratio precision through128 fractional places and Russian narrow nonbreaking space. New owner input limits percent scale to126 so division by100 remains within Core bounds; that native input change remains in its separate owner route slice.
- Parent `ownership-format-independent.log` passed10Card methods/3suites plus5Application methods/1suite after9.56s build, terminal0. Tests cover tiny EN/RU percentages, smallest supported ratio, zero/full/half ownership, unit prices and existing cash-entry regression. Strict scoped lint/format and project generation passed. This is exact formatting evidence, not native layout or full Capital acceptance.

## Confirmed Entry discard and fresh review

- Actual earlier session red reported10 issues across the confirmed-discard/fresh-review boundary. Discard and correction now resolve or abandon the exact original operation/digest at the authoritative command receipt boundary before removing raw input or assigning a fresh operation. Accepted original receipts remain Saved; unresolved outcomes remain recoverable. Retained entered amounts, original event/component identities and source input remain unchanged.
- Parent isolated `entry-recovery-independent.log` passed21Entry session methods and3 archived-category characterization methods after94.29s build, terminal0. Existing actual underlying executor/store isolation and original receipt regressions remain green. Scoped strict lint/format and project generation passed. The category advisory is committed separately; native unknown/discard/failure and broader Entry acceptance remain open.

## Retained archived classification in native correction

- Native correction now names an exact original archived category and explains that it can be kept on that accepted record. Missing, stale or newly selected archived categories remain unavailable; fresh and repeated entries cannot acquire archived classification. This is an advisory/label correction of the existing financial contract, so production TDD is not applicable.
- Three public characterization methods passed independently in0.017s within the parent Entry regression after94.29s graph: original retained category and classification identity, fresh/repeated rejection, and another archived-category rejection. Scoped strict lint/format, EN/RU catalog and project generation checks passed. Native archive-owner route and adverse-category visual acceptance remain open.


### Actual local delivery readback

- Public red: `b/data-readback-red-bootstrap-boundary-green.log`, two verifier methods with five expected issues; the real selected-file readback was absent.
- Green: `data-foundation-current/.local-output/data-independent.log`, gated Swift package filtered Data/Restore/Local tests, exit 0. The real reader covers exact 150,000-byte data, mismatch past the 64 KiB boundary, truncation, missing/directory/oversized input and cancellation.
- Native integration already observed with the same reader: `complete-data-native-positive-2.xcresult`, actual protected backup, selected Files destination and verified original bytes; restore/Open/relaunch passed in 109.941 seconds. Hidden adversarial review passed in 122.940 seconds on the dedicated iPhone 17.
- Scoped SwiftLint and swift-format passed. This commit adds selected-file verification only; native presentation and durable delivery remain separate work.


### Retired local analysis stores

- The analysis-history adapter requires its selected space identity and rejects initialization, reads and saves after that book is retired. The app and actual-store callers supply the identity.
- Public actual-store red/green was observed in `b/analysis-retirement-*.log`; independent gated Data/Restore/Local regression passed in `data-foundation-current/.local-output/data-independent.log` (27 Persistence methods in 13 suites, 29 Integration methods in 10 suites; exit 0).
- All affected files pass scoped format and strict lint. The broader lint command found two pre-existing formatting failures in NativeRecordActions and NativeRecordRecoveryTests; no affected Data/Analysis file failed. This slice does not implement live cloud or provider deletion.


### Complete selected-book capture

- Public expected red: `b/data-capture-red-2.log`, two missing-capture/future-basis issues; `b/data-capture-boundaries-red-3.log`, an actual ledger commit during a second draft read incorrectly published a ready snapshot.
- Independent green: `data-capture-current/.local-output/capture-independent-4.log`, gated Swift package filtered archive/capture/registry/recovery tests, ten methods in four suites, exit 0. This includes actual ledger, raw Entry and Planning drafts, pending and cancelled commands, retained analysis, five person stores and isolated authentication preference.
- Capture compares repeated source-family, person and registry reads; failed or changed data cannot publish a complete archive. Imported pending inputs remain read-only provenance. This is stable read verification, not a cross-file transaction.
- The current format directly requires raw Planning drafts and cancelled-command history. No prior-format decoder or migration is supplied. Protected pending restores are a separate next slice.
- All affected source/tests pass scoped strict lint and format. The first independent attempt failed only on an updated required analysis-space caller; no runtime-red credit was assigned to that compile failure.


### Reviewed immutable local delivery

- Expected public red: `b/data-delivery-red.log` (two missing preparation failures) and `b/data-delivery-job-red.log` (three methods, twelve missing approval/acknowledgement issues).
- Independent gated green: `data-delivery-commit/.local-output/delivery-independent.log`, six methods in two suites, exit 0. Real current archive encoding and CryptoKit protection are exercised; readable disclosure and separately reviewed recovery code are mandatory.
- Failed, unknown and cancelled delivery retain the same original artifact bytes and recovery code. Each attempt has a distinct identity; wrong artifact and prior-attempt callbacks reject. Preparation and ready status are not proof of delivery.
- Scoped strict lint/format and regenerated project passed. These job states are in memory; durable relaunch retention remains open.


### Original authenticated restore recovery

- Adds authenticated artifact identity, explicit selected-book or empty-registry restore authority, protected retained original restore intents and original receipt lookup. Code re-entry rebuilds the same digest and destination identities; imported history grants no execution authority.
- Expected public red and adapter green were observed in the bounded restart/encrypted-restore work recorded under `b/`. Root independent gated green: `restore-original-commit/.local-output/restore-original-independent-3.log`, ten Persistence methods in four suites and fourteen Integration methods in five suites, exit 0.
- The tests use real CryptoKit and actual SwiftData/files for authentication, separate purpose keys, restart/re-entry, changed scope/code/artifact, cancellation and original receipt replay. Source construction opens only the reviewed registered book.
- Higher-layer native integration observed with these APIs: encrypted backup/selected-file verification/restore/Open/relaunch passed; the last-book deletion followed by empty-registry relaunch and original backup restoration passed in 131.191 seconds (`empty-restore-native-positive-2.xcresult`).
- Scoped33-file strict lint/format and regenerated project passed. Two integration attempts had required-authority fixture compile errors only; they were corrected without weakening runtime assertions. Crash staging, protected-input capture and native presentation are separate subsequent commits.


### Restore retirement and deferred owned-file cleanup

- Accepted deletion retires affected protected restore inputs and original destination identities. A later restore cannot reuse a retired source, destination or prior operation to recreate deleted data.
- Cleanup uses the durable original deletion receipt and current registry basis; pending cleanup can be listed and retried after process restart. Other local books and separately saved backups remain intact.
- Independent gated green: `restore-retirement-commit/.local-output/restore-retirement-independent.log`, five Persistence methods in three suites plus three Integration methods in two suites, exit 0. The tests use actual files/registry reopen, retirement rejection and deferred original cleanup.
- Scoped strict lint/format and regenerated graph passed. The same native accepted deletion and retained external backup journey passed separately; unknown/deferred native visual paths remain open.


### Crash-safe original restore staging

- Actual process-death red: `b/restore-process-interruption-red-3.log`, a child exits 73 after destination files are installed but before registry acceptance; retry incorrectly conflicted. Cleanup red: `b/restore-stage-retirement-red-2.log`, cancellation/deletion left the original private staging directories.
- Independent gated green: `restore-crash-commit/.local-output/restore-crash-independent.log`, one Persistence method plus eleven Integration methods in four suites, exit 0. The process terminates without rollback; retry produces only the original receipt.
- Durable opaque reservation and per-directory proof bind staging to the original digest, registry identity and destination IDs. Foreign files, changed proof, unreserved paths and symlinks are preserved and refused. Cancellation saves its original tombstone before owned cleanup; direct registry restore cannot bypass it.
- Scoped strict lint/format and regenerated graph passed. The current-schema native backup/restore and last-book deletion/restore journeys passed separately. Restart listing for failed cancellation cleanup remains open.


### Exact decimal exponent shifts

- A valid ownership fraction at scale 128 failed a percent round trip through Foundation division. The exact coefficient representation now shifts decimal powers without rounding, floating-point conversion or changing general division and cash quantization.
- Public expected red: two scaling methods with eleven issues. Agent final green `investment-exact-scaling/handoff.md` records 45 methods across Core/Persistence/Card/Application, including seven shift cases, unsupported shifts/results and fraction10^-128 to percent10^-126 to original.
- Root reviewed all three files; scoped strict lint/format and regenerated graph passed. Application percent-conversion callers are committed with their owner/opening foundations; this slice supplies the exact Core primitive only.


### Exact original capital amount display

- Generalizes exact unit-price formatting as `capitalAmount(Money)` and updates every current caller. Cash display still uses minor-unit precision. Monetary quantities show an unrounded finite decimal when supported by Core, otherwise their exact reduced fraction and ISO currency.
- Gated green `capital-format-commit/.local-output/capital-format-green-4.log`: eight methods in three suites, sub-cent full cost, EN/RU/JPY, original128-scale prices, exact100/3 EUR and non-money rejection. The prior runtime run exposed an unsupported128 quantization policy; Core's supported127 policy now preserves exact fractions outside that finite conversion.
- Native workflow red confirms valid0.0001 Save remains disabled; parser/detail integration follows. Scoped strict lint/format and regenerated graph passed.


### Durable investment owners and manual quote preparation

- Durable asset/holding owners preserve full quantity, ownership, original basis, opening lot identity and selected quote history. Creation is noncash; private restore retains original facts without execution authority.
- Expected public red `a-investment-owner-red.log` had two owner/rational issues. Independent gated green `investment-owner-commit-current/.local-output/owner-independent.log`: eleven Persistence methods in five suites, four Core methods in four suites, three Card methods and nine Application methods including debt regressions, exit 0. Agent broader owner suite passed67 Core methods.
- Actual-store tests cover restart/archive/private restore, unknown basis, before-save/read-only failure, lost acknowledgement and original replay. Manual quote preparation changes valuation and retained price facts only. Percent conversion uses the tested exact exponent shift.
- Closed operation consumers include scope checks and common native review rendering. Six EN/RU labels are retained. Scoped format and strict lint with repository nested test budgets passed; graph regenerated from current HEAD. Native owner/quote routes, trades and opening correction remain separate commits.


### Current investment development namespace

The current investment schema opens a fresh development ledger and space identity under Veyrandi/investment-native. Earlier debt/other development folders are retained. The person preference parent remains Veyrandi; no migration, old decoder, data deletion or preference reset is added. The isolated native test namespace is unchanged. This is a source configuration correction; fresh-store native investment creation was observed separately.


### Canonical Planning review clocks

- Public red: four legitimate UTC goal/cash assignment and consumed/released reviews were rejected after preparation retained Foundation's GMT identifier (`a-planning-draft-review-boundaries.log`).
- Matching now normalizes through the same TimeZone initializer used by preparation. Invalid or genuinely different zones still reject; source identity and financial effects do not change.
- Independent gated green `planning-clock-commit/.local-output/planning-clock-independent.log`: five methods, three methods in two suites and four Application methods; exit 0. Agent isolated clock capture covers24 cases.
- Scoped strict lint/format and regenerated graph passed. Named cash-budget operation cardinality remains a separate confirmed fix.


### Atomic local investment trades

- Reviewed buys/sells bind full source/store/principal/access/generation, original owner, cash unit, stable event/movement/trade/lot identities and financial day. Local accounting records grant no broker execution authority.
- Independent gated green `investment-trade-commit/.local-output/trade-independent.log`: ten actual-store/Core methods in five suites and seven Application methods including debt regressions, exit 0. Agent broader trade suite passed142 methods.
- Worked records verify buy5/gross60/fee2 changes cash500 to438 and quantity10 to15/full basis100 to162; sale3/gross45/fee1 changes cash to482, quantity to12/FIFO basis to132/realized gain14. Failure, read-only, original replay and same-generation cash ownership guards are covered.
- Closed wire/scope/trusted-basis/native review consumers are updated. Scoped strict lint/format and regenerated graph passed. Native trade forms and actual positive buy/sell journeys remain separate work.


### Exact named cash-budget review composition

- Public expected red: a duplicated funding-target operation could replace the required new category while the raw cash-budget matcher accepted the intent. Core rejected duplicate identity later; no cash loss was observed.
- The boundary now requires exactly one expected target and budget, plus exactly one matching category only when category creation was requested.
- Independent gated green `planning-cardinality-commit/.local-output/planning-cardinality-independent.log`: five methods in two suites, including24 clock/scope cases and the composition regression, exit 0. Scoped strict lint/format and current-HEAD graph passed.


### Actual-store cash Planning submission regressions

- Adds public UI-controller tests backed by actual SwiftData ledger/review/draft/default stores and the real reviewed executor. The test target now reuses the existing UI module; no production or external dependency is added.
- Budget before-save failure preserves accepted cash and original review until checked abandonment. Assignment and release failures retry exactly one allocation/use, preserve openings/events, and do not resubmit after acceptance. Competing candidates cannot replace an existing pending review.
- Gated green `planning-submission-tests/.local-output/submission-boundary-green-3.log`: three actual-store methods, exit 0. The observer injects a real pre-save failure; no fake accepted financial result is supplied. Earlier compile failed only on the test's defining-module import.
- Test-only expansion needs no behavior red; fixtures retain independent expected journal/allocation/use and cash facts. Scoped strict lint/format and regenerated current graph passed. Overall coverage floor is checked separately.


### Planning raw continuation and fresh-review boundaries

- Test-only public regressions cover all six closed families, accepted owner commands, raw corrections, exact reviewed pointers and owner substitution under the same operation ID. Foreign principal/store/access, generation, locale, units and revision reject; accepted-generation raw recovery retains exact current facts.
- Independent gated green `planning-continuation-commit/.local-output/planning-continuation-independent.log`: twelve Application methods in four suites plus existing Shell/disk cases; exit 0. Fresh unaccepted periods are checked by independent financial definitions because they mint new identities. Accepted original commands are compared exactly.
- Agent targeted merged coverage: Continuation50/50, FreshReview16/16, Review194/196 lines; this is not an aggregate floor claim. No continuation/fresh production behavior changed, so a behavior-red cycle is not applicable. Scoped strict lint/format and current graph passed.


### Reviewed noncash investment opening correction

- Corrects initial quantity/ownership/full cost/date/account/policy through a separate full-basis reviewed operation. Stable opening lot identity survives zero/reactivation. Retained trades/movements/disposals/corporate history or multiple lots require another route. Cash/events remain unchanged.
- Independent gated green `investment-opening-core-commit/.local-output/opening-core-independent.log`: sixteen actual-store methods in eight suites and fourteen Application methods in six suites. After trusted-basis guard refactoring, `investment-opening-core-final-commit/.local-output/opening-basis-green.log` passed eighteen methods in ten suites and thirteen Application methods in seven suites, exit 0.
- Exact0.0001 and128-scale ownership, foreign/stale/wrong-lot/currency/date, compound operations, actual before-save/read-only/lost-ack/replay/reopen/private restore are covered. Common review and trusted-basis consumers are exhaustive; no lint suppression was added.
- Higher native10→12/cost100→0.0001 review/save/Done/relaunch/single-owner/cash500 journey passed in869.258 seconds. Scoped strict lint/format and graph passed. Native UI/parser are separate commits; hidden/RU/iPad/native fault branches remain unverified.


### Actual Difference card renderer regressions

- Ten existing fixture variants render through SwiftUI ImageRenderer and native Vision: positive/negative exact values, hidden disclosure, incomplete one/multiple currencies, Russian, long names, dark estimated page, empty and error. A same-content narrow/wide case checks complete text and vertical adaptation.
- Agent gated `a-difference-render-line-pixels.log` passed two parameterized methods/ten variants in74.170 seconds; frozen import-only build passed separately. Root reviewed the hidden render and all three test files, with scoped strict lint/format and current graph passing.
- Vision locates text lines and reads their original pixels; no currency/digit substitution, expected-word dictionary or expectation-based retry. Initial full-image OCR failures were retained as diagnostics, not product defects or passing evidence.
- Test-only existing behavior needs no feature red. These macOS render tests do not prove iOS Dynamic Type, VoiceOver, menu actions or installed-app integration. The actual frames remain inspection artifacts; no snapshot baseline is recorded or accepted.


### Exact readable record CSV projection

- Public red followed actual accepted opening/expense/counterparty records. Independent gated green `record-csv-commit/.local-output/csv-independent-2.log`: two methods, exit 0, including an independent quoted CSV reader and empty accepted book.
- Nineteen stable columns retain canonical exact amounts beyond binary64 integer precision, ISO currencies/dates, IDs and lifecycle state. Each row is an original opening or account movement; repeated component facts are not independent expenses.
- Every nonempty freeform account/counterparty/note receives a permanent literal [text] marker before RFC quoting. Original stored text is unchanged. Output has an incremental64MiB bound. It omits draft/preferences/revision history and is not a restore archive.
- Scoped strict lint/format and regenerated graph passed. The first Root attempt targeted a later archive initializer; current-schema callers were corrected without changing record assertions. Native format choice/file delivery and spreadsheet coercion remain unverified.


### Native investment owner and manual valuation routes

- Capital opens real noncash holding creation/detail and manual price review/correction. Original quantities, ownership, full basis, ISO currency and observed date remain visible; exact capital amounts use the shared formatter. Input labels wrap vertically.
- Native positive `investment-native-owner-price-positive-2.xcresult` passed154.734 seconds: cash500, quantity10/full basis100/ownership50%, quote20 to owned value100, relaunch and quote25 correction to125, with cash/quantity/basis unchanged.
- Real first-create sub-cent workflow red62.139 seconds rejected valid0.0001; exact capital parsing and detail now passed78.625/77.862-second native runs while preserving cash500. The ordinary cash parser remains unchanged.
- Current unsigned SDK/native integration compiled these source paths. Scoped strict lint/format and current graph passed; reviewed standard EN captures are legible. This commit retains only owner/price tests; trade and opening-edit route tests are committed with their own UI. RU/largest/iPad/hidden/failure visual acceptance remains open.


### Investment asset metadata correction preparation

- Captures the original asset and full source basis; explicit name/symbol/unit/precision changes keep identity/kind, quotes, selected quote, source freshness, corporate facts, holdings and cash unchanged. Core preflight rejects incompatible retained quantity precision.
- Agent public unavailable red preceded implementation. Independent gated `investment-metadata-core-commit/.local-output/metadata-independent.log` passed one public method in one suite, including unchanged price/holding/cash, incompatible precision and stale/foreign source checks.
- Scoped strict lint/format and regenerated graph passed. The real native missing-Edit route red passed setup/detail and failed at the expected absent command in94.342 seconds. Native metadata UI/save/relaunch is the next slice.


### Native original investment opening Edit

- Detail opens exact original fields, separately shows original/corrected quantity, ownership, basis/date/currency/account/policy, and retains the same reviewed candidate before Save. Original unknown outcomes use checked retry/discard; accepted facts remain inspectable. Display-only space name comes from existing ShellState; financial authority remains the captured full basis.
- Missing-route native red88.796 seconds followed real noncash owner creation. Native route82.157 seconds and first-create sub-cent77.862 seconds passed. Full correction `investment-opening-correction-native-green-4.xcresult` passed869.258 seconds:10→12,100→0.0001,50% unchanged, original facts, checked Save/Done, cash500, relaunch, one owner, reopened exact cost.
- A fixture initially tapped the lazy Done row before scrolling; bounded scrolling corrected it without changing any financial assertion. Several iOS27 animation-idle waits made the final run slow. Standard EN/dark editor/review/Saved captures received independent review; Root inspected reopened0.0001 detail.
- Main-only unsigned both-architecture build-for-testing passed (`opening-main-sdk.log`), avoiding a dependency on unfinished Data UI. Scoped strict lint/format and current graph passed. Native hidden/RU/largest/iPad/date/account/policy/fault cases remain open.


### Native reviewed investment Buy and Sell

- Capital detail opens explicit side, original scoped cash account, exact quantity/gross/fee/date and cost-policy review. The same candidate is retained before Save; failure/check/discard uses its original operation and digest. Actual ledger acceptance preserves one linked cash event and lot history.
- Missing Buy native route red preceded implementation. Real native DatePicker selected yesterday; investment-buy-sell-native-positive-1.xcresult passed173.924 seconds: cash500→438→482, quantity10→15→12, FIFO basis100→162→132 and realized gain14, followed by relaunch and original-owner detail. Bounded scrolling finds lazy Done without weakening financial assertions.
- Root inspected buy/sell review and accepted detail captures: visible standard EN/dark values and actions are readable. Lower review rows require normal scrolling. Unsigned main-only both-architecture build-for-testing passed trade-main-sdk-retry.log after a disk-full lipo failure; only completed generated caches were removed. Scoped strict lint/format and regenerated graph passed.
- Retained common-review projection/selection completeness, other cost policies, hidden/RU/largest/iPad and native fault acceptance remain open. This bounded route does not close all Capital or inventory work.


### Native asset metadata Edit and original/proposed review

- Capital detail opens explicit asset name/symbol/unit/precision correction, captures full basis and original revision, explains effects on every holding, and retains the original command before separate Save. Incompatible precision and unknown outcomes preserve their reviewed input.
- Native absent-route red94.342 seconds preceded implementation. iOS27 Edit route passed82.287 seconds. The preserving-financial-facts test first saved successfully but lost its upper quantity row after Done; bounded upward navigation restored the original detail assertions without changing them. A later iOS27 rerun was cancelled because keyboard actions repeatedly waited60 seconds for animation-idle notifications; no acceptance is claimed for that run.
- The identical test on a fresh dedicated iOS26.5 iPhone17 passed215.861 seconds: corrected name/CORR/units, cash500, quantity10, ownership50%, full basis100, selected price20 and owned value100, one holding, relaunch and reopened editor values. SDK27 compiled the unchanged app/test binary for deployment26.
- Root inspected light review/Saved and reopened selected-price captures. Their visible rows are legible; lower rows require scrolling. The editor capture has a transition/crop limitation and is not full appearance acceptance. Scoped lint/format, regenerated graph and narrow strict OpenSpec validation passed. Source hidden masking is reviewed; native hidden/RU/largest/iPad/fault and retained-common-review rendering remain open.


### Real Simulator Keychain validation host

- Unsigned native delivery red failed before retention: actual securityd returned -34018, no application-identifier/access-group entitlement. The same real device-only Keychain implementation was kept.
- Command-routing red then green requires local ad hoc CODE_SIGNING_ALLOWED=YES/CODE_SIGN_IDENTITY=- and empty DEVELOPMENT_TEAM only for installed-app tests; unsigned build/analyzer/snapshot-recording lanes remain their compilation/render boundaries. Six worker-command tests and sixteen lane tests passed.
- Fresh DataCleanNoTeamDerivedData build-for-testing passed with three actual entitlement-packaging steps, no local signing assignment/profile, Signature=adhoc and TeamIdentifier not set. Independent review accepted the absence of a certificate/provisioning/paid-team prerequisite; the SDK-generated simulated app-ID prefix is not a team-signing assertion.
- The fresh signed native binary/isolated namespaces passed encrypted original-file relaunch and byte-verified delivery101.786 seconds, CSV delivery46.142 seconds and scoped deletion48.834 seconds. A separate restore fixture stopped at a lazy review row before scrolling and remains under repair; no restore credit is taken from that run.
- Strict OpenSpec and targeted source checks passed. The wrapper check earlier passed2419 Python tests, project/skills/color/privacy; one deletion test line-wrap stopped its original invocation. Corrected full lint and the remaining complete package phase passed2537 reported tests/494 suites with production coverage93.41% above unchanged93.08%. No store/device publication or live provider claim.


### Exact retained investment review presentation

- A public retained-opening/trade refusal red and later metadata refusal red preceded exact reconstruction. Final frozen public gate passed5 Application methods/2 suites (6 cases) plus2 capital formatter methods/1 suite. The original command, basis, prepared time, IDs and selected lots are preserved; stale/unit/compound/mixed-quote changes reject.
- Shared review reuses native original/corrected opening, projected trade and original/proposed asset facts. Noncash full cost and rational gain use exact capitalAmount; explicit selected lots/acquisition dates remain visible. Metadata keeps the selected price. Generic user-controlled owner names mask in hidden mode.
- Actual native real-storage-failure/relaunch review passed211.888 seconds on dedicated iOS26.5: original10/100, corrected12/0.0001, original retained review accepted once, cash500 and ownership50% preserved after another relaunch. Root inspected its exact corrected-cost/account/policy/Saved action capture.
- The first native failure test instead saved because the test-only executor's in-memory setup counter reset on relaunch. It now checks the actual stored accounts, allows initial setup only on an empty book, and uses a real read-only repository thereafter. No production success/failure branch is mocked.
- Shared unsigned SDK followed by local ad hoc no-team SDK, scoped strict lint/format, fresh-main graph and strict OpenSpec passed. Native trade/metadata common recovery, hidden/VoiceOver/RU/largest/iPad, quote-only original/proposed facts, Debt projected recovery and raw investment drafts remain open.


### Native scoped local Data and durable original-file delivery

- Settings opens real export/backup/restore/local-book/deletion routes. Composition uses the same real registry-owned SwiftData deferred store with device-only Keychain/AES-GCM protection for capture, delivery and aggregate key/file retirement. Empty/deleted registries mount explicit setup/restore; the deletion receipt stays outside the dismissed financial shell until acknowledgement.
- Current capture includes protected pending restores, complete typed drafts/reviews/cancellations/analysis/preferences and original delivery facts/output history. Partial multibook provenance rejects; readonly imported history never resumes delivery or creates authority, and recovery codes/device keys/credentials are excluded. Record CSV remains an explicit limited readable projection, not a restore archive.
- Public exact55-file freeze passed57 methods/10 suites with real temporary-Keychain/disk/crypto failure, CAS/replay, orphan-key reservation, retirement/late-creation, private restore/reexport and disclosure tests. Root combined package passed2537 reported tests/494 suites, coverage93.41% above unchanged93.08%.2419 Python tests and project/skills/color/privacy checks passed; full lint passed after one deletion test line-wrap repair.
- Actual unsigned iOS SDK exposed a missing persisted-authentication preference adapter; adding the existing policy-consistent getter fixed compilation. Unsigned native Keychain failure and ad hoc validation repair are recorded separately above.
- Fresh no-team ad hoc iOS26.5 source passed original encrypted preparation/relaunch/same ID+code/verified delivery101.786 seconds, actual CSV file exporter/readback46.142 seconds, and local deletion/empty relaunch48.834 seconds. Updated current-format encrypted restore review/accept/Open/relaunch passed127.015 seconds. Earlier27 current-scope hidden restore/empty registry runs are separate bounded evidence.
- A native Section identifier overwrote per-original-file UUID action identifiers; moving it to its header fixed actual relaunch selection. Observed iOS26 Save label and bounded lazy-row scrolling fixed test navigation without changing any financial/delivery assertion. Root inspected standard-light verified backup/CSV captures; native hidden/RU/largest/iPad/unknown/deferred cleanup views are still open.
- Fresh development namespace capital-data-native preserves earlier stores and person preferences. No migration/legacy decoder, cloud container, provider credentials, attachment-file backup or remote deletion is added. These remain open inventory boundaries; no broad5.2/inventory closure or live service claim.


### Current native compiler and semantic cleanup

- TDD is not applicable: remove one unused local binding while preserving its availability guard, and one unused test import. No financial, storage or interface behavior changes.
- Fresh unsigned Main test build supplied compiler evidence for all 1242 first-party Swift files. Full semantic analysis reported the unused Foundation import; the owned run was stopped with exit status 130 and is not a passing full-analysis result.
- Corrected exact two files passed strict lint and format. The absolute-path semantic rerun covered both files with zero diagnostics; verify-analysis.py checked the two-file scope against the complete compiler log. A relative-path invocation covered zero files and earns no analysis credit.
- The current subscription integration test build also compiles the repaired source and test fixture. Whole repository and feature checks continue independently; this cleanup does not close native inventory acceptance.
- Clarified that compilation-only Simulator builds are unsigned and installed-app tests use local ad hoc signing.

### Native appearance relaunch UI test

- TDD is not applicable to adding this regression test: the appearance and palette behavior already exists, so the test was written against shipped behavior. The first run was red only because the test named the removed Copper palette; the app offers slate, sage, stone and graphite. The test now selects Sage.
- `xcodebuild test -only-testing:VeyrandiUITests/NativeAppearanceTests` on a dedicated iOS 26.5 iPhone 17 Pro Simulator passed: `testSelectedAppearanceSurvivesRelaunchAndReachesLockWindow` (55.9 s, TEST SUCCEEDED). It covers an app Dark override while the OS is light, the Sage palette, survival across relaunch, and the separate lock window keeping the override.
- `python3 tools/verify-project.py` confirms the tracked project now lists the test file. The full `check.sh` was not green before this commit because the stale project failed `test_verify_project`; other failed workers were not triaged and are not claimed as passing.

## Bookkeeping (2026-11-02)

- 4.2a and 4.2b had stale checkboxes. Their bounded behaviors are recorded above
  ("Native expense-limit budgets", "Native savings goal owners and progress",
  "Native explicit goal cash assignment"). The editors exist in
  `Sources/VeyrandiUI/Planning/` (`NativeBudgetDetail.swift`,
  `NativeCashBudgetForm.swift`, `NativeGoalForm.swift`, `NativeGoalDetail.swift`).
- 3.2 stays open. Grouped Trash and restore exist (evidence "Native reviewed
  grouped Trash and restore"; `TransactionsRoot.swift`), but split, attachments
  and location are not delivered in the native record detail.
- 4.2c stays open until its two-period attribution and recovery checks are
  confirmed against its full wording.

## Bookkeeping (2026-11-05)

- `mockup-gap-audit-2026-11-05.md` compares the mockups with `7506a713`. It is static analysis and gives no behavior credit.
- No checkbox changed. Evidence keeps native checks open for 4.3d and 4.3e, and 4.2c and 4.2d are not confirmed against their full wording.
- `tasks.md` gains dated status lines and bounded unchecked tasks for gaps that its broad tasks did not name.
- Rows that are proposals or need an owner decision did not become tasks.
- Outside this change, `openspec/specs/app-shell/spec.md:325` and the `Status: Planned` text in `docs/purchase-decisions` also disagree with the code. They are unchanged.

## Task 6.1: model check, profile detail, failure recovery (2026-11-05)

- Boundary: the model still selects fact IDs and writes no prose. The free conversation stays in 6.2.
- Model check: `NativeAIRouter.readiness` blocks a model that the list does not have. It reads a missing list or a list older than 7 days once, and blocks when that read fails. `prepare` and `perform` both use this check, so a blocked model reaches no provider.
- Recovery: `NativeAnalysisFailure.recovery(attempt:)` gives each failure one action. A rate limit gets one visible retry as a new run on the same route. After a route change, only a new review can send facts. The short route promise appears only with a retry or a route action, not with a rejected key.
- Refused state: a declined request has its own status and text, and Change account context.
- Profile: the model detail has capabilities, price, recipient, payer, retention, and Use this model. The provider page has the key check time, recipient, and payer.
- Red, before implementation: `swift test --filter 'NativeAnalysisFailureActionTests|NativeAIRouterModelCheckTests|NativeAIRouterReadinessTests|NativeAnalysisSessionBehaviorTests|modelThatTheListNoLongerHas'` exited 1 on assertions in 15 tests, in three targets.
- Green: `swift test --filter 'NativeAnalysisFailureActionTests|NativeAnalysisRecoveryTests|NativeAIRouter|NativeAnalysis|NativeAISettings|ShellCatalogTests'` exited 0 with 131 tests in four targets.
- Cancelled and unsupported states: session tests cover a stop after the run is saved, a stop before it is saved, and an unsupported language. These states offer no retry, and a stop before the save leaves no review to send. These states have no Simulator test.
- Simulator: `tools/test-ios.sh ui` on a dedicated iPhone 17 Pro, iOS 27.0, passed 6 of 6: `testModelDetailAndCreditFailureOfferARouteChoiceOnAskAI`, `testOwnKeyAndModelMakeOpenAITheRouteForEntry`, `testRejectedKeyIsNotStored`, `testAskAIPushesPageAndBackReturns`, `testEnglishReadOnlyAnalysisTextMeetsNormalContrast`, `testCompletedSummaryStartsANewExplicitRequestAndRetainsBothRuns`. Text recognition on the model detail and credit failure captures confirmed their text and order. A provider double replaced real providers, and no real credential was used.
  Note 2026-11-09: `e2df63f5` (free conversation) removed `testCompletedSummaryStartsANewExplicitRequestAndRetainsBothRuns`; this pass is historical evidence for that revision.
- Independent review: it found that Retry could send facts to a route with no review, plus smaller recovery defects. All are fixed except the limit below.
- Limits: AI-assisted entry does not use this model check, so a retired model fails there at the provider. Provider APIs report no workspace name, so the profile shows the payer without a workspace. A stop between the history save and the model call still says the provider may charge. Not run: VoiceOver, iPad, Russian captures, and live providers.

## 2.3 capture and import decisions (2026-11-05)

Task 2.3 stays open. These slices come from audit rows 19, 20, 21, 22 and 24.

- Repeat words and dates: `NativeCaptureParser` reads weekly, monthly, yearly and unclear repeat words in EN and RU, and tomorrow and the day before yesterday. A repeating card never posts from the review; the form records one payment. A date after today starts unchecked.
- Duplicates: a card or a bank row with the same date, amount, kind and name as a record, or a card that repeats an earlier card, stays out of the save until Keep both. A trashed record does not match.
- Invoice: the Recorded answer dates the record today and clears the question. An unanswered invoice does not save.
- Availability: `NativeCaptureMethodState` gives one state for analysis off, microphone off and speech unavailable. The chooser reads it again when the person returns from Settings. An unavailable method opens the cause, the fix and the form.
- Balance: review and result lines use the ledger balance rule: a row before the opening or after the balance date does not move a line. Hidden mode shows no line.
- Undo import: one Trash group holds the records, and the batch accounts and categories that nothing else uses are archived. Restore from Trash brings back the records with their archived accounts and categories, so the records stay visible. The same file imports again after Undo; a row trashed alone stays Already imported.

Red: `swift test --filter "NativeCaptureParserTests|NativeCaptureReviewTests"` failed on the new repeat and date tests. Then the filter with the decision, method state, undo and import session suites failed on 2 runs of 18 and 51 tests, with 20 and 23 issues, against temporary skeletons, including the denied microphone and failed retention paths. The run also found a future-dated receipt fixture, which now uses a past date.

Green: `swift test --filter "Capture|Import|NativeAI"` exit 0: Swift Testing runs of 75, 13, 89, 56 and 97 tests, 0 issues. `xcodebuild` of schemes `VeyrandiUI` and `VeyrandiIntegrations` for the generic iOS Simulator (arm64): succeeded. `swiftlint` on changed files and `tools/screen_text_lint.py --check`: no findings.

Gaps: no Simulator run. The disk had about 3 GB free, so the app was not built, and native layout, VoiceOver and the Settings return were not observed. `./tools/build.sh` stopped on `Mkdtemp` with a full disk. Undo is available only on the result step, because the import command is not kept after the sheet closes. If an older import is restored from Trash after the same file imported again, both copies stay. On the on-device route a missing model still uses the exact parser, so there is no device-not-ready state.

## Task 4.2g: budget rules, funding proposals and moves

- Rules: `NativeCashBudgetRule` gives an envelope a manual, refill, fixed, recurring or by-date rule, with priority, minimum reserve and protection. Unreadable rule text is refused at save. A protected envelope is stored as target purpose `protectedReserve`.
- Proposals: one reviewed command accepts all selected lines. Higher priority goes first. A request that does not fit suggests 0. A shortage suggests no money and refuses the proposal. A changed request gives a conflict. A slot that received money requests only the rest, so a second review does not pay twice.
- Moves: one reviewed command moves assigned money to another envelope or period and stores the link. A protected source or a protected destination needs a confirmation, and a changed amount or destination clears it. A minimum reserve cannot be breached. A backing shortage refuses the move.
- Replay: the same operation returns the accepted result. A stale basis gives a conflict. Reopened stores keep the proposal, the move and the link.

Red: the new tests did not compile first. Five move tests then failed on `funding use requires destination review` until catalog validation read the stored link. A mutation that removed the subtraction of received money failed `partlyPaidSlotAsksOnlyForTheRest` and `repeatedReviewOfAPaidSlotRequestsNothingForEachRuleKind`; the source was restored.

Green: `swift test --skip-build --filter "NativeCashBudget|NativeFundingUse|NativePlanningDraft|Funding|LedgerRestore|ArchiveTests"` exit 0: Swift Testing runs of 19, 41, 129 and 37 tests. `./tools/test-ios.sh ui VeyrandiUITests/NativeCashFundingTests` exit 0: 1/1 test passed on a dedicated Simulator (rule, proposal and move stay accepted after relaunch). `python3 tools/screen_text_lint.py --check` exit 0. A money review ran; its findings were fixed and each has a test.

Gaps: the three kept renders were not visually inspected. VoiceOver, Dynamic Type, Russian layout and iPad were not observed. The proposal covers the period that contains today; later periods stay manual. A `recurring(ScopedReference<RecurrenceRule>)` target is refused as unsupported by the native editor. The work has two commits by layer, not one for each behavior.

## Widget configuration, palette, envelopes, and links (task 8.1, 2026-11-05)

- Red: `swift test --filter "SystemSurface|NativeUpcomingDue"` with the selection, the envelopes, the month link, and the space switch temporarily disabled: exit 1, 16 issues in 37 tests, and 2 issues in 9 tests.
- Green: the same command on the restored code passed 52 tests (37, 9, and 6).
- Build: `xcodebuild -scheme Veyrandi` for a dedicated iOS 27 Simulator succeeded on the merged tree.
- Native, iPhone 17 Pro, iOS 27. Edit Widget offers Space and Budget. The budget list follows the chosen space (Travel offers only Holiday), and the widget header then states Travel.
- Native: the large Budget widget lists envelopes with amounts left, "Over 48,40 €" with its symbol, and "4 of 5 envelopes". Snapshots with richer content were synthetic files in the Simulator App Group.
- Native palette: the chart ink pixel is (25, 33, 32) for Sage and (31, 31, 31) for Graphite, equal to the asset values. Choosing Graphite in Settings wrote `palette: graphite` to the host snapshot.
- Native freshness: a host write replaced the synthetic file and reloaded the timeline. The widget of a removed space then showed Personal with "No budget".
- Native hidden mode: the host snapshot had `amountsHidden: true` and no account total or converted value.
- Native link: `veyrandi://open/accounts?space=...` opened Capital, Accounts.
- Not observed natively: a link to another real space, because a second space needs a restored backup (tests cover the routing only); the Live Activity palette (a test covers the content only); Russian text in the edit sheet.
- Not changed: even pace (owner decision), and the Upcoming link, which opens Overview because Planning has no agenda.

## Space deletion copies (task 5.2b, 2026-11-05)

- Decision: the deletion review has "Also delete the iCloud copy". It starts on when sync is on and off when sync is off. The scope is saved before the local deletion, and the request follows the local receipt.
- Red: `swift test` with stubs for the new service and session: assertion failures, 53 and 15 issues.
- Green: `swift test --filter "NativeSync|CloudKitCopyDeletion|CryptoKitSync|NativeDataDeletion|NativeLocalBook"` passed 85 tests (26, 50, and 9).
- Native, dedicated iOS 27 Simulator with a synthetic cloud: `./tools/test-ios.sh ui VeyrandiUITests/NativeDataDeletionTests` passed 2 of 2. The test covers the toggle, the stated limit, an unknown result, Continue with an unsettled copy, and a check on On this device that confirms the copy.
- Unknown results: an interrupted request is saved as unknown before it starts. A check only reads iCloud, and a retry needs an explicit action.
- Exact limit: other devices are not reached and have no outcome, because this construction has no device registry or acknowledgement. The review, the confirmation, and the result state this. A device that finds the zone gone keeps its records and creates no zone until the person turns sync off and on.
- Not observed: real CloudKit. Fakes cover all iCloud behavior, and constructed `CKError` values cover the mapping. Real zone deletion, returned error codes, `configuredWith` timeouts, `userRecordID`, propagation time, errors on other devices, and server retention are unverified.
- Known gaps: without a saved kit, a kept iCloud copy cannot be read after its kit leaves the last device (the review states this). An old retry can delete a newer zone that another device created. A third device can upload under an old key after another device turns sync off and on; this was inferred in review and not traced. An unreadable `copy-deletions.json` blocks a new deletion with a failure message. Without a network at deletion, the first account seen is taken as the owner.

## Jobs, habits, and owned items (task 4.3h, 2026-11-05)

- Red: with the overlap check, shift correction history, and slot correction off, and with the stored form dropping habits, `swift test` failed the correction, overlap, habit correction, and store reopen tests. The mutations were then removed.
- Green, package, before the last merges: `swift test --filter 'NativeLifeRecordsTests|SwiftDataLifeBookStoreTests|NativeLifeBookTests|NativeLifeToolsTests'` passed 24 and 5 tests.
- Green, dedicated iOS 27 Simulator: `./tools/test-ios.sh unit VeyrandiApplicationTests/NativeLifeRecordsTests VeyrandiPersistenceTests/SwiftDataLifeBookStoreTests VeyrandiShellTests/NativeLifeSessionBehaviorTests` passed 23 of 23.
- Green, same Simulator: `./tools/test-ios.sh ui VeyrandiUITests/NativeLifeRecordsTests` passed 3 of 3 on the example store. Job: overlap is refused, a one hour break lowers the estimate from 72.00 to 63.00, and the value and the earlier values stay after a relaunch. Habit: avoided 5.00 becomes consumed 0.00 and stays after a relaunch. Owned item: warranty "not stated" becomes "days left" and stays after a relaunch.
- Exception to "commit each behavior": the three record types share the book, wire, and catalog files, so they landed in one feature commit.
- Not observed: reminder permission and delivery, because the example store has no scheduler; iPad layout; screenshots were not inspected.
- Known gaps: the Overview work insight editor still uses typed inputs; wishlist hours are not connected; an owned item has no goal basis or files of its own, so proof is the linked purchase record and its attachments; each job and habit uses one currency; habit corrections keep no history; the form has no interval or yearly schedules.

## Analytics lead, reports and purchase entries (task 4.4a, 2026-11-06)

- Red: `swift build --target VeyrandiApplicationTests` exited 1 without the report types. After a review, `swift test` failed the new tests for future-dated periods, accounts without a rate, the week that ends today, and estimate marks.
- Green at `f800bcbb`: `swift test --filter 'NativeAnalytics(Scope|Report)Tests'`, exit 0, 18 tests.
- `e1875f4d`: `swift test --filter 'NativeAnalytics(Scope|Report)Tests|NativeOverview|OverviewProjection'`, exit 0. `./tools/test-ios.sh ui` with `NativeAnalyticsRootTests` and `ShellToolbarTests` on iPhone, exit 0.
- iPad: `NativeAnalyticsRootTests`, 6 tests, exit 0 before the merge and at `f800bcbb` with a temporary tree capture in the shared helper that did not fire. It failed twice at `e1875f4d` in `testCategoriesReportFiltersByAccountAndTheChipRemovesIt` with "The tab of analytics must exist." The failure occurs in `selectShellRoot`, before Analytics. The cause is unknown.
- The UI tests cover source navigation, the return to the Analytics root, the account chip, and hidden amounts.
- Not run at `f800bcbb`: iPhone UI tests. Not covered by a UI test: Analytics > Trips > trip > linked record, and the custom range in the filter sheet.
- 4.4a stays open: Personal facts row and New marks on insights.

## Occurrences and repeating payments (task 4.2e, 2026-11-06)

- Scope: persisted `Obligation` and `CalendarOverride` occurrences and repeating payments that are not subscriptions; Approve, Skip, Postpone, Record early, Undo and record links; Planning block, rule sheet and record `Plans` section. `NativeOccurrenceAgenda.occurrences(in:window:asOf:)` is the query for task 4.2h.
- Red: repository and native tests were observed red before each behavior. The 5 tests of the last review batch failed with the source diff reversed and passed with it.
- Green, package: `swift test --filter 'NativeRepeatingPaymentTests|NativeOccurrenceSubmissionTests'`: exit 0, 23 and 6 tests. The repository tests read each result through a reopened store, so they prove relaunch. The submission tests prove save failure, retry without a second record, abandon, clear of a failed command, stale conflict and Undo.
- Green, native, dedicated iOS 27 Simulator: `./tools/test-ios.sh ui VeyrandiUITests/NativeRepeatingPaymentTests`: exit 0, 1/1. The test creates a rule, uses each occurrence action, including Record early, and relaunches.
- Independent reviews: a money review and a general review, then a review of the fix patch. Confirmed findings were fixed with tests.
- Not observed in the Simulator: Link and Unlink, Pause, Resume and End, and the failed-save and Discard views. No RU, largest text, VoiceOver, iPad or rendered design review.
- No direct test: the form's kept schedule, the hidden name, and the failure and Discard views.
- Known gaps: Restore after leaving the page returns to the rule's values and loses an earlier change, because Core rejects a skipped override with values. An edit cannot change the payment day. A covered payment, also a fully paid one, blocks a currency edit from a date on or before it, with only the generic form message.
- Handoff differences at low severity: Resume has no confirmation; End has one date picker, not After this payment, Today and On a date; the Planning row shows an amount (MA-9 shows none).

## Backup attachments (task 5.2a, 2026-11-05)

- Audit: confirmed. The archive had no attachment field, and the reviews said attachments were excluded. The restore review did warn, so that part of the audit was wrong.
- Decision: encrypted backups keep attachment content. Readable exports and retained delivery rows do not. Imported source history does not copy content.
- Red, before the restore install: `swift test --filter NativeBackupAttachment` failed "An attachment returns with its record after an encrypted backup and a private restore" at `attachments.first`.
- Red, with the checks turned off: the partial-backup test failed with 3 issues, and the checksum test failed with 2 issues.
- Green, on c7ff2c84: `swift test --filter "NativeBackup|NativeAttachment|SwiftDataAttachment|NativeEncryptedRestore|NativeDeferredDelivery|NativeOperationalProtection|NativeProtectedCapture|NativeRestore|NativeDataDelivery|NativeDataArchive|NativeDataCapture|NativeLocalRegistry|NativeLocalDataRegistry|NativePendingRestore|NativeDataExport|NativeDataRestore|NativeInterfaceLanguage|NativeConnectorData|NativeLifeBook|NativeOverviewArchive|NativeDataDeletion|NativeSyncCopyDeletion|LedgerRestore"` exit 0 (81, 41, 96, 4, and 4 tests).
- Native, dedicated iOS 27 Simulator, on 6d124ef8: `./tools/test-ios.sh ui VeyrandiUITests/NativeBackupTests/testVerifiedEncryptedBackupHasAReviewedRestoreRoute` passed 1 of 1. This run was not repeated after the later merge of the budget work, which changes restore rules but no backup screen. The host tests above were repeated.
- Other checks: `tools/screen_text_lint.py --check` exit 0; `./tools/openspec.sh validate complete-native-ui-inventory --strict` valid; `tools/verify-project.py` matches. `./tools/lint.sh` exit 2, with errors only in files from other sessions' work on `main`.
- Refusal: tampered ciphertext, content that does not match its descriptor, and an authenticated backup without content are refused at open and again at install.
- Not observed: the Simulator test shows the attachment count with 0 attachments. Host tests cover an attachment that survives restore; no native run does.
- Known gaps: the backup is one whole-file envelope with a 128 MB limit, which is about 95 MB of attachments; more needs a streamed format. The restore screen shows one general failure message. An interrupted restore carries its ciphertext into later exports, so "too large" can occur when removing attachments does not fix it. Retained backup rows have no cleanup on the device, about 1.78 times the file for each backup, and a retained total over 320 MB is an untested edge. The "Original file bytes" viewer is gone; evidence now shows size and SHA-256.

## Native interest-bearing debt, payoff plans and corrections (task 4.3f, 2026-11-05)

- Scope: interest terms and minimum payment in the debt form, next-payment timeline from Core `DebtPayoff*`, retained payoff plan and story, waiver, dated fee, dated rate change, and settlement reversal. Each correction has its own review, one save and recovery of an unknown result.
- Red: slice 1 was a compile red. The tests of slices 2 to 4 were written together with their code, so those slices have no separate red. Eight behavior tests from the money review were observed red first (8 issues in 24 tests), and the new UI test exposed the review sheet that showed Save without facts. All are fixed.
- Money review fixes: a backdated rate or policy that makes the debt unreadable, a waiver before a later payment that creates credit, two pause checks, a digest without debt identity, a future-opening debt that did not stale the plan, omitted unpaid interest, per-debt rounding of the remaining amount, and the month count.
- Exact values: 1,000.00 at 12 % with a 250.00 minimum shows payments 250.00 four times and a last payment of 25.65. After a 100.00 waiver, a 5.00 fee and a 10 % rate, a 500.00 budget pays 915.90 in two months with 10.90 interest. Core posts interest in whole minor units at each payment.
- Package: `swift test --filter "NativeDebt|NativeInterestDebt|LedgerWireCapital|Localiz|LedgerCommand|DebtPayoff"` passed. Repository tests cover relaunch, archive and restore with fee, rate, waiver, repayment, reversal and plan.
- UI: `./tools/test-ios.sh ui VeyrandiUITests/NativeDebtInterestTests VeyrandiUITests/NativeDebtTests VeyrandiUITests/NativeDebtPrivacyTests` on a dedicated Simulator passed 4 tests, exit 0. The interest flow covers the timeline, a refused rate on a settled date, the corrections, the retained plan after relaunch, a stale plan after a repayment, and a reversal that returns the debt to 900.00 and cash to 500.00.
- Open: the Capital debt row text needs `CapitalRoot.swift`. A rate change has no per-term day count because Core keeps the policy per debt. A fee has no note. Story schedule rows do not link to the debt. A plan covers one currency and discloses the debts it excludes.
- Not checked: RU, largest text, VoiceOver and iPad for these screens. The screens were read with text recognition of the test screenshots, not by visual inspection.

## Members, roles and enforced access (task 5.2c, 2026-11-05)

- Scope: Owner, Editor and Viewer on a zone-wide `CKShare`; invitation, revocation, role change, removal, join and leave; key rotation; `SwiftDataLedgerRepository` and `NativeDataSnapshotService` enforce the role. Design: `docs/architecture/security-and-recovery.md`, "Selected shared-book design".
- Red: `swift test --filter NativeSharingTests` with the write check, role checks, expiry checks, rotation and upload stop left out: exit 1, 20 issues in 10 of 23 tests. `NativeDataCaptureRoleTests` before the export check: 2 issues.
- Green: `swift test --filter "NativeSharingTests|NativeDataCaptureRoleTests|NativeSyncEngineTests|NativeSyncSessionBehaviorTests|NativeDataDeletionCopiesTests"`: exit 0, 67 tests.
- Independent review: 18 defects before the fixes. Fixed with tests: rotation race (saves now name the version they read), stale owner devices, revoke after accept, re-invite of a person on the share, failed rejoin, rejoin that erased sync progress, unauthenticated grant fields, unknown epoch, and false removal. Fixed without a test: Business CSV role check, cold-launch link, and the banner after a removal.
- Native, dedicated iOS 27 Simulator with a synthetic authority: `./tools/test-ios.sh ui VeyrandiUITests/NativeSharedAccessTests` covers the Viewer banner, the Members page without Invite, and Leave with its result.
- Privacy review: no change to the privacy manifest, usage descriptions, entitlements or Info.plist. The link holds the book name, because the preview must name the space; the link is as private as the channel that the owner selects.
- Not observed: all real CloudKit sharing. Fakes stand in for participant lookup, share save and URL, `shareMetadata`, `accept` without `CKSharingSupported`, read-only enforcement, the error of a removed person, deletion of a zone-wide share by a participant, `participantID` after save, the `share-directory` record under `.ifServerRecordUnchanged`, and schema creation in the development environment. Two real iCloud accounts are necessary before this task can close.
- Known gaps: screen controls still show for a Viewer, and the write boundary refuses them (other sessions are changing these screens). A failed join whose cleanup also fails can pass expiry on a later retry. A failed invite cleanup can leave a person on the share without a grant. A member who deletes the local book stays on the share. An owner who turns off sync on the last device strands members until a kit join. An editor can delete zone records or overwrite the directory: authentication detects the overwrite, not a deletion. A link received with no open book, or with the example book, is dropped. Administrator, own-record edit scope, ownership transfer and F-071 quotas do not ship.

## Purchases and access (task 5.2d, 2026-11-06)

- Scope: StoreKit 2 purchase, restore, verification, expiry, grace, billing retry, refund, family and Ask to Buy states behind `NativeAccessStore`. `NativeAccessEvaluation` grants access only through Core `EntitlementEvidence`, and stores no right. The page is Settings, Purchases and access.
- No capability is gated. `NativeAccessCatalog.release` is empty, so a release build asks the Store nothing and shows "Nothing is for sale yet."
- Red: `swift test --filter NativeAccessEvaluationTests` with a skeleton rule: 20 issues in 11 tests. StoreKit tests with a stub adapter: 12 tests, 14 issues.
- Green on merge `e9a1615e`: `swift test --filter NativeAccess -j 4`: exit 0, 23 tests. `tools/test-storekit.sh` on a dedicated iOS 27 Simulator: exit 0, 13 tests, with a verified and an unverified transaction from the local configuration. `./tools/test-ios.sh ui VeyrandiUITests/NativeAccessUITests`: exit 0, 1/1.
- `swiftlint` and `swift-format` pass on the changed files, except `App/NativeAppView.swift`. Its file length, `mount` body length and line 344 also fail on `main` without this work. `python3 tools/screen_text_lint.py --check`: exit 0.
- Independent review found defects, now fixed with tests: stale reads, reads lost during the first read, a partial read, a malformed transaction, a trial for a returning subscriber, and the group status of another product. These new tests were not observed red.
- Privacy review: no change to the privacy manifest, usage descriptions, entitlements or Info.plist. The price follows Hide amounts. No log holds purchase data. The test catalog exists in DEBUG only.
- Failed run: a simulated `.purchase(.productUnavailable)` error made `product.purchase()` never return, and the run stopped after 91 minutes. The test now uses a simulated network error with a 30 s bound. This StoreKit Test behavior was not investigated further.
- Not observed: App Store sandbox or real purchases. StoreKit Test cannot simulate a family-shared transaction, so family states are covered at the evaluation level only. The status guard for another product in a subscription group has no multi-product test. RU, largest text, VoiceOver and iPad were not checked for this page.
- `tools/test-storekit.sh` is not in the `test-ios.sh` lanes or CI.
- Known gaps: the status can show Active while Core denies the grant if the device clock is behind the purchase date. `product.purchase()` has no explicit scene for iPad windows. Prepaid products grant nothing until a duration is decided.
- Needs the owner and App Store Connect: product IDs, prices, the capabilities that are paid, the subscription group, the grace period, Family Sharing, offers, terms and privacy links, sandbox verification and the privacy label.

## Native Shortcuts and Siri actions (task 8.2, 2026-11-06)

- Red: the first iOS build did not compile, because `Tests/VeyrandiApplicationTests/Automation` used Application types that did not exist yet. This is a compile failure, not a failed behavior assertion. Later failures of `VeyrandiUITests/NativeAutomationActionTests` came from test setup (auth argument, Settings sheet, row below the fold).
- Green: `swift test --filter NativeAutomation` passes (14 tests, exit 0). `./tools/test-ios.sh ui VeyrandiUITests/NativeAutomationActionTests` passes (2/2, exit 0). `./tools/lint.sh` exits 0.
- Record actions: the action validates its input and gives it to an in-memory inbox. The host app saves a draft and opens review in Add. Only the form Save writes. Amounts never go in a URL.
- Interruption: the UI test ends the app before review, relaunches behind the app lock, and sees no draft content. After unlock, the same draft is in Add with the same amount.
- Find: `FindFinanceItemsIntent` reads a catalog that the host app writes with complete file protection. App lock and the example book remove the catalog. Hidden mode strips amounts. Truncated or inexact results give no total.
- Hub: `native.settings.shortcuts` lists only registered actions, in English and Russian, and shows no install state.
- Not observed: Siri and the Shortcuts app did not run any action. The UI test enters through a debug launch argument at the real inbox. For this reason 8.2 stays open.
- Known gaps: purchase plans are not in Find. Text search matches names, not notes of categorized records. Future-dated records are not in Find. With the app lock on, the new actions offer no entities. A request is lost if the app ends before the ledger mounts, and nothing is written. A request for a book that is not mounted waits in memory. Detailed-component records are not listed and mark results as truncated. A catalog can stay until the next trigger after a book or example swap. The request alert can stay hidden while a sheet is open. Actions have no `parameterSummary`. App Shortcut phrases have no Russian text.

## Native noncash positions, portfolio review, investment actions and Capital lead (task 4.3g, 2026-11-06)

- Scope: noncash assets and liabilities with retained dated valuations, portfolio review with allocation targets, reviewed stock split, quantity correction and distribution, and the Capital root lead with its sections.
- Red: the feature tests were a compile red only (`.local-output/capital/red-actions.log`). Three money review defects were observed red first (3 tests, 5 issues), then green. All feature behaviors are in one commit because the enum and wire changes depend on each other, so "commit each behavior" holds only for the review fixes.
- Money review fixes: a pre-split price no longer values the new quantity, a restored position keeps the row that it duplicates, and the cash of a distribution changes only through a reviewed command. The review was static and did not read all of the diff. It was not repeated after the fixes.
- Exact values: 500.00 cash plus a 1,000.00 noncash asset shows 1,500 net worth. A half owned holding is valued 500 before a split, unknown after it, and 500 after a new price of 50. No document states the pre-split rule; this is an implementation choice.
- Package: `swift test` on the merged tree exited 0. On one earlier tree the only failure was the FX timing test `hugeBodyInChunksIsReturnedQuickly` at a machine load of about 67; it passed alone (17 tests).
- UI, merged tree: `./tools/test-ios.sh ui VeyrandiUITests/NativeCapitalRecordsTests VeyrandiUITests/NativeTradeReversalTests VeyrandiUITests/NativeDebtTests VeyrandiUITests/NativeFinancialCaptionContrastTests` passed 4 of 5 tests, exit 1. The failure is `testCapitalDebtRegularValuesMeetLightContrastFloor`, which expects a `native.debt.interest` zero row that `NativeDebtDetail` hides. This change does not touch that row.
- UI, before the last merge: the investment, opening, metadata, debt interest and debt privacy classes passed after scroll steps were added, as did the largest text test. They were not repeated on the merged tree. One opening test failed in the first run while it crossed midnight and passed in the next run.
- Open: no reversal of a corporate action, no valuation correction or noncash archive, no growth assumptions or capital growth scenario, no holding image, linked position account or include-in-net-worth control for holdings, no price history, quote selection or freshness setting, no retained snapshots, and a valuation basis sheet in place of the full Capital basis page. The debt row text belongs to 4.3f.
- Not checked: RU, VoiceOver and iPad for these screens.

## Entry forms: foreign amounts, Refund, Save as template, Duplicate and Undo (task 2.4, 2026-11-06)

- Scope: foreign-currency expense and income with Currency and Rate levels, the Refund form type, Save as template, record Duplicate, and the Undo notice. Record payment and the planned payment type were excluded until 4.2e, so 2.4 stays open.
- Package, on merge `092d976e`: `swift test --skip-build --filter 'NativeEntry|NativeTemplate|NativeRecord|Purchase|Refund|NativeAutomation'`, all suites passed.
- UI, on merge `092d976e`, iOS 26.5 iPhone 17 Pro, exit 0: `NativeEntryTests` `testForeignExpenseKeepsExactValuesAcrossRelaunch`, `testRefundIsSavedAndStaysOutOfDuplicateAndTemplate`, `testDuplicateAndTrashUndoAreReachableFromTheApp`, `testSaveAsTemplateKeepsTheDraftAndTemplateIsUsable`; `NativeRecordPageTests/testRefundListsNetAndTrashMovesItWithThePurchase`; `NativeTransactionsTests/testSavedExpenseIsSearchableAndCorrectableWithoutLosingQuery`.
- Independent money review: confirmed findings were fixed with tests (derived rate precision, refund edit, foreign purchase refund, foreign template amount, retained rate after a date edit).
- Contract change: a template without an account keeps its amount and currency and opens as foreign. `NativeTemplateRepositoryTests` now asserts this.
- Known limits: a form-entered refund cannot be edited or duplicated from the form; Trash and metadata edits remain. A foreign template stores no account and no rate. Undo covers Trash, batch Trash and metadata edits, not full Edit-form saves.
- Failures not caused by this work, on iOS 26.5: `NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` fails because the second row is below the fold and is not created; this branch does not change `TransactionsRoot`. On base `8cafac97` these six failed: `testManualDraftSurvivesPauseAndRelaunch`, `testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord`, `testRussianCrossCurrencyTransferRetainsCommaInputAndExactBalances`, `testSpendingThisMonthExplainsTheChangeFromExactValues`, `testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy`, `testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy`. They were not rerun on the final revision.
- Not observed: Russian, largest text, VoiceOver, iPad and a rendered design review. The full gate did not run.

## Native record page actions (task 3.2, 2026-11-06)

Delivered: on-record Split and Undo split, in-place Category and Tags, Transactions row swipe actions and menu, Select mode batch Edit, linked refunds, and the deposit Return and Retain sheet. `LedgerEventAnnotations.settles` is the one new stored field, with no migration.

Red: `swift build --build-tests` failed before the implementation because the types did not exist. `swift test --filter` then observed red for the review fixes (5 failures). The UI tests were written with their screens and have no separate red run.

Checks at `36ec20b2`, a dedicated iPhone Simulator, shared build lock:

- `swift build --build-tests`: exit 0.
- `swift test --skip-build --filter 'NativeRecord|NativePurchase|NativeDeposit|NativeEntry|NativeImport|Trash|Restore|Split'`: exit 0, all selected tests passed.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests VeyrandiUITests/NativeSelectionTests VeyrandiUITests/NativeTypedRouteTests`: exit 0, 11/11.
- `./tools/test-ios.sh unit VeyrandiShellTests/NativeOverviewContentSessionTests`: exit 0, 7/7.
- `VeyrandiUITests/NativeTransactionsTests`, the prior revision `c2401586`, with `NativeRecordPageTests`, `NativeSelectionTests` and `NativeTypedRouteTests`: 14/16.

The two failures in that run also fail at base `8cafac97` with the same text: `testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy` and `testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy`. They are not caused by this work, and they are not fixed.

Independent review found these defects, now fixed with tests: an edit below refunds or to another account, a retention counted as returned cash, restore without the cash limit, a refund offered on a foreign purchase, a refund of a split purchase put in one category, Undo import without linked refunds, and batch trip changes to closed trips. Fixed with no automated test: an archived tag blocking Tags in the sheet (the rule has a test), input lost after an unknown outcome, Retry lost by leaving the sheet, and batch Apply closing with nothing written.

Open gaps:

- A foreign deposit does not follow `docs/remaining-financial-calculations.md`. Core requires each movement to equal its own rounded conversion, so shares cannot be summed and quantized once. A last return can be refused for one minor unit (Retain can close it), or the returned cash can end one minor unit short. An exact inverse rate is refused. No native path creates a deposit record until task 4.2f.
- A refund of a foreign purchase is not offered: no accepted rule converts it. A refund of a split purchase starts uncategorized, which is a default and not a contract rule.
- The Split screen omits the mockup's Transfer to account part and per-part notes. Split and Record a refund are not offered while amounts are hidden. Accessibility, Russian and iPad behavior of the new screens were not checked at runtime.

## Record location and task 3.2 status (2026-11-06)

Task 3.2 stays open. Each behavior in its list now exists on the record page, but these items are not closed: the gaps in "Native record page actions", the Split parts that the mockup shows and the native screen omits, and the authority checks listed under "Not observed".

A merge after `ba3804f8` dropped the section "Native record page actions" from this file. The section above restores it and removes the gaps that this work closes.

Delivered: a location can be set, shown and removed on a record, and it survives a relaunch. `Place` moves from the life family to the ledger family. `LedgerCatalog.places` stores places, and `.place` is a ledger command operation with the kind `place` in the archive and in restore. A new place and its record change are one command. Refunds and deposit corrections keep the place of their record. A transfer has no Location row. A viewer sees the row without an action. Mockup: `docs/design/mockups/root-screens.html`, read at `a2e4f371`.

Red:

- `swift build --build-tests` failed because `NativeRecordPlaceResult` did not exist.
- `swift test --filter NativeRecordPlace` with a stub `prepare` that returned nil: exit 1, 12 tests failed.
- With the review fixes removed, the refund and deposit assertions failed. The transfer test failed then only on a fixture error, so it has no clean red.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests`: exit 1, "Switch must be exhaustive" in `NativeReviewedCommandContent.swift`. The package build does not compile this iOS file.

Checks on the sources of this commit, iOS 26.5 iPhone 17 Pro, dedicated Simulator, shared build lock:

- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests`: exit 0, 5/5, including `testLocationIsSetShownAndRemovedAcrossRelaunch` and `testTagsRowSavesAndSurvivesRelaunch`.
- `./tools/test-ios.sh unit VeyrandiShellTests/NativeRecordCommitTests`: exit 0, 6/6. These tests cover Retry after an unknown outcome and after a failed save, a change of input, a rejected preparation and no change.
- `swift test`: exit 1. The only failures are `FXTransportTests` `largeBodyInChunksIsReturnedWhole` and `hugeBodyInChunksIsReturnedQuickly`, which are time limits in a run under load, in files that this work does not change. `swift test --skip-build --filter FXTransportTests` alone: exit 0, 17/17.
- `python3 tools/verify-project.py`: exit 0. `swift format lint --strict` on the changed Swift files: exit 0. `swiftlint lint` on them: exit 0, length and brace warnings only.
- `./tools/openspec.sh validate complete-native-ui-inventory --strict`: exit 1. The only issue is the existing long-requirement warning in `capital-life-models`.
- One temporary UI test, not kept: typed text in the sheet showed 9 Apple Maps suggestions. Choosing the first saved its name on the record. The test then failed its own assertion, because the list still showed results for the first letters and the test expected the typed name. So a suggestion can lag the typed text for a short time; the record gets the row that the person taps. The relaunch step after a chosen suggestion did not run. `NativeRecordPlaceArchiveTests` covers a place with a position through the archive.

Independent review found these defects, now fixed: the shared notice used the wrong condition, a deposit correction and a refund lost the place, a stale choice stayed after an edit, Done did not wait for a pending result, Retry could send an older command after an edit, a transfer offered the row, a viewer could edit, and identifiers used names and not place IDs. After the review, the iOS build also showed that a reviewed place rendered as blank; `NativeCatalogCommandContent` now shows it.

Open limits:

- A result is matched by name and exact coordinates, because `Place` has no map item identifier. A saved place can also appear in the Apple Maps list.
- CSV export has no location column.
- This work adds no Core Location, usage description or privacy manifest entry. Task 4.4b adds them; see "Places report and record location (task 4.4b)".

Not observed: a viewer or shared record at runtime (read-only and the shared notice have code review only), a location correction after replay on a real shared book, Russian, largest text, VoiceOver, iPad and a design review of a render. The full gate did not run.

## Transactions UI tests at the largest text size (2026-11-06)

- Result: `testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy` and `testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy` no longer fail. Both defects were in the tests. The app did not change.
- Cause: the list creates a row only near the window. Commits `ed3b1988` and `76958492` added the Import and Calendar actions above the rows, so the rows moved lower at the largest text size. The income test counted its row before it scrolled, and read Select and the row without scrolling to them. The note test looked for its row toward the start of the list, but after the search closes the list is at its start and the row is below.
- Second cause in the income test: it required `€499,999` as a complete amount, but the screen shows `€499,999,999` and clips the rest. The check now reads the complete visible line. The record page rendered the amount correctly in the retained screenshots.
- Check: `./tools/test-ios.sh ui VeyrandiUITests/NativeTransactionsTests`, iOS 26.5 iPhone 17 Pro on a dedicated Simulator, merge `3105279b` of this patch and main, exit 0, 5/5 tests passed. `swiftlint lint --quiet UITests/NativeTransactionsTests.swift` exit 0. The later merge of main adds only deposit return changes, which these tests do not use.
- Not fixed: `testManualDraftSurvivesPauseAndRelaunch`, `testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord`, `testRussianCrossCurrencyTransferRetainsCommaInputAndExactBalances`, `testSpendingThisMonthExplainsTheChangeFromExactValues` and `NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` were not part of this work and were not run.

## Split part notes, hidden Split and Refund, and record screen checks (task 3.2, 2026-11-08)

Delivered in `e5cfbfd7` and the commit that adds this section:

- A split part can have its own note. `ClassificationSplit.note` is the new stored field, with no migration. The archive, restore and command replay keep it. The record page shows the note under its part. `docs/data-model.md` lists the field.
- While amounts are hidden, the record menu offers Split and Record a refund. Their amount fields show only what the person types now; a stored or prefilled amount stays. The remainder and account total lines show the masked amount, and VoiceOver reads "Amounts are hidden" for them. Part notes are closed. The in-place category list stays closed, as before.
- The amount and note fields of a part have the VoiceOver labels "Amount, part N" and "Note, part N" (RU "Сумма, часть N", "Заметка, часть N"). Before, the amount fields of all parts read only "Сумма".

Red:

- `swift test --skip-build --filter 'NativeRecordSplitTests|NativeRecordLinkArchiveTests'`, with the new parameters and no behavior: exit 1, 2 tests failed. The part note was not stored, and the archive and restore did not keep it.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests/testPartNoteShowsAndHiddenAmountsKeepSplitAndRefund`: exit 1 at the part note field, which did not exist. The hidden steps of this test did not run in red. In the old code, `NativeRecordMoreActions` removed Split and Refund while hidden (`!hidden &&`).
- The VoiceOver labels have no red test. Before the change, the accessibility tree showed `placeholderValue: 'Сумма'` and no label on both amount fields.

Checks on iOS 26.5, dedicated Simulators "Veyrandi 3.2 iPhone" (iPhone 17 Pro) and "Veyrandi 3.2 iPad" (iPad Air 11-inch M4), through the shared slot script:

- `swift build --build-tests`: exit 0. `swift test --skip-build --filter 'NativeRecord|Classification|LedgerArchive|LedgerRestore|LedgerWire|NativeEntry|NativeImport|NativePurchase'`: exit 0, 317 tests.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests` on the iPhone: exit 0, 6/6 at `e5cfbfd7`, and exit 0, 6/6 again after the VoiceOver label change.
- `swift format lint --strict` and `swiftlint lint` on the changed Swift files: exit 0.
- One temporary UI test, not kept, in Russian at the largest text size (AccessibilityXXXL), on the iPhone and the iPad: open Split, type an amount and a note, Use remainder, Confirm split, Undo split, open Record a refund. It passed on both. Observed in the screenshots and the accessibility tree:
  - Text wraps. The only clipped text is the Category picker value on the iPhone, "Без к…ории" ("Без категории" on the iPad). Fixed later the same day; see "Record screen largest text follow-up". On the iPad the sheet title shows "Разделен…", because Cancel and Confirm split take the bar.
  - On the iPhone, the system moves Confirm split into the overflow menu of the bar ("Еще"). The menu item shows the full name and has no accessibility identifier.
  - On the iPad, Use remainder fills part 2 and "Разделено полностью" shows. The refund sheet shows the prefilled 60, the date and Save.
- VoiceOver itself did not run. The accessibility tree gives these names: "Сумма, часть 1", "Заметка, часть 1", "Взять остаток, часть 2", "Категория, Без категории", "Добавить часть", and the headers "Часть 1" and "Часть 2".

iPad suite: `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests` on the iPad Simulator: exit 1. The location and tags tests passed; four tests failed. These tests target the iPhone stack and are not in the ipad lane:

- Line 117, Split: Use remainder left part 2 empty. This also failed at base `0a6607c4` (task 4.5 hand-over). The temporary test scrolled to Use remainder first, and there it filled part 2 on the iPad. So the tap position near the keyboard is the likely cause, but this is not proven.
- Line 268, refund: the `BEGINSWITH "native.transaction."` query also matches the buttons of the record pane (8, not 2).
- Line 307, row menu: the record pane always shows a Move to Trash button.
- Line 375, part note test: the toolbar avatar was not ready after the Back tap, because on the iPad the record shows in a pane.

Largest text in `NativeTransactionsTests`:

- `testSavedNoteRetainsEveryExactCompactRecordLeafAndPrivacy`: passed at `e5cfbfd7` with no change, 1/1.
- `testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy`: fails again, now at line 448 (`extremeIncomeSummaryCell` finds no window with the record page). Observed: after the drags toward the trailing end show "999.99", the first drag back toward the leading end leaves the record page and shows Transactions. A slow drag gives the same result. A temporary UIKit change that made `interactiveContentPopGestureRecognizer` wait for the pan of the amount scroll view did not change the result, so the iOS 26 swipe back from the content is not proven as the cause. Fixed later the same day; the cause was in the test. See "Record screen largest text follow-up".

Still open for task 3.2, which stays unticked:

- The Transfer to account split part needs an owner decision. `docs/data-model.md` says that a `ClassificationSplit` moves no money, but the part in the mockup moves money to another account as a transfer.
- A refund of a foreign purchase: no accepted rule converts it.
- The category of a refund of a split purchase starts as uncategorized. This is a default, not a contract rule.
- Shared records at runtime (viewer and shared notice) need a second account.
- The authority checks listed under "Not observed" and the foreign deposit gap in "Native record page actions".

### Record screen largest text follow-up (task 3.2, 2026-11-08)

Red first: `./tools/test-ios.sh ui VeyrandiUITests/NativeTransactionsTests/testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy` on an iPhone 17 Pro Simulator, iOS 27.0, at `9f0571dc`: exit 1, line 448, `XCTAssertEqual failed: ("0") is not equal to ("1")`. The record page was gone.

Cause, from the gesture screenshots of that run: after the drags toward the end, the amount stays scrolled to "999,999.99", so the scroll offset does not reset. The drag back starts at 15% of the cell width, about 55 pt. The amount scroll view starts after the icon column, at about 83 pt. So the drag starts on the list row, and the iOS 26 content swipe back closes the record page. This is correct system behavior. The defect was in the test. A person who drags on the amount line scrolls it.

Changes:

- `UITests/NativeTransactionsTests.swift`: the drag back starts 0.05 after the leading edge of the observed amount line and ends at 0.95 of the cell.
- `NativeRecordSplitEditor`: at accessibility text sizes, the Category row is a menu with the label and the category name on their own wrapped lines. The same picker opens inline in the menu. The accessibility label is "Category" and the value is the name. At other sizes the menu picker does not change.

Checks:

- The same income test: exit 0, 1/1 (253 s).
- `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests` on the iPhone: exit 0, 6/6, after the Category change.
- One temporary UI test, not kept, in Russian at AccessibilityXXXL on the iPhone: the Category row shows "Категория" and then "Без категории" in full on two left-aligned lines. The menu opens with "Без категории" checked, and the choice closes it. Accessibility tree: `Button, identifier 'native.record.split.category.0', label 'Категория', value 'Без категории'`.
- `./tools/lint.sh`: exit 0.

Not changed: on the iPad the Split sheet title shows "Разделен…", because Cancel and Confirm split take the bar. On the iPhone Confirm split moves into the bar overflow menu. Both are system bar behavior. VoiceOver itself did not run; the names come from the accessibility tree. The four iPad failures of `NativeRecordPageTests` above stay as recorded: that suite targets the iPhone stack.

## Foreign deposit return cash

- Red (`swift test --filter "NativeDepositSettlementTests|DepositReturnCashTests"`, exit 1): the last USD 33.34 was refused, USD 30 at 0.5 gave back EUR 14.99, and an exact inverse rate was refused for lack of a basis.
- Core now keeps the returns of one deposit on the half-even total of their exact shares when a command changes a return or a restore brings one back. Every read keeps active settlements inside the deposit amount and cash.
- Independent money review found a short close after two restores, unbounded cash on load, and a same-money bypass. All three have regression tests. A random run of 1,500 native sequences then found no short or over balance.
- Open: a remainder whose total adds no cash closes only by retention. Direct Core commands can still restore a settlement under a trashed deposit or edit a deposit under its returns; no native screen reaches them.

## Transactions filters and day groups (task 3.1, 2026-11-06)

- Red: with the new logic disabled, `swift test --filter NativeTransactionQueryTests` exited 1. The tag search, state, planned row and recent search tests failed.
- Behavior: Tag, Payee, Amount, State and Day filters with removable tokens; day groups with totals per original currency, with no conversion; a matching summary; a Drafts block on the unfiltered list that resumes the form; plan rows under State Planned that open the payment; recent searches. A calendar day opens Transactions with one Day token.
- Hidden mode: the Amount filter and amount lookup are inert, the summary shows only the count, and numeric recent searches are not listed or kept.
- Layout: the actions take one or two lines and stack only at large text sizes. Search keeps only Filters above the results. This also made `testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` pass, which failed before this work.
- Checks on merge `aa7732f4`, iOS 26.5 iPhone 17 Pro on a dedicated Simulator: `./tools/test-ios.sh ui` with `NativeTransactionsTests`, `ShellSearchTests`, `NativeTransactionFiltersTests`, `NativeSelectionTests`, `NativeRecordRecoveryTests` and the row menu test, exit 0, 14/14 passed. All package tests with coverage, exit 0: 95.78% against the floor of 95.75%. `./tools/lint.sh`, exit 0. `python3 tools/verify-project.py`, exit 0.
- Decision to review: recent searches last until the app closes, so that search words stay out of storage.
- Limits: the Amount filter uses the chosen Currency, or else the first currency of the space. State Planned lists open payments from 400 days ago through 92 days ahead. The summary counts future records. A day header changes at midnight only when the view next updates.
- Open: search does not match converted reporting amounts and has no "Amount" query token (spec 06). The month stepper and the Date filter Today shortcut are absent. The screenshots of the final layout were not inspected by eye; the UI tests checked the elements and their positions.

## Calendar Planned view and Planning agenda (task 4.2h, 2026-11-06)

- Red, compile: `swift test --filter NativePlannedCalendar` failed before the model existed (`cannot find type 'NativePlannedItem'`).
- Red, behavior: with the week start fixed to Sunday, the hidden name and category shown, and the subscription route fixed to Planning, `./tools/test-ios.sh unit VeyrandiShellTests/NativePlannedTextTests` exited 1. `weekStartComesFromTheRegionAndOrdersTheHeader`, `theStoredWeekStartOverridesTheRegionAndMovesNoDate`, `hiddenRowsShowNoNameCategoryOrAmount` and `aPaymentOpensItsOccurrenceAndAChargeItsSubscription` failed. The code was then restored.
- Red, layout: at the largest text size, Expand was 80 by 348 points because its word broke between the letters, and the test did not reach the month grid. The controls and the month figures now stack at accessibility sizes.
- Behavior: the Planned view, month cost card, ranked rows with percents that add up to 100, 12-month forecast, Add subscription from Planned, and the Planning agenda with its week strip all read persisted occurrences and active subscription charges. A payment row opens its occurrence. A charge row opens its subscription page.
- Screenshots inspected: Planned view, hidden agenda, largest text agenda and largest text month.
- Checks on merge `89cf8ef9`, iPhone Simulator: `./tools/lint.sh` exit 0; `swift test` with coverage exit 0; `tools/verify-coverage.py` 95.84% against the floor 95.75%; `./tools/test-ios.sh ui VeyrandiUITests/NativePlannedCalendarTests` 4/4; `./tools/test-ios.sh unit VeyrandiShellTests/NativePlannedTextTests` 10/10. The Planning suites that the agenda moved passed earlier on this branch, with the contrast test as the only failure.
- Open: tiles and discs have no category color, glyph or merchant mark. Subscriptions have no category in Core, so their rows say Renews or Handled. There is no share strip and no matched-geometry transition. Overdue payments are not in the 14-day agenda; they stay in Repeating payments. A subscription that changes currency in a month has no cost row, but stays in the day list. The card has no entry rows to Subscription review or Cost views. The week strip chevrons are an addition to the mockup. A long agenda moves Budgets below the fold.
- Not mine, on `main`: `NativePlanningContrastTests/testLightBudgetRegularLimitAndMeaningfulCaptionContrast` fails the same way at `5d2bb971`. `NativeChartTests` `testHiddenAmounts...` and `testSubscriptionCostsPage...` do not pass the service picker of `be3f6f6a`.

## Ask AI free conversation (task 6.2, part, 2026-11-06)

- Result: Ask AI is the free conversation of `DESIGN.md` section 7. It has a free question and composer, a conversation page, follow-up threads, evidence chips, durable history and a change preview. The bounded form with four fixed questions is gone from the page.
- Contract: the model writes sentences with value tokens and proposes changes by record and category. The app replaces each token with `Money` from the ledger. A digit, currency name or amount word outside a token refuses the whole reply as `unverifiedAmount`. The app reads the ledger again after the check (`staleReview`) and checks a stored reply again at each load. The model has no write path: Apply builds an `AnalysisProposal`, compares revisions and sends one reviewed record command for each included row.
- Red: with the `containsAmount` guard removed, `swift test --filter "NativeConversationTests/unvalidatedAmountIsRefusedWithNoSentence"` failed with 24 issues. The guard was then restored.
- Package, revision `6eeac8d5`: `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors`, exit 0. `tools/verify-coverage.py`: 95.76% against the floor of 95.75%, exit 0. `./tools/lint.sh`, exit 0. `python3 tools/verify-project.py`, project matches.
- UI, revision `6eeac8d5`, iOS 27.0, dedicated Simulators: `./tools/test-ios.sh ui` with `NativeOverviewRouteTests`, `NativeAnalysisContrastTests`, `NativeAnalysisAmbiguousAccountTests`, the four Ask AI tests of `NativeEntryTests` and `ShellNavigationTests`, exit 0, 17/17 passed. These include `testAnAmountThatTheAppDidNotCheckIsRefused` and `testAReviewedChangeAppliesOnlyAfterApply`. `./tools/test-ios.sh ipad`, exit 0, 12/12 passed.
- Merged tree, revision `70ad9d65`: `./tools/lint.sh`, exit 0. The package command above, exit 0. `tools/verify-coverage.py`: 95.78% (62987/65760), exit 0. `./tools/test-ios.sh ui` with the refused amount, reviewed Apply, checked answer and history run tests, exit 0, 4/4 passed. The iPad lane did not run again on this revision.
- Test fix: `testHistoryRunPushDoesNotCancelARunningGeneration` tapped a row under the composer and the tab bar, because XCTest reports such a row as hittable. The test now waits until the row is clear of the composer. The app did not change for this test.
- Earlier failure not reproduced: `ShellAddInkTests/testAddInkInLightAppearance` failed once because Simulator Settings did not open. It passed in the rerun.
- Not observed: VoiceOver, output of a live provider, a rendered design review, the complete `check.sh` gate.
- Open: microphone in the composer, Data scope for spaces and domains, entry from cards, periodic reviews, run delete, export and Trash, the receipt for an unknown charge, the usage and limits page, proposal types other than category, recomputed totals on saved rows, streaming. The restart of a session on `threadChanged` has no package test; the Application refusal has one. The fixed-question path and `session.retry` remain as unused code. The main Ask AI specification stays stale until archive.

## Places report and record location (task 4.4b, 2026-11-06)

Delivered: the Places report from the Analytics Reports row and the More menu, with map pins, place card, list, filters and Not on the map. The record page and the entry form have the Location level with place search, saved places and Use current place. The entry draft keeps the choice, so a new place is added only when the record saves. A transfer has no location. The app asks for when-in-use access only when the person taps Use current place. Denied access removes that action, shows the off line and keeps search and saved places. The demo book holds two mapped places and one place without a position. All test places are synthetic.

Privacy review: `App/PrivacyInfo.xcprivacy` declares precise location, and `project.yml` has the when-in-use usage text. The privacy reviewer reported no findings. Its one note, a time limit that included the consent prompt, is fixed.

Red:

- `NativePlacesReportTests`: compile failure before the report types existed.
- `test_location_privacy.py`: failed before the declarations and the usage text existed.
- Independent review of the entry work: three failing tests for an expense changed to a transfer that kept its place, a fresh review that dropped the choice, and a filter chip that lost its name. All three are fixed and green.
- `NativePlacesTests` first failed on test setup: the row predicate, the account choice, a location answer kept between tests, and the Save bar over the Location row. These runs do not show a product red for denied access at UI level. The access mapping and the privacy test supply that red.

Green on merge `18af2b78`:

- `./tools/lint.sh`: exit 0.
- `swift test` with coverage and warnings as errors: exit 0, last bundle 975 tests. `tools/verify-coverage.py`: 95.81% against the floor 95.75%.
- `./tools/test-ios.sh ui VeyrandiUITests/NativePlacesTests VeyrandiUITests/NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce VeyrandiUITests/NativeRecordPageTests/testLocationIsSetShownAndRemovedAcrossRelaunch`: 6 of 7 passed, including all five `NativePlacesTests` and the location test. The failure is `testRowMenuSelectsAndBatchEditWritesEveryRecordOnce`: the row reads `Not selected` after the row menu action. It passed before commit `240340ee` entered this branch, and it failed twice after that. This branch has no change in `TransactionsRoot.swift`, so it is an open defect of the merged Transactions work.
- `NativeAnalyticsRootTests` and the other `NativeRecordPageTests`: passed on `d268aa5d`, the previous merge.
- `./tools/test-ios.sh unit VeyrandiShellTests/NativeLocationAccessMappingTests`: exit 0 before the merges. `python3 -m unittest discover -s tools/tests -p 'test_location_privacy.py'`: OK, 5 tests, before the merges.
- The accessibility audit of the map and the list passes for element detection, hit regions, descriptions and traits. It ignores the MapKit attribution label. It does not include `.textClipped`, which reported one list row as possibly clipped at larger text.

Open limits:

- Two saved places with one name: the handoff asks for a choice, and Done now creates another place.
- An inactive place can match a search result.
- A pin glyph uses `tag` until task 4.6. A pin with an unknown total shows no amount.
- The records page of a place has the title Places, not the place name.
- CSV export has no location column. Clustering stays open.

Not observed: map tiles, pin positions and gestures, card height stability, hidden amounts on pins, a granted location at runtime, VoiceOver, largest text, Russian, iPad, performance with many places, Cancel during a pending Done and the 10-second limit (code review only). The screenshots from the runs were not inspected, and no design review of a render ran. The full gate did not run.

## Row menu selection test after day groups

`NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` failed on merges with `240340ee` and passed on a merge without it. The test was out of date. The product did not regress.

- Evidence from a diagnostic run on `a7f5c59f`: the row menu selected the first row, and that row read `Selected`. Row order and row identity did not change. The failed assertion was the one after the tap on the second row.
- Cause: the summary, the day header and the selection actions moved the second row to y 788–859. The floating tab bar starts at y 791 on iPhone 17, so the tap at the row center did not reach the row. Users can scroll the row clear of the bar.
- Change: the test scrolls the second row above the tab bar before the tap. It has no product change.

Check on `a7f5c59f` plus this test change: `./tools/test-ios.sh ui VeyrandiUITests/NativeRecordPageTests`: exit 0, 5/5 tests passed, on a dedicated iPhone 17 iOS 27.0 Simulator.

## Budget contrast and subscription chart routes

All three tests failed on `23c5824b` before any change.

- `NativePlanningContrastTests/testLightBudgetRegularLimitAndMeaningfulCaptionContrast`: the traversal failed on the last List cell, which had no text leaves. That cell is the Remove budget button from `153d2835`. The report gave this as a contrast failure, but the test had not measured the row. The row inventory now leaves out this button by identifier, and the test measures the button at the List end. The first measurement was a real product defect: 3.54:1 against the floor of 4.5, from the system red of the destructive role.
- Product change: the Remove budget text now uses `OverviewNegative`, which already passes the color gate, and `ShellSecondaryLabel` while the button is disabled. Measured after the change: 6.61:1 on a light row. The threshold did not change.
- `NativeChartTests/testHiddenAmounts...` and `testSubscriptionCostsPage...`: both stopped at the name field wait, `NativeChartTests.swift:197`. The service picker from `be3f6f6a` is the intended first step, so the test was out of date. The test now taps `native.subscription.custom`, as `NativePlannedCalendarTests` does. It has no product change.

Checks on `23c5824b` plus this change: `./tools/test-ios.sh ui` with these three tests: exit 0, 3/3 passed, on a dedicated iPhone 17 iOS 27.0 Simulator. A line wrap in `NativeBudgetRemoveSection.swift` was edited while that build ran; it changes no behavior. `./tools/lint.sh`: exit 0.

Checks after the merge of `dd706001`: the same command with the same three tests: exit 0, 3/3 passed. `./tools/lint.sh`: exit 0.

Open limits:

- Only Remove budget changed. `Sources/VeyrandiUI` has 80 `role: .destructive` sites, and they have no color override, so list rows among them can show the same 3.5:1 red. Confirmation dialog buttons are system-drawn. These sites were not measured.

Not observed: the new color in dark appearance or with Increase Contrast at runtime (the color gate covers those token values), the disabled state, VoiceOver, iPad. The full gate did not run.

`NativeSubscriptionTests` failed 0/2 after the merge of `dd706001`, at the same missing picker step (`NativeSubscriptionTests.swift:26` and `:79`). Both routes now tap `native.subscription.custom`. The annual test then failed at the Cycle unit row: after 12 full swipes the row was not hittable. The test now moves the form with short held drags. The swipe distance as the cause is inferred: the frames were not read, and the test passed after the change. No product change.

Checks on `5221528b` plus this change: `./tools/test-ios.sh ui VeyrandiUITests/NativeSubscriptionTests/testAnnualOwnerDatedEditAndLocalRenewalPausePreserveCashAcrossRelaunch`: exit 0, 1/1 passed. `testSubscriptionOwnerCreationIsReachableFromAcceptedPlanningSpace` passed in the run before the drag change, which does not touch its route. `./tools/lint.sh`: exit 0.

## Native plan structure (2026-11-06)

Covers 4.2f in `5118c883`, `d4c33e78` and `5060e710`. Task 4.2f stays open because of the gap below.

- `./tools/test-ios.sh ui VeyrandiUITests/NativePlansTests` on plans-4-2f, iOS 27.0, on the tree of `5060e710`: exit 0, 2 tests, 0 failures. The run was before the commit, with the same file contents.
- `testPlanStructureKeepsExactValuesAcrossARelaunch` adds costs, a deposit, funding, two options with costs, the comparison and a hold status. It checks required €650.00, refundable €600.00, estimated €1,250.00, assigned €100.00 and shortage €1,150.00 before and after a relaunch, and the hold reason after the relaunch. It checks the difference −€100.00 before the relaunch only.
- `testPlansViewsSearchFilterAndWishlistBought` passed in the same run.
- `swift test --filter NativePlanFundingSubmissionTests`: exit 0, 2 tests. A later-day clock is refused on the example book.
- Red runs of the UI test found four product defects, fixed in `5060e710`: the structure sheets closed themselves, funding used the clock instead of the fixed day of the example book, the editor showed a stale save failure, and an option row with no value had no button in the accessibility tree.
- `python3 tools/verify-project.py`: exit 0.

Gap: no UI test opens the scenario sheet or records a stage payment. `NativePlanWorkflowTests` covers scenario values, and `SwiftDataLifeBookStoreTests` includes scenarios in its plan fixture. The UI relaunch does not check options again. The iPad lane was not run. The checks on the merged tree are in the next section.

## Goal and budget assignment on the example book (2026-11-06)

- `NativeGoalAssignmentForm` and `NativeCashBudgetAssignmentForm` passed the device clock to a reviewed assignment whose cutoff is the fixed day of the example book, so the save failed. Both forms now use `NativeFinancialDay.instant(referenceDate)`.
- Red: `testBudgetAssignmentSavesOnTheFixedDay` failed before its form changed. `testGoalAssignmentSavesOnTheFixedDay` failed on the merged tree while the budget test, with its form fixed, passed.
- On `410841c8` (merged with `main`): `./tools/test-ios.sh ui VeyrandiUITests/NativePlansTests VeyrandiUITests/NativeExampleAssignmentTests VeyrandiUITests/NativeCashAssignmentTests VeyrandiUITests/NativeGoalFundingTests` exit 0, 7 tests, 0 failures. The latest run before it, on `9440f792` merged with an earlier `main`, failed `NativeCashAssignmentTests` with a Simulator background assertion timeout and `testLargestGoalInputsKeepRawAmountsAndActionsAcrossRotation` with an element count of 0. Both passed on the later run. The cause of the second failure is not known.
- On `410841c8`: `./tools/check.sh` exit 0. Python tests: 3303 tests, 0 failed workers, 0 import errors. Production line coverage: 95.80%, floor 95.75%.
- Gap: only the budget and goal assignment forms are covered on the example book. The iPad lane was not run. Task 4.2f stays open for the scenario sheet and stage payment UI gap in the previous section.

## Cash use, move and proposal on the example book (2026-11-06)

- `NativeCashBudgetUseForm`, `NativeCashBudgetMoveForm` and `NativeCashBudgetProposalForm` passed the device clock to reviewed funding commands whose cutoff is the fixed day of the example book. All three now use `NativeFinancialDay.instant(referenceDate)`.
- Red: `testReleaseSavesOnTheFixedDay`, `testMoveSavesOnTheFixedDay` and `testProposalSavesOnTheFixedDay` failed at the save step before their forms changed.
- On `0c2153fe`: `./tools/test-ios.sh ui VeyrandiUITests/NativeExampleCashFundingTests VeyrandiUITests/NativeCashUseTests VeyrandiUITests/NativeCashReleaseTests VeyrandiUITests/NativeCashFundingTests` exit 0, 6 tests, 0 failures. `./tools/lint.sh` exit 0.
- Not changed: the search found no review-day check in the commands of the other Planning forms that use the clock. This result comes from reading the code, except for creating a cash budget, which a UI test ran.
- Gap: `NativePlanningDraftRestore` commits a restored review with the device clock, and no test runs it on the example book. A consumed use shares its form with the release test but has no example-book test.

## Plan and Planning form landing checks (2026-11-06)

- On `2fe4578d`: `./tools/test-ios.sh ui` with `NativePlansTests`, `NativeExampleAssignmentTests`, `NativeExampleCashFundingTests`, `NativeCashAssignmentTests`, `NativeGoalFundingTests`, `NativeCashUseTests`, `NativeCashReleaseTests` and `NativeCashFundingTests`: exit 0, 13 tests, 0 failures. The merges after it, up to `f941e7e0`, change no plan, Planning form or related UI test file, so this result is reused.
- On `f941e7e0`: lint, package tests and coverage passed. Production line coverage: 95.86%, floor 95.75%.
- Gap: `./tools/check.sh` did not pass as a whole. `tools/verify-skills.py` and 8 tests in `test_skill_integrity` fail because `.agents/skills/ios-mapkit` differs from `skills-lock.json`. The same 8 tests also fail on `main` at `23c5824b`. They are the only Python test failures, and the Python tests ran outside the normal sequence of `check.sh`.

## Task 7.1: native lock, real prompt and retained place

Baseline: the seven existing `NativeLockTests` methods passed before this change.

Red, on the unchanged product (`tests-ui-20261106T183607Z-38213`): `testUnlockControlNamesTheEnrolledBiometry` failed with `("Unlock") is not equal to ("Unlock with Face ID")`. The handoff names a Face ID button. The new retention test `testCancelledAndFailedUnlockKeepTheUnsavedEntryBehindTheGate` passed in the same run, and the record detail test passed after a correction to its own setup. They did not find a product defect; they close a coverage gap for the spec scenarios.

Second red, by inspection of the first fix: at the largest text size in Russian, the long label overflowed the capsule, so the icon and "ID" were outside the control. The frame assertion did not detect this. At accessibility sizes the control now has a rounded rectangle and no icon. The screenshot after the fix shows the complete label inside the control (RU, dark).

Changes:

- `DeviceAuthenticator.method` reports Face ID, Touch ID, or passcode without a prompt. `AppLockSession` reads it on start, on each activation, and after a preference change. The gate shows "Unlock with Face ID", "Unlock with Touch ID", or "Unlock".
- A refused authentication status now posts a VoiceOver announcement on the gate and in Privacy settings.
- The DEBUG test boundary accepts a reply sequence and `-native-test-biometry`. It stays limited to the isolated test store.

Real LocalAuthentication, not the DEBUG boundary, on a dedicated iPhone 17 Pro Simulator with iOS 27.0 (`tests-ui-20261106T193747Z-63169`, `testRealPrompt` passed). This was a temporary, uncommitted XCUITest. It launched with `-native-test-store <id>` and `-native.space.<id>.app-lock immediate`. A host loop sent `notifyutil -s com.apple.BiometricKit.enrollmentChanged 1`, `notifyutil -p com.apple.BiometricKit.enrollmentChanged`, and `notifyutil -p com.apple.BiometricKit_Sim.pearl.match` or `.nomatch`:

- No enrolment: the gate shows "Unlock" and Authenticating with the in-app Cancel. Cancel gives "Authentication cancelled" and the gate stays.
- Enrolled: the system Face ID prompt shows over the opaque cover, with no app content behind it. No match shows "Face Not Recognised" with Try Face ID Again and Cancel. Cancel gives "Authentication cancelled" and the gate stays. Match opens the app.
- After leaving and returning, the gate shows "Unlock with Face ID". After a real match, the unsaved first account name is intact.

Native checks after the fix (dedicated Simulators, all with exit 0 and the verified result count):

- `./tools/test-ios.sh ui VeyrandiUITests/NativeLockTests` plus `testRealPrompt`, iPhone: 11/11 (`tests-ui-20261106T191514Z-42936`). This includes a cancelled then failed unlock with an open unsaved entry, and a cancelled unlock with an open record detail. Both hide the content while locked and restore it after unlock with the same amount.
- `./tools/test-ios.sh e2e VeyrandiE2ETests/ShellPrivacyCoverTests/testLockCoverReplacesTheUnsavedEntryInTheAppSwitcherAndUnlockRestoresIt`, iPhone: 1/1 (`tests-e2e-20261106T193509Z-59040`). The actual app switcher card shows only the app name over an unsaved entry, and unlock restores the amount.
- `./tools/test-ios.sh ui` with the three new methods, iPad Pro 11-inch (M5): 3/3 (`tests-ui-20261106T194654Z-5538`). This run was before the accessibility-size shape change, which does not affect standard sizes.
- `./tools/test-ios.sh ui` with `testLockGateInBothLanguagesAndAppearancesAtLargestTextSize` and `testDarkUnlockUsesTheDarkOnTintInk`, iPhone, after the shape change: 2/2 (`tests-ui-20261106T195707Z-16000`). The largest text test now uses the longest label.
- `./tools/test-ios.sh unit` with `NativeLockSessionTests`, `NativeLockTimingTests`, `NativeLockLifecycleTests`, and `LocalDeviceAuthenticatorBoundaryTests`: 13/13 (`tests-unit-20261106T192939Z-53350`) and 11/11 (`tests-unit-20261106T193716Z-62727`).

Merged tree `121579ef` (iPhone): `NativeLockTests` 9/10, the app switcher test 1/1 (`tests-e2e-20261106T201442Z-53011`), and the lock unit suites 24/24 (`tests-unit-20261106T201634Z-53670`). The one failure was in `testBackgroundLockKeepsTheUnsavedFirstAccountFields`: `AXVoiceOverAutomationErrorDomain Code=3`, "Failed to send moveForward command". This is the VoiceOver automation service, before any assertion on the app. The same test passed on the same tree when it ran alone (`tests-ui-20261106T201722Z-54598`), and it passed in the earlier 11/11 run.

Privacy review: no protected resource, entitlement, or collected data changes. `NSFaceIDUsageDescription` exists with EN and RU text. LocalAuthentication is not a required-reason API, so the privacy manifest does not change.

Limits:

- The system passcode entry was not observed. The Simulator has no device passcode, so its prompt offers only Try Face ID Again and Cancel. The device-owner policy declares this fallback. Proof on a physical device needs an explicit request.
- A `failed` reply from the system was not observed; the failed status was checked through the DEBUG boundary. A real no-match stayed in the system prompt.
- The system Face ID permission alert did not appear on the Simulator, so its usage text was not seen rendered.
- The VoiceOver announcement was not heard. The test only reads the status text and the spoken gate order.
- The handoff says that the cover names the destination screen and offers a separate Use passcode control with an in-app keypad. The gate keeps the spec rule that it reveals no private context, and the passcode stays in the system prompt. This difference was not changed.

## Entry forms: planned payment type and plan-page Record payment (task 2.4, 2026-11-07)

- Red: the UI run for the planned type failed on the missing `Planned payment` choice. The UI run for the plan capsule failed at `UITests/NativePlansTests.swift:141` because the capsule opened the link sheet. Package red preceded `NativePlanRecords.firstUnpaid` and `linkNewRecord`.
- Package, on `4aca1259`: `swift test --filter 'NativeEntrySessionTests|NativeEntryDraftTests|NativePlan'`, exit 0.
- UI, on `4aca1259`, iOS Simulator, exit 0, 6 of 6: `NativePlansTests` `testRecordPaymentPaysTheFirstUnpaidStageAcrossARelaunch`, `testRecordPaymentKeepsItsValuesAfterAFailedSave`, `testRecordPaymentOpensWithAnEmptyAmountWhileAmountsAreHidden`; `NativeEntryTests` `testPlannedPaymentTypeKeepsItsValuesAfterAFailedSave`, `testPlannedPaymentTypeHasOneDateAndSurvivesRelaunch`; `NativeRepeatingPaymentTests`.
- Exact values: stages of 120.50 and 200 open the form at `120.50`. After Save, Paid is €120.50 and Still to pay is €200.00 across a relaunch, and the next capsule opens at `200.00`. A refused save keeps `120.50` and pays nothing after a relaunch.
- On `b16cfd70`, the final code: the same package command, exit 0, and the three `NativePlansTests` methods, exit 0, 3 of 3. The second review found that Keep left an unfunded link; `b16cfd70` removes it.
- Independent money review found eight defects. All have fixes in `4aca1259`: the plan link saves before the funding use; a discard of an accepted payment keeps its draft; the capsule resumes a waiting draft; the form limits the account currency and the day; waived stages and foreign links do not block the first unpaid stage; a seeded planned amount clears when the currency changes.

Limits:

- A plan link failure in the UI was not observed. Package tests cover retry after a partial save, and a Shell test covers draft retention. `finishPlanLink` itself runs only in the passing UI path.
- The form limits on currency and day, the resumed draft, the cleared planned amount, and Keep record without plan have no UI test. `openspec validate --strict` exits 1 here and on `main`; the output read shows requirement-length warnings in other specs.
- If the plan link saves and the funding use then fails, Done leaves the money held and the stage paid. The plan page does not show this; the draft under Add finishes it. Keep record without plan removes the link.
- A planned Income or Transfer is not available, because the native rule covers expenses. A one-date plan has Skip and no Delete. The section header stays "Repeating payments". The capsule stays in the Money section, not the lead.
- The discard rule covers plan payments only. A trip link has the same gap after an unknown outcome.
- The full gate and the iPad lane did not run for this task.

## Debt and investment reviews on the example book (2026-11-07)

Forms that reach a review-day check and used the device clock: debt repayment, debt waiver and settlement reversal, investment trade, trade reversal, action, opening correction, and the restored planning review. The other forms in `Sources/VeyrandiUI/Capital/` reach no check and stay unchanged.

- Red, iOS Simulator: each new test failed on the unfixed form. `NativeExampleCapitalTests` failed with `The review must prepare on the fixed day.` for repayment, waiver, settlement reversal, buy, trade reversal, split, and opening correction. `testRestoredAssignmentSavesOnTheFixedDay` failed with `The restored review must save on the fixed day.`. `testDebtFeeSavesOnTheFixedDay` passed before and after; it guards the shared review sheet.
- Package, on merged tree `5c35c0a1` (local main `e81c9b43` merged): `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors`, exit 0; `python3 tools/verify-coverage.py`: production line coverage 95.87% (64655/67440 lines), floor 95.75%.
- UI, on `5c35c0a1`, iPhone 17 Pro, iOS 27.0: `./tools/test-ios.sh ui` with `NativeExampleCapitalTests`, `NativeExampleCashFundingTests`, `NativeExampleAssignmentTests`, `NativePlanningDraftTests`, `NativeTradeReversalTests`, `NativeDebtTests`, `NativeDebtInterestTests`, `NativeCapitalRecordsTests`, exit 0, 19 of 19; `NativeInvestmentOpeningTests`, exit 0, 15 of 15.
- Lint, on `5c35c0a1`: `mise exec -- ./tools/lint.sh`, exit 2. All five errors are in files this change does not touch: `Tests/VeyrandiPersistenceTests/NativeRepeatingPaymentTests.swift:77` and `:78`, `Sources/VeyrandiUI/Privacy/NativeLockView.swift:54`, `Sources/VeyrandiUI/Sheets/AddSheet.swift:9` and `:52`. The same command on local main `e81c9b43` exits 2 with the same five errors. Before the merge, on `30b262c9`, lint exited 0.

Limits:

- `NativeDebtPayoffForm` has no example-book test. It prepares with the device clock and commits through the shared sheet at the example clock, so a timestamp refusal there is not excluded.
- Forms without a review still stamp the device clock on the example book. A later reviewed command on the same record can fail with `command timestamp precedes record update`.
- In time zones of UTC+12 and later, the example clock still precedes the seed.
- `at: Date()` outside `Sources/VeyrandiUI/Capital/` and the restored planning review was not examined.
- The full gate and the iPad lane did not run for this task.

## Card system beyond Overview (task 4.6, part, 2026-11-07)

Task 4.6 stays open. The list under Open names what remains.

- Done: a category stores its Lucide icon. Records, Overview categories, planned rows, and the record page lead with one entity mark family: tile, lead, ring, and disc. Calendar day tiles have a category tile color and a disc. The month cost card has the subscription share strip. The sentence chip and the trip cover use the restrained sticker. An overspent envelope has one summary sentence. The example book uses its own category icons.
- Red, compile: `swift test --filter NativeCategoryIconPersistence` failed before the field existed (`extra argument 'icon'`). `NativeBudgetOverSentence` failed before the type existed (`cannot find ... in scope`).
- Red, behavior: with the glyph forced to `tag`, `./tools/test-ios.sh unit VeyrandiShellTests/NativeEntityMarkTests` exit 1, because `aCategoryUsesItsOwnGlyphAndNotTheGenericOne` failed `style.glyph == "bus"`.
- UI on the Simulator, iPhone 17 Pro, iOS 27: `testLargestTextKeepsTheAgendaAndTheMonthUsable` failed at the Expand tap in two full suite runs. Screenshots around the tap showed the cause: after the rows were revealed, Expand sat under the floating toolbar, so the tap reached the toolbar and the page scrolled to the top. The test now moves Expand below the toolbar before the tap. The new tile heights changed the scroll positions and exposed this.
- Screens inspected in the real app with the example book, through temporary tests that are not committed: Overview, Transactions rows, Planning, and Calendar in EN light and EN dark and in RU dark at Accessibility L. Overview and Transactions rows also in RU light. The mark gallery from `NativeEntityMarkTests` (6 of 6): light EN, light RU xxL, dark EN, dark RU AX3. The sticker glyph stays in its tile, tile text does not overlap, and marks stay readable in both appearances.
- Hidden mode, inspected on screens in EN light only: Overview has no chip; Transactions rows, planned rows, and Calendar tiles use the neutral tag mark and no category color or icon; the month has no share strip. The strip is hidden from accessibility, so no UI test asserts it.
- Checks on the merge of `main` at `f8ea4e17`, with the test fix: `./tools/lint.sh` exit 0; `swift test --enable-code-coverage` exit 0; `tools/verify-coverage.py` on all test bundles 95.86% against the floor of 95.75%; `tools/verify-project.py` exit 0; `./tools/test-ios.sh ui` `NativePlannedCalendarTests` 4 of 4. On the first merge at `0a6607c4`: `NativeBudgetEnvelopeTests` 3 of 3, `NativeRecordPageTests` 5 of 5, and `./tools/test-ios.sh unit` `NativeEntityMarkTests` and `NativePlannedTextTests` 16 of 16.
- Earlier checks on `7c66ccba`, before the merge of `main`: `./tools/lint.sh` exit 0; `swift test --enable-code-coverage` exit 0; `tools/verify-coverage.py` on all test bundles 95.84% against the floor of 95.75%; `tools/color_tokens.py --check --gate` exit 0; `tools/screen_text_lint.py --check` exit 0; `tools/verify-project.py` exit 0.
- Open:
  - Summary sentence on the net worth block, trip page, and insight detail. Planning lead: hero, caption row, figures row, Cover capsule. Entity chip as a title mark on account, category, and subscription pages.
  - Subscriptions have no category in Core. Their mark and ring stay neutral with `calendar-sync`; no category is invented. Veyrandi has no merchant logo or brand color source, so no merchant mark exists.
  - Category color is still the identifier mapping `OverviewColors.category(id:)`, not the stored, first unused, person-chosen color of section 9.
  - The matched geometry move from strip to grid is absent. The Recorded cell of `NativeCalendarGrid`, the Places pin, widget rows, and the widget trip sticker are unchanged. Transfer and income use the `wallet` glyph because no arrow glyph is bundled.
  - Snapshot baselines are not verified or recorded. Both local Simulators fail with "Unsupported snapshot environment", because Xcode 27.2 build 27B52 is not a registered profile. `DifferenceCard` chip baselines will differ, because the sticker is the default, and Shell Overview and Planning baselines can differ too. Run `./tools/record-snapshots.sh` on a registered profile and inspect the candidates.

## Card system beyond Overview, second part (task 4.6, 2026-11-07)

Task 4.6 stays open: four parts need a source or an owner decision. They are listed under Open.

Commits: `1fe7b417` stores the person-chosen category color; `f3bb754a` adds the summary sentences and the title chips; `21005712` records the design. Merged with `origin/main` at `be358524` in `1d32f7fe`.

- Done, category color: a category stores one color of the category color set (DESIGN.md section 9). A new category takes the first color that no active category uses, else the least used one, first in table order: in the editor, in import (each new category in turn), and for a named budget category. The editor offers the eight colors with swatches. Marks, bars, strip segments, chips, and the Places pin read the stored color; `OverviewColors.category(id:)` is gone. Restore now keeps the icon and the color; before, it dropped the icon. The store format changed directly, without a migration.
- Done, summary sentences: the Planning lead states the first active expense-limit budget, for example "You spent €30.80 of your €250.00 limit through Sep 24, with 29 days left." for a budget created on 24 Sep (period 24 Sep to 23 Oct). Capital states "Your net worth grew by €2,075.78 since Aug 31: +€2,031.78 from cash flow and +€44.00 from valuation." on the example book, the values of the card use cases mockup. A trip or event page states "€851.97 of the plan is left." (€900.00 planned, €48.03 recorded). The work insight detail states "Buying Laptop plan for €1,600.00 takes 50% of your net pay." Hidden mode names the subject only, for example "Net worth: amounts as of Sep 24 are hidden."
- Done, title chips: account, category, and subscription pages show the entity chip as the title mark: "Savings · EUR" with the wallet glyph, "Housing" in its stored color, "Music streaming" with the neutral renewal glyph. Hidden mode uses the neutral account label and "Subscription".
- Red: not observed before the code for this part. The tests were written with the implementation. `NativeCategoryIconPersistenceTests` now also checks the color through relaunch, rename, and reorder.
- Package: `CategoryColorTests` 3 of 3, `NativePlanningLeadTests` 2 of 2, `NativeCategoryIconPersistenceTests` 2 of 2.
- UI on the Simulator, iPhone 17 Pro, iOS 27.0: `NativeCardSystemTests` opens each surface on the example book in EN light and in RU dark at xxxL, checks hidden mode, and creates a budget for the Planning lead. Accessibility L made the Overview too long to reach the category row in the test, so the Russian case uses xxxL.
- Screens inspected in the attachments: EN light category, trip, insight, net worth, account, subscription, and Planning lead; EN hidden net worth and trip; RU dark xxxL category, net worth, and insight. Inspection found one defect: the date of the net worth sentence broke between "31" and "авг.". The date now uses a no-break space. That fix was checked by the final UI run, not in a new screenshot.
- Checks on the merge `1d32f7fe`: `./tools/lint.sh` exit 0; `tools/verify-project.py` exit 0; `swift test --enable-code-coverage` (the command of `tools/check.sh`) exit 0, 1043 tests; `tools/verify-coverage.py` 95.86% (65216/68031 lines) against the floor of 95.75%; `./tools/test-ios.sh unit` `NativeEntityMarkTests` and `ShellCatalogTests` 17 of 17; `./tools/test-ios.sh ui` `NativeCardSystemTests`, `NativeBudgetEnvelopeTests`, and `NativePlannedCalendarTests` 11 of 11. `tools/screen_text_lint.py --check` exit 0 before the merge.
- Deviations: the net worth sentence names no account that grew the most, and the trip sentence names no largest category or booked item; the projections have neither. The Planning lead is the sentence above the budget rows, without the hero, caption, figures row, or Cover action of the mockup. The title chip uses the lead sentence chip (0.86 of Title 2); the mockup calls the title mark size an open decision.
- Open:
  - Subscriptions have no category in Core, so their mark, ring, and title chip stay neutral with `calendar-sync`. No category is invented.
  - Veyrandi has no source of merchant logos or brand colors, so no merchant mark exists.
  - The matched geometry move from the strip to the grid is absent.
  - Snapshot baselines are not verified or recorded. Xcode 27.2 build 27B52 is not a registered snapshot profile. `DifferenceCard`, Shell Overview, Planning, and Capital baselines can differ; run `./tools/record-snapshots.sh` on a registered profile and inspect the candidates.
  - Unchanged from the first part: the Recorded cell of `NativeCalendarGrid`, the widget rows, and the widget trip sticker. Transfer and income use the `wallet` glyph.

## Hidden mode, spoken values, and external surfaces (task 7.2, 2026-11-07)

A walk of the populated example book with amounts hidden found leaks that the
static audit did not show:

- The Analytics Categories filter bar showed the account name.
- Places showed the name, address, and category of each place, and it ranked the
  places by spending. The Filters item listed the names.
- Subscription costs showed the subscription name in each row.
- Portfolio review showed the target shares in its targets form.
- VoiceOver said "€ ••••" for the Capital hero.
- The widget and Siri snapshot kept the categories that have spending, in rank
  order. `CategorySpendingQuery` offered them, and the snippet said the category
  name.

Fixes: the hidden snapshot holds no category, the category query offers the
catalog, and the snippet and dialog name no category. The Places report has a
hidden projection (`hidingPlaces(named:)`): each place is named "Place", has no
address or category, and the newest record is first. The filters and the target
form are not shown in hidden mode. Subscription rows say "Subscription". The
Capital hero says "Amounts are hidden".

- Red, package: `swift test --jobs 4 --filter SystemSurface`, exit 1.
  `hiddenSnapshotHoldsNoSpendingCategory` failed.
- Red, UI: `./tools/test-ios.sh ui VeyrandiUITests/NativeHiddenBookTests` on the
  unfixed tree, 4 of 4 failed (`tests-ui-20261107T083056Z-85626`). The first
  VoiceOver walk recorded "€ ••••" for the Capital hero.
- Green, package: `swift test --jobs 4 --filter "SystemSurface|NativePlacesReport"`,
  exit 0, 54 tests, with `hiddenSnapshotHoldsNoSpendingCategory` and
  `hiddenReportNamesNoPlaceAndDoesNotRankBySpending`.
- Green, UI, iPhone 17 Pro, iOS 27.0, dark appearance: `NativeHiddenBookTests`,
  5 of 5, plus the Russian largest-text crawl, 6 of 6, exit 0
  (`tests-ui-20261107T093640Z-54197`). The VoiceOver test moves 30 steps on each of
  the 5 roots with `XCUIDevice.shared.voiceOverService` and asserts that no
  utterance has a currency amount, a percent, a fixture name, or "••••".
- Crawl, temporary test, not committed: 54 pages in English with light appearance
  and default text, and 43 pages in Russian with dark appearance and the largest
  text. The visible and spoken text of each page had no amount, percent, or
  fixture name. The masks fit at the largest text size.
- Lint: `swift format lint --strict` and `swiftlint lint` on the changed files,
  no findings.

Limits:

- The hidden widgets, the Siri snippet, and the trip Live Activity were not
  rendered on a device or in Xcode Previews. The package test proves the snapshot
  that they read. `Widgets/SurfacePreviews.swift` has hidden previews for a later
  render. A real Siri run belongs to task 8.2.
- The Places map keeps the true positions of the places in hidden mode. The
  owner must decide whether the positions are a disclosure.
- Some tab bar images have the symbol name as the label, for example
  `building.classical.columns.fill`. VoiceOver did not say these names in the walk.
- At the largest text size, some date ranges truncate ("1—30 сен…"). The masks do
  not truncate.
- The iPad lane and the full gate did not run for this task.

## Purchase decisions with plans, records, Add, and pay in parts (task 4.4c, 2026-11-07)

Commits: `670229b3` keeps a purchase plan for each decision; `ecd9bff2` connects decisions to the plan page, record detail, the Add chooser, and Save installment plan; `995c3e10` keeps drafts and recents above the purchase check in Add.

- Red, package: before `NativePurchasePlans` was connected, `NativePurchasePlanTests` failed 6 of 17 tests with 8 issues. For example, `aWaitCreatesOnePurchasePlanWithTheLastPrice` failed on `life.plans.first { $0.id == wait.plan }`, and `anExistingPlanTakesTheSavedPartsAndKeepsItsOtherFacts` failed on `stages.count == 4`.
- Red, UI: in the first regression run, `NativeEntryTests` failed. The Plan ahead section pushed drafts and recents below the half-height chooser. `995c3e10` moves the section below them.
- Package, on the merged tree `13d8ea55` (local main `a85b56ab` merged): `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors`, exit 0, 1041 tests. `python3 tools/verify-coverage.py`: production line coverage 95.86% (65031/67842 lines), floor 95.75%.
- Plan and forecast effects (package): a wait makes one wanted plan at the last price. Skip and Remove cancel the plan. Bought without a record keeps the plan active. A confirmed record links the whole expense once and completes the plan. Saved parts keep the price once as a cost, add fees as a cost, and add each payment as a stage. `theForecastSeesEachUnpaidPaymentOnceAndNotAPaidOne` uses `NativePlanScenarioRun` to check this.
- UI, on `13d8ea55`, iOS Simulator: `NativePurchasePlanFlowTests`, exit 0, 2 of 2. On `995c3e10`: `NativePlansTests`, `NativePurchaseSheetTests`, `NativePurchaseRateTests`, and `NativeWaitCommitmentTests` pass. `NativeEntryTests` passes 26 of 29, and the other `NativeTransactionsTests` methods pass.
- Exact values: Desk at €30 with Buy now opens Add new at `30`. The new record shows "Matches waiting item Desk". After Confirm, the plan is Completed, with Plan status Bought. Bike at €600, in 4 parts with fees €24 and interest 0, shows costs of €600 and Fees €24 (Estimated €624), and four stages of €156. Record payment opens at `156` with "Bike · Payment 1 of 4".
- Known failures that exist without this change: `NativeEntryTests` `testManualDraftSurvivesPauseAndRelaunch` (line 60), `testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord` (line 112), `testRussianCrossCurrencyTransferRetainsCommaInputAndExactBalances` (line 460), and `NativeTransactionsTests` `testLargestExactIncomeScrollsWithoutChangingRetainedBalanceOrPrivacy` (`NativeExactValuePixels.swift:158`). They fail at the same lines on base `0a6607c4`.
- Lint, on `13d8ea55`: `mise exec -- ./tools/lint.sh`, exit 0. `screen_text_lint`, exit 0.

Limits:

- Record payment writes one expense. It does not split the principal from the fees or interest.
- Pay in parts has no form for custom dates. The record match card shows on record detail only, not on draft review.
- These parts of the gap audit stay open: the Waiting lead in the Planning block, the Share sheet entry, the App Intent entry, and reason chips.
- Buy later with parts does not make stages. An edit of a plan estimate does not change the wait price.
- `670229b3` was not built by itself. The full gate and the iPad lane did not run for this task.

## iPad panes, keyboard commands, readable columns and block columns (task 4.5, part, 2026-11-07)

Covers 4.5 in `78482f95` (readable columns), `4d924fb8` (record panes), `e2224912` (menu bar commands), `78675017` (Overview block columns), `2d75aab1` (ipad lane), the review fixes `bfb9dd86`, `99def691` and `8bcf2d1c`, and the test fixes `58ac449f`. Task 4.5 stays open because of the gaps below.

- Red, on base `0a6607c4` plus the new UI tests, iPad Pro 11-inch (M5), iOS 27.0: `./tools/test-ios.sh ui VeyrandiUITests/ShellIPadWorkspaceTests`, 5 of 5 failed. Panes: `The detail pane must open on the newest record.` Trash: the pane did not exist. Keyboard: `Command-2 must open transactions.` Readable column: Ask AI was 890 pt wide, not at most 640 pt. Block columns: `native.overview.block.accounts` did not exist.
- Keyboard commands, once, iPad, on the code before the review fixes: the keyboard case passed with the other four, 5 of 5. Command-1 to Command-5, Command-N, Command-comma, Command-F, the wait for an open shell sheet, the wait for the Filters sheet, and Command-[ all did what the case asserts. The case is not in the suite: a key event that XCUITest synthesizes sets `HardwareKeyboardLastSeen` in the Simulator's `com.apple.keyboard.preferences`, which hides the software keyboard from every later test on that Simulator, also after a reboot. On that Simulator `launchAcceptedShell` failed in `ShellAdaptiveNavigationTests` and `ShellIPadTests`. On a new Simulator the same cases passed, 2 of 2.
- Package, on the merged tree `8bcf2d1c` (local main `1bb01ce1` merged): `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors`, exit 0; `python3 tools/verify-coverage.py`: production line coverage 95.86% (65144/67955 lines), floor 95.75%. New host suites: `ShellIPadWorkspaceStateTests`, `ShellCommandTests`, `NativeBlockFlowTests`, 16 tests.
- UI, on `58ac449f`, iPad Pro 11-inch (M5), iOS 27.0: `./tools/test-ios.sh ui VeyrandiUITests/ShellIPadWorkspaceTests`, exit 0, 4 of 4, two runs in a row; `ShellIPadTests/testNativeChromeAndSheetsAtLargestRussianTextSize`, exit 0, 1 of 1.
- UI, on the merged tree, iPad Pro 11-inch (M5), iOS 27.0, exit 0: `ShellIPadTests` `testEveryNativeDestinationAndItsChromeSurviveRotation` and `testAnalyticsStackSurvivesNativeNavigationRotationAndSheets`, `ShellAdaptiveNavigationTests/testSearchKeepsOneCloseAcrossWidthChangesAndClearsTheQuery`, and `NativeTransactionsTests/testSavedExpenseIsSearchableAndCorrectableWithoutLosingQuery`.
- UI, iPhone 17 Pro, iOS 27.0: `ShellIPadWorkspaceTests`, exit 0, 4 of 4, and the search test above, passed. The phone cases check the one-column layout.
- Tools: `mise exec -- python3 -m unittest test_test_lanes` and `test_verify_test_results` in `tools/tests`, exit 0. The ipad lane now has sixteen cases. Lint: `swiftlint lint --strict` and `swift-format lint --strict` show no error in the changed files; the five errors on main are in files this task does not touch.
- Screenshots kept and inspected: the list beside the record pane in portrait and landscape, the hidden-amounts pane, the Ask AI and cash flow columns, the Overview block columns, and one column at the largest text size.
- Independent review found six defects. Fixed: a link from the default pane record replaced the pane and dimmed Back; the hidden pane kept a row marked; a command blocked by a screen sheet was not dimmed; an active search controller counted as a sheet; the readable column test still sent Command-[. Not fixed: the column padding starts at zero for one frame, and the default record comes from the list's results, so a removed record or a space switch can show the old default for one frame.
- Before the stack stayed at accessibility sizes, `testNativeChromeAndSheetsAtLargestRussianTextSize` failed: the space menu was not reachable in the 320 pt list column.
- Design choices: block columns are on Overview only, because DESIGN.md section 11 says the other root screens keep one column that grows to the readable width; Planning, Capital and Analytics get a 720 pt column. Accessibility text sizes keep the Transactions stack, as Overview keeps one column. An empty pane shows no text, because "Select a record" only explained the layout. Up and Down move focus between rows, which is the system behavior; they do not open records.
- Other iPad failures seen: `NativeRecordPageTests/testSplitInPlaceCategoryAndUndoSurviveRelaunch` fails at line 117 on the iPad on base `0a6607c4` too. `NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` expects no "Move to Trash" button after a swipe, but the record pane has one. Neither class is in the ipad lane.

Gaps:

- Resizable windows: rotation and the width change from portrait to landscape were checked on the iPad. A compact-width window on the iPad, which must show the list and push the record, was not driven; the phone checks the same code path.
- By code reading, not observed: row-level sheets in `TransactionsRoot`, such as row edit, can lose their state when the width class swaps the stack and the panes. Add and Settings live on the shell and stay.
- Command-[ does not close one sheet level. iPad sheet kinds and sizes (audit row 15) are not in this task.
- The keyboard commands have host tests only; see above.
- The full gate and the full ipad lane did not run.

## Plan scenarios in the UI (task 4.2f, end, 2026-11-07)

This closes the gaps of "Native plan structure": the stage payment UI test came with task 2.4 (`testRecordPaymentPaysTheFirstUnpaidStageAcrossARelaunch`). This change adds `testScenarioKeepsItsInputsAcrossARelaunchAndAppliesItsOption`.

- Defect: the expected money of a scenario took its first date from the device clock, also in the example book. It now starts on the read day (`nativeOverviewReferenceDate` when it is set).
- Red, iPhone 17 Pro, iOS 27.0, on the code without the fix: the new test failed with `New expected money starts on the example day, 24 September 2026.`.
- Exact values, example book, a plan with an undated stage of 120.50, an option Repair and expected money Bonus of 500: Now €11,855.00, Lowest balance €11,855.00, At the end €12,175.33, and the Partial note for the undated stage. The same values show before Save and after a relaunch. These values were read from the app; no separate calculation made them.
- After the relaunch, the scenario keeps its name and its expected money. Apply, after its confirmation, makes Repair the selected option of the plan.
- UI, on the final code (branch head merged with `main` `034f6bf6`): `./tools/test-ios.sh ui VeyrandiUITests/NativePlansTests`, exit 0, 6 of 6.
- Lint: `./tools/lint.sh`, exit 0.

Limits:

- The scenario stage date pickers and the removal of a scenario have no UI test. Package tests cover the scenario values (`NativePlanWorkflowTests`).
- The full gate and the iPad lane did not run for this task.

## iPad narrow window and sheet-level Back (task 4.5, end, 2026-11-07)

Covers the two open parts of 4.5 in `ce915b1f`. Task 4.5 is done.

- Command-[ over a sheet: the root screens handoff (Keyboard and pointer) gives Command-[ "back one sheet level, or close a pushed page", and says it still goes back while a sheet is open. DESIGN.md section 11 lists Back ⌘[ and does not contradict this. Over an open sheet, Back now goes back one level in the sheet's navigation stack and leaves the sheet open at its first level. Every other command still waits for the sheet.
- The menu now dims commands from observed shell state only. With the window read in the dimmed state, Command-comma did nothing after Add closed, because the item stayed dimmed. A command over a sheet of a screen shows as available and does nothing, except Back. This replaces the dimming part of `99def691`.
- Keyboard, once, on a throwaway iPad Pro 11-inch (M5), iOS 27.0, on `ce915b1f` plus a temporary test that is not committed: exit 0, 1 of 1. Command-1 to Command-5 open the five destinations. Command-N opens Add, and Command-2 waits while Add is open. Command-comma opens Settings. In Settings, the Categories level opens, Command-[ returns to the first level, and a second Command-[ leaves Settings open. Command-F opens search, and Command-1 still runs while search is active. Command-[ closes the Ask AI page. The Simulator was deleted after the run.
- Narrow window, once, on a throwaway iPad Pro 11-inch (M5), iOS 27.0, on `ce915b1f` plus a temporary test that is not committed: exit 0, 1 of 1. The test turned on Windowed Apps in the Settings app and dragged the window corner until the window was narrower than 500 pt. Results: the narrow window shows the list with no detail pane, and a row pushes the record with a Back button and the tab bar. Widening the window back shows the chosen record in the pane beside the list. The kept screenshot shows the narrow window with the pushed record. The Simulator was deleted after the run.

Limits that stay:

- By code reading, not observed: row-level sheets in `TransactionsRoot` can lose their state when the width class swaps the stack and the panes.
- The keyboard and narrow-window checks are one-time observations, not suite tests. A synthesized key event leaves the Simulator with a hidden software keyboard, and the window check changes a system setting.
- The root screens handoff dims Search outside Transactions and Add in a read-only space. The native Search runs from any destination and opens Transactions. The shell has no read-only space state, so Add is never dimmed for one.
- iPad sheet kinds and sizes (audit row 15) are a separate task.

## Trip Live Activity on the native system surfaces (task 8.3, 2026-11-07)

Simulator: a dedicated iPhone 17 Pro, iOS 27.0, `VEYRANDI_SIMULATOR_ID=27AAF0DB-9B64-489C-A8DA-82A942D01D58`. Build: `xcodebuild -scheme Veyrandi` with ad hoc signing (`CODE_SIGN_IDENTITY=-`), so the App Group entitlement applies.

- Red, source: `python3 -m unittest discover -s tools/tests -p 'test_trip_live_activity_links.py'` failed 1 of 3 tests. The Lock Screen presentation in `Widgets/TripLiveActivity.swift` had no `widgetURL`; only the Dynamic Island had one.
- Red, native: `./tools/test-ios.sh ui VeyrandiUITests/NativeTripLiveActivityTests`, exit 1 (`tests-ui-20261107T133204Z-64532.xcresult`). A tap on the Dynamic Island from Overview opened the trip page. A tap on the Lock Screen banner from Overview opened the app on Overview: "the Lock Screen must open the trip page".
- Fix: the Lock Screen presentation now has `.widgetURL(model.link.url)`, the same `veyrandi://open/trip` link as the Dynamic Island.
- Green, source: the same unittest command, 3 tests, OK.
- Green, native: the same `test-ios.sh` command, exit 0, 1 of 1 test passed (`tests-ui-20261107T172433Z-713.xcresult`). The test creates a trip for today with a €900 plan in a fresh store and allows names and amounts for the Lock Screen. It then checks these steps:
  - Start: the compact Dynamic Island shows the suitcase and "Day 1". Its label is "Private Tbilisi, Day 1". A tap opens the trip page.
  - Lock Screen: the banner label is "Private Tbilisi, Day 1 of 1, € 0.00 of € 900.00 planned". A tap opens the trip page.
  - Update, palette: after Sage is chosen in Settings, the running banner shows the Sage cover. The cover pixel is (23, 48, 66) for Slate (asset 23, 48, 68) and (22, 51, 47) for Sage (asset 22, 52, 48).
  - Update, hidden mode: after Hide amounts, the banner label is "Trip, Day 1 of 1, amounts hidden", with the caption "Amounts are hidden" and masked figures. No label or value on SpringBoard contains the trip name, "900", "0.00", or "planned". A tap opens the trip page.
  - End: after Remove trip or event, no Live Activity shows on the Lock Screen.
- Lint: `mise exec -- ./tools/lint.sh`, exit 0. `python3 tools/verify-project.py`: the project matches `project.yml`.
- Observed system behavior: iOS starts a Live Activity only from the foreground. The test waits 3 seconds after a save before it presses Home. The host publishes again when the app becomes active. On a loaded Simulator, the widget extension took up to about 16 seconds to draw a new activity.

Limits:

- The test does not record a Lock Screen with a passcode or a Dynamic Island expanded presentation. The system can redact a permitted banner while the device is locked with a passcode; the Simulator has no passcode.
- Not observed: a removal followed by suspension before the host publishes. The test gives the host 3 seconds. The activity content goes stale at the next midnight.
- The full gate and the iPad lane did not run for this task.

## Native asset details correction: fault, recovery, hidden, Russian, largest text and iPad (task 4.3d, end, 2026-11-07)

- Scope: the native open parts of 4.3d. Public preparation, shared precision, stale-basis and Core rejection are in "Investment asset metadata correction preparation" and "Exact retained investment review presentation".
- Defect: after a real failed Save, the asset details editor kept "Changes were not saved" and Review again at the end of a long lazy Form. The screen looked unchanged. The feedback now sits above the docked Save, and at accessibility text sizes it moves inline to the top of the Form and the Form scrolls to it (the same rule as the opening editor).
- Red, iPhone 17, iOS 26.5, before the fix: `tests-ui-20261107T182238Z-64719` failed with `native.investment.asset.failure must exist.` right after the failed Save, in English and in Russian at the largest text size.
- New tests in `UITests/NativeInvestmentRecoveryTests.swift`, with `-native-test-review-save-failure` (a real read-only store, no mocked branch):
  - Retained recovery: the failed Save shows its message between the bar and Save without a scroll. After a relaunch, Unfinished changes lists one review. With Hide amounts on, the original name and the proposed symbol show "Amounts are hidden" and keep their titles for VoiceOver. With amounts shown, the original name "Editable asset" and the proposed symbol CORR and unit "shares" show. Save reviewed changes saves once. After a relaunch, cash €500.00, quantity 10, ownership 50% and full cost €100.00 are unchanged, and the editor reopens with CORR.
  - The same test in Russian at the largest text size (AX XXXL).
  - Discard: Review again after the failed Save returns to the editor with CORR kept; after a relaunch Unfinished changes lists no review and the symbol is not saved.
- Test-only reds, not app defects: in Russian at the largest text size a tap on the name field selected the word "asset", so the typed text replaced it (`tests-ui-20261107T172607Z-17439`); the test now edits only the empty symbol. Sixteen short drags did not reach the lower lazy rows (`tests-ui-20261107T174852Z-22921`); the helper now drags further in each direction. On iPad the form sheet is smaller than the window, so a field under the docked actions counted as visible (`tests-ui-20261107T185507Z-98257`); the helper now uses the open form, its docked actions and the keyboard as the clear area.
- Green, iPhone 17, iOS 26.5, on the branch merged with `main` (`e1d201ca`): `./tools/test-ios.sh ui VeyrandiUITests/NativeInvestmentRecoveryTests VeyrandiUITests/NativeInvestmentMetadataTests`, exit 0, 5 of 5 (`tests-ui-20261107T191420Z-84641`, recovery 209.964 s, Russian largest 373.809 s, discard 125.255 s).
- Green, iPad Air 11-inch (M4), iOS 26.5, before the merge with the same app code: `./tools/test-ios.sh ui VeyrandiUITests/NativeInvestmentRecoveryTests/testRetainedAssetDetailsRecoverFromUnfinishedChanges ...`, exit 0 (`tests-ui-20261107T190036Z-9250`, 217.185 s).
- Captures inspected: the hidden review masks each user value; the Russian largest-text failure shows "Изменения не сохранены" and "Проверить снова" at the top above the facts.
- Lint: `./tools/lint.sh`, exit 0, on `e1d201ca`.

Limits:

- The iPad run used English at the default text size only. No Russian or largest-text run on iPad.
- VoiceOver was checked through the accessibility labels of the combined rows, not with VoiceOver running.
- The full gate did not run.

## Native retained trade and metadata recovery: hidden, VoiceOver labels, Russian and larger text (task 4.3e, end, 2026-11-08)

- Scope: the native open parts of 4.3e. Exact reconstruction from the command and full trusted basis, and the public recovery rejection (stale, unit, compound, mixed quote), are in "Exact retained investment review presentation". The opening common recovery, also at the largest text size, is covered by `NativeInvestmentOpeningTests`. The metadata common recovery is in the 4.3d entry above.
- Defect: after a real failed Save, the trade editor kept "Changes were not saved" below the reviewed trade facts, off the screen. The feedback now sits above the docked Save, and moves inline to the top of the Form at accessibility text sizes.
- Red, iPhone 17, iOS 26.5, before the fix: `tests-ui-20261107T182238Z-64719` failed with `native.investment.trade.failure must exist.` right after the failed Save, in English and in Russian at the largest text size.
- New tests in `UITests/NativeInvestmentRecoveryTests.swift`, from 10 shares with a €100 FIFO cost and €500 cash, with `-native-test-review-save-failure`:
  - Buy 5 for €60 with a €2 fee: the failed Save shows its message without a scroll. After a relaunch, Unfinished changes lists one review. With Hide amounts on, gross, full cost after and cash after show "Amounts are hidden" and keep their titles for VoiceOver. With amounts shown, the original quantity 5, gross €60, fee €2, quantity after 15, full cost €162 and cash €438 show. Save reviewed changes saves once; after a relaunch cash is €438, quantity 15, full cost €162 and trade history has one trade.
  - The same buy in Russian at the largest text size (AX XXXL). Captures show wrapped rows with every value readable, and hidden values masked.
  - Sell 3 for €45 with a €1 fee: the recovered review shows the exact realized gain €14.00, quantity after 7, full cost €70.00, cash €544.00 and FIFO; the gain is masked in hidden mode; after Save and a relaunch cash is €544, quantity 7 and full cost €70.
- Green, iPhone 17, iOS 26.5, on `a6336b93` (the trade fix on top of the 4.3d landing, `main` unchanged): `./tools/test-ios.sh ui VeyrandiUITests/NativeInvestmentRecoveryTests VeyrandiUITests/NativeInvestmentTests/testReviewedBuyAndSellKeepExactCashQuantityBasisAndRelaunch VeyrandiUITests/NativeTradeReversalTests`, exit 0, 7 of 7 (`tests-ui-20261107T193433Z-23722`).
- Green on `d092ee19` (the sale case): `./tools/test-ios.sh ui` with the three trade tests of `NativeInvestmentRecoveryTests`, exit 0, 3 of 3 (`tests-ui-20261107T200453Z-51857`; sale 268.531 s, buy 253.816 s, Russian largest 576.248 s).
- Green, iPad Air 11-inch (M4), iOS 26.5, with the same trade form code: the English buy recovery, exit 0 (`tests-ui-20261107T190036Z-9250`, 250.973 s).
- Lint: `./tools/lint.sh`, exit 0, on `a6336b93`.

Limits:

- Selected-lot and average-cost sales were not recovered natively; the public tests cover their reconstruction.
- VoiceOver was checked through the accessibility labels of the combined rows, not with VoiceOver running.
- The full gate did not run.

## Entry and setup: evidence map and regression on current main (task 2.2, 2026-11-08)

Task 2.2 is closed by work recorded earlier and by one regression run on the current app code. Each part of its wording maps to evidence:

- Account setup: task 1.3 and "Native first account and scoped account detail"; "Additional native accounts".
- Manual Expense, Income and Transfer: "Durable manual command and raw draft boundary", "Native first-create and correction journey", "Exact native amount entry".
- Chooser and defaults: "Durable scoped entry preferences" and "Native interface language and region"; the full chooser, foreign amounts, planned payment and refund types came with task 2.4.
- Scoped draft review and cancellation: "Confirmed Entry discard and fresh review", "Native durable reviewed-command recovery and complete write basis".

Regression, iPhone 17, iOS 26.5, dedicated Simulator, app code of `main` `bc7bcdfa` (`db5003a5` changes only `tasks.md`):

- `./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests VeyrandiUITests/NativeSetupTests VeyrandiUITests/NativeEntrySettingsTests` (`tests-ui-20261107T202808Z-99944`): 25 `NativeEntryTests` and 1 `NativeEntrySettingsTests` passed, no failure; the shared build slot then stopped the run at its 45-minute limit (exit 137).
- The tests that did not run, by method filter (`tests-ui-20261107T211346Z-2393`): exit 0; 5 more `NativeEntryTests` (Russian largest failed save and discard, Russian largest rotation, Save as template, text card review, unreadable drafts) and 2 `NativeSetupTests` passed.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeAdditionalAccountTests` (`tests-ui-20261107T213846Z-38532`): exit 0, 1 of 1.
- The six `NativeEntryTests` failures that the 2.4 entry records on base `8cafac97` do not occur on this code: `testManualDraftSurvivesPauseAndRelaunch`, `testRepeatRecentRequiresConfirmationBeforeCreatingAnotherRecord` and `testRussianCrossCurrencyTransferRetainsCommaInputAndExactBalances` passed in the first run.

Limits: no iPad run for Entry in this pass (4.5 covers the iPad panes); the full gate did not run.

## Widget links to the Planning agenda and to another real space (task 8.1, 2026-11-08)

- Red, routing: `swift test --filter SystemSurfaceLinkRouting` with the new expectations failed 3 issues in 10 tests. The Upcoming link resolved to the Overview Upcoming route, and Planning was not selected.
- Red, native: `./tools/test-ios.sh ui VeyrandiUITests/NativeSurfaceLinkTests` on a dedicated iPhone 17 Pro Simulator, iOS 27. After `veyrandi://open/upcoming?space=...`, the app showed Overview with "This Overview page is no longer available." and no agenda.
- Fix: `SystemSurfaceLinkTarget.planningAgenda`. The Upcoming link selects Planning and clears its stack, so Planning shows its root, where the agenda section (task 4.2h) comes first.
- Green, routing: the same command passed 10 tests in 2 suites.
- Green, native: `./tools/test-ios.sh ui VeyrandiUITests/NativeSurfaceLinkTests VeyrandiUITests/NativeBackupTests/testSurfaceLinkOpensAnotherRestoredSpace` passed 2 of 2.
  - The Upcoming link opened from Capital shows Planning with the Upcoming week strip and "No upcoming payments".
  - Another real space: the test creates and verifies an encrypted local backup, restores it as "Second space", and opens that space. A link `veyrandi://open/accounts?space=<first space>` then switches to Personal and opens Capital, Accounts with the restored account. The first space identifier is the test store identity.
- The other-space link needed no code change; it passed natively on its first run. Earlier, only routing tests covered it.
- Lint: `./tools/lint.sh` exit 0.

Limits:

- The links were opened with `XCUIApplication.open(_:)`, not with a tap on a Home Screen widget. The widget writes the same URL (`SurfaceBlock.upcoming.link`).
- The Upcoming link does not scroll Planning. When the person has scrolled the Planning root, the agenda can be above the visible area.
- Still open in 8.1: even pace waits for an owner decision.

## Overview: incomplete Difference, hidden state, iPhone and iPad (task 4.1, end, 2026-11-08)

Task 4.1's listed gap (iPad block columns and tile states) moved to 4.5, which is done. This pass adds the missing native incomplete state and repeats the Overview checks on current code.

- Earlier evidence: "Native cash flow and Difference source navigation" (exact values, sources, Back, hidden projection), "Actual Difference card renderer regressions" (incomplete, hidden and Russian renders on macOS only), and the Overview block columns in the 4.5 entries.
- New UI test `NativeReportTests/testDifferenceIsIncompleteWithoutARateAndExactAfterAManualRate`: an expense of 12.40 EUR, then reporting currency USD with no rate. Difference shows "Incomplete", "no current rate for 1 record in EUR" and Add rate, with no 0.00 and no EUR total. After a manual rate 1 EUR = 1.25 USD, Difference shows the exact 15.50 and no "Incomplete". The behavior existed; the test passed on its first run, so there is no feature red.
- `testDifferenceOpensAcceptedSourcesAndHiddenProjection` failed on iPad at its own amount correction step: the iPad edit menu has no "Select All" item (`tests-ui-20261107T212734Z-26259`). The test now uses Command-A on iPad; the iPhone path is unchanged.
- Green, iPhone 17, iOS 26.5, on `f369fa37` (`main` `c367821a` plus the two test commits): `./tools/test-ios.sh ui VeyrandiUITests/NativeReportTests` with `NativeOverviewTests` `testPopulatedDemoSourcesTilesAndContextRoutes`, `testDemoRussianLargestTextAndHiddenAmounts` and `testOverviewChartModeAndCustomizationSurviveRelaunch`, and the two 2.1 tests (`tests-ui-20261107T214908Z-49100`): exit 0, 7 of 7.
- Green, iPad Air 11-inch (M4), iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeReportTests` (`tests-ui-20261107T214128Z-42973`): exit 0, 2 of 2, including sources, correction and hidden projection.
- Lint: `./tools/lint.sh`, exit 0, on `bd5f4e74`'s tree.

Observations, not changed:

- `ShellIPadWorkspaceTests/testOverviewBlocksFlowInColumnsAndLargestTextKeepsOneColumn` fails on the iPad Air 11-inch in portrait (`Blocks flow row by row`). The rule needs 2 × 380 + 28 = 788 pt; this iPad has 820 − 40 = 780 pt, so Overview keeps one column. 4.5 observed two columns on an iPad Pro 11-inch (794 pt). The test assumes the wider iPad; the layout follows the width rule.
- In the incomplete state the chart panel shows Income "Unavailable" although there is no income, and an axis label "$1" with no bars.

Limits: the full gate did not run.

## First account and manual Add: failure retention, recovery and relaunch (task 2.1, end, 2026-11-08)

- Earlier reds on this path: "Durable local ledger acceptance" (repository unavailable, lost-update race), "Durable manual command and raw draft boundary" (preparation and draft reopen), "Native first-create and correction journey" (rapid input lost 12.50 as 12.), task 1.3 setup, and "Confirmed Entry discard and fresh review".
- Covered before this pass: setup to Saved and relaunch (`NativeSetupTests`), Saved and Add another (`testManualExpenseReachesSavedAndAddAnother`), draft relaunch (`testManualDraftSurvivesPauseAndRelaunch`), and a real failed save with visible feedback and confirmed discard in English and in Russian at the largest text size (`NativeEntryTests` in `NativeRecordRecoveryTests.swift`).
- Missing before this pass: recovery of a failed save. New UI test `testFailedManualSaveRecoversFromItsDraftAfterRelaunchAndSavesOnce`, with `-native-test-review-save-failure` (a real read-only store): the 12.50 expense fails with visible feedback and no Saved. After a relaunch the cash is still 500.00 and Add lists one draft. The draft reopens with 12.50 and saves. After another relaunch the cash is 487.50, Add has no draft, and Transactions has one 12.50 record.
- The behavior existed; the new test passed on its first run (`tests-ui-20261107T202808Z-99944`, 118.396 s), so there is no feature red for it.
- Green, iPhone 17, iOS 26.5, on `f369fa37`: `tests-ui-20261107T214908Z-49100`, exit 0, with `testKnownFailedPreparedSaveCanBeExplicitlyDiscardedAndStaysDiscarded` (7 of 7 in that run).

Limits: no iPad or Russian run of the new recovery test; the full gate did not run.

## Cash-assignment category budgets: two periods, recovery, failed save and hidden amounts (task 4.2c, end, 2026-11-08)

- Earlier reds on this path: "Native cash-backed category-budget owner" (owner runtime and category correction), "Checked immutable cash-budget consumption and release foundation" (actual use), "Native cash assignment route" (missing route), and "Cash use, move and proposal on the example book" (save on the fixed day).
- Two-period attribution, unassigned pool and partial recovery: `NativeCashReleaseTests.testFuturePeriodReleaseReducesMultiPeriodShortageWithoutMovingCash` now releases 30 from the future period, relaunches, and reads shortage 100.00, period 0 assigned and outstanding 100.00, period 1 assigned and outstanding 70.00. It then releases 100 from the first period, relaunches, and reads shortage 0.00, period 0 at 0.00, period 1 at 70.00, and the account at 70.00. Red with a wrong expectation for period 1 (100.00): the label read "Assigned, €70.00".
- Storage failure: new `NativeExampleCashFundingTests.testFailedReleaseSaveKeepsTheReservationUntilTheKeptReviewSaves`, with `-native-test-review-save-failure`. A release of 5 from 20 shows the failure and no Saved. After a relaunch the period still holds 20.00. The kept Planning review saves, and after another relaunch the period holds 15.00. Red with 15.00 expected after the failure: the label read "Assigned, €20.00".
- Hidden presentation: `NativePlanningPrivacyTests.testHiddenCashBudgetNameIsNeutralAcrossRetainedDetailAndAssignment` now also reads the unassigned pool as "Amounts are hidden" with no currency sign. Red with "€" expected: the label read "Unassigned pool, Amounts are hidden".
- Package coverage on the same tree: `NativeCashBudgetFundingTests.twoPeriodReservationsUseCurrentAcceptedFundingWithoutInventingLimits`; `NativeFundingUseTests` for replay (`consumedActualSurvivesRestartAndReplaysOnceWithoutMovingCash`), shortage recovery across periods, and wrong category, period, duplicate coverage and stale authority.
- Current day: the example-book release, move and proposal tests save on the fixed day 2026-09-24.
- Green, iPhone 17, iOS 26.5, on `d7bda366` with these edits: `tests-ui-20261107T223902Z-29581`, exit 0, 3 of 3. `swift test --filter 'NativeFundingUseTests|NativeCashBudgetFundingTests'`: 5 tests passed, exit 0.

Limits: no iPad or Russian run of these tests; hidden amounts are read on the pool row only; the full gate did not run.

## Task 4.3 open parts (2026-11-08)

### Capital debt row text

- Defect: a Capital debt row showed only the name and the remaining amount. The mockup row (`debtNext`) states the next minimum payment and the count left.
- Red, iPhone 17, iOS 26.5, before the change: `./tools/test-ios.sh ui VeyrandiUITests/NativeDebtInterestTests/testDebtRowStatesTheNextPaymentAndPaymentsLeft` (`tests-ui-20261107T220632Z-99362`) failed with `The row names the next minimum payment. Label: Bank loan, 1,000.00 euros.`
- Change: the row has a second line from `NativeDebtPaymentTimeline`, "Next €250.00 on Dec 8 · 5 payments left", computed once per accepted read and day. Hidden mode drops the amount ("Next payment on Dec 8 · 5 payments left"). The count shows only when the minimum payments clear the debt. EN and RU plural strings are in the String Catalog.
- Green on the same Simulator: `./tools/test-ios.sh ui VeyrandiUITests/NativeDebtInterestTests VeyrandiUITests/NativeDebtPrivacyTests VeyrandiUITests/NativeDebtTests VeyrandiUITests/NativeExampleCapitalTests` (`tests-ui-20261107T221908Z-16564`), exit 0, 13 of 13. The new test also checks hidden mode and a relaunch. Lint: `./tools/lint.sh`, exit 0.
- Not observed: the Russian line at runtime and the largest text size.

## Durable Settings, scope and restart (task 5.1, 2026-11-08)

Native, dedicated iPhone 17 Pro Simulator, iOS 27, tree at `c4c97f79` with the new test.

- Restart, existing tests: `./tools/test-ios.sh ui` with `NativePreferenceRestartTests`, `NativeInterfaceTests/testRussianRegionSurvivesRelaunchAndPreservesPausedEnglishInput`, `NativeEntrySettingsTests`, `NativeCurrencyTests/testReportingChoiceAndManualRateSurviveRelaunchWithoutChangingOriginalBalance`, and `NativeAppearanceTests/testSelectedAppearanceSurvivesRelaunchAndReachesLockWindow` passed 5 of 5 (`tests-ui-20261107T220750Z-3933`). These cover lock timing (After 5 minutes; a restart still locks), Hide in the app switcher, week start, haptics, upcoming reminders with a 3-day lead time, the monthly review, About, the Russian region, entry mode, the default account, the reporting currency with a manual rate, and the selected appearance.
- Scope, new test: `NativeBackupTests/testPersonChoicesFollowEverySpaceAndDefaultAccountStaysInItsSpace` restores a verified backup as a second real space. In that space it chooses the Sage palette, Sunday as week start, Amount first, and its own default account. A link then opens the first space. There, Settings shows Sage, Sunday and Amount first, and the default account is "No default account". After a restart the first space opens with the same values. Passed 1 of 1 (`tests-ui-20261107T224605Z-48987`).
- Red: none. Commit `ba5c8cd8` (2026-11-05) had already added lock timing, week start, and the reminder kinds and timing of the notification-services requirement. The first scope run failed only in the test: the entry mode and default account pickers state their choice in the label ("Entry mode, Amount first"), not in the value. The test now accepts either form; no app code changed.
- Lint: `./tools/lint.sh` exit 0.

Limits:

- Open, owner decision: the exchange-rate source. The adapters exist (`docs/currency-rate-integrations.md`), but Settings offers the reporting currency and manual rates only. The owner must choose which source or sources Settings offers, and whether a rate request needs an explicit opt-in. No source was chosen here.
- Not observed natively: that the next notification publication uses the changed kind, lead time and hour. Package tests cover the request schedule (`SystemSurfaceProjectionTests`, `NativeUpcomingDueNotificationCodecTests`); the UI test reads Settings only.
- The scope test does not change the language, the lock, or the notifications in the second space. Those choices use the same person store as the palette and week start.

### Corporate action reversal

- Scope: a split, a quantity correction or a received distribution can be reversed with a reason through one reviewed command (`reviewedInvestmentActionReversal`), as a trade can. The action stays in history without a financial effect. The added lot is marked removed, and the lot adjustment, adjustment cost and basis treatment of the action are dropped. The cash of a distribution moves to a trash group of the command, and Trash cannot restore it alone. A trade, movement or other action of an affected position on or after the action date blocks the reversal; a split affects every position opened before it. Conversions and asset-wide distributions, which no reviewed command records, cannot be reversed.
- Red: `swift build --build-tests` with the new tests failed with `cannot find type 'NativeInvestmentActionReversalPrepared' in scope`. The native test was written with its screen and has no separate red run.
- Package: `swift test --filter "NativeInvestmentActionReversalTests|NativeInvestmentActionTests|NativeInvestmentReversalTests"`, exit 0, 28 tests in 3 suites. The new suite checks a split, a distribution (cash 512.50 back to 500.00; restore of the cash alone refused), a correction up with its cost, a correction down to 3 and to 0 (lots [10], basis 100), a later and a same-day trade (`investmentReversalBlocked`), a second reversal (`investmentActionUnavailable`), the retained command and a restore round trip. Values come from the spec scenarios.
- Independent money review: no Critical or High finding. Two Low findings were fixed with the change: a split reversal was blocked by trades of positions opened after the split, and the reversal accepted kinds that no reviewed command creates. Not covered by a test: a split reversal with a second position of the same asset.
- Full package with coverage: `swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage ...`, exit 0; `tools/verify-coverage.py`: production line coverage 95.86% (65563/68391), floor 95.75%.
- UI, iPhone 17, iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeExampleCapitalTests VeyrandiUITests/NativeTradeReversalTests` (`tests-ui-20261107T230142Z-81618`), exit 0, 10 of 10, including the new `testInvestmentSplitReversalKeepsTheActionInHistory` (Reverse action, reason, review with the quantity after, Action reversed, the row marked Reversed with its reason, no second Reverse action, the quantity before the split). On the branch merged with `main` (`f1e5c5fe`): the same new test (`tests-ui-20261107T232625Z-22651`) and the 28 package tests pass. Lint: `./tools/lint.sh`, exit 0.
- Not observed: Russian, the largest text size, iPad and hidden mode of the reversal sheet.

### Noncash valuation correction

- Scope: each current valuation in the history of a noncash asset or liability offers Correct valuation. The correction keeps the date, needs another value and a later time, and is refused for a record that a later correction already replaced. The review shows the original and the corrected value. The original stays in history, marked "Replaced by a correction", and net worth reads the corrected value. The model already let a later record of one date replace an earlier one; the change adds the reviewed route and `NoncashPosition.replaced(_:)`.
- Red: `swift build --build-tests` with the new tests failed with `value of type 'NativeNoncashInput' has no member 'corrects'`, `'NativeNoncashPrepared' has no member 'corrected'` and `'NoncashPosition' has no member 'replaced'`.
- Package: `swift test --filter "NativeNoncashCorrectionTests|NativeNoncashTests"`, exit 0, 8 tests in 2 suites (1000 corrected to 900; another date, the same value, the same instant and a replaced record refused; a second correction of the current record accepted).
- UI, iPhone 17, iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeCapitalRecordsTests` (`tests-ui-20261107T234423Z-35306`), exit 0, 2 of 2. The new test corrects Car 1,000.00 to 900.00, checks the original and corrected values in review, the owned value 900.00, the replaced row with 1,000.00 and no second Correct valuation, and net worth 1,400 after a relaunch.
- Full package with coverage: exit 0, 1044 Swift Testing tests in 168 suites; production line coverage 95.87% (65595/68423), floor 95.75%.
- Lint: `./tools/lint.sh` exit 2, only on four findings in `NativeRecordMoreActions.swift`, `NativeRecordAmountForm.swift` and `NativeRecordSplitEditor.swift`, which came from `main` (`893cfeb5`, `e5cfbfd7`) and which this change does not touch. The changed files pass strict SwiftLint and swift-format.
- Not done, owner decision: noncash archive. An archived position keeps its financial effect, so net worth would still count its last value; the rule for net worth at archive is not decided.

### Holding linked account and net worth choice

- Scope: the create form of a holding offers "Linked position account" (the account whose units must carry its trade cash; Core already required this) and "Include in net worth". The detail states the linked account and has the net worth toggle. A holding left out of net worth adds no net worth row; its records, cost and cash stay as entered. `AssetPosition.includedInNetWorth` is a new field of the unreleased holding format, and every place that rebuilds a position passes it on.
- Red: `swift build --build-tests` with the new tests failed with `cannot find 'NativeHoldingInclusionPreparation' in scope` and `value of type 'AssetPosition' has no member 'includedInNetWorth'`.
- Package: `swift test --filter "NativeHoldingInclusionTests"`, exit 0, 2 tests (the row leaves net worth; a trade, a split, archive and restore keep the choice; the same choice and a stale read are refused).
- UI, iPhone 17, iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeCapitalRecordsTests VeyrandiUITests/NativeInvestmentTests VeyrandiUITests/NativeInvestmentOpeningTests/testOpeningCorrectionKeepsExactCostOriginalFactsCashAndOneOwnerAfterRelaunch` (`tests-ui-20261108T000207Z-55523`), exit 0, 9 of 9; the new test links Investment cash, turns net worth off, and finds both after a relaunch. Rerun after a layout move: `tests-ui-20261108T003427Z-70027` below.
- Not done, owner or architecture decision: a holding image. No capital owner can hold an image yet; a goal image is refused by Core as well.

### Price history and the selected price

- Scope: the holding detail lists every manual price of the asset, newest first, and marks the selected one. Use this price makes another price the one that values every holding of the asset. Every price stays, and quantity, cost and cash do not change.
- Red: with the new preparation set aside, `swift build --build-tests` failed with `cannot find 'NativeQuoteSelectionPreparation' in scope`.
- Package: `swift test --filter "NativeQuoteSelectionTests|NativeHoldingInclusionTests"`, exit 0, 4 tests (half of 10 shares: 125 at the selected 25, 100 after choosing 20; the selected price and an unknown price are refused).
- UI, iPhone 17, iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeInvestmentMetadataTests VeyrandiUITests/NativeCapitalRecordsTests/testHoldingLinkedAccountAndNetWorthChoiceSurviveRelaunch` (`tests-ui-20261108T003427Z-70027`), exit 0, 4 of 4; the new test adds 20 and 25, sees €125.00, uses €20.00, sees €100.00 and keeps it after a relaunch.
- Full package with coverage, parts 4 and 5 together: exit 0, 1044 Swift Testing tests in 168 suites; production line coverage 95.87% (65674/68502), floor 95.75%. The changed files pass strict SwiftLint and swift-format; full `./tools/lint.sh` still stops only on the four findings that came from `main` in the record files.
- Not done, owner decision: price freshness. Core applies a freshness limit to provider prices only, and a manual price is always fresh. Provider connections are deferred for the first release (owner decision of 2026-11-05), so a freshness setting has nothing to act on unless manual prices get a freshness limit.

### Full valuation basis page

- Scope: Valuation basis now states the day and reporting currency of the valuation ("Current valuation · as of Nov 8, 2026 · EUR"), each position without a value with the next step, each converted position, and each rate in use, with the route to Currency and rates. An identifier on the page container replaced the identifiers of its rows and was removed.
- The native test was written with the page and has no separate red run. Two test-only failures preceded green: the basis button sits under the toolbar glass when the lead scrolls, and the rate editor route from the nested sheet did not expose the source options, so the test adds the rate through Settings.
- UI, iPhone 17, iOS 26.5: `./tools/test-ios.sh ui VeyrandiUITests/NativeCapitalRecordsTests/testValuationBasisNamesTheMissingRateAndThenTheRateInUse VeyrandiUITests/NativeCapitalAccessibilityTests` (`tests-ui-20261108T011331Z-98483`): the basis test passed (a USD asset is under "Without a value" with "No rates"; after 1 USD = 0.9 EUR it is under "Converted values" and the rate is listed). Capture inspected.

### RU, VoiceOver and iPad of the Capital record screens

- New `UITests/NativeCapitalAccessibilityTests.swift`: the Capital root, the noncash detail and form, the holding detail, the split form and the portfolio review run the enforced audit (`ShellAccessibilityTests.enforced`: element detection, hit region, sufficient element description, trait) in Russian at the largest text size.
- iPhone 17, iOS 26.5 (`tests-ui-20261108T012329Z-2819`): exit 0, 2 of 2. Captures inspected: rows wrap and stay readable; in the split form the date row sits behind the docked Review button until the form scrolls.
- iPad Air 11-inch (M4), iOS 26.5 (`tests-ui-20261108T012639Z-3621`): exit 1. Two findings, not fixed:
  - The split form fails the audit with "Potentially inaccessible text" for one element with no label and no identifier.
  - The app ends with SIGABRT when a test types a value in the noncash form and then opens the currency picker while the keyboard is up. The crash report (`~/Library/Logs/DiagnosticReports/Veyrandi-2026-11-08-053201.ips`) has no app frame: an AttributeGraph precondition failure during a UIKit keyboard keyplane change while a view moves between windows. A focus-state change in the form did not change the result and was reverted. Every other iPad Capital test in that run then failed because the app was not running.
- Not done: the Russian split form and noncash detail on iPad, and a fix for the two iPad findings.

### Task 4.3 owner decisions

- Decided 2026-11-08 and recorded in `docs/product-decisions.md`: noncash archive ("stop counting at archive") and capital growth ("build it in first release"). Both are implemented below.
- Decided 2026-11-08 and recorded in `docs/product-decisions.md` (`0608fa7d`): holding and goal images, manual price freshness, and retained Capital snapshots (month end and on request). All three are implemented below. No 4.3 owner decision remains open.

### Task 4.3 noncash archive (2026-11-08)

- Rule: net worth stops counting an archived noncash position from its archive date; its valuations and history stay. `NoncashPosition.archivedOn` holds the date, only an archived position has one, and the date cannot precede the first valuation. `ownedValue(asOf:)` returns no value on or after the date, so every net worth reader applies the rule. An archived position takes no new valuation or correction. The wire format stores the date directly (no migration, pre-release).
- Red: `NativeNoncashArchiveTests` did not compile at `06fbf480` (no `archivedOn`, no `NativeNoncashArchivePreparation`). The first run raced the source edits, so the log shows the same missing member from Persistence.
- Green: `swift test --filter "NativeNoncash|NoncashPosition|LedgerArchive"` passed 13 tests in 4 suites, including the 2 new archive tests (value before and after the date, overview row, balances unchanged, archive round trip, restore keeps the date; early, future and repeated archives and a later value refused).
- Native: `testArchivedPositionLeavesNetWorthAndKeepsItsHistoryAfterRelaunch` (iPhone 17 Pro, iOS 26.5) passed: net worth goes from 1,500 to 500 after the archive and after relaunch, the Capital row reads "Archived", the detail shows "Archived on" and the history, and offers no new valuation. The first run failed because the confirmation dialog exposes two matching buttons; the test now taps the first match.

### Task 4.3 capital growth scenario (2026-11-08)

- `NativeCapitalGrowthProjection` runs `CapitalGrowthEngine.simulate` monthly over 1 to 50 years from the person's starting capital (today's net worth when it is not negative), monthly contribution or withdrawal, and yearly return, inflation, fee and tax percents. It states the value, the value in today's money, the amount paid in, the fees, the tax, and the month capital runs out. It changes no records and is not saved; saved scenarios wait for the retained-snapshot decision.
- Red: `NativeCapitalGrowthTests` did not compile (`NativeCapitalGrowthInput` and `NativeCapitalGrowthProjection` missing).
- Green: the 5 new tests and the 11 Core growth tests passed. Expected values come from an independent Python Fraction calculation: 1,000 start, 100 a month, 12 % return, 1.2 % fees, 25 % tax for 1 year gives 2,337.89, fees 20.66, tax 45.96, paid in 2,200.00; zero assumptions keep 100; 12 % return with 12 % inflation keeps 100 in today's money; a withdrawal of 60 from 100 runs out in the second month.
- Native: `NativeCapitalGrowthTests` passed on iPhone 17 Pro, iOS 26.5; the screen shows the same four values, and a withdrawal of 5,000 states when capital runs out. Not checked: RU, the largest text size and iPad for this screen.

### Task 4.3 manual price freshness (2026-11-08)

- `474da7b5`: `InvestmentAsset.manualFreshnessDays` (default 365, range 0 to 36,500, the same as a noncash valuation). A manual price older than the limit still values the holding; `isStale(_:asOf:)` marks it, and the holding detail shows "This price is older than its freshness limit." under the selected price. The asset details form sets the limit; later prices, the archive and a restore keep it.
- Red: `NativePriceFreshnessTests` did not compile (`manualFreshnessDays`, `isStale`, `NoncashDefinition.defaultFreshnessDays` missing). Green: 2 tests. The commit alone builds with `swift build --build-tests` in a detached worktree (exit 0).
- Native: `testAManualPriceOlderThanTheFreshnessLimitIsMarkedStale` (iPhone 17 Pro, iOS 26.5) passed: a limit of 0 days and a price dated yesterday show the stale mark, also after relaunch. First runs failed on the test (the new field had no keyboard Done, and price history shows only with two prices); the mark moved to the selected price row, which always shows.

### Task 4.3 holding and goal images (2026-11-08)

- `f698de93`: `AssetPosition.image` and the existing `SavingsGoal.image` name one photo in the encrypted attachment store. Attachments now have a typed owner (`NativeAttachmentOwner`: a record, a holding or a goal), stored as kind and identity; backups list the attachments of every owner, and a restore binds each file to the restored owner. Goal edits keep the image. A new image is named in the ledger before the earlier file leaves the store; a failed commit removes the new file.
- Red: `NativeOwnerImageTests` did not compile (`NativeAttachmentOwner`, `NativeOwnerImagePreparation` missing). Green: 3 tests (image through a split, a trade, the archive and a restore with the attachment bound to the restored holding; goal image kept on edit; missing owner, record owner and unchanged image refused). The attachment, backup and capture suites pass with the owner change.
- Native: `NativeOwnerImageUITests` passed on iPhone: a photo from the Photos picker shows on a holding and on a goal, both stay after relaunch, and Remove image clears the holding image.

### Task 4.3 retained Capital snapshots (2026-11-08)

- `57fb23f5`: `CapitalSnapshot` is a ledger record (date, origin month end or saved, currency, assets, liabilities, net worth). It is saved once and never changes; a month end has one automatic snapshot. Capital has a Snapshots section with Save snapshot and the list; opening Capital saves every completed month end after the last automatic one (the last completed month end on first use). A snapshot whose current figure differs shows "Later records changed this figure."
- Red: `NativeCapitalSnapshotTests` did not compile (`NativeCapitalSnapshotPreparation` missing). Green: saved figures, archive and restore, retry and repeat refused, first run and catch-up of month ends.
- `6e3a092d` fix: trade, action, opening and debt repayment projections rebuilt the Capital catalog without snapshots, so these commands failed with `missingReference("revision entity")` once a snapshot existed. Found by `NativeExampleCapitalTests` (two debt tests failed; with the automatic save switched off the test passed). Red: `capitalCommandsKeepTheSnapshotsOfTheBook`; green after the fix.
- Native: `NativeCapitalSnapshotUITests` passed on iPhone: the example book shows the Aug 31 month end, Save snapshot adds a Saved row, both stay after relaunch, and the month end is saved once.

### Task 4.3 iPad findings fixed (2026-11-08)

- Noncash currency picker: it is now a pushed list (`.pickerStyle(.navigationLink)`), not a menu that opens in its own window over the keyboard. On iPad Air 11-inch (M4), iOS 26.5 the RU largest-text noncash audit (which opens the picker with the keyboard up) and `testValuationCorrectionKeepsTheOriginalAndSurvivesRelaunch` pass; no crash report.
- Split form and noncash form audit ("Potentially inaccessible text", no element): on iPad these forms opened as small centred sheets at the largest text size, with clipped rows under the docked button and readable text in the dimmed screen behind. Both forms now use a page-sized sheet on iPad (`.presentationSizing(.page)`); all rows show. `NativeCapitalAccessibilityTests` pass 2 of 2 on iPad. The audit record now also names the element type and frame.
- Not checked: RU, the largest text size and iPad for the growth, image and snapshot screens.


## Planning drafts: denied and stale writes, safe abandonment and recovery (task 4.2d, end, 2026-11-08)

- Earlier evidence: "Scoped raw Planning draft session" (public session red, revision comparison and pointer guards) and "Native incomplete Planning pause and recovery" (native Pause red, relaunch of raw `12.`, one save of the correction).
- Missing before this pass: a native draft write that fails. New DEBUG-only hook `App/NativePlanningDraftWriteTesting.swift`, active only in an isolated test store. `-native-test-planning-draft-write-failure` denies each Planning draft write. `-native-test-planning-draft-stale-write` lets a second writer accept the stored draft first, so the editor's write meets a real revision conflict in `SwiftDataPlanningDraftStore`.
- New UI test `NativePlanningDraftTests.testDeniedAndStaleDraftWritesKeepThePausedDraftUntilItIsDiscarded`. A budget "Paused budget" with raw limit `12.` is paused. For each flag, the draft reopens with `12.`, the limit changes to `20`, the field keeps `20`, the form shows "Draft could not be kept. Keep this form open and try again.", and Pause keeps the form open. After a normal relaunch the draft still reads `12.`. Cancel and "Discard changes" remove it; after a relaunch there is no draft, no budget, and the account reads 500.00.
- Red: with the hook not wired, the denied pass failed at "the form must report the write" (`tests-ui-20261108T053200Z-7886`). Two later failures were test mechanics: the keyboard covered the form, and a `hittable` query predicate crashed the async runner.
- Receipt and review recovery: native `NativeExampleCashFundingTests.testFailedReleaseSaveKeepsTheReservationUntilTheKeptReviewSaves` (task 4.2c) saves a kept review once from its draft row. Package `NativePlanningDraftSessionBehaviorTests` covers `resumeAndFinishAccepted`, `finishAcceptedStorageFailure`, `discardPaths`, `discardAfterDispatch` and `discardBlockedOrUnstored`; `NativePlanningDraftSafetyTests.staleAndReadOnlyWritesCannotEraseOrChangeRetainedInput` covers the store.
- Green, iPhone 17, iOS 26.5, on `9f0571dc` with these edits: `tests-ui-20261108T063443Z-16336`, exit 0, 2 of 2 (with the existing pause test after its setup moved into a helper). `swift test --filter NativePlanningDraft`: 32 tests passed, exit 0.

Limits: the stale pass uses a test writer in the same process, not a second scene or device; no red was observed for the stale pass alone; native abandonment covers an unprepared draft, and abandonment of a retained review is package-level only; no iPad or Russian run.

## New marks on Analytics insights (task 4.4a, 2026-11-08)

- Change: `b9f253e9`. Each unopened insight (the work insight card and Subscriptions a year) shows the word New after its title. Opening the insight page marks it opened. The opened state is kept for each space on this device and survives a restart. Hidden mode keeps the mark, because the mark shows no amount. VoiceOver reads New with the row. The Insights header has no count (handoff AS-14).
- Red: `NativeAnalyticsInsightMarkTests/testUnopenedInsightsCarryANewMarkUntilTheirPageOpens` failed on iPhone 17 Pro (iOS 27): the unopened work insight read "Laptop plan, 80, Work hours, …, Open the insight", with no New.
- Green, iPhone 17 Pro: that test and the six `NativeAnalyticsRootTests` passed, 7 of 7 (`tests-ui-20261108T060341Z-27079`). Screenshots: both insights New; hidden mode shows "Work equivalent New" and no amount; after the two pages open and after a restart, no New.
- Green, iPad Pro 13-inch: the same test and `ShellIPadTests/testAnalyticsStackSurvivesNativeNavigationRotationAndSheets` passed, 2 of 2 (`tests-ui-20261108T061355Z-56853`).
- Source navigation: the subscription page opens from the Analytics row and returns to Analytics; the work insight page opens from the card and returns to Analytics.
- Lint: SwiftLint strict and swift-format strict pass on the changed files.
- Limits: Russian ("Новое") and the largest text size were not observed natively. A page that opens from Overview or Planning also marks its insight opened; no test covers that path.
- Open, owner decision: the place of the Personal facts row. The mockup shows it on the Analytics root of the Personal space and also in Settings › Privacy, and both open the Personal facts hub. Task 4.4 has not built a native hub yet.

## Personal facts place and the statistical source (task 4.4a, 2026-11-08)

- Owner decision 2026-11-08: the Personal facts row is only in Settings › Privacy, not in Analytics, and first release builds the Personal facts hub. Recorded in `docs/product-decisions.md` and `docs/design/spec/03-information-architecture.md`. The HTML mockup still shows the row in Analytics; it was not changed.
- Blocked part: no production statistical series is approved. `docs/product-decisions.md` (Statistical fact defaults) requires repository review of terms, coverage, transformations, cadence, retention and revision rules first. The mockup hub used synthetic approved contracts. The comparison profile inputs depend on the metric of the selected series. The ranks, population reach, fact feed, retained facts and cost context depend on its releases.
- Owner question: which statistical series does Veyrandi approve first (metric, countries, publisher), and may the app download its releases? Until then, should the hub ship with only the parts that need no series?

## Small Personal facts hub from Settings › Privacy (task 4.4a, 2026-11-08)

- Owner decision 2026-11-08 ("Small hub now"): Settings › Privacy opens a Personal facts hub that shows only parts that work today. The first part is Earning and saving equivalents, which opens Purchase decisions. The hub shows no row for a part that needs a statistical series; those parts wait until the owner approves a series. Recorded in `docs/product-decisions.md`.
- Change: `2fbc854f`.
- Red: `NativePersonalFactsTests`, 2 of 2 failed on iPhone 17 Pro (iOS 27): "Privacy must offer Personal facts."
- Green, iPhone 17 Pro: `NativePersonalFactsTests` 2 of 2 (`tests-ui-20261108T073054Z-30348`). `ShellSheetTests` passed 8 of 8 with the hub in the earlier run (`tests-ui-20261108T070741Z-71742`). In that run the hub test failed only in its own return path: from two levels deep, one back tap does not reach the Settings root. The test now returns through Privacy.
- The tests cover: the Privacy row; a hub with exactly one row; Purchase decisions from the hub and the return to the hub, to Privacy and to Settings; no Personal facts text on Analytics; Russian at the largest accessibility text size ("Личные факты", "Эквиваленты заработка и накоплений", which wraps fully and stays hittable).
- Green, iPad Pro 13-inch: `NativePersonalFactsTests` 2 of 2 and `NativeAnalyticsRootTests` 5 of 6 (`tests-ui-20261108T073459Z-72460`). The failure was "The tab of analytics must be selected after the tap" in the shared `selectShellRoot`. At the failure the sidebar was open and Overview was still selected, so the sidebar tap did not register. The rerun of `NativeAnalyticsRootTests` on iPad passed 6 of 6 (`tests-ui-20261108T074151Z-93390`). This closes the iPad gap of 2026-11-06; the sidebar tap in the shared helper is intermittent.
- Lint: SwiftLint strict and swift-format strict pass on the changed files.
- Not covered: VoiceOver was not run; the rows are standard navigation links.

## Enforced Viewer read-only and access-changed states (task 5.2c, in-app parts, 2026-11-08)

- Scope: the in-app parts of 5.2c that need no second iCloud account. A Viewer, or a person whose access ended, sees no control that starts a change to the book. The banner states each access change until OK. Real CloudKit sharing on two accounts is not observed, so 5.2c stays open.
- Mechanism: `NativeSharingPresenter` sets `\.nativeBookWritable` from `NativeSpaceAccessRecord.canWrite`, and `.nativeWriteControl()` removes a control while the book is read-only. The write boundary in `SwiftDataLedgerRepository` and `NativeDataSnapshotService` still refuses each change (evidence of 2026-11-05).
- Controls removed for a Viewer: Add on every root (toolbar), Add in the iPad menu bar (dimmed), and the Add sheet from a calendar day, a shortcut or a widget. Also Select, the row swipe actions and the row menu on Transactions. On the record page: Edit, More, Trash, Payee and note, and attachment add and remove; category and tags show as text. The create, edit and action buttons of root, detail, settings list and life tool pages (about 100 sites), and the Add action of the empty Overview card.
- Local fake share: with `-native-test-shared-viewer`, the synthetic iCloud authority reports `-native-test-shared-now editor|viewer|removed`, and the real `NativeSharingService.prepareSync` records the change at launch.
- Red (dedicated iOS 27 iPhone 17 Pro Simulator, UI controls without the change): `testViewerSeesNoControlThatChangesTheBook` failed with "Add shows on overview", and `testAccessChangesShowTheirStatesAndControls` failed because Add showed for a Viewer.
- Green: `./tools/test-ios.sh ui VeyrandiUITests/NativeSharedAccessTests` passes 3/3 on the iPhone. On the iPad Pro 13-inch (M5), the two new tests pass. `testViewerSeesViewOnlyAccessAndCanLeave` fails on the iPad at its tab bar check (line 34): it expects the iPhone bottom tab bar, and it is not in the iPad registry. The iPad screenshots show the banner at the bottom, clear of the top tab bar.
- Not covered: VoiceOver itself, Russian and the largest text size for these states. A Viewer also loses the debt repayment scenario, because it is in the same More menu as the debt edit actions. The purchase "worth it" reflection and manual exchange rates stay, because they are device data, not book data. The empty Overview card still says "Add a transaction or import a statement" to a Viewer.

## Owner record rules: foreign refund, split refund shares, transfer part (task 3.2, 2026-11-08)

- Owner decisions of 2026-11-08 in `docs/product-decisions.md`: a foreign refund uses the amount the bank credited; a split refund starts with the purchase shares and the person can change them; a split part can be a transfer to another account of the person, and it is not spending.
- Foreign refund: `NativePurchaseRefund.prepare(credited:)` moves the credited amount at the rate that the two amounts give. The rate keeps 12 digits, or more when a large amount needs them, and it must give back the credited amount exactly. `rateDifference` states the gain or loss against the purchase rate. The record page refund form and the purchase review refund section both ask for the credited amount.
- Split refund shares: `NativePurchaseRefund.shares` uses Core `MoneyAllocator`. Each refund takes the shares of the refunded total minus the shares of the earlier total, so the sum of all refunds keeps the purchase shares. The refund form lists the shares, and each share has a category picker. A category of the purchase stays usable after it is archived.
- Transfer part: `NativeRecordSplitTransfer` keeps the expense identity with the spending total and adds a transfer principal from the purchase account to the other account for each transfer part. Only accounts in the same currency are offered. At least one part stays spending, and the spending stays at or above the linked refunds. Undo restores the components and movements from retained history. The record page lists "Transfer to <account>" under Parts.
- Red: `swift test --filter "NativeRecordSplitTests|NativeRecordLinkTests|NativeEntryForeignCurrencyTests"` did not compile (no `credited:`, `rateDifference`, `shares`, or `transfer:`), exit 1.
- Money review (`veyrandi-automation:money-reviewer`): five findings, all fixed. (1) A transfer split could leave a purchase below its refunds. (2) The 12-digit rate failed for large amounts. (3) Repeated small refunds drifted from the shares. (4) The purchase review refund section could not send the credited amount. (5) An archived purchase category blocked the default refund. Findings 1 to 3 have tests: `aTransferPartKeepsTheSpendingAtOrAboveLinkedRefunds`, `aLargeForeignRefundKeepsTheCreditedAmountExactly` (VND 20,000,000,000 to EUR 720,000.01), and `smallRefundsKeepThePurchaseSharesInTotal`. These tests were written after the fixes, so their red was not observed. Finding 5 has no test.
- Green: `swift test --filter "NativeRecordSplitTests|NativeRecordLinkTests|NativeEntryForeignCurrencyTests|NativePurchase|NativeRecord"`: exit 0, 146 tests.
- Native (iPhone 17 Pro and iPad Pro 13-inch (M5), iOS 27): `testForeignRefundMovesTheCreditedAmount` (100 USD at 0.5, credited EUR 45.80, loss EUR 4.20 shown, account EUR 495.80), `testRefundOfASplitPurchaseStartsWithItsShares` (45/15 split, refund 20 gives EUR 15.00 and EUR 5.00, net EUR 40.00) and `testSplitPartMovesMoneyToAnotherAccount` (35 spending and 25 to Savings; the record shows Expense EUR 35.00, Transfer EUR 25.00 and "Transfer to Savings · EUR" under Parts) pass on both devices. The existing `NativeRecordPageTests` pass on the iPhone. On the iPad the split sheet is small: the tests close the keyboard bar and scroll to the second part and to the refund shares.
- Russian: the new strings have Russian translations in `Localizable.xcstrings`. The Russian and largest text screens of these forms are not observed.
- Shared records at runtime depend on real 5.2c sharing, which needs two iCloud accounts. Task 3.2 stays open for that part.

## Planning owner commands rollup (task 4.2, 2026-11-08)

Covers the rollup check of 4.2 against `main` at `ce695c22`, and three new UI tests in `aae43771`, `da76f8cf` and `10b52c56`. Task 4.2 is done.

Map of the parts of 4.2 to evidence:

| Part | Evidence |
| --- | --- |
| Budgets and funding | 4.2a "Native expense-limit budgets"; 4.2c "Native cash-backed category-budget owner" and "Cash-assignment category budgets … (task 4.2c, end)"; 4.2g "Task 4.2g: budget rules, funding proposals and moves" |
| Subscriptions and recurrence | 4.2e "Occurrences and repeating payments"; "Budget contrast and subscription chart routes"; this section |
| Goals | 4.2b "Native savings goal owners and progress" and "Native explicit goal cash assignment" |
| Plans | 4.2f "Native plan structure" and "Plan scenarios in the UI"; this section |
| Positive paths | each section above; 4.2h "Calendar Planned view and Planning agenda" |
| Hold, completed and archive | plan hold: "Native plan structure"; subscription pause: 4.2e; plan cancel, reopen, complete, archive and restore, subscription archive and restore, repeating Pause, Resume and End: this section |
| Affordability | "Plan scenarios in the UI": Now, Lowest balance, At the end, and the Partial note for an undated stage; `NativePlanWorkflowTests` for the scenario values |
| Recovery | 4.2a to 4.2d save failure, stale correction and replay; 4.2d "Planning drafts: denied and stale writes …"; 4.2e package submission tests |

New UI tests, iPhone 17 Pro, iOS 27.0, dedicated Simulator:

- `NativePlansTests/testPlanCancelReopenCompleteAndArchiveKeepTheirStateAcrossARelaunch`, on the example book. Assigned €50.00; Cancel offers "Release held money" with €50.00, and after it Assigned reads €0.00 and the history keeps the reason. Reopen assigns no money (€0.00). Complete stays disabled with the blocked note until the required cost is done, then the history shows Completed. Archive marks the plan and removes the status actions. After a relaunch, current plans hide the plan, Include archived shows it with Archived in the row, the values and the history stay, and Restore brings back Reopen.
- `NativeSubscriptionTests/testArchivedSubscriptionStaysReadOnlyAcrossRelaunchUntilItIsRestored`. After Archive and a relaunch, the Planning row and the detail read "Archived local tracking", Edit and Pause are absent, and the normalized cost stays 10. After Restore and a relaunch, Edit is back. The account stays at 500.00.
- `NativeRepeatingPaymentTests/testPauseResumeAndEndKeepThePlanStateAcrossARelaunch`. Pause reads "Paused since Nov 8, 2026" and offers Resume, also after a relaunch. Resume reads Active. End after the first payment leaves one payment: the sheet title is "Planned payment" and Pause, Resume and End are absent, also after a relaunch. The account stays at 1,000.00.

Red, with one expected value set wrong in each new test, so that each assertion reads the screen:

- Plan: `tests-ui-20261108T120651Z-95781`, 1 failure only: "assigned must read €50.00. Label: Assigned, €0.00."
- Subscription: `tests-ui-20261108T121744Z-57006`, 1 failure only: the normalized cost check for 15 at `NativeSubscriptionTests.swift:203`.
- Repeating: `tests-ui-20261108T123239Z-3215`, 1 failure only: "The state must contain Paused until. Label: Paused since Nov 8, 2026."

Green:

- `./tools/test-ios.sh ui VeyrandiUITests/NativePlansTests VeyrandiUITests/NativeSubscriptionTests VeyrandiUITests/NativeRepeatingPaymentTests`: `tests-ui-20261108T123548Z-21503`, 11 of 13. Every earlier test of the three classes passed, and the new subscription test passed. The two other new tests failed on test timing: a switch control that the section rebuilt between query and tap, and a state assertion after End. The fixes are in the test only.
- After the fixes: `tests-ui-20261108T132412Z-44425`, the repeating test passed; `tests-ui-20261108T133019Z-72797`, the plan test passed, 1 of 1.
- Lint: `./tools/lint.sh`, exit 0.

Finding, not changed: the sheet of a repeating payment uses `isOnce` (effective start equals effective end). A rule that ends after its first payment therefore shows as "Planned payment" without a state row, and "Ended" does not show for it. A rule that ends after a later payment keeps its state row. This agrees with the model, so the test records it.

Limits:

- Goals have no lifecycle (hold, complete or archive) in the specs or in the root screens handoff, so nothing was added for them.
- Package level only: subscription End and Reactivate, the repeating Link, the failed-save and Discard views, the plan scenario date pickers, and a pause until a date.
- No iPad, Russian, largest text or VoiceOver run for the new tests.

## Task 2.3 native capture runs (2026-11-08)

Dedicated Simulator: iPhone 17 Pro, iOS 26.5. The UI lane uses the real ledger store, the exact parser, Vision text recognition, the system photo picker and the system document picker. Voice uses a DEBUG test voice source (`-native-test-voice` with the `-denied`, `-download` and `-interrupt` flags), because the Simulator has no reliable microphone or speech model (the ios-speech skill names this seam).

- Route fix `9389c975`: the send sheet reported its close through `keepOnDevice(run: false)` after Send, so a failed cloud run switched the route to the device and the next Analyze sent nothing for review. Red: `theDataReviewClosingAfterSendKeepsTheCloudRoute` failed with 3 issues; the Simulator recording showed the route change. Green: capture package tests, 0 issues, and `testAnOfflineCloudRunSaysSoAndTheNextRunWorks`.
- Chooser fix `f35fc7d7`: the method list read the states only while the scene phase was active, and the Add sheet reports another phase when it appears, so Voice never showed Microphone off. Red: `testVoiceWithTheMicrophoneOffShowsTheCauseAndOtherWays` read the tile label "Voice"; a temporary diagnostic showed one task run and no state. Green: the same test passes. The package tests could not see this, because they do not render the sheet.
- Offline state `86807e49`: an offline provider failure has its own text ("Connection lost. The text may have been sent. Try again online. Veyrandi did not switch routes."); the timeout text also states the route sentence. Red: the mapping tests did not compile without the new case (compile red). Green: package tests and the offline UI test with a retry through the data review.
- Planned answer `552fb804`: an invoice or a weekly, monthly, or yearly card offers Save as planned; Save selected commits the plan through `NativeOccurrenceCommands.save`, keeps the prepared command for a retry, and records no payment. Red against skeletons: 2 tests, 8 issues. Green: 47 shell capture tests, the weekday cases (Thursday 4, Sunday 7, Monday 1), `testARepeatSavesAsAPlannedPaymentNotARecord` and `testAnInvoiceFileSavesAsAPlannedPayment`.
- Statement rows `fe5599f5`: a File with two or more dated rows gives one draft per row; balance and total lines are not records; an undated row asks for its date; a receipt stays one draft. Red: 5 issues. Green: parser tests and `testAStatementFileGivesOneDraftForEachRow` (Selected 3 of 3, Saved 3 records).
- Simulator coverage `f35fc7d7`, `3575017e`, `04e23243`: Voice transcript to Save, microphone off with the cause, Open Settings and the Text card, an interrupted recording that keeps its text and Record again, the model download; a photo without text ("No text was found…") and Choose another image; a synthetic receipt read on the device, the image kept only after the switch is on and found on the saved record; a duplicate that waits for Keep both; two amounts that ask for a check and stay after Save.
- Attachment protection: `NativeProtectedCaptureTests`, `SwiftDataAttachmentStoreTests`, `NativeAttachmentCaptureTests`, `NativeBackupAttachmentTests` and the attachment image tests passed, 30 tests, 0 issues. The receipt UI test shows the kept image as an attachment row of the saved record.
- Setup for the photo and file tests: `xcrun simctl addmedia` adds the synthetic receipt, and `statement.txt`, `invoice.txt` and `bank.csv` go into the `group.com.apple.FileProvider.LocalStorage` storage of the Simulator (On My iPhone). `tools/test-ios.sh` does not do this yet.
- Needs a physical device: the real microphone permission prompt and denial, SpeechAnalyzer transcription and model install for EN and RU, the document camera and the camera permission. Not run: Russian, the largest text size, VoiceOver and iPad for these screens.
- Open in 2.3: the Repeat column of Import a bank file (handoff "Categories, groups, emoji, repeat") and a Simulator run of Import a bank file. Found in passing: "lunch 12 or 15" keeps "or" in the card name.

## Task 2.3 Repeat column of Import a bank file (2026-11-08)

Source: handoff `root-screens.handoff.md`, "Categories, groups, emoji, repeat" and "Commit, undo, failures". Commits: `a29c22ae` proposals, `2d85d561` plans in the import command, `9f6a5f45` Undo import, `66929a27` import sheet fix, `8e5e1c92` review and result, `a13d7043` import fix.

- Proposals `a29c22ae`: Repeat is a column target (header words repeat, frequency, повтор, периодичность). A known word (daily, weekly, monthly, quarterly, yearly, annual, annually, and ежедневно, еженедельно, ежемесячно, ежеквартально, ежегодно and the "every/каждый" forms) of a ready expense row becomes a proposal, off by default. An unknown word gives "Repeat not recognised" and the row imports as a record. Red: `NativeImportRepeatTests` did not compile (no `NativeImportRepeat`). Green: 5 tests, 12 word cases.
- Plans `2d85d561`: each ticked proposal is a repeating payment in the same command as the records, built with `NativeOccurrenceCommands.newPlan` (now shared with `save`). The first date is the next date of the cadence after the row and on or after today; a row dated today starts on the next date. Monthly and quarterly keep the row day with the last valid day (31 Aug quarterly starts 30 Nov). A planned account of the file is the payment account. Red: no `timeZone:` argument (compile). Green: `createdPlans` (7 cadences and dates, 8 events and 7 plans in one command) and `noTicks`.
- Undo `9f6a5f45`: Undo import archives each payment of the batch that has no record or link; the agenda shows active payments only. Red: 2 issues (the payments stayed). Green: a recorded Landlord payment keeps its plan, Gym is archived.
- Import sheet `66929a27`: the first import into an empty Transactions list closed the import sheet before the result and Undo import (found by the Simulator test: the records were saved, `native.import.done` never appeared). Transactions now holds the sheet, as for Filters.
- Simulator `8e5e1c92`: `testABankFileRepeatColumnCreatesTheTickedRepeatingPayment` on a dedicated iPhone 17 Pro, iOS 27.0, with `repeat-bank.csv` (Landlord monthly, Cafe sometimes) in `group.com.apple.FileProvider.LocalStorage`, opened with `pickDocument`. The map selects the Repeat column; the review shows Repeating payments with Landlord off, then on; the Cafe row says Repeat not recognised; the result lists Landlord, Monthly. `./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testABankFileRepeatColumnCreatesTheTickedRepeatingPayment`: 1/1 passed (`tests-ui-20261108T173831Z-54175.xcresult`).
- Checks: focused package tests (`NativeImport|NativeOccurrence|NativeRepeating|NativePlanned|NativeCapture`) passed; package tests with coverage passed, production line coverage 95.85% (floor 95.75%); SwiftLint and swift-format clean on the changed files (`./tools/lint.sh` fails on main in files of `7655c946`, not changed here).
- Not run: Russian, the largest text size, VoiceOver and iPad for these screens; an offline save; income rows (a repeating payment is an expense, so an income row gets no proposal).
- Physical device only (recorded above, not run): the microphone permission prompt and denial, SpeechAnalyzer transcription and model install, the document camera and the camera permission.

## Card system: strip-to-grid motion, snapshot baselines, subscription categories (task 4.6, 2026-11-08)

Covers `0801d1b9` (motion) and `167c7d44` (baselines). Task 4.6 stays open: two parts need the owner.

- Motion plan (ios-motion-design): opening the month sheet happens "sometimes", so DESIGN.md section 10 permits table motion. Purpose: preserve context, so the month opens from the week that the person was reading. The handoff names `matchedGeometryEffect` on the seven tiles, but that effect cannot cross into a sheet, which is a separate presentation. The native source-linked expansion (DESIGN.md section 10, "Card to detail") is used instead: the strip is the `matchedTransitionSource`, and the sheet has `.navigationTransition(.zoom)`. Reduce Motion keeps the default sheet transition, as the handoff asks. Rejected: a custom tile flight in an overlay (it duplicates the tiles above the sheet and fights interactive dismissal); no motion at all (the sheet then loses the link to its week).
- Red: `./tools/test-ios.sh unit VeyrandiShellTests/NativePlanningCalendarTransitionTests` failed to compile, "cannot find 'NativePlanningCalendarTransition' in scope" (`tests-unit-20261108T145949Z-93308`). Green: 3 of 3 (`tests-unit-20261108T150501Z-42827`).
- Native observation, iPhone 17, iOS 27.0, example book, a recording with `xcrun simctl io recordVideo` and a temporary test that is not committed, read as frames at 0.05 s:
  - Reduce Motion off: the first frame after the Expand tap shows the sheet title over the strip; the sheet grows from the strip with side insets to full size in about 0.5 s. Close shrinks it back into the strip in about 0.3 s and ends on the same week, with no jump.
  - Reduce Motion on: the sheet slides up from the bottom at full width (the default transition), with no growth from the strip.
- Deviations: the system zoom sets its own timing (about 0.5 s), not the medium duration on the settle curve of the handoff, and the whole sheet grows, not the seven tiles. A change of Reduce Motion while the sheet is open rebuilds the sheet's stack.
- Snapshot profile: this Mac has Xcode 27.2 build 27B52, SDK 27.2 and the iOS 27.0 runtime 24A434. That is the registered profile `xcode27.1-ios27.0` on an iPhone 17 Simulator; earlier runs used an iPhone 17 Pro, which no profile names. Comparison: 26 of 34, 8 `DifferenceCardSnapshotTests` failed (`tests-snapshot-20261108T145233Z-32856`). Each difference was the chip mark: the restrained sticker replaced the plain glyph. `./tools/record-snapshots.sh` on the same Simulator changed exactly those 8 images. Each new image was inspected (English, Russian, Accessibility 3, dark, estimate, uncategorized, long name, account chip): text, values and wrapping are unchanged and nothing is clipped. The space before the colon after the chip in Russian is also in the old image. Comparison after: 34 of 34 (`tests-snapshot-20261108T150353Z-37398`). The Shell, Overview, Planning and orb images did not change.
- Lint: `./tools/lint.sh`, exit 0.
- Owner question, subscription categories: the root screens handoff gives a subscription mark "The tile of the Subscriptions category color with the item Lucide symbol" and a Details row "Category". `docs/domain-model.md` and `docs/data-model.md` give a subscription a type from a fixed list and no category. Should a subscription store an expense category (a new stored field), should every subscription use the color of one Subscriptions category, or do the marks stay neutral?
- Waits for the owner: merchant logos (no logo or brand color source).
- Unchanged from the earlier parts: the Recorded cell of `NativeCalendarGrid`, the widget rows and the widget trip sticker; transfer and income use the `wallet` glyph.

## Data, membership, sync, connections and access rollup (task 5.2, 2026-11-08)

Task 5.2 stays open: connections are deferred for the first release, and real CloudKit sharing (5.2c) is not observed.

| Part | Evidence |
| --- | --- |
| Export and delivery | "Native scoped local Data and durable original-file delivery"; "Actual local delivery readback"; "Reviewed immutable local delivery"; "Exact readable record CSV projection" |
| Backup | "Authenticated local backup artifact"; "Backup attachments (task 5.2a)" |
| Restore | "Original authenticated restore recovery"; "Crash-safe original restore staging"; "Restore retirement and deferred owned-file cleanup"; "Typed retained-ledger restoration foundation" |
| Deletion | "Space deletion copies (task 5.2b)" with per-copy and unknown outcomes |
| Membership | "Members, roles and enforced access (task 5.2c)"; "Enforced Viewer read-only and access-changed states (task 5.2c, in-app parts)". Open: real CloudKit sharing on two accounts |
| Sync | the sync engine and session tests in 5.2b and 5.2c (`NativeSyncEngineTests`, `NativeSyncSessionBehaviorTests`) |
| Connections | Not started. The owner deferred read connections and provider actions for the first release |
| Entitlements | "Purchases and access (task 5.2d)" |
| Private scope and protected data | "Real Simulator Keychain validation host"; the privacy reviews in 5.2a to 5.2d |

- Repair: a merge of `main` had dropped the heading "Backup attachments (task 5.2a, 2026-11-05)" and the whole section "Purchases and access (task 5.2d, 2026-11-06)" from this file. Both are restored from `f5607a4f` and `ca7ee984`; the text is unchanged.
- No new tests or code for 5.2.

## Ask AI proposals, periodic reviews and the monthly limit (task 6.2, part, 2026-11-08)

Owner decisions of 2026-11-08 are in `docs/product-decisions.md`: tag and account proposals, manual periodic reviews, and per-run usage with a monthly spending limit.

Commits: `2ac38e49` decisions, `1ab821d3` tag and account proposals, `d0dc3b1d` periodic reviews, `7655c946` monthly limit, `75c18a40` per-run estimate and reported use, `21cf134f` merge of main.

- Proposals: the model can propose tags that join a record, or a move to another selected account in the same account currency. Apply sends the same reviewed `NativeRecordEdit` command as a manual edit, after the revision check and `AnalysisProposal` validation. The preview shows the balance change of both accounts from the ledger (the current book against the book with the command applied, at the run cutoff). It shows "No exact balance" when the record is older than an opening. A move that the command would skip is blocked as "does not apply". The cloud request review lists the tag and account names that are sent; only the 30 most used tags (10 for a small model) are sent.
- Periodic reviews: Settings › AI analysis › Periodic reviews holds named weekly or monthly reviews of the open space. Generate current review opens Ask AI and sends the review question through the normal request, so a cloud route shows the data review first. The run keeps the review and the period start in history; a second Generate in the same period opens that run. Pause, resume, edit and delete. No standing consent, allowance, notification or background run.
- Limit: Settings › AI analysis › Monthly limit, in US dollars, for the calendar month of the device. Before each cloud send, the device store holds the upper estimate of the request (instructions, schema and input bytes as tokens, full output limit) in one critical section, only when the charges and held estimates of every provider in the month leave room. Otherwise the send is refused with "This request could go over your monthly AI limit. Nothing was sent." and nothing leaves the device. A model without a dated price, or an unreadable store, refuses the send as unchecked. A reported charge replaces the hold; a failure that the provider may have charged keeps it; a failure with no charge releases it. The same check covers capture sends.
- Usage: each cloud run shows the estimate before sending and, apart from it, the tokens and charge that the provider reported, or "Use not reported. The charge is unknown".

Reviews and fixes:
- Money review of the account move: the currency check used the record amount instead of the account currency; a move that the command would skip showed as applicable; a record before an opening showed an exact €0.00. All three are fixed, with tests for the opening case.
- Privacy review: in hidden mode the cloud review masked the account names that are sent; it now lists the exact names. The whole tag catalog was sent in an arbitrary order; now the 30 most used tags are sent.
- Money review of the limit: charged failures were not counted; the page parsed only the start of the text ("12abc" read as 12, "1,000" as 1); unpriced answers counted as zero; concurrent sends could both pass; the overhead did not count instructions and schema. All are fixed: holds in the store, a strict parser for the page and the stored text, and estimates with instruction and schema bytes.

Red:
- `swift test --filter NativeConversationProposalTests`: compile failure, no tag or account API.
- `swift test --filter "NativeAIReviewTests|SwiftDataAIPreferencesStoreTests|AnalysisWireRecordArchiveTests"`: compile failure, no review types.
- `swift test --filter NativeAILimit`: compile failure, no limit failures; after the money review, again a compile failure for the hold and parser API.
- `testACloudRunShowsItsEstimateAndTheReportedUseApart` on iPhone: failed at "A cloud run must keep the estimate made before the send."

Green on the merged tree `21cf134f`:
- `swift test --jobs 4`: exit 0, all suites passed (1,791 and 1,075 tests in the largest bundles).
- iPhone 17, iOS 27.0, dedicated Simulator, `./tools/test-ios.sh ui`: 10 of 10 passed: the tag proposal, the account move with both balance changes, the cloud review with tag and account names, the periodic review that generates once per period and survives a relaunch, the paused and deleted review, the refused send over the limit, the run estimate and reported use, and the earlier reviewed Apply, answer and history, and OpenAI route tests.
- iPad Pro 13-inch (M5), iOS 27.0, dedicated Simulator: the eight new tests and the reviewed Apply test passed in two runs before the merge, and the run usage test after it.
- SwiftLint strict and swift-format strict: clean on the 45 changed Swift files.

Not observed: a live provider, VoiceOver, Russian and the largest text size on the new pages, the capture path over the limit at UI level, two sends at the same moment at UI level (the store test covers the hold), and a design review of a render.

Limits:
- The review sheet estimate before Send still counts only the prompt bytes; the limit check counts instructions and schema too, so the check can be a little higher than the shown estimate.
- The limit is per device and per calendar month; requests on other devices are not counted. Reviews and the limit are device preferences and are not in backups.
- The Recovery button of a refused send reads "Choose another route"; it opens AI settings, where the limit is.
- Open for 6.2: run delete, export and Trash in history, the microphone in the composer, the Data scope of spaces and domains, entry from cards, streaming, and the receipt lookup for an unknown charge.

## Subscription category (task 4.6, 2026-11-08)

Covers `ee313b8b` (stored category and mark color) and `52511951` (form and Details). Task 4.6 stays open: merchant logos wait for the owner.

- Owner decision 2026-11-08 ("Store a category"), recorded in `docs/product-decisions.md`; `docs/domain-model.md` and `docs/data-model.md` are updated. The category is optional: a subscription without one keeps the neutral mark, so no current subscription needs a choice.
- Model: `SubscriptionProfile.category` is a scoped reference to a category of the same space. The unreleased wire format stores it directly, without a migration. Restore maps it to the new category identity. Review refuses a category that is missing, not active, or income only.
- Marks: `NativeEntityIdentity.subscription` carries the stored category color. Planned charges (rows, rings and calendar discs), the Overview upcoming ring and the title chip use that color with the renewal glyph. The glyph stays `calendar-sync`, because no item glyph set is bundled. Hidden mode shows no category, as before.
- Page: the form has a Category picker with the active categories that an expense can take; Details shows "Category" with the name or "None". Hidden mode leaves the row out.
- Red: `swift test --filter NativeSubscriptionCategoryTests` failed to compile ("extra argument 'category' in call"; "enum case 'subscription' has no associated values"). UI: `testStoredCategoryShowsInDetailsAcrossARelaunch` failed with no Category row in Details (`tests-ui-20261108T155358Z-33896`).
- Green, package: `swift test --filter "Subscription|NativePlannedCalendar|NativeEntityIdentity|LedgerRestore|LedgerArchive"`, exit 0, with `NativeSubscriptionCategoryTests` 4 of 4 (archive and restore, other space refused, income or missing category refused, planned charge color).
- Green, unit, iPhone 17, iOS 27.0: `NativeEntityMarkTests` and `NativePlannedTextTests`, 17 of 17 (`tests-unit-20261108T160743Z-30094`).
- Green, UI: `NativeCardSystemTests` 4 of 4 and the three earlier `NativeSubscriptionTests`, in `tests-ui-20261108T160929Z-38373`; the new test then failed because the picker sits in the last lazy section, and the test now scrolls to it. Final run on a fresh store: create a category "Streaming", create a subscription with it, Details reads "Streaming" before and after a relaunch, 1 of 1 (`tests-ui-20261108T164746Z-37515`). The screenshot shows the Category row; the colored title chip is checked by the unit test, not in a screenshot.
- Lint: `./tools/lint.sh`, exit 0. Russian strings exist for "Category" (Категория) and "None" (Нет).
- Finding, not changed: editing a subscription of the example book stopped at the review with "Check the subscription fields and current source. Your entries remain available." The cause was not found: a package probe could not build because the disk was full. It is not known whether this happens without the category change; the fresh-store path works.
- Not run: iPad, Russian, larger text and dark appearance for the new row and the colored marks.

## Task 8.2 Simulator parts (2026-11-08)

Dedicated Simulator: iPhone 17 Pro, iOS 27.0 (24A434), Xcode 27.2.

- Interruption fix `b3d9da4f`: a Record request waited only in memory, so it was lost when iOS ended the app before the book opened or before the draft was saved. Each request now also waits in a file with complete file protection (`NativeAutomationRequestStore`). It leaves the file when its draft is saved, or when the book refuses it and the person is told; a failed draft save waits for the next launch. Requests carry an identity, so the same action sent twice stays two requests.
  - Red: `NativeAutomationRequestStoreTests` against an empty skeleton, 2 of 3 tests failed with 4 issues. On the Simulator, `testARequestSurvivesTheEndOfTheAppBeforeTheBookOpens` failed with the file off ("The request opens for review after a relaunch.").
  - Green: `swift test --filter NativeAutomation`, 17 tests, 0 issues. `NativeAutomationActionTests` 3 of 3: the new test (a DEBUG flag sends one request and ends the app before any book opens; the relaunch opens the draft with 7.25), the lock test (no draft content behind the lock; after unlock the draft is in Add, unsaved), and the hub test in EN and RU. The hub test failed once in shared setup (the currency screen did not appear) and passed alone.
- Russian phrases `15fc8c34`: `App/SystemSurfaces/AppShortcuts.xcstrings` gives each of the 16 App Shortcut phrases a Russian phrase that names the app. Red: the built `Veyrandi.app/ru.lproj` had no `AppShortcuts.strings`. Green: the rebuilt app has it, and the App Intents metadata step logged no phrase warning.
- Protected review and host write hand-off: the actions still only hand a validated request to the host; the host saves an unsaved draft and only the form Save writes. The lock removes the catalog, so no entity is offered while the app lock is on.
- Not observed, blocked by the environment: AppIntentsTesting. Xcode 27.2 links an AppIntentsTesting that needs `AppIntentsTypeSupport.PropertyContainerElement.valueExpression`, which the installed iOS 27.0 Simulator runtime does not have, so the UI test bundle did not load. It needs the iOS 27.2 Simulator runtime, a large download that was not started. The Simulator has no Shortcuts app (only the `ShortcutsActions` service), so the Shortcuts app cannot run the actions here.
- Not observed, needs a physical device: Siri speech, Siri and Shortcuts entity disambiguation, and local device authentication for `requiresLocalDeviceAuthentication`.
- Still open from 2026-11-06: no `parameterSummary` on the actions; purchase plans and future-dated records are not in Find.

## Example subscription edit refused at review (2026-11-08)

Covers `9dbbfeb3` and `06c48d4d`. The finding in "Subscription category (task 4.6)": an unchanged edit of an example subscription stopped at the review with "Check the subscription fields and current source. Your entries remain available."

- Case: a code defect, with two causes. The example data is valid. The category change did not cause it: from `ee313b8b^` to `8d3ae207`, no commit changed the dated edit, the anchor rule, the form clock or the example subscriptions; in the form fields the commits only added the category. A package probe without any category reproduced the refusal.
- Cause 1: Core requires the recurrence anchor on or before the start of its terms (`ObligationCalendarValidation`). The form started each dated edit today and kept the anchor. The example subscriptions charge first on 28 Sep, 3 Oct and 7 Oct, after the example day 24 Sep, so the probe failed with `outOfRange("recurrence anchor")` for all three. A real subscription whose first charge is still ahead fails the same way. Fix: `NativeSubscriptionEditing.editStart` starts an edit on today or the anchor, whichever is later.
- Cause 2: with cause 1 fixed, the probe at the device clock failed with `conflict`, and it passed at the example instant. The subscription form and the lifecycle form stamped their reviews with `Date()`, while the example book reads a fixed day. They now use `NativeFinancialDay.instant(referenceDate)`, as the plan and funding flows do. In a person's own book that instant is the device clock, so nothing changes there.
- Red: `swift test --filter NativeSubscriptionEditStartTests` failed to compile ("type 'NativeSubscriptionEditing' has no member 'editStart'"). UI: `testExampleSubscriptionEditSavesBeforeItsFirstCharge` failed, "The review must accept an unchanged edit." (`tests-ui-20261108T175824Z-18703`), and failed again with only cause 1 fixed (`tests-ui-20261108T180754Z-72119`).
- Green: `swift test --filter "NativeSubscription|Subscription"`, exit 0, with `NativeSubscriptionEditStartTests` 2 of 2 (each example subscription passes review from its first charge; after the anchor an edit starts today). UI, iPhone 17 Pro, iOS 27.0: `NativeSubscriptionTests` 5 of 5 (`tests-ui-20261108T182434Z-99280`).
- Lint: no findings in the changed files. `./tools/lint.sh` still reports five files from other sessions' work on `main` (AI preferences store, capture flow and three AI views).
- Not changed: `NativeSubscriptionQuickSave` ("Still using this?" and the found-subscription review) also stamps with `Date()` and has no reference date. On the example book it can refuse in the same way; it was not tested.

## Ask AI history Trash, voice question, card entry and lost charge (task 6.2, part, 2026-11-08)

Owner decisions of 2026-11-08 in `docs/product-decisions.md`: "Ask AI entry from cards" and "Ask AI lost charge".

Commits: `330d15db` decisions, `f97b6ad2` history delete, Trash and export, `f42bb823` voice question, `65841653` card entry, `b612c18e` lost charge, `fe603404` merge of main, `3ceaf37e` project-lint formatting.

- History: a run detail has Export and Delete. Export first states the recipient (the app the person chooses) and the data (question, accounts, period, checked answer with amounts and evidence; no key and no unchecked text; hidden mode exports no amount or account name), then shares the text. Delete moves the run to AI history Trash for 30 days, out of the history and the threads; Restore returns it; a run whose 30 days ended is deleted for good. The device store keeps the Trash date per run.
- Voice question: a microphone before the send arrow opens the Voice sheet in question mode ("Ask by voice"): the same stage, timer, heard marks on the device route, and transcript, and a docked Ask that sends the text through the same request as a typed question. No draft review and no record. A denied microphone disables Start and offers Type instead.
- Cards: the work equivalent card (Overview and Analytics), the week over week card and Subscriptions a year have "Ask about this". It opens Ask AI in Analytics in a new thread with every account, the card's period (the latest compared week; else this month) and an empty composer, and sends nothing.
- Lost charge: before each OpenRouter send, the meter reads the key's usage (GET /api/v1/key with the person's key, no financial data). When the charge stays unknown, it reads it again and records the change as an approximate charge of the month. The provider page shows "Requests with an unknown charge" and "About $… by the key's usage. Other apps can use this key." An OpenRouter run with an unknown charge points there. OpenAI and Anthropic record the unknown request with no lookup. The held estimate stays under the limit.
- Privacy review of the key read: no blocking finding. The read was not disclosed; the OpenRouter key section now says "Before each request, Veyrandi reads the usage of this key from OpenRouter." Only the difference is stored, on the device.

Red:
- `swift test --filter NativeAnalysisHistoryTests`: compile failure, no Trash API.
- `testASpokenQuestionRunsLikeATypedOne` with the voice change set aside: failed at the missing microphone.
- `NativeAskFromCardsTests`: both failed at the missing "Ask about this" buttons.
- `swift test --filter NativeAILostChargeTests`: compile failure, no key usage field.

Green on the merged tree `fe603404`:
- `swift test --jobs 4`: exit 0, every suite passed.
- iPhone 17, iOS 27.0, dedicated Simulator: 12 of 12 passed (Trash and export, both voice tests, both card tests, lost charge, run usage, limit, periodic review, tag proposal, answer and history, New marks).
- iPad Pro 13-inch (M5), iOS 27.0: 5 of 5 passed (Trash and export, voice question, both card tests, lost charge).
- After the formatting commit `3ceaf37e`: `./tools/lint.sh` exit 0; the paused review and account move tests passed again on iPhone.
- Fix found on the way: the earlier commits passed the Homebrew swift-format but not the Xcode swift-format that `tools/lint.sh` runs; `3ceaf37e` formats them.

Not observed: a real microphone and speech model (the test voice source gives the words), the system share sheet after Export, VoiceOver, Russian and the largest text size on the new pages, a live OpenRouter key.

Still open for 6.2: the Data scope of spaces, currencies and domains, and streaming answers.

## Ask AI Data scope and streaming answers (task 6.2, last parts, 2026-11-09)

Owner decision of 2026-11-09 in `docs/product-decisions.md`: "Ask AI spaces in the Data scope" (open space only).

Commits: `b31d5d8d` Data scope domains, `30e6be3a` open space only, `b08d4f25` streaming answers.

- Data scope: the sheet shows the open space locked on with "Other spaces are not read.", the accounts, and a Data section. Records are always on. Budgets, Subscriptions and Planned payments are off until the person turns them on, each with its count. A budget sends the limit and the spending of its current period at the reviewed rates; a budget that is incomplete without a rate is left out, not estimated. A subscription sends its next charge; a planned payment sends its next open payment. Each amount goes to the model as a value token, so the app writes every amount from the ledger. The run scope names the domains, the context manifest has a snapshot for each domain or names it as omitted, the cloud review lists each sent name, a domain change starts a new thread, and the history keeps the lists.
- Streaming: cloud requests stream server-sent events (OpenAI Responses, Anthropic Messages, OpenRouter); the device route uses Foundation Models `streamResponse`. Each complete sentence shows in order as provisional text with "Not checked yet. Amounts show after the check." Every provisional sentence passes the same amount check as the final answer; a value token shows as "…", and the first sentence that fails the check ends the provisional text. Hidden mode shows no provisional text. The final answer is read from the whole stream with the same checks, usage record and limit hold; the checked answer replaces the provisional text.
- Privacy review (Data scope and streaming): no findings. The extra names go only to the reviewed route and are listed in the review before Send; hidden mode shows no provisional text; streaming adds no logging and keeps provisional text in memory only. Not traced by the review: the provider error text path, which is unchanged.

Red:
- `swift test --filter NativeConversationDomainTests`: compile failure (no domains in the request); then `theBudgetsDomainSendsTheLimitAndTheSpendingAsValues` failed at the missing budget, which a USD record without a rate made incomplete.
- `swift test --filter "NativeConversationStreamTests|NativeAIStreamTests"`: compile failure, no stream API; then `openRouterStreamsChunksAndKeepsTheReportedCostOfTheLastChunk` failed at the cost text of the test fixture.

Green:
- `swift test --jobs 4 --filter "NativeConversation|NativeAnalysis|AnalysisWire"` on the committed tree `b31d5d8d` in a detached worktree: exit 0.
- `swift test --jobs 4 --filter "Stream|NativeAI|NativeConversation|NativeAnalysis|FXTransport|AnalysisWire"`: exit 0.
- iPhone 17 Pro, iOS 27.0, dedicated Simulator: 10 of 10 cloud Ask AI tests passed through the stream path (Data scope with the open space, streamed provisional sentence, request review names, run usage, lost charge, account move, monthly limit, tag proposal, credit failure route, OpenAI route for entry). The account move test failed once at the first-run currency screen before any Ask AI step and passed on the rerun.
- iPad Pro 13-inch (M5), iOS 27.0, dedicated Simulator: 2 of 2 passed (streamed provisional sentence, Data scope with the open space).
- The two new UI tests were written with the change and were not run red.

Not observed: a live provider stream, a real on-device model stream, VoiceOver, Russian and the largest text size on the changed pages.

## Task 4.6 rollup and merchant logos (2026-11-08)

Owner decision 2026-11-08 ("No logos; category tile"): the first release has no merchant logos. Each merchant and subscription uses its category tile and glyph, with no logo source and no brand color. Recorded in `docs/product-decisions.md` (Merchant logos), `docs/design/decision-log.md`, the `DECISIONS` list of `docs/design/index.html`, and DESIGN.md section 5 (`spec/05`), which replaces the logo disc of 2026-10-07.

Code check: `rg -n -i "\blogos?\b|logoURL|LogoImage|brand ?colou?r|AsyncImage|favicon|clearbit"` over `Sources`, `App`, `Widgets` and the test targets found no match. No code path draws a merchant logo; `UIImage(data:)` is used only for attachments, owner images and capture input.

| Part | Evidence |
| --- | --- |
| Card system beyond Overview | "Card system beyond Overview, second part": summary sentences, title chips, `NativeCardSystemTests` |
| Entity marks | "Card system beyond Overview (task 4.6, part)": one mark family on records, Overview, planned rows and the record page; "Subscription category (task 4.6)" |
| Category glyphs | Stored icon (`NativeCategoryIconPersistenceTests`, `NativeEntityMarkTests`); stored category color, second part |
| Calendar tiles | Tile color and disc, first part; strip-to-grid zoom with Reduce Motion, "Card system: strip-to-grid motion" |
| Restrained stickers | Sentence chip and trip cover, first part; `DifferenceCardSnapshotTests` baselines recorded and compared 34 of 34 on `xcode27.1-ios27.0` |
| Merchant logos | None by the owner decision above |
| Comparison with DESIGN.md | Deviations recorded in each part |
| Both appearances, Russian, larger text | First part: EN light and dark, RU dark at Accessibility L, mark gallery up to AX3; second part: RU dark xxxL; snapshots: Russian, AX3, dark |

- Closed 2026-11-09: the subscription category mark and the Details "Category" row are inspected in Russian, dark mode and the largest text size; see "Subscription category in Russian, dark, largest text (task 4.6)". iPad is not run; task 4.6 does not name it.
- Not changed, outside 4.6: the root and Upcoming calendar mockups still draw merchant logos (`test_mockup_design_audit_p2_calendar.py` asserts the white mark). DESIGN.md wins, so the mockups now have a defect.
- Checks: `python3 -m pytest -q tools/tests/test_design_index.py`, 8 passed.

## Subscription category in Russian, dark, largest text (task 4.6)

Date: 2026-11-09. Base: local main `fb83438d`. Simulator: iPhone 17, iOS 27.0, dedicated to this check.

- New UI test `testStoredCategoryInRussianDarkAtTheLargestTextSize` runs the stored-category journey in Russian, in dark mode (Settings > Appearance), at `UICTContentSizeCategoryAccessibilityXXXL`. It creates the category "Streaming", picks it in the subscription form, saves, and reads the Details "Category" row before and after a relaunch.
- Observed in the captures "RU dark AX5 subscription header with the category mark" and "RU dark AX5 subscription with a stored category": the header shows the category mark (the calendar glyph in the category color) before the name. Text wraps and is not clipped. The Details section shows "Категория"; in that capture its value is behind the tab bar, and the test reads "Streaming" from the row label. The Planning list row has no mark in English either, so that is not a size defect.
- No product defect found. The test needed changes for this size: the input Done check takes a localized title ("Готово"); the form needs more drags and a changing drag start point, because at this size the date button fills the center of the form and keeps the drag; the Done button of the saved page must be fully on the screen before the tap.
- Run: `./tools/test-ios.sh ui VeyrandiUITests/NativeSubscriptionTests/testStoredCategoryInRussianDarkAtTheLargestTextSize`, exit 0 (`tests-ui-20261109T073811Z-83983`). `testStoredCategoryShowsInDetailsAcrossARelaunch` (English) passed after the change (`tests-ui-20261109T072720Z-54092`).
- Earlier runs of the new test failed during the test fixes. One run did not show "Saved" in 10 seconds while the machine load average was above 100. Two runs could not show the software keyboard; erasing the Simulator cleared that. These are recorded as test environment results, not as product results.
- Not run: iPad, VoiceOver.

## Quick subscription answers on the book's day (2026-11-09)

"Still using this?" and the found-subscription review saved at the device clock. The example book runs on 24 September 2026, so the review refused both, the same way as the edit form before `06c48d4d`.

- Red: `VeyrandiShellTests/NativeSubscriptionQuickSaveClockTests` with the device clock: "The answer must pass review on the example book." and "The found charge must pass review on a book that runs on a fixed day." (the example book has no found charges, so the second test uses three monthly charges recorded on the example day).
- Fix `877718e4`: `NativeSubscriptionQuickSave.save` and `answerUsage` take the instant from the caller; the Details section, the review page and the found review give `NativeFinancialDay.instant(referenceDate)`.
- Green: `./tools/test-ios.sh unit VeyrandiShellTests/NativeSubscriptionQuickSaveClockTests`, exit 0, 2 of 2. The test uses in-memory stores: two SwiftData stores in the iOS test host failed with `loadIssueModelContainer`.
- `./tools/lint.sh`: the only findings are in `Tests/VeyrandiApplicationTests/Import/NativeImportRepeatTests.swift`, which this change does not touch.

## Budget even pace on widgets (task 8.1, 2026-11-09)

Owner decision of 2026-11-09 in `docs/product-decisions.md`: "Budget even pace" (planned-aware line).

Commits: `1f7bb6cb` decisions, `f81af087` Core even pace, `0cfc5b8f` projection and widget snapshot, `05ffeec5` widget tick, status and line, `de3f1989` medium status in whole units.

- Core `BudgetEvenPace`: each planned payment that the budget rules select counts in full on its due day; the rest of the capacity, never below zero, spreads by calendar day. Over above the capacity; ahead by the exact difference above the even pace while the capacity is not reached; on pace otherwise. A payment without a rate, or a rule that selects by tag or context, leaves the pace unknown, so nothing shows.
- Money review: no blocking defect. Its findings were fixed before the commit: no zero charge for a payment without a rate, a gap for tag or context rules, no negative planned amount, an independent expected value in the test, boundary tests, and the engine documents.
- `NativeBudgetPace` reads the period's planned payments from the occurrence agenda (skipped ones excluded) and adds the line, the amount and share at today, and the status. The widget snapshot carries the line, the tick share and the amount ahead; hidden mode carries none.
- Widgets: the bar and the Lock Screen rectangle draw the tick; an over or hidden budget draws none. Ahead of pace shows the warning symbol: "Ahead of pace" (small, accessory), "Ahead of pace by €50" (medium, whole units), "Ahead of even pace by €50.00" (large). The pace chart draws the dashed Even pace line of the whole period.

Red:
- `swift test --filter BudgetEvenPaceTests`: compile failure, no `BudgetPlannedCharge`.

Green:
- `swift test --jobs 4 --filter "BudgetEvenPace|NativeBudget|SystemSurface"`: exit 0 (Core 8 tests, projection 2 tests, existing budget and surface suites).
- Native, iPhone 17 Pro, iOS 27.0: a snapshot from `SystemSurfaceSnapshotBuilder` (Food, 500.00 EUR, 450.00 spent on 5 September, read on 24 September) in the Simulator App Group; the widget gallery rendered the small Budget widget with the tick at 80 % and "Ahead of pace", the medium widget with the dashed Even pace line, and the large widget with "Ahead of even pace by €50.00" and the line.
- Defect found natively and fixed: the medium status cut "Ahead of pace by €50.00" off. The fix (`de3f1989`) writes the amount in whole units, as compact surfaces do. After the reinstall the system cancelled the gallery's Budget renders, so the fixed medium text is not observed natively.

Not observed: the fixed medium status, the Lock Screen accessories, iPad widgets, Russian and dark widget renders, and a real budget with a planned payment on a device (the projection test covers it).

## Opt-in central-bank rate feeds (task 5.1, 2026-11-09)

Owner decision of 2026-11-09 in `docs/product-decisions.md`: "Exchange-rate feeds" (opt-in central banks).

Commits: `3f938780` bank reader, `8e0aed95` Settings feed, `aa75a127` title and project file.

- Settings > Currency and rates > Rate feed lists Off, the National Bank of Georgia (GEL), the European Central Bank (EUR) and the Bank of Russia (RUB). Off is the default. Choosing a bank opens a confirmation that names its host and what the bank sees; only Turn on starts the feed. The app then reads that bank once a day at launch (a failed read counts) or on Update now. Each row becomes an exact rate of one unit against the bank currency; a manual rate of the same currencies and day wins. The rates are kept for 400 days and dropped when the feed is off or another bank is chosen. The ECB page shows "Source: European Central Bank" with a link.
- Privacy review: no manifest change. The requests carry no account, record, amount or identifier (only `Accept` and the app user agent), the banks are not tracking domains, and no required-reason API is added. Its four small findings were fixed: a failed read counts for the daily limit, the disclosure says "the app and system version" instead of "the device type", a 400-day retention window, and the privacy section of `docs/currency-rate-integrations.md`.
- Open release item: each feed needs a rights check for a paid app before release (`docs/product-decisions.md`, `docs/currency-rate-integrations.md`). Not decided here.

Red:
- `swift build --build-tests` with the session tests: compile failure, no `NativeRateFeedState`.
- The reader test and the feed UI test were written with the code and were not run red.

Green:
- `swift test --jobs 4 --filter "NativeRateFeed|NativeCurrency|NativeCentralBank|CatalogTests"`: exit 0 (reader 4 tests with the documented NBG, CBR and ECB formats; session 3; stored round trip 1; retention 1).
- iPhone 17 Pro, iOS 27.0: `testARateFeedTurnsOnOnlyAfterItsDisclosureAndOffDropsItsRates` passed (the disclosure names www.ecb.europa.eu and "No accounts, records or amounts"; after Turn on, 2 rates, the update time and the ECB attribution; Off removes them). Two earlier runs failed: one at the shared first-account setup, one at a doubled confirm button that the test now matches with `firstMatch`.
- iPad Pro 13-inch (M5), iOS 27.0: the same test passed on its second run; the first failed at the shared first-account setup, before any feed step.

Not observed: a live bank response, the launch refresh on a device, Russian and the largest text size on the feed page.

## Planning and calendar audit rows (task 4.2i, 2026-11-11)

Owner decisions: "Budget even pace" (planned-aware line) and one stored category per subscription, no merchant logos.

Commits: `7f6c37c6` rows 16 to 34 and 36, `f61c3e9d` archive journey on the All subscriptions page, `05dfe504`
merge of `main` (`b74916be`; the lead block also draws main's share bar), `f97796c0` the Planning More menu items
(the environment now follows `rootChrome`) and the paused journey on the All subscriptions page.
Rows 9 and 35 were already on `main` (task 4.2g and `ba5c8cd8`). The row-by-row evidence is in `mockup-gap-audit-2026-11-05.md`, update
2026-11-11.

- Application: plan estimate revisions and quotes, purchase lines with fees, Duplicate and plan templates, the cash
  pool breakdown, subscription states and groups, coming up and paid this year, the cancel flow with Keep and Undo,
  Delete permanently (archived only, ledger rule), Apply from, price range, typed envelope categories, a single-cycle
  budget, monthly and cumulative type columns.
- UI: the Planning lead (Remaining, sentence, pace chart with the even-pace line, scope sheet), No budget yet, the
  Planning More items and Plan ahead tiles, Use for plan funding, the subscription list page and page sections, the
  Trips and events block in the Planning stack.
- Independent review: its findings were fixed before `7f6c37c6` (Keep kept later terms, visible Undo failure, stale
  cancel day, stale plan in the estimate sheet, option mapping on Duplicate, purchase fees and names, deposit funding,
  trashed terms in the hero, the Deficit row with hidden amounts, the period-end charge).

Red: each new Application test failed to compile or failed its expectation before its implementation (estimate,
template, pool, status, cancellation, cycle, envelope, funding, lead and type-cost suites).

Green:
- `swift test --filter "Subscription|NativePlan|Budget|Ledger|NativeAccountCorrection|SwiftDataLifeBookStore|ShellCatalog|ShellRoute|NativeInterfacePreferences"`
  at `7f6c37c6`: exit 0, 876 tests. An earlier wider run: exit 0, 944 tests.
- `./tools/build.sh` (unsigned Simulator build) at `7f6c37c6`: exit 0.
- `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files: exit 0.
- After the merge: `swift test --filter "Subscription|NativePlan|Budget|NativeAccountCorrection|SwiftDataLifeBookStore|NativeLife|ShellRoute|ShellCatalog"`
  exit 0 (651 tests); `./tools/build.sh` exit 0.
- UI, iPhone Simulator `veyrandi-planning-4-2i`, at `05dfe504` plus `f97796c0`: exit 0 for
  `ShellPrivacyTests/testMoreMenuKeepsPrivacyFirstAndOnlyOverviewAddsCustomization`, `NativeSubscriptionTests/
  testArchivedSubscriptionStaysReadOnlyAcrossRelaunchUntilItIsRestored`, `testAnnualOwnerDatedEditAndLocalRenewalPausePreserveCashAcrossRelaunch`,
  `NativeCardSystemTests/testPlanningLeadStatesTheFirstBudget` and `testEnglishLightShowsTheSentencesAndTitleChips`;
  `ShellToolbarTests` (both roots tests) and `ShellEmptyStateTests/testRussianNoBudgetIsFullyRendered` passed at
  `05dfe504`. Red first: the menu test found 1 item of 5, and the annual journey found no paused row in Planning.

Not observed natively: the pace chart, the scope sheet, the cancel flow and the templates sheet on a device.

## Task 9.1 final gates (2026-11-09 to 2026-11-11, open)

Base: local main `0074387f`. Fixes on top: `3081d9c2` to `c271e0a4`; the last landing is local main `8e854b9f`. Dedicated Simulators on iOS 27.0: iPhone 17 and iPad Pro 11-inch (M5). Each run used the shared slot helper. It stops a run after 45 minutes, or after two hours with `VEYRANDI_SLOT_LIMIT=7200` (exit 137 or 124).

| Gate | Result |
| --- | --- |
| `check.sh` | Passed at `f85eb6af`: lint, specs, Python tool tests, package tests, coverage 95.76% (floor 95.75%). Later commits change tests, lint rules and imports; `lint.sh` passed on each. |
| `analyze.sh` | Completed in parts. Two full runs with a two-hour limit stopped at the limit after the builds and part of the analysis. A third run with the same limit analyzed the 838 files that neither run reached, with the compiler log of the second run. Together the three runs analyzed every file. They reported 67 unused imports: 61 are removed (`001dee9a`, `c3905b9e`), and 6 stay (see below). No single green run is observed. |
| `build.sh` (unsigned Simulator build) | Passed at `f5b9e7c2`. The keep-going build of both Xcode schemes passed after the import removals. |
| iPhone unit lane | Passed at `f5b9e7c2`. |
| iPhone snapshot lane | Passed at `f5b9e7c2`. After `ad7208fb` and `1d449ea5` the changed baselines were recorded and inspected, and the compare run passed. |
| iPhone e2e lane | 16 of 16 pass at `dd0ca6cf`. |
| iPhone UI lane | Run as 34 batches at `dd0ca6cf`. Each failure was diagnosed and fixed, then its class ran again; see the rerun list. Open: the three tests below. |
| iPad lane (registry, 16 tests) | 16 of 16 pass at `dd0ca6cf`, in batches of four through the ui lane. |

Reruns of the failed UI classes on the fixes, each passed: `NativeCapitalTests`, `NativeEntryTests`, `NativeExampleAssignmentTests`, `NativeExampleCapitalTests`, `NativeChartTests`, `ShellPrivacyTests`, `NativeTypedRouteTests`, `NativeOverviewRouteTests`, `NativeSelectionTests`, `NativePurchaseRateTests`, `NativeGoalFundingTests`, `NativeOverviewTests`, `NativeInterfaceTests`, `NativeInvestmentOpeningTests`, `NativeInvestmentRecoveryTests`, `NativeLifeRecordsTests`, `NativeInvestmentMetadataTests` and `NativeRetainedOwnerNameTests` (`tests-ui-20261111T133003Z-16664`; its cash budget test passed alone, see below). `NativeInvestmentTests` passed apart from three tests that depend on load (see below).

Defects found and fixed, each with red first unless stated:

- `check.sh` failed: `test_color_tokens` did not expect the CoverMid and OverviewOnIdentity color sets from `17a5ea27` (`3081d9c2`). The parity test failed at random when macOS refused `killpg` with EPERM (`f5b9e7c2`, red by a test that raises EPERM). Coverage was 95.61%, below the floor: the Members page session had no test (`f85eb6af`, behavior tests of existing code, so no red).
- `analyze.sh` failed: it required an iOS compiler invocation for the host CLI and the StoreKit tests. It now builds the VeyrandiStoreKit scheme and treats the CLI target and its tests as host-only (`6d586ba2`). The compiler-log reader read the `-Xclang-linker` operand `@rpath/...` as a response file (`e05849a5`). 28 first-party compiler warnings in 9 files failed the warning check (`cc856ce4`, no red test: the analyzer is the check). 61 unused imports (`001dee9a`, `c3905b9e`).
- Analyzer false positives: with `MemberImportVisibility`, five imports that the analyzer reports are necessary: `Darwin` in `ReportScaleTests` (thread CPU clock), `WidgetKit` in the widget bundle (`WidgetBundle.main()`), and `SwiftUI` in three App Intents (`result(dialog:view:)`). Each stays with a reasoned `swiftlint:disable:next unused_import` (`5c69832a`, `662df578`). `Foundation` in `NativeAILiveTests` is used only with `-DVEYRANDI_LIVE_AI`, so it stays too.
- Design review: story captions and glyphs and the voice glyphs used fixed sizes, and seven error texts used system red; two lint rules now refuse both (`a08fb682`). The radial plot note pointed at the layout (`108ba8f8`). Padding values off the spacing scale; a lint rule now refuses them (`e8392a1b`). The root snapshot baselines showed `RootEmptyState`, which no app view used; the view, its snapshot and the "Honest empty roots" requirement are removed (`ad7208fb`). The card snapshots did not set the palette tint (`1d449ea5`).
- Spec review: the rate feed had no requirement; two merge markers remained; a cited 6.1 test was removed later (`0330014f`). The green run of "Foreign deposit return cash" is not recorded separately; the package tests in `check.sh` at `f85eb6af` include `DepositReturnCashTests` and `NativeDepositSettlementTests`.
- e2e: `AppLifecycleTests` waited for `native.analysis.context`, which `e2df63f5` removed (`93ffff39`).
- `ShellPrivacyCoverTests`: the add sheet grew, so the note field sat below the Save footer and the tap gave it no focus; the lazy form then dropped the kind row, and a swipe carried the chooser past Manual. The test now uses slow drags, which stop where they end, and reveals each row before it uses it (`571ac748`). The failure repeated in every run before the fix.
- Shared setup: under load the launch zoom animation was still running when the setup read the window (134 x 291 points). `launchShell` now waits until the app window fills the screen (`571ac748`). No deterministic red; the measured window frame is the evidence.
- `ShellEmptyStateTests` on the iPad, Russian at the largest text size: after rotation the lazy list had not built the empty-budget row, and a momentum swipe carried it away. The test now drags slowly until the row exists (`571ac748`).
- Shared setup on the Russian keyboard: `LaunchTests/testRussianLaunchShowsRussianShell` read "S" from the account field; XCTest delivers the rest of the text after `typeText` returns. The setup waits for the expected value (`7948feb5`).
- Lazy root rows under the floating tab bar: XCUITest reports a covered row as hittable, so taps reached the tab bar. `revealLazyRow` drags slowly until the row clears the tab bar; the owner name, overview trip and lazy-list tests use it (`cc1aedff`).
- `NativeChartTests`: hidden mode now masks subscription names in the cost rows (`095c84bd`); the test expected the real name (`cc1aedff`).
- `NativeGoalFundingTests`: the bar frames were compared for exact equality after a scroll; the test now allows 0.5 pt and logs the frames (`cc1aedff`).
- `ShellPrivacyTests`: the Analytics More menu now has Compare periods and Places report (`69fa1eee`, with the More menu spec part).
- `NativeRetainedOwnerNameTests`, debt: Edit moved into the `native.debt.more` menu in `8c9b0b5c`; the test opens the menu first (`33681449`).
- `NativeInvestmentMetadataTests`: after a relaunch the tab lookup ran before the tab bar existed and fell back to a label button that does not exist. `shellTabButton` waits for the root control (`c271e0a4`).

Failures that depend on host load, no code change: three `NativeInvestmentTests` failures (the quote canvas appearance, Save readiness with the keyboard, the known-cost switch) passed 3 of 3 alone (`tests-ui-20261111T120748Z-18799`). The cash budget owner name test failed because its readiness wait made its first check 376 seconds late at a load average near 190, while Save was enabled and hittable. Alone, at `8e854b9f`, it passed 1 of 1 (`tests-ui-20261111T141727Z-86656`).

Open, not fixed:

- `NativeTransactionsTests/testLargestRussianCompactCommandsAndExactHiddenRecord`: in landscape at the largest Russian text with a submitted search, the list viewport is 126 pt and the row is 218 pt, so the whole row is never on screen. The test or the layout must change; owner decision.
- `ShellDemoHeaderTests`: `testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit` and `testRussianLargestTransactionsSubmittedSearchDiagnostic` fail with "The complete root control must be reachable within twelve native scroll movements". Same family as the transactions test.
- The `implement-native-charts` spec delta still says hidden mode keeps subscription names; `095c84bd` masks them. A follow-up change must align the delta.
- Recording the CI snapshot profiles needs a push; not done.
- Owner questions: whether `.padding(20)` joins the spacing scale; whether the Ask AI reviews note and the plan choice rule note count as content under DESIGN.md section 1. `mockup-gap-audit-2026-11-05.md` is out of date (rows marked MISSING exist now).

9.1 stays open while 4.4 rows 13, 17, 19 and 28, the Planning and Ask AI sessions, and 8.2 are open. Owner resources: 3.2 and 4.4 (a statistical series), 5.2 and 5.2c (two iCloud accounts and a CloudKit container), 8.2 (a physical device).

## Capital and life tools gaps, and business removal (2026-11-11)

Owner decision 2026-11-11: no business tools. Business code, the client payee role, the business mockups, F-055 and
J-031 are removed; the delta removes the business requirements. Audit rows Capital 19, 20, 24 and 25 are implemented;
21 to 23 are removed. Capital 7 (account menu) stays open.

| Check | Command | Result |
| --- | --- | --- |
| Red, weekend links | `swift test` before the implementation | build failed: `NativeWeekendWindow` had no `goal` or `habit` |
| Red, goal releases | `swift test --filter NativeGoalContributionTests` after the money review | 3 issues: confirmed reserve release refused; withdrawal kept a reason |
| Package tests, merged tree | `swift test` | exit 0, 1110 tests in 181 suites |
| Goal, weekend, trip focus | `swift test --filter 'NativeGoalContributionTests\|NativeGoalLinkedTransferTests\|NativeGoalFieldsTests\|aGoalReversalAndItsReasonSurviveRestart\|NativeFundingUseTests\|NativePlanningDraft'` | exit 0 |
| Mockup tests | `PYTHONPATH=tools/tests python3 -m unittest` on the 8 changed modules | 637 tests OK |
| Delta | `./tools/openspec.sh validate complete-native-ui-inventory --strict` | no error in capital-life-models; earlier long-text warnings in other specs remain |
| iOS build | `veyrandi-ios-slot.sh ./tools/build.sh` | Unsigned Simulator build passed |
| Money review | read-only reviewer on 6cb64169 | 1 high and 2 low findings fixed in 99928c1e |

Not observed: the native screens were not run in a Simulator. An ordinary release while the space has any funding gap
is still refused unless confirmed; that rule belongs to the funding engine and is not changed here.

## Task 3.2 shared records and the Overview and entry gaps (2026-11-11)

Commits `c10bba5a`, `fe39bebf`, `6b646da1`, `ae79b38b`, `3cc6bab7`, `820930e8`, `de93d122`, `97dfbd68`, `0ef705e1`,
`b86ea8fc` and `2dc60fcc`, with main merged in `104090a9`. Shared records use the Application sharing boundary and the
CloudKit share test double: an editor trashes and restores a shared record and edits its note, and the owner gets each
change. A viewer cannot trash, and a removed member cannot restore. There is no live iCloud check.

Audit rows 5, 7, 12 (month stepper), 17, 19, 23, 25 to 33 and 35 to 39 are implemented. The owner decisions of
2026-11-08 apply: a foreign refund uses the credited amount, a split refund follows the split parts, and a split part
can be a transfer to an account. Rows 8 (Plan ahead), 18 (Analytics report export) and 34 (goal Next line) are open
and belong to the Planning, Analytics and Capital lanes.

| Check | Command | Result |
| --- | --- | --- |
| Red, sharing | `swift test --filter NativeSharingTests` while the tests were written | 2 issues in the trash case |
| Sharing | `swift test --filter NativeSharingTests` on `2dc60fcc` | exit 0, 41 tests in 2 suites |
| Red, UI | `./tools/test-ios.sh ui` with the new Overview and account page tests on `c10bba5a` | 3 failures, as expected |
| Package tests, merged tree | `swift test` on `104090a9` | exit 1: 1129 of 1131 pass; the 2 failures are in `NativeAutomationRequestStoreTests` from main (`.completeFileProtection` on macOS, errno 1) |
| Format and lint | `xcrun swift-format lint --strict` on changed files; `mise exec -- ./tools/lint.sh` | no violation in this branch's files; 1 line length violation in `SnapshotTests/ShellSnapshotContent.swift:6` comes from main |
| UI, merged tree | `veyrandi-ios-slot.sh ./tools/test-ios.sh ui` with 9 classes on `104090a9` | stopped at the 2-hour limit after 53 tests, 7 failures: 2 tests fixed in `2dc60fcc`; 4 file and photo tests need the Simulator fixtures; 1 Russian typing case |
| UI rerun | `veyrandi-ios-slot.sh ./tools/test-ios.sh ui` with the 2 fixed tests, 2 entry tests and 6 classes on `2dc60fcc` | not run: twice `xcodebuild` found no Simulator destination while the host CoreSimulator service was overloaded |
| iOS build, merged tree | `veyrandi-ios-slot.sh ./tools/build.sh` on `04ac741f` | BUILD SUCCEEDED |
| Fixed UI tests | `veyrandi-ios-slot.sh ./tools/test-ios.sh ui` with `testAccountPageReconcilesLeavesTotalsAndArchives` and `testExplicitCategorySurvivesDraftAndExpenseCorrection` on `04ac741f`, after the parent session restarted CoreSimulatorService | 2/2 tests passed |

Not observed: the duplicate hint test, and the Overview, record page, record flow, filters,
records list and voice classes on `2dc60fcc`. The file and photo capture tests need the fixtures that `simctl addmedia`
and the File Provider store give. The Russian opening-balance typing case is not in a file that this branch changes.

## Task 4.4 rollup

Date: 2026-11-11. Branch `claude/busy-heyrovsky-0e7bb1`.

Statistical sources (owner decision 2026-11-11):

- Settings › Privacy › Personal facts › Sources: Geostat, Eurostat and Rosstat, each off until the person accepts its disclosure, each on and off by itself. Off drops the table; nothing is sent for it after that. Rosstat has no readable channel (the site did not open; its certificate chain is not trusted by default), so it cannot be turned on.
- Channels were checked with public GET/POST requests on 2026-11-11: Eurostat `ilc_di01` (about 3.5 KB), Geostat PX-Web `income.px` (about 1.2 KB). Contracts and limits: `docs/insights/data-sources.md`, "First-release sources". Rights: `docs/research/data-feed-rights.md`; the Eurostat disclaimer shows with each computed band.
- Income comparison: Eurostat decile cut-offs give a 10-point band of people with a lower equivalised income; Geostat gives a ratio to the average, never a rank. The private profile (income, currency, household) stays on the device; a source in another currency compares nothing.
- Saved facts keep source, area, year and release, and read as old after a new release, another area, or a source that is off.

Audit rows of "Analytics and purchase decisions":

| Row | Result |
| --- | --- |
| 10, 12 | Already in place after 4.4c (plan Wait section, Check / Decide / Change decision, Add new with a filled expense, Reopen). |
| 13 | Add chooser, Plans, plan detail in place. Share sheet entry open: no share extension exists; it belongs to F-018 (records lane). |
| 15, 16 | Work-time inputs from the viewer's own job shifts in a period, cost from a priced plan (default: first priced purchase plan), "Uses your own jobs and pay"; Planning entry "Work-time comparison". |
| 17 | "Check a purchase" App Intent and Siri phrase open the check with item and price; Shortcuts and Wallet guide page with the "App is opened" recipe. Open: the in-snippet Buy now / Wait / Skip. |
| 18 | Goal delay: price over the goal's remaining amount a day to its date, rounded up. |
| 19 | Pay basis from a chosen job; "Set a budget" and "Set a pay basis" fixes; "Shown in money terms". Open: the hours bar in the check line. |
| 20 | Wait by price editor per space; a higher price never waits less; commitments only lengthen. |
| 21 | Planning Waiting block: up to 3 waits, empty copy, Not spent and Moved to goals. |
| 22 | Review, return and wait-ended reminders carry links that open the matching sheet; foreground banners; never before the end in any zone. |
| 23 | Pattern rows, the leading insight and Small purchases open their records. |
| 24 | Similar purchases and an over cap open their records. |
| 25 | Allowance "before → after a day" and "Short by". |
| 27 | Link or note field; reason chips at wait start and decision. |
| 28 | Commitments in Settings › This space; challenge page with status, day states, records and Edit. Open: tag scope. |
| 29 | Wallet reply names what the main budget has left. |
| 30 | Month story: days left, coverage track, Days covered, Week with the most expense and Cash flow rows. |
| 32 | Saving time from the last 3 whole months; repeated cost over 1, 5 and 10 years. |

Checks:

- Host: `swift test --jobs 3 --filter 'NativePurchase|NativeWallet|SystemSurfaceLink|PurchaseWireBook|ShellRouteTests|NativeSpendingCommitment|NativeIncomePosition|NativeStatistics|ShellCatalog|NativeStoryTests|NativeLifeRecordsTests|PurchaseReminderText'`: exit 0, 193 tests in 32 suites passed.
- iOS: `./tools/build.sh` (unsigned Simulator build): exit 0.
- Red first: the new suites (goal delay, equivalents, statistics, store, offices, session, wallet reply) were written before their types and failed to compile; the first combined build failed on the goal-delay rate type before the fix.
- Review: two static reviewer passes. Fixed: a turn-off during a read could turn a source back on; repeated reads of one source; a wait-ended reminder could fire early in another zone; the focus sheet could miss a late ledger; comma-decimal tier prices; descending tiers.
- Not checked: UI and e2e lanes, rendered screens, VoiceOver, Russian layout, live requests from the app (the test store reads fixed tables), real Siri.

## System surfaces, visuals and iPad rows, and task 8.2 (2026-11-11)

Dedicated Simulator: iPhone 17 Pro, iOS 27.0 (24A434), Xcode 27.2. Rows from the mockup gap audit
(`dd0ca6cf`, section "System surfaces, visuals and iPad"). Owner decisions of 2026-11-11: every open row
goes into the first release, and a mockup-only proposal gets its DESIGN.md rule first.

DESIGN.md rules added first: §5 (hidden Flow tracks, Categories strip label, Overview Upcoming runway),
§8 (context card on Planning, cover hero during and after the trip, Settled row), §10 (card to trip page
zoom), §12 (budget warning, shared-space event, notification inbox).

Package red and green (`swift test --filter <suite>`, macOS host):
- Row 6, category glyph: `SystemSurfaceCategoryGlyphTests` red 1 of 2 (`row.icon == "bus"`), green 2 of 2; the
  widget category rows draw the stored Lucide glyph (Uncategorized: `circle-dashed`).
- Row 35, runway: `NativePlannedRunwayTests` red (count 0, index out of range), green with
  `NativePlannedCalendarTests`.
- Row 36, Settled row: `NativeTripBalanceTests/settledRowCountsSettledAgainstEverythingOwed` red 2 issues,
  green 8 of 8.
- Row 17, budget warning: `SystemSurfaceBudgetWarningTests` red 3 issues, green 3 of 3;
  `BudgetWarningTextTests` red 6 issues, green 2 of 2 (EN and RU text).
- Row 19, "When is rent due?": `SystemSurfaceUpcomingNextTests` red 2 issues, green 1 of 1.
- Row 20, inbox: `NativeNotificationInboxTests` red 6 issues, green 2 of 2.
- Regression: `swift test --filter "SystemSurface|NativeTripBalance|NativePlanned|Notification|NativeOverview|NativeAutomation"`,
  129 tests in 21 suites, exit 0.

Simulator red and green (`tools/test-ios.sh unit VeyrandiShellTests/<suite>`):
- Red run: 7 tests in 7 suites, 7 issues in 5 suites: `NativeOverviewShareStripLabelTests` (row 28),
  `NativeOverviewHiddenFlowTests` (row 29), `NativeBudgetLeadBarTests` (row 24), `HeroFigureRollTests` (row 27),
  `ShellHideOrderTests` (row 34). `NativeContextCoverPhaseTests` (row 23) and `NativeSheetKindTests` (row 15)
  passed at once; they were written with the code, so they have no red stage.
- Green run on the final revision (after the review fixes): `tools/test-ios.sh unit` with 18 VeyrandiShellTests
  suites (the seven above and eleven neighbors: shell state, sheets, routing, commands, iPad workspace,
  notifications, Planning calendar transition), 65 of 65 tests passed (`tests-unit-20261111T113242Z`). That
  build also compiled the app and the widget extension.

Rows built without a unit test, by inspection and build only: 18 (card on Planning), 22 (zoom transition),
25 (scan sweep on the bank file read), 30 (sidebar space button and Settings at the sidebar bottom),
33 (Live Activity track drops at accessibility sizes).

Independent review (static) found six defects; fixed in `fix(system-surfaces)`: budget warnings were dropped
in front of the app and still marked sent; the inbox missed the daily logging identifier; the inbox showed
delivered amounts in hidden mode; the Settled total skipped a transfer on overflow. Known limits, not fixed:
an in-flight visible snapshot write can still land just after the Hide write until the next publication
replaces it, and the runway rebuilds its 14 days on each body pass. A budget warning is not sent while
amounts are hidden, because the hidden snapshot has no over status.

Environment notes: `NativeAutomationRequestStoreTests` (unchanged here) failed twice with POSIX error 1 while
the Mac was locked; it writes with complete file protection. It passed earlier the same day.

Not built:
- Row 16: the 2026-10-14 design audit repair (OT-09) removed the Transactions day-total bar, and the current
  mockup has no bar. It waits for an owner decision.
- Row 21: the shared-space event needs a member for each synced command. Commands carry a device, and no
  device maps to a member, so the event cannot name who added the record. It waits for the sync and sharing work.

Task 8.2:
- `parameterSummary` on Record expense, Record income, and Record transfer, and on the new due intent.
- Not observed: system execution through Shortcuts in the Simulator. The iOS 27.0 Simulator runtime has no
  Shortcuts app: its Shortcuts icon opens only the `ShortcutsActions` stub (black screen), and
  `simctl listapps` lists only `com.apple.ShortcutsActions`. Spotlight gave no App Shortcut result while the
  machine load average was about 150 to 900. AppIntentsTesting still needs the iOS 27.2 Simulator runtime
  (evidence "Task 8.2 Simulator parts"). So 8.2 stays open. Corrected in "Task 8.2 Shortcuts system
  execution": the iOS 27.0 runtime has the full Shortcuts app, and 8.2 is complete.
- Open release item: real Siri speech, Siri entity disambiguation, and local device authentication need a
  physical device before release (owner decision 2026-11-11).

## Settings, sync, backup and connections rows (tasks 5.2 and 5.2c, 2026-11-11)

Owner decisions of 2026-11-11: all open mockup-gap rows go into the first release; shared records, members, roles and invitations go behind the Application boundary and are checked against a test double of the CloudKit share; the live check with two iCloud accounts happens before release. Read connections and provider actions stay deferred (row 22 and the read-connection flow of row 3). The Settings structure is in `docs/design/spec/12-setup-spaces-and-privacy.md`; the security facts are in `docs/architecture/security-and-recovery.md`.

| Row | What now exists | Red, then green |
| --- | --- | --- |
| 7 Shortcuts actions | Capture a bank message (Message automation), Export records (CSV file after device authentication), Read records with a token, Add an expense with a token. The Shortcuts hub lists them under Data. Profiles, run history, checkpoints and installed shortcuts stay with the system (the hub states this). | `NativeMessageCaptureTests` 3 (red: 7 issues), `NativePersonalAPITests` 3 (red: 3 issues) |
| 10 Sync delivery detail | The records that wait on this device; iCloud storage full as its own state (`CKError.quotaExceeded`); Low Power Mode stops the periodic sync and says so; the key and access states keep their messages | `CloudKitUploadFailureTests` 2 (red: 2 issues), `NativeSyncScheduleTests` 3 (red: 4 issues) |
| 11 Conflict choice | Needs review lists each conflict; the page shows both versions of each record (this device, other device) and keeps one. Keeping the rejected version applies its operations again as a new command at the current revisions | `NativeSyncConflictChoiceTests` 3 (red: 5 issues) |
| 12 Device list | Each syncing device writes an encrypted device record (model name, last sync, account digest). Devices lists this person's devices; Remove asks first; the removed device stops sync at its next download and can join again with the kit | `NativeSyncDevicesTests` 5 (red: 5 issues for the first 3) |
| 13 Sync banner | One banner on every root for needs review, offline with waiting changes, storage full, signed out, and a removed device, with Details to the sync page | `NativeSyncBannerTests` 4 (red: 5 issues) |
| 14 Background sync | A refresh task (about every 15 minutes or later) and a silent push from a `CKDatabaseSubscription` sync every book with sync on; Low Power Mode skips them | `NativeSyncScheduleTests` (above) |
| 15 Automatic backup | Off by default; every night at 03:00 (a processing task, and a check at launch); encrypted; the last 7 stay on this device with their codes in the device-only Keychain; Back up now; the last result and a failure line; restore lists these backups and fills their code | `NativeAutomaticBackupTests` 4 (red: 17 issues), `NativeAutomaticBackupDiskTests` 2 (red: 2 issues) |
| 16 Replace-current restore | Restore has Replace <space> for a space other than Personal that this person owns: the restored copy takes the name, and the current space stays as "<name> · Recovery copy" | `NativeLocalRegistrySpacesTests` rename (below); no session test, see gaps |
| 17 Multi-book snapshot | Already present: the export page selects any set of spaces for the encrypted backup; restore makes one new space for each book in the file | existing `NativeLocalDataRegistryTests` and `NativeExportScopeTests` |
| 19 User-owned file sync | File sync writes the encrypted format under one code to a folder in Files; the code shows once for the other device; a file that another device changed is never overwritten without Replace; restore reads the file of the folder | `NativeFileSyncTests` 3 (red: 3 issues) |
| 20 Personal data API | Named tokens with rights (read, or read and add) and an expiry; shown once; only a digest is kept; revoke ends a token at once | `NativePersonalAPITests` (above) |
| 21 Spreadsheet destinations | A folder in Files gets one CSV per month; a new delivery replaces that file and reads it back; cells are quoted and person text cannot start a formula; Forget folder keeps the files | `NativeSpreadsheetDeliveryTests` 3 (red: 4 issues) |
| 23 Capture rows | Connections › Capture: Apple Pay (last payment or drafts to review), Bank messages (guide for the Message automation), Share sheet (a new share extension `VeyrandiShare` for text and web links). Shared text and messages become unsaved drafts for review | `NativeWalletChannelStatusTests` 2 (red: 2 issues), `NativeMessageCaptureTests` (above) |
| 27 Setup | Each step's docked button states its reason while it is off; the balance label names its day and currency ("Balance on 11 Nov 2026, EUR") and the help line is gone (DESIGN.md section 12). The two existing screens stay; see gaps | build |
| 28 Space menu | The space menu lists every space of this device and opens one; Settings starts with the spaces and New space; a space can be made while others exist | `NativeLocalRegistrySpacesTests` 3 (red: 3 issues), `NativeLocalBooksSessionTests` rename (red: create needed the retry seam) |
| 29 Rename space | Rename space for a space other than Personal; the identity, store and selection stay | `NativeLocalRegistrySpacesTests` (above) |
| 30 More menu | Per root: Transactions Calendar and Trash; Planning Month calendar, Plans, Purchase decisions; Capital Accounts and Portfolio; Analytics Categories report; outside Personal, Members and space settings | build |
| 31 About and Help | Help group: What's new, Setup guides (widgets, Shortcuts, Apple Pay, bank messages, shared spaces), Diagnostics (off by default; MetricKit reports stay on the device; each report shows before Send), About with the privacy policy in the app | `NativeDiagnosticsStoreTests` 3 (red: 3 issues) |
| 32 Appearance | App icon row ("one icon in the first release"); Haptics existed | build |
| 36 Settings rows | Customize Overview, Spending commitments, and Import and export now sit in the Settings scopes | build |
| 37 Author of a shared record | "Added by <member>" on the record page of a shared book when another member's device made the record (command author device → device record → share participant) | `NativeSyncDevicesTests` author tests |
| 38 Local storage full | A save that fails for lack of device storage says so, keeps the entry, and changes no balance; SQLite full and wrapped errors count | `NativeStorageFullTests` 2 (red: 5 issues), `NativeEntrySessionTests.fullDeviceStorageIsItsOwnFailureAndKeepsTheEntry` (red: 1 issue) |

Checks on the merged tree (branch `claude/infallible-haibt-b102b1`, 2026-11-11):

- `./tools/build.sh` through the iOS slot: exit 0.
- `mise exec -- swift test --filter …` for the changed Application, Persistence, Sync and Shell suites: exit 0 (190, 126, 179, 275 and 285 tests in the five runs).
- Screen text lint: exit 0. `swift-format lint --strict` and `swiftlint lint --strict` on each changed file: exit 0.
- `./tools/test-ios.sh ui` on a dedicated iPhone Simulator, in batches: NativeSettingsGapsTests, NativeAutomationActionTests, NativeCatalogTests, NativeSettingsScopeTests, NativeSetupTests, NativeSharedAccessTests, NativeExportScopeTests, NativePendingReviewTests, NativeBackupTests, NativeDataDeletionTests and NativeEntrySettingsTests. The first batch found 8 failures. One was a product defect: the space menu and the Settings spaces list each started a registry read on appear, so the books session was busy and a widget link to another space was dropped (`testSurfaceLinkOpensAnotherRestoredSpace`, `testPersonChoicesFollowEverySpaceAndDefaultAccountStaysInItsSpace`). The fix removes the two reads; the app already reads the spaces when it mounts a book. A second defect: the New space sheet sat on a `Section` and did not present; it now sits on the button. The other failures were tests that expected the old row order or skipped a step (scroll direction, back navigation, focus before typing, setup of the new empty space). After the fixes, each failed test passed in a rerun. `testARequestSurvivesTheEndOfTheAppBeforeTheBookOpens` failed once on the launch-animation wait under a load average above 100 and passed in the rerun without a change.

After the second merge of main (merge commit `3198051a`): `./tools/build.sh` through the iOS slot exit 0; `swift test --filter "NativeEntry|NativeLocalBooks|NativeStorageFull|NativeSync"` exit 0 (66 tests); `./tools/lint.sh` exit 0. `./tools/openspec.sh validate complete-native-ui-inventory --strict` exits 1 only for long-requirement warnings in spec files that this change does not touch.

Gaps:

- Remove device is cooperative: the removed device stops at its next download. It is not a key rotation.
- The replace restore of row 16 has a registry test, but no session-level test.
- Setup keeps its two screens (row 27 asked for fewer steps; the reasons and labels are done).
- The share extension takes text and web links, not images.
- Members of a shared book get no `CKDatabaseSubscription` on the shared database yet, so their background sync runs only on the refresh task.
- The privacy policy is in the app; it has no hosted URL yet.
- Open release item: the live check of sharing with two iCloud accounts (owner decision 2026-11-11).

## Task 8.2 Shortcuts system execution (2026-11-11)

Revision: main b5815bef plus `fix(intents): ask for the amount again when Shortcuts sends a wrong one`.
Simulator: dedicated iPhone 17 Pro, iOS 27.0 (24A434), created for this run and deleted after it. The app was
the ad-hoc signed Debug build (`CODE_SIGN_IDENTITY=-`); the unsigned build stops at start because CloudKit needs
its entitlement. Input went through `idb` (tap, swipe, accessibility tree) and `simctl io screenshot`.

The earlier note was wrong: the iOS 27.0 runtime has the full Shortcuts app
(`Shortcuts.app` with `Metadata.appintents` and `PlugIns`). Shortcuts lists 8 Veyrandi actions under Apps.

Observed system execution, from the Shortcuts app:
- Read-only action: "Budget left". `BackgroundShortcutRunner` ran it; the app log shows
  `Invoking BudgetRemainingIntent.perform()`, `perform() finished`, and the return type check.
- Entity selection: "Record expense" asked for Book (only "Personal"; Example data publishes no catalog, so it
  offers no book) and then Account ("Main card", EUR), both from the app's entity queries.
- Interruption: Cancel in the Book list ended the run. The runner log says the shortcut "was cancelled", and
  `RecordExpenseIntent.perform()` did not run.
- Defect found and fixed (red test first): Shortcuts did not ask for the required Amount. It sent its default,
  0 ADP (the first currency A to Z), and the action ended with "Use the currency of the account." Now an amount,
  currency or unsupported-currency failure throws `needsValueError` with "Enter the amount in EUR." (the
  account currency), and Shortcuts asks again. Red: `NativeAutomationAmountPromptTests` did not compile
  (no `asksForAmount`); green: 2 parameterized tests passed.
- Host write handoff and protected review: after the amount, the app came to the front (`didForeground: YES`)
  with the normal entry form: Personal, Expense, Main card · EUR, 12.50, and Save. Shortcuts said "Review it in
  Veyrandi. Not saved yet." Nothing was saved until Save; then the form showed "Saved −€12.50".
- Local device authentication (`requiresLocalDeviceAuthentication`) passed without a prompt: the Simulator has
  no passcode. Real Siri speech, Siri entity disambiguation, and device authentication remain the open release
  item on a physical device (owner decision 2026-11-11).

Observations, not fixed here:
- Region en_GE (comma decimal): Shortcuts sent 12 for a typed "12,50"; the form showed 12,00. With region
  en_US the same input arrived as 12.50. The app conversion is correct: a request of "12.5" gives the draft
  "12,50" in en_GE (temporary probe test, removed). The review form shows the received amount before any save.
- "Payment due date" is not in the Shortcuts list while the book has no upcoming payment: each of its phrases
  names a payment, so the system lists it once per payment title.

Checks (exit codes):
- `./tools/lint.sh`: 0 (before and after the fix).
- `swift test --filter 'NativeAutomation|SystemSurface|BudgetWarning|NativeNotificationInbox|NativeTripBalance|NativePlannedRunway'`:
  0, 91 tests.
- `~/Library/Caches/veyrandi-ios-slot.sh ./tools/build.sh` (unsigned Simulator build): 0 after the fix.
- `tools/test-ios.sh unit` with the 7 Shell classes of the system surface rows: 0, 7/7.
- `tools/test-ios.sh ui` with NativeAutomationActionTests, NativeSurfaceLinkTests, NativeNotificationTests,
  ShellSheetTests, NativeTripLiveActivityTests: 1. All passed except three ShellSheetTests that also failed
  alone: `testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize`, its Russian variant, and
  `testAddAndSettingsCloseRetainOriginAndReturnVoiceOverFocusWhenAvailable`. Each fails in the shared setup
  helper: at the largest text size the currency control stays out of the viewport after 8 scrolls. The cause is
  outside this change: commit 1dc05405 added the "Choose a currency." line above the docked Continue button.
- `tools/test-ios.sh ui VeyrandiUITests/NativeAutomationActionTests` after the fix: 0, 3/3, on a fresh
  Simulator. On the Simulator of the Shortcuts run it failed twice (exit 1): after the manual `idb` input and
  a region change, the software keyboard stayed below the window (y 918), so every test failed its keyboard
  check. A new Simulator removed that state.
