# Tasks

Groups follow the issue order of the review file `ledger-models.json`. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. Group titles name the issue id. Uncertain groups (F128, F108) fix only if their test is red. Test-only groups (F119, F834) have one task. Run commands in the `fix-ledger-models` worktree. Order notes: group 2 follows group 1. F101 spans four records; its `EvidenceObservation` case is tested and fixed in group 22 and its `AttachmentDescriptor` case in group 24, because those groups change the same initializers. Groups 20 and 27 share the 38-digit rate test value.

## 1. F121 Unread netWorth setting

- [ ] 1.1 Confirm with `rg netWorth Sources Tests App` that only `AccountModels.swift` reads or sets it. TDD is not applicable to dead-field removal; the build is the check.
- [ ] 1.2 Delete `netWorth` from `AccountInclusionPolicy` and `standard(for:)`; update `docs/data-model.md` (Account row) and the Dependencies paragraph of `docs/features/records/f-005-accounts.md` to say the consolidated-total setting returns with its derivation. Check: `swift build --build-tests` passes and `rg netWorth Sources Tests` finds nothing.

## 2. F94 Liquid funding on credit and investment accounts

- [ ] 2.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerAccountPolicyTests.swift`: `Account` with `.credit` or `.investment` and `liquidFunding: true` throws `invalidValue("account liquid funding")`; `.deposit` with the override and default `.bank` succeed. Red: credit and investment are accepted. Rewrite `creditAndInvestmentDoNotSupplyCashEvenWithLiquidOverride` in `Tests/VeyrandiCoreTests/Planning/FundingEngineBoundaryTests.swift` to build only the deposit account with the override and to assert the construction failure for credit and investment; keep its funding assertions for the deposit account.
- [ ] 2.2 Reject the setting in `Account.init`. Check: focused `LedgerAccountPolicyTests`, `FundingEngineBoundaryTests` and `LedgerAccountTypeAuditTests` pass.

## 3. F114 Repeated scans in balances

- [ ] 3.1 Add a characterization test in `Tests/VeyrandiCoreTests/Ledger/LedgerBalanceTests.swift`: a ledger with an anchored unit, a unit without an opening, a unit opened after the cutoff and a trashed event; `balances(asOf:)` equals the per-unit `balance(for:asOf:)` results. This passes today; TDD red is not applicable to a behavior-preserving change. Record that in evidence.md.
- [ ] 3.2 Rewrite `LedgerBook.balances` to group effective openings and sum movements per unit in one pass over the events, with one duplicate-id check per call. Check: focused `LedgerBalanceTests` and `LedgerBookProjectionTests` pass.

## 4. F103 Draft purpose and state coherence

- [ ] 4.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: `requireComplete` throws `invalidValue("draft purpose")` for transfer principal, asset principal, debt principal, interest and reconciliation, and passes for expense, fee, deposit exposure, retained deposit, income, refund and deposit return; `Draft` in ready-for-review or accepted state with an empty candidate throws `invalidValue("incomplete draft")`; `.invalid([])` throws `invalidValue("draft issues")`. Red: all are accepted.
- [ ] 4.2 Add the purpose set to `requireComplete` and the state checks to `Draft.init`. Check: focused `LedgerCaptureTests` and `LedgerRecoveryTests` pass.

## 5. F125 Import mapping validity

- [ ] 5.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: no date column, no amount column, a blank column name, two fields on one column, and the formats `yyyy-MM-dd HH:mm` and `banana` each throw `invalidValue("import mapping")`; `dd.MM.yyyy` with date and amount columns succeeds. Red: all invalid maps are accepted.
- [ ] 5.2 Add the `ImportField` enum, type `fieldColumns` as `[ImportField: String]`, validate required fields, unique trimmed names and the pinned date format list. Update the mapping in `Tests/VeyrandiCoreTests/Ledger/LedgerRecoveryTests.swift` to include a date column. Check: focused `LedgerCaptureTests` and `LedgerRecoveryTests` pass. Update the F-023 acceptance wording in `docs/features/records/f-023-file-import-mapping.md` only if it contradicts the pinned list.

## 6. F98 Cross-batch import idempotency

- [ ] 6.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: a batch with a digest and row identity that a `PriorImportAcceptance` holds returns the earlier `CommandResult` for that row from `priorResults(in:)`; the same row identity under another digest returns none; `selectedRows(_:prior:)` throws `invalidState("import selection")` for the accepted row and passes for a new row. Red: compile failure, the API does not exist.
- [ ] 6.2 Add `PriorImportAcceptance`, `ImportBatch.priorResults(in:)` and the `prior:` parameter of `selectedRows` (callers pass the list explicitly). Add one sentence to `docs/data-model.md` (ImportBatch row) naming the identity key. Check: focused `LedgerCaptureTests` pass.

## 7. F100 Trashed import rows

- [ ] 7.1 Add a test in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: a ready row with trashed metadata and a ready row with archived metadata fail `selectedRows` with `invalidState("import selection")`, an active ready row passes, and an empty selection returns an empty list. Red: the trashed row is returned.
- [ ] 7.2 Require `row.metadata.state.isActive` in `selectedRows`. Check: focused `LedgerCaptureTests` and `LedgerRecoveryTests` pass.

## 8. F101 Non-finite instants

- [ ] 8.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: `MatchDecision` with `reviewedAt` of `.infinity` and `CounterpartyAlias` with `.nan` each throw `invalidValue("review time")`. Red: both are accepted. The `EvidenceObservation` and `AttachmentDescriptor` cases of F101 are covered in groups 22 and 24.
- [ ] 8.2 Add the finite checks in `MatchDecision.init` and `CounterpartyAlias.init`. Check: focused `LedgerCaptureTests` and `EvidenceMatchingTests` pass.

## 9. F93 Match decision basis

- [ ] 9.1 Add a test in `Tests/VeyrandiCoreTests/Ledger/LedgerCaptureTests.swift`: `MatchDecision` with basis `"   "` throws `invalidValue("empty name")`; a valid decision passes; `EvidenceMatchingEngine` behavior stays covered by `EvidenceMatchingTests`. Red: the blank basis is accepted.
- [ ] 9.2 Call `PlanningValidation.name` on the basis in `MatchDecision.init`. Check: focused `LedgerCaptureTests` and `EvidenceMatchingTests` pass.

## 10. F86 Category applicability

- [ ] 10.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerClassificationTests.swift`: an expense-only category on an income component, an income-only category on an expense component, and any category on transfer principal each fail `LedgerBook` construction with `invalidValue("category applicability")`; income, both and expense categories on matching purposes, refund with an expense category, interest by direction, and an uncategorized split on a transfer succeed. Red: all wrong combinations are accepted.
- [ ] 10.2 Add the applicability method to `CategoryApplicability` and call it from `LedgerBook.validateEventCatalog` in `LedgerBookRetainedState.swift`. Add the applicability table to `docs/domain-model.md` (category paragraph). Check: focused ledger suites pass; run the full suite and extend the table only for a documented rule.

## 11. F128 Active child under a trashed parent (uncertain)

- [ ] 11.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerClassificationTests.swift`: `Category.validateHierarchy` with an active child under a trashed parent throws `invalidState("removed category parent")`; a trashed child under a trashed parent and an active child under an archived parent pass. Fix only if the first test is red; if it passes, record that in evidence.md and keep the tests.
- [ ] 11.2 Add the parent lifecycle check to the parent walk in `Category.validateHierarchy`. Check: focused `LedgerClassificationTests` and `LedgerBookCommandSafetyTests` pass.

## 12. F612 Report exclusion

- [ ] 12.1 Add tests: in `Tests/VeyrandiCoreTests/Ledger/LedgerClassificationTests.swift` a `LedgerEvent` with `annotations.excludedFromReports` equal to true keeps the flag through a replace command; in `Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportTests.swift` a report over a period with an excluded expense has no row and no gap for it while `LedgerBook` balance still includes it, and a missing-date excluded event adds no `report-date` gap. Red: compile failure for the annotation, then the report still lists the row.
- [ ] 12.2 Add `excludedFromReports` to `LedgerEventAnnotations`, return early in `FinancialReportState.include` (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportEngine.swift`, one guard) and add a sentence to `docs/domain-model.md` (report exclusion wins). Check: focused `FinancialReportTests` and ledger suites pass.

## 13. F109 Archived rules and blank text condition

- [ ] 13.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRuleAuditTests.swift`: an archived better-rank rule loses to an active rule and resolves to nil alone; `ClassificationRule` with `.textContains("  ")` throws `invalidValue("rule text condition")`; a rule with no conditions stays valid. Red: the archived rule wins and the blank text is accepted.
- [ ] 13.2 Filter by `isActive` in `resolveMatched` and validate the text condition in `ClassificationRule.init`. Check: focused `LedgerRuleAuditTests` pass.

## 14. F96 Compatible action merge

- [ ] 14.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRuleAuditTests.swift`: equal-rank actions (category A, tags {x}) and (no category, tags {y}) resolve to category A with tags {x, y}; (category A) and (category B) throw `conflict`; exclusion on in one action gives exclusion on; the result is the same for both input orders. Red: the first resolves to `conflict`.
- [ ] 14.2 Replace the equality check in `resolveMatched` with the field-wise merge. Document the merge in `docs/domain-model.md` (rules paragraph). Check: focused `LedgerRuleAuditTests` and `LedgerClassificationTests` pass.

## 15. F718 Rule rank direction

- [ ] 15.1 Rewrite the rule tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRuleAuditTests.swift` and `Tests/VeyrandiCoreTests/Ledger/LedgerClassificationTests.swift` to build `ClassificationRule(rank:)` and assert that rank 1 beats rank 2. Red: compile failure, the label is still `priority`.
- [ ] 15.2 Rename the field and initializer label to `rank`, update the doc comment, and add to `docs/domain-model.md` that classification rank is lowest-first while funding and budget priority is highest-first. Check: `swift build --build-tests` and focused rule suites pass. Handoff: tell the Planning area that its `priority` fields keep the old name.

## 16. F83 Entry precision of transfer sides

- [ ] 16.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: `TransferSide` with -100.005 EUR throws `precisionLoss`; a `CrossSpaceTransfer` with sides -100.005 and 100.005 EUR and one with source -100.004 EUR at 0.9 to USD 90.00 each fail at the side. Red: all are accepted.
- [ ] 16.2 Call `requireEntryPrecision` in `TransferSide.init`. Check: focused `LedgerTransferTests` pass.

## 17. F84 Side event reconciliation

- [ ] 17.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: matching outgoing and incoming side events pass `requireSideEvents`; another correlation, swapped directions, another event id or space, and a principal amount that differs from the side each throw the named errors. Red: compile failure, the check does not exist.
- [ ] 17.2 Add `CrossSpaceTransfer.requireSideEvents(source:destination:)`. Check: focused `LedgerTransferTests` pass.

## 18. F108 Authority error kinds (uncertain)

- [ ] 18.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: `requireAuthority` with no revision for one space throws `missingReference("bilateral authority")`; a different revision still throws `conflict`. Keep lifecycle metadata and per-reader labels unchanged (design). Fix only if the missing-revision test is red.
- [ ] 18.2 Split the guard in `requireAuthority`. Check: focused `LedgerTransferTests` pass.

## 19. F107 Unused conversion basis

- [ ] 19.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift` and `Tests/VeyrandiCoreTests/Ledger/LedgerRetainedBasisTests.swift`: a `CrossSpaceTransfer` with equal currencies and a basis throws `invalidValue("bilateral conversion basis")`; a `RefundAllocation` with equal currencies and a coverage basis that carries a rate throws `invalidValue("refund conversion basis")`. Red: both are accepted.
- [ ] 19.2 Reject the basis in both same-currency branches. Check: focused `LedgerTransferTests` and `LedgerRetainedBasisTests` pass.

## 20. F80 Bilateral conversion uses lossy multiply

- [ ] 20.1 Add a test in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: -1234.56 EUR to 617.29 USD at 0.50000405002592016588906168999481596683 is accepted and 617.28 throws `invalidValue("bilateral converted amount")`; add a no-regression case of -1234.56 EUR to 617.28 USD at 0.5, which both paths accept. Red: 617.28 is accepted and 617.29 rejected.
- [ ] 20.2 Use `MoneyCalculations.converted(original, using: basis).money` in `CrossSpaceTransfer.init`. Check: focused `LedgerTransferTests` and `ManualConversionLedgerTests` pass.

## 21. F85 Bilateral state consistency

- [ ] 21.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: pending with both sides acknowledged throws `invalidState("acknowledged pending bilateral result")`; `.conflict("  ")` throws `invalidValue("bilateral conflict reason")`; pending with one acknowledgement and conflict with a reason pass. Red: all invalid states are accepted.
- [ ] 21.2 Add the two guards to `CrossSpaceTransfer.init`. Check: focused `LedgerTransferTests` pass.

## 22. F115 Evidence record validation

- [ ] 22.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerEvidenceTests.swift`: whitespace-only provenance, a sub-minor-unit amount, a non-finite observation time, whitespace identity strings and manual evidence with an external identity each throw; an identity with revision `"  "` equals one with no revision; bank evidence without identity passes. Red: all are accepted or compile-incompatible.
- [ ] 22.2 Make `EvidenceObservation.init` and `SourceEvidence.init` throwing and use `DomainText.label` in `ExternalEvidenceIdentity`. Add `try` at the call sites in `Tests/VeyrandiCoreTests/Analytics/EvidenceMatchingTests.swift` and `Ledger/LedgerClassificationTests.swift`. Check: focused `LedgerEvidenceTests`, `EvidenceMatchingTests` and `LedgerClassificationTests` pass.

## 23. F99 Typed link uniqueness

- [ ] 23.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerEvidenceTests.swift` and `Tests/VeyrandiCoreTests/FinancialCalculations/FinancialReportTests.swift`: a repeated tag link, a tag on an event and on its component, and a tag on a component and on its split fail validation; the same tag on two components passes; a repeated evidence triple and a repeated attachment pair fail; report association validation rejects the inherited tag. Red: compile failure, then the report accepts the duplicate.
- [ ] 23.2 Add the static validators and call the tag validator from `ReportAssociationValidation` (one call, Reporting area). Add one sentence to `docs/data-model.md` (typed label links row). Check: focused `LedgerEvidenceTests` and `FinancialReportTests` pass.

## 24. F116 Attachment descriptor validation

- [ ] 24.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerEvidenceTests.swift`: references `../secret`, `a/b`, empty and 129 characters, media types `pdf` and `Image/PNG`, a 63-digit and an uppercase checksum, whitespace checksum, byte count 0 and a non-finite expiry each throw `invalidValue("attachment descriptor")`; a UUID reference, `application/pdf`, a 64-digit lowercase checksum and a positive size pass. Red: only empty strings fail today.
- [ ] 24.2 Add the format checks to `AttachmentDescriptor.init`. Check: focused `LedgerEvidenceTests` pass.

## 25. F97 Reconciliation consistency

- [ ] 25.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerProjectionReconciliationTests.swift`: `ReconciliationBasis` with `.bankBooking` throws `invalidValue("reconciliation date basis")`; `Reconciliation` with equal statement and ledger and an adjustment throws `invalidValue("reconciliation adjustment")`; a nonzero difference with an adjustment and a zero difference without pass. Red: all are accepted.
- [ ] 25.2 Add both guards. Check: focused `LedgerProjectionReconciliationTests` and `LedgerBookProjectionTests` pass.

## 26. F106 Refund self-coverage and duplicate pairs

- [ ] 26.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRetainedBasisTests.swift`: an allocation whose purchase equals its refund throws `invalidValue("refund self coverage")`; two effective links with one pair fail `validateAllocations` with `invalidValue("duplicate refund coverage")`; a trashed duplicate passes. Red: all are accepted.
- [ ] 26.2 Add both guards. Check: focused `LedgerRetainedBasisTests` pass.

## 27. F81 Refund conversion uses lossy multiply

- [ ] 27.1 Add a test in `Tests/VeyrandiCoreTests/Ledger/LedgerRetainedBasisTests.swift`: purchase 1234.56 EUR covered as 617.29 USD at the 38-digit rate of group 20 is accepted and 617.28 throws `invalidValue("refund converted coverage")`. Red: 617.28 is accepted and 617.29 rejected.
- [ ] 27.2 Use `MoneyCalculations.converted(basis.purchaseMoney, using: rate).money` in `RefundAllocation.validateConversion`. Check: focused `LedgerRetainedBasisTests` pass.

## 28. F88 Purchase-level refund excess

- [ ] 28.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRetainedBasisTests.swift`: two links of 60 EUR to a 100 EUR purchase give excess 20 EUR; a trashed link and a link to another purchase do not count; an unlinked refund counts for no purchase; a cost in another currency throws `currencyMismatch`; one link of 100 gives zero. Red: compile failure for `excess(of:purchase:cost:)`.
- [ ] 28.2 Replace `RefundLink.excess(over:)` with the purchase-level function, update its two test call sites, and add the aggregate rule to `docs/domain-model.md` (refund paragraph). Check: focused `LedgerRetainedBasisTests` pass.

## 29. F119 Test gaps for scoped models

- [ ] 29.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerScopedModelTests.swift`: `EntryTemplate` rejects a foreign-space unit, category or association and a blank name; `AttachmentLink` and `TagLink` reject a foreign-space target; `CounterpartyAlias` rejects a blank name; `ClassificationSplit.validateTotal` rejects a short total, a foreign component and a foreign space; `selectedRows` accepts an empty selection. Test-only: record any red result as a new finding.

## 30. F834 Foreign-currency cross-space transfer tests

- [ ] 30.1 Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift` and tighten `foreignBilateralNeedsBasis` to the exact error: success for -100 EUR to 90 USD with a EUR to USD basis of 0.9 that retains the basis; `invalidValue("bilateral converted amount")` for 91 USD; `missingReference("bilateral conversion")` for a USD to EUR pair and for no basis; `scopeMismatch` for a reader space outside both spaces; a `.conflict` state with a reason is valid. Test-only: record any red result as a new finding.

## 31. Documentation closeout

- [ ] 31.1 Re-read `docs/domain-model.md`, `docs/data-model.md` and `docs/features/records/f-005-accounts.md` against the changed rules; each sentence stays on one line per paragraph. Check: `git diff --check` and link review.

## 32. Final validation

- [ ] 32.1 Run the full suite: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`. All tests pass.
- [ ] 32.2 Format changed Swift files with `xcrun swift-format format -i <files>` and run `./tools/lint.sh`. No violation.
- [ ] 32.3 Run `./tools/openspec.sh validate fix-review-ledger-models --strict --no-interactive`. Passes.
- [ ] 32.4 Complete evidence.md for every issue and inspect the final diff for placeholder notes, skipped tests and weakened assertions.
